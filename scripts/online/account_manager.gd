extends Node
## Google sign-in through Firebase, requests to Firestore, and each user's
## cloud save. Without a sign-in the game plays as a guest, as before.

signal changed
signal failed(message: String)

const PATH := "user://account.cfg"
const DATABASE := "projects/%s/databases/(default)"

var uid := ""
var display_name := ""
var email := ""
var busy := false

var _refresh_token := ""
var _id_token := ""
var _expires := 0.0
## Seconds to add to this device's clock to get the server's time.
var _clock_offset := 0.0
var _google: Object
var _upload: Timer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_upload = Timer.new()
	_upload.one_shot = true
	_upload.wait_time = 3.0
	_upload.timeout.connect(upload_save)
	add_child(_upload)
	SaveManager.saved.connect(func() -> void:
		if is_signed_in():
			_upload.start())
	if Engine.has_singleton("GodotGoogleSignIn"):
		_google = Engine.get_singleton("GodotGoogleSignIn")
		_google.connect("sign_in_success", func(token: String, _mail: String, _name: String) -> void:
			sign_in_with_google_token(token))
		_google.connect("sign_in_failed", func(error: String) -> void: _fail("Sign-in failed. Please try again.", error))
		_google.initialize(FirebaseConfig.web_client_id)
	_restore.call_deferred()

func is_signed_in() -> bool:
	return not uid.is_empty()

func can_use_google() -> bool:
	return FirebaseConfig.is_ready() and _google != null and not FirebaseConfig.web_client_id.is_empty()

## Opens Google's account window (Android only).
func sign_in() -> void:
	if not can_use_google() or busy:
		return
	_google.signInWithGoogleButton()

func sign_in_with_google_token(google_token: String) -> bool:
	if busy:
		return false
	busy = true
	changed.emit()
	var reply := await http(HTTPClient.METHOD_POST,
		"%s/v1/accounts:signInWithIdp?key=%s" % [FirebaseConfig.auth_url, FirebaseConfig.api_key],
		JSON.stringify({"postBody": "id_token=%s&providerId=google.com" % google_token.uri_encode(),
			"requestUri": "http://localhost", "returnSecureToken": true}))
	busy = false
	if reply.code != 200 or not reply.body.has("idToken"):
		_fail("Sign-in failed. Please try again.", str(reply.body))
		return false
	_keep_tokens(reply.body.idToken, reply.body.refreshToken, reply.body.get("expiresIn", "3600"))
	uid = reply.body.localId
	display_name = reply.body.get("displayName", "")
	email = reply.body.get("email", "")
	_store()
	await _enter()
	return true

func sign_out() -> void:
	if not is_signed_in():
		return
	_upload.stop()
	await upload_save()
	uid = ""
	display_name = ""
	email = ""
	_refresh_token = ""
	_id_token = ""
	_store()
	if _google:
		_google.signOut()
	SaveManager.use_account("")
	Wallet.clear()
	changed.emit()

func server_time() -> float:
	return Time.get_unix_time_from_system() + _clock_offset

func _restore() -> void:
	var file := ConfigFile.new()
	if not FirebaseConfig.is_ready() or file.load(PATH) != OK:
		return
	_refresh_token = file.get_value("account", "refresh_token", "")
	if _refresh_token.is_empty():
		return
	uid = file.get_value("account", "uid", "")
	display_name = file.get_value("account", "name", "")
	email = file.get_value("account", "email", "")
	_enter()

## The player is known: use their own progress and diamonds.
func _enter() -> void:
	_adopt_guest_progress()
	SaveManager.use_account(uid)
	Wallet.load_cached()
	changed.emit()
	await sync_save()
	await Wallet.sync()
	changed.emit()

func _store() -> void:
	var file := ConfigFile.new()
	file.load(PATH)
	file.set_value("account", "uid", uid)
	file.set_value("account", "name", display_name)
	file.set_value("account", "email", email)
	file.set_value("account", "refresh_token", _refresh_token)
	file.save(PATH)

## Is this the account that took over what was played as a guest?
func owns_guest_play() -> bool:
	var file := ConfigFile.new()
	file.load(PATH)
	return file.get_value("account", "guest_owner", "") == uid

## The first account on this device takes over what was played as a guest.
## Later accounts start fresh, so two people never share one story.
func _adopt_guest_progress() -> void:
	var file := ConfigFile.new()
	file.load(PATH)
	if file.get_value("account", "guest_owner", "") != "":
		return
	SaveManager.copy_guest_to(uid)
	file.set_value("account", "guest_owner", uid)
	file.save(PATH)

# --- Cloud save --------------------------------------------------------------

