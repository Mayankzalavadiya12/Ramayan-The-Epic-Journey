extends Node
## The signed-in user's diamonds. Every change writes one ledger entry with a
## fixed id together with the new balance, and the Firestore rules accept the
## two only together, once, and at the right price. So a reward can't be taken
## twice, and nothing here can invent diamonds.

signal changed

enum Result { OK, DUPLICATE, NOT_ENOUGH, OFFLINE }

const MISSION_REWARD := 10
const CHAPTER_REWARD := 25
const ALL_CHAPTERS_REWARD := 100
const REVIVE_PRICE := 20
const DAILY_REWARDS := [5, 5, 10, 10, 15, 15, 30]

var balance := 0
## Ledger id -> {"amount", "at", "day"}.
var ledger := {}
## False until the balance has been read from the server this run.
var synced := false
var _working := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	EventBus.mission_completed.connect(func(_m: MissionData) -> void: claim_due())
	EventBus.chapter_completed.connect(func(_c: ChapterData) -> void: claim_due())

func clear() -> void:
	balance = 0
	ledger = {}
	synced = false
	changed.emit()

## The last balance seen on this device, to show while offline.
func load_cached() -> void:
	clear()
	var file := ConfigFile.new()
	file.load(Account.PATH)
	balance = file.get_value("balance", Account.uid, 0)
	changed.emit()

func _cache() -> void:
	var file := ConfigFile.new()
	file.load(Account.PATH)
	file.set_value("balance", Account.uid, balance)
	file.save(Account.PATH)

## Creates the profile on the first sign-in, then reads balance and history.
func sync() -> bool:
	var user := await _read_user()
	if user.is_empty():
		return false
	var entries := {}
	var page := ""
	while true:
		var reply := await Account.store(HTTPClient.METHOD_GET, "users/%s/ledger?pageSize=300%s" % [Account.uid,
			"" if page.is_empty() else "&pageToken=" + page.uri_encode()])
		if reply.code != 200:
			return false
		for doc: Dictionary in reply.body.get("documents", []):
			entries[str(doc.name).get_file()] = _entry(doc.get("fields", {}))
		page = reply.body.get("nextPageToken", "")
		if page.is_empty():
			break
	ledger = entries
	balance = user.diamonds
	synced = true
	_cache()
	changed.emit()
	await claim_due()
	return true

func _entry(fields: Dictionary) -> Dictionary:
	return {"amount": int(fields.get("amount", {}).get("integerValue", "0")),
		"at": str(fields.get("at", {}).get("timestampValue", "")),
		"day": int(fields.get("day", {}).get("integerValue", "0"))}

func _read_user() -> Dictionary:
	if not Account.is_signed_in():
		return {}
	var path := "users/" + Account.uid
	var reply := await Account.store(HTTPClient.METHOD_GET, path)
	if reply.code == 404:
		await Account.store(HTTPClient.METHOD_POST, ":commit", {"writes": [{
			"update": {"name": Account.document(path), "fields": {
				"name": {"stringValue": Account.display_name}, "email": {"stringValue": Account.email},
				"diamonds": {"integerValue": "0"}, "lastTx": {"stringValue": ""}}},
			"currentDocument": {"exists": false}}]})
		reply = await Account.store(HTTPClient.METHOD_GET, path)
	if reply.code != 200:
		return {}
	return {"diamonds": int(reply.body.fields.get("diamonds", {}).get("integerValue", "0")),
		"version": reply.body.updateTime}

## Adds (or takes) diamonds once under the id `tx`.
func apply(tx: String, amount: int, extra := {}) -> Result:
	while _working:
		await get_tree().process_frame
	_working = true
	var result := await _apply(tx, amount, extra)
	_working = false
	changed.emit()
	return result

