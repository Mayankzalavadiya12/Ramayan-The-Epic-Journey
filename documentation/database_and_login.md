# Database and Login

## 1. Short answer

| Question | Answer |
|---|---|
| Do we need a database to make the game? | **No.** The game saves to a file on the player's device. |
| Do we need login to play? | **No.** The player opens the game and plays. |
| When does a database help? | When a player changes phone and wants the same progress. This is **cloud save**. |
| Which one? | **Firebase**: Authentication for login, Cloud Firestore as the database. |
| Do we need our own server, SQL or an API? | **No.** |
| When do we add it? | After the prototype is fun and local save works well. |

```mermaid
flowchart LR
    G[Game] --> L[(Local save file)]
    L -. player turns on cloud save .-> A[Firebase login]
    A --> F[(Firestore database)]
```

**Main rule:** the local file always comes first. If the internet or Firebase fails, the game must still work.

> **As built:** local save is finished, with one slot. `SaveManager` writes through a `SaveBackend`, so cloud save can be added later as a second backend. The code below shows the idea; the real files are `scripts/managers/save_manager.gd` and `scripts/core/local_save_backend.gd`.

## 2. Step 1: local save (build this first)

Godot saves in `user://`, a private folder for the game. Use three slots: `save_1.json`, `save_2.json`, `save_3.json`.

```json
{
  "version": 1,
  "updated_at": 1798110000,
  "chapter": 2,
  "checkpoint": "ch2_m04_ashram",
  "unlocked_chapters": [1, 2],
  "completed_missions": ["ch1_m01", "ch1_m02"],
  "abilities": ["agni_arrow"],
  "player": { "health": 80.0, "stamina": 100.0 }
}
```

Save this as `scripts/managers/save_manager.gd` and add it as an Autoload named `SaveManager`:

```gdscript
extends Node
## Autoload name: SaveManager

const SAVE_VERSION := 1

var data: Dictionary = {}

func _path(slot: int) -> String:
	return "user://save_%d.json" % slot

func new_game() -> void:
	data = {
		"version": SAVE_VERSION,
		"updated_at": 0,
		"chapter": 1,
		"checkpoint": "start",
		"unlocked_chapters": [1],
		"completed_missions": [],
		"abilities": [],
		"player": {"health": 100.0, "stamina": 100.0},
	}

func has_save(slot: int) -> bool:
	return FileAccess.file_exists(_path(slot))

func save_game(slot: int) -> bool:
	data["updated_at"] = int(Time.get_unix_time_from_system())
	# Write a temporary file first, so a crash cannot destroy the old save.
	var tmp := _path(slot) + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_error("Save failed: %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return DirAccess.rename_absolute(tmp, _path(slot)) == OK

func load_game(slot: int) -> bool:
	if not has_save(slot):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_path(slot)))
	if not parsed is Dictionary:
		push_error("Save slot %d is damaged" % slot)
		return false
	data = parsed
	return true
```

Use it like this:

```gdscript
SaveManager.data["checkpoint"] = "ch2_m04_ashram"
SaveManager.save_game(1)
```

JSON turns whole numbers into decimals when loading (`3` becomes `3.0`), so read them with `int(SaveManager.data["chapter"])`. When you change the save format later, increase `SAVE_VERSION` and convert old files after loading.

Settings such as volume and language go in a separate file with Godot's `ConfigFile`, because they belong to the device, not to a save slot.

## 3. Step 2: login (optional, later)

| Login type | Use it? | Notes |
|---|---|---|
| Guest (Firebase *Anonymous*) | Yes, first | No form. But if the player deletes the game, the guest account is lost. |
| Google | Yes, second | Works on a new phone. Needs an Android plugin for Godot. |
| Email and password | Not needed | More screens, forgotten passwords. |
| Phone number (SMS) | No | Not available on Firebase's free plan. |

Real cloud save on a **new phone** needs Google login. Guest login alone only tests the system.

```mermaid
sequenceDiagram
    actor P as Player
    participant G as Game
    participant A as Firebase login
    participant D as Firestore
    P->>G: Turns on cloud save
    G->>A: Sign in
    A-->>G: User ID and token
    G->>D: Read cloud save
    D-->>G: Save or nothing
    alt Cloud and phone are different
        G->>P: Which progress do you want?
        P->>G: Chooses one
    end
    G->>D: Upload the chosen save
```

If the two saves differ, **ask the player**. Show chapter and date for both. Never overwrite silently.

## 4. Firestore database design

```text
users/{uid}
└── saves/{slot_1 | slot_2 | slot_3}
    ├── updated_at   number    time of the save
    ├── chapter      number    shown on the "which save?" screen
    └── save_json    text      the full local save
```