func sync_save() -> void:
	if not is_signed_in():
		return
	var reply := await store(HTTPClient.METHOD_GET, "users/%s/saves/main" % uid)
	if reply.code == 404:
		await upload_save()
		return
	if reply.code != 200:
		return
	var fields: Dictionary = reply.body.get("fields", {})
	var cloud: Variant = JSON.parse_string(str(fields.get("json", {}).get("stringValue", "")))
	if not cloud is Dictionary:
		return
	var local := SaveManager.stored()
	# Never swap the story under a player's feet.
	var newer_in_cloud := int(cloud.get("updated_at", 0)) > int(local.get("updated_at", 0))
	if newer_in_cloud and GameManager.state != GameManager.State.MENU:
		return
	# The newer story wins, but nothing finished on either side is ever lost.
	var best: Dictionary = (cloud if newer_in_cloud else local).duplicate(true)
	var other: Dictionary = local if newer_in_cloud else cloud
	for key in ["completed_missions", "unlocked_chapters", "abilities"]:
		var list: Array = best.get(key, [])
		for item: Variant in other.get(key, []):
			# Numbers read back from JSON are floats.
			if not list.any(func(have: Variant) -> bool: return str(have).trim_suffix(".0") == str(item).trim_suffix(".0")):
				list.append(item)
		best[key] = list
	SaveManager.replace(best)
	if not newer_in_cloud or best != cloud:
		await upload_save()

func upload_save() -> void:
	var data := SaveManager.stored()
	if not is_signed_in() or data.is_empty():
		return
	await store(HTTPClient.METHOD_PATCH, "users/%s/saves/main" % uid,
		{"fields": {"json": {"stringValue": JSON.stringify(data)},
			"updatedAt": {"integerValue": str(int(data.get("updated_at", 0)))}}})

# --- Requests ----------------------------------------------------------------

func document(path: String) -> String:
	return DATABASE % FirebaseConfig.project_id + "/documents/" + path

## A signed request to Firestore. `path` is below /documents, or starts with ":".
func store(method: int, path: String, body: Variant = null) -> Dictionary:
	if not await _fresh_token():
		return {"code": 0, "body": {}}
	var url := "%s/v1/%s/documents%s%s" % [FirebaseConfig.store_url, DATABASE % FirebaseConfig.project_id,
		"" if path.begins_with(":") else "/", path]
	return await http(method, url, "" if body == null else JSON.stringify(body),
		["Authorization: Bearer " + _id_token])

func _fresh_token() -> bool:
	if not is_signed_in():
		return false
	if not _id_token.is_empty() and Time.get_unix_time_from_system() < _expires - 60.0:
		return true
	var reply := await http(HTTPClient.METHOD_POST,
		"%s/v1/token?key=%s" % [FirebaseConfig.token_url, FirebaseConfig.api_key],
		"grant_type=refresh_token&refresh_token=" + _refresh_token.uri_encode(), [],
		"application/x-www-form-urlencoded")
	if reply.code != 200 or not reply.body.has("id_token"):
		if reply.code == 400: # The account was removed or blocked.
			sign_out.call_deferred()
		return false
	_keep_tokens(reply.body.id_token, reply.body.refresh_token, reply.body.get("expires_in", "3600"))
	_store()
	return true

func _keep_tokens(id_token: String, refresh_token: String, lifetime: Variant) -> void:
	_id_token = id_token
	_refresh_token = refresh_token
	_expires = Time.get_unix_time_from_system() + float(str(lifetime))

## Returns {"code": HTTP status (0 when offline), "body": Dictionary}.
func http(method: int, url: String, body := "", headers := [], type := "application/json") -> Dictionary:
	var request := HTTPRequest.new()
	request.timeout = 15.0
	add_child(request)
	var all := PackedStringArray(headers)
	all.append("Content-Type: " + type)
	if request.request(url, all, method, body) != OK:
		request.queue_free()
		return {"code": 0, "body": {}}
	var result: Array = await request.request_completed
	request.queue_free()
	if result[0] != HTTPRequest.RESULT_SUCCESS:
		return {"code": 0, "body": {}}
	for header: String in result[2]:
		if header.to_lower().begins_with("date:"):
			_read_clock(header.substr(5).strip_edges())
	var parsed: Variant = JSON.parse_string((result[3] as PackedByteArray).get_string_from_utf8())
	return {"code": result[1], "body": parsed if parsed is Dictionary else {}}

## "Sat, 26 Dec 2026 17:30:00 GMT"
func _read_clock(text: String) -> void:
	var part := text.split(" ", false)
	var months := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	if part.size() < 5 or not months.has(part[2]):
		return
	var stamp := "%s-%02d-%02dT%s" % [part[3], months.find(part[2]) + 1, int(part[1]), part[4]]
	_clock_offset = Time.get_unix_time_from_datetime_string(stamp) - Time.get_unix_time_from_system()

func _fail(message: String, detail: String) -> void:
	push_warning("Account: " + detail)
	failed.emit(message)
	changed.emit()
