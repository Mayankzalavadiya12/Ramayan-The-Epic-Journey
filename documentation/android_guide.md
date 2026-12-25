# Android Guide

**Decision:** the game is made for **Android first**. The Mac is only for development and quick tests.

Checked for Godot 4.8 in December 2026.

## 1. Android targets

| Item | Choice | Why |
|---|---|---|
| Lowest Android version | Android 7 (API 24) | Godot 4.8's default |
| Target version | Android 16 (API 36) | Google Play requires it for new apps, and it is Godot 4.8's default |
| Processor | `arm64-v8a` | Used by modern phones. Google Play requires 64-bit |
| Screen | Landscape | Room for joystick and buttons |
| Renderer | Mobile | Made for phone graphics chips |
| Frame rate | 30 FPS on a mid-range phone, 60 as an option | Less heat and battery use |
| Package name | For example `com.yourname.ramayan` | **It can never change after release** |
| Game size | Keep the first release under 200 MB | Smaller downloads get more installs. This is our own target |

**Test phones:** use at least one ordinary phone with 4 GB RAM, not only a new expensive one.

## 2. Set up Android (once)

Godot 4.8 installs the Android and Java tools for you. **Android Studio is not needed.**

1. Open the project. Go to **Editor → Manage Export Templates** and install the templates.
2. Go to **Project → Setup Android Build...** and accept the downloads.
3. Go to **Project → Project Settings → Rendering → Textures → VRAM Compression** and turn on **Import ETC2 ASTC**.
4. Go to **Project → Export → Add... → Android**.
5. Set the package name and choose only `arm64-v8a`.
6. If red text appears at the bottom of the export window, read it. It tells you what is missing.

If the automatic setup fails, follow the manual steps in the [Godot Android guide](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html).

## 3. Run on your phone

1. On the phone: **Settings → About phone**, tap **Build number** seven times.
2. In **Developer options**, turn on **USB debugging**.
3. Connect the phone with a cable and accept the message on its screen.
4. In the Android export preset, turn on **Runnable**.
5. In Godot, use the **Remote Deploy** button at the top right.

Do this in Phase 0 with a simple cube, before making the game. Setup problems are easy to fix in an empty project.

## 4. Touch controls

- Use Godot's `VirtualJoystick` node on the left and `TouchScreenButton` nodes on the right.
- Connect every button to the same Input Map action as the keyboard, such as `jump`. The player script then needs no change.
- Buttons should be at least 48 dp, about 9 mm wide. Put Bow, the most used button, nearest to the thumb.
- Keep buttons away from the camera cut-out and edges. Read `DisplayServer.get_display_safe_area()` for the safe part of the screen.
- Let players change button size and position later.

## 5. Android behaviour to handle

| Event | What the game must do |
|---|---|
| Phone call or Home button | Pause and save |
| Back button or gesture | Open Pause, not close the game |
| Screen stays on | Keep on during play and story scenes |
| Headphones removed | Pause |
| No internet | Everything works. Only cloud save waits |

Add this to a script that is always loaded, such as `GameManager`:

```gdscript
extends Node

signal back_pressed

func _ready() -> void:
	# Stop Android's back gesture from closing the game.
	get_tree().quit_on_go_back = false

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			if not SaveManager.data.is_empty():
				SaveManager.save_game(1)
		NOTIFICATION_WM_GO_BACK_REQUEST:
			back_pressed.emit()
```

Use the player's current slot instead of `1`. The pause menu listens to `back_pressed`.

## 6. Keep it fast and cool

| Setting | Low | Medium | High |
|---|---|---|---|
| 3D render scale | 0.6 | 0.75 | 1.0 |
| Shadows | Off | Short distance | Longer distance |
| Grass | None | Half | Full |
| Frame limit | 30 | 30 | 60 |

Start on Medium. Play for 20 minutes on a real phone, because many phones slow down when hot.

## 7. Publish on Google Play

1. Create a [Play Console](https://play.google.com/console) account. It costs US$25 once and needs identity verification.
2. Install Godot's Android build template (**Project → Install Android Build Template**) and turn on **Use Gradle Build** in the export preset.
3. Create your release key **one time**:

   ```text
   keytool -v -genkey -keystore ramayan.keystore -alias ramayan -keyalg RSA -validity 10000
   ```

4. Keep the key and password in two safe places, never on GitHub.
5. In the export preset, enter the release key, alias and password. Choose **AAB** as the format.
6. Increase **Version Code** for every upload: 1, 2, 3...
7. Export with **Export With Debug** turned **off**.
8. Upload to **Internal testing** first, then **Closed testing**.
9. New personal accounts: keep at least 12 testers joined for 14 days in a row ([rule](https://support.google.com/googleplay/android-developer/answer/14151465)).
10. Apply for production, then release.

**Prepare for the store page:** 512 × 512 icon, 1024 × 500 feature image, phone screenshots, short and full description, privacy policy link, content rating form, Data safety form.

Google raises the target version most years. Check the [current requirement](https://support.google.com/googleplay/android-developer/answer/11926878) before you publish.

## 8. Test before every release

- [ ] Install over the old version: the old save still loads
- [ ] Turn off internet: the game still works
- [ ] Take a phone call in the middle of a fight: progress is safe
- [ ] Use the back gesture: Pause opens
- [ ] Play for 20 minutes: no crash, frame rate stays acceptable
- [ ] Try one small and one large screen: every button is visible