That is the whole database. The complete save stays in one text field, so local and cloud formats can never become different. Missions, enemies and dialogue do **not** go in the database; they are part of the game.

**Security rules** (Firebase console → Firestore → Rules). Each player can only reach their own saves:

```text
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{uid}/saves/{slot} {
      allow read, delete: if request.auth != null && request.auth.uid == uid;
      allow create, update: if request.auth != null
        && request.auth.uid == uid
        && slot in ['slot_1', 'slot_2', 'slot_3']
        && request.resource.data.keys().hasOnly(['updated_at', 'chapter', 'save_json'])
        && request.resource.data.save_json is string
        && request.resource.data.save_json.size() < 50000;
    }
  }
}
```

Do not use "test mode" rules in a released game. They let anyone read and change all data.

## 5. Setting up Firebase

1. Open the [Firebase console](https://console.firebase.google.com) and create a **new** project for this game. Stay on the free **Spark** plan.
2. Build → Authentication → Sign-in method → enable **Anonymous**.
3. Build → Firestore Database → Create database → **production mode**. Choose a region near your players, such as `asia-south1` (Mumbai). It cannot be changed later.
4. Paste the rules from section 4 and publish.
5. Project settings → General → Add app → Web. Copy the **API key** and **Project ID**.

The Web API key is not a password; it is normal for it to be inside the app, and the rules protect the data. **Never** put a *service account* JSON file in the game or on GitHub.

## 6. Connecting Godot to Firebase

Godot has no official Firebase support, but Firebase has a normal web API, so guest login and saving need no plugin. Save this as `scripts/managers/cloud_save.gd`:

```gdscript
extends Node
## Autoload name: CloudSave. Optional: the game must work without it.

const API_KEY := "YOUR_FIREBASE_WEB_API_KEY"
const PROJECT_ID := "your-project-id"

var uid := ""
var id_token := ""
var refresh_token := ""

func sign_in_as_guest() -> bool:
	var url := "https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=" + API_KEY
	var result := await _send(url, HTTPClient.METHOD_POST, {"returnSecureToken": true})
	if not result.has("idToken"):
		return false
	uid = result["localId"]
	id_token = result["idToken"]
	refresh_token = result["refreshToken"]
	return true

func upload(slot: int, save: Dictionary) -> bool:
	if id_token.is_empty():
		return false
	var url := "https://firestore.googleapis.com/v1/projects/%s/databases/(default)/documents/users/%s/saves/slot_%d" % [PROJECT_ID, uid, slot]
	var body := {"fields": {
		"updated_at": {"integerValue": str(int(save["updated_at"]))},
		"chapter": {"integerValue": str(int(save["chapter"]))},
		"save_json": {"stringValue": JSON.stringify(save)},
	}}
	var result := await _send(url, HTTPClient.METHOD_PATCH, body, id_token)
	return result.has("name")

func _send(url: String, method: HTTPClient.Method, body: Dictionary, token := "") -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = 10.0
	add_child(http)
	var headers := PackedStringArray(["Content-Type: application/json"])
	if not token.is_empty():
		headers.append("Authorization: Bearer " + token)
	if http.request(url, headers, method, JSON.stringify(body)) != OK:
		http.queue_free()
		return {}
	var response: Array = await http.request_completed
	http.queue_free()
	var text: String = (response[3] as PackedByteArray).get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(text)
	if response[1] != 200 or not parsed is Dictionary:
		push_warning("Cloud request failed (HTTP %d)" % response[1])
		return {}
	return parsed
```

Use it after a local save:

```gdscript
if await CloudSave.sign_in_as_guest():
	await CloudSave.upload(1, SaveManager.data)
```

This is a starting example. It runs in Godot 4.8 and fails safely without a connection, but it has not been run against a real Firebase project. Before release, add:

- Keep `refresh_token` on the device and use it to get a new token. A token lasts one hour, and calling `sign_in_as_guest()` again makes a **new** user.
- Download the cloud save, plus the "which save?" question.
- Google login.
- For Android, turn on the **Internet** permission in the export settings.

## 7. Free limits

Firebase free plan, checked December 2026 ([current prices](https://firebase.google.com/pricing)):

| Item | Free limit |
|---|---|
| Firestore writes | 20,000 per day |
| Firestore reads | 50,000 per day |
| Login (not SMS) | 50,000 active users per month |

Upload only at the end of a mission, not every few seconds. At 10 uploads per player per day, the free plan covers about **2,000 players a day**.

## 8. Privacy

- Store only the user ID and the save. Do not collect name, birthday, phone number or location.
- Google Play needs a privacy policy and a completed Data safety form.
- If players can create an account, Google Play also requires a way to **delete the account and its data**, inside the app and through a web link.
- If the game is aimed at children, extra Google Play Families rules apply. Decide the target age before adding login or ads.