func _apply(tx: String, amount: int, extra: Dictionary) -> Result:
	if ledger.has(tx):
		return Result.DUPLICATE
	var uid := Account.uid
	var tried := false
	for attempt in 3:
		var user := await _read_user()
		if user.is_empty() or uid != Account.uid:
			return Result.OFFLINE
		var entry_path := "users/%s/ledger/%s" % [uid, tx]
		var existing := await Account.store(HTTPClient.METHOD_GET, entry_path)
		if existing.code == 200:
			ledger[tx] = _entry(existing.body.get("fields", {}))
			balance = user.diamonds
			_cache()
			# Our own write got through but its answer was lost.
			return Result.OK if tried else Result.DUPLICATE
		var total: int = user.diamonds + amount
		if total < 0:
			balance = user.diamonds
			return Result.NOT_ENOUGH
		var fields := {"amount": {"integerValue": str(amount)}}
		if extra.has("day"):
			fields["day"] = {"integerValue": str(extra.day)}
		var reply := await Account.store(HTTPClient.METHOD_POST, ":commit", {"writes": [
			{"update": {"name": Account.document(entry_path), "fields": fields},
				"currentDocument": {"exists": false},
				"updateTransforms": [{"fieldPath": "at", "setToServerValue": "REQUEST_TIME"}]},
			{"update": {"name": Account.document("users/" + uid), "fields": {
					"diamonds": {"integerValue": str(total)}, "lastTx": {"stringValue": tx}}},
				"updateMask": {"fieldPaths": ["diamonds", "lastTx"]},
				"currentDocument": {"updateTime": user.version}}]})
		if reply.code == 200:
			balance = total
			ledger[tx] = {"amount": amount, "at": Time.get_datetime_string_from_unix_time(int(Account.server_time())) + "Z",
				"day": extra.get("day", 0)}
			_cache()
			return Result.OK
		if reply.code == 403: # The rules said no.
			push_warning("Diamonds refused: %s %d" % [tx, amount])
			return Result.OFFLINE
		tried = true
	return Result.OFFLINE

# --- Earning -----------------------------------------------------------------

## Pays every reward the saved progress has earned and not yet been paid.
## This also covers missions finished while offline.
func claim_due() -> void:
	if not Account.is_signed_in() or not synced:
		return
	var progress := SaveManager.stored() if SaveManager.data.is_empty() else SaveManager.data
	var done: Array = progress.get("completed_missions", [])
	for mission: String in done:
		if GameManager.find_mission(mission) and not ledger.has(mission) and not progress.get("granted", []).has(mission):
			await apply(mission, MISSION_REWARD)
	var all := true
	for chapter in GameManager.chapters:
		var complete: bool = not chapter.missions.is_empty() and chapter.missions.all(
			func(mission: MissionData) -> bool: return done.has(mission.id))
		all = all and complete
		if complete and not ledger.has("chapter_%d" % chapter.number):
			await apply("chapter_%d" % chapter.number, CHAPTER_REWARD)
	if all and not ledger.has("all_chapters"):
		await apply("all_chapters", ALL_CHAPTERS_REWARD)
	# Battles of the War section: each pays once, like a mission.
	for reward in WarCatalog.rewards_for(Account.uid, Account.owns_guest_play()):
		if not ledger.has(reward):
			await apply(reward, MISSION_REWARD)

## Days are counted in the server's time (UTC), so changing the phone's clock
## doesn't help.
func _daily_id(days_ago: int) -> String:
	var date := Time.get_datetime_dict_from_unix_time(int(Account.server_time()) - days_ago * 86400)
	return "daily_%d_%d_%d" % [date.year, date.month, date.day]

func daily_taken() -> bool:
	return ledger.has(_daily_id(0))

## Which day of the seven the next daily reward is.
func daily_day() -> int:
	var yesterday: Dictionary = ledger.get(_daily_id(1), {})
	return int(yesterday.get("day", 0)) % 7 + 1

func claim_daily() -> Result:
	var day := daily_day()
	return await apply(_daily_id(0), DAILY_REWARDS[day - 1], {"day": day})

# --- Spending ----------------------------------------------------------------

func can_revive() -> bool:
	return Account.is_signed_in() and synced and balance >= REVIVE_PRICE

## `request` must be the same when the same revive is tried again, so one
## fall is never charged twice.
func pay_revive(request: String) -> Result:
	return await apply("revive_" + request, -REVIVE_PRICE)

func new_request() -> String:
	return Crypto.new().generate_random_bytes(8).hex_encode()
