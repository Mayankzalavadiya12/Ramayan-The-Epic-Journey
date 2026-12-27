extends Node
## Failing and retrying the astra lessons, as a guest and signed in, against a
## local stand-in server on port 8765 (the same one account_test uses).

var _failed := 0

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var tree := get_tree()
	reparent(tree.root)
	tree.current_scene = null
	var base := "http://127.0.0.1:8765"
	FirebaseConfig.api_key = "test"
	FirebaseConfig.auth_url = base
	FirebaseConfig.token_url = base
	FirebaseConfig.store_url = base
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("save_") or file == "account.cfg":
			DirAccess.remove_absolute("user://" + file)

	print("== Guest")
	_start_story()
	var lesson := await _enter()
	var player := GameManager.player as Player
	_check(player.bow.arrow().id == &"normal", "the lesson starts with the plain arrow")
	player.bow.next_arrow()
	_check(player.bow.arrow().id == &"agni", "Q or the arrow button gives the Agni arrow")
	player.bow.next_arrow()
	_check(player.bow.arrow().id == &"normal", "only this lesson's arrows are in the quiver")
	var target: AstraTarget = lesson.get_node("Target1")
	target.take_hit(1.0, target.global_position, player, player.bow.arrow())
	var notice := await _notice()
	_check(notice != null, "the wrong arrow shows a guest the notice to sign in")
	_check(SaveManager.stored().get("mission", "") == "ch9_m01" and not SaveManager.stored().has("failed"), "the chapter is set back to its beginning at once")
	_check(not SaveManager.stored()["completed_missions"].has("ch9_m03"), "its finished missions must be played again")
	GameManager.continue_game()
	await _loaded()
	_check(SaveManager.data["mission"] == "ch9_m01", "leaving the game does not bring the lesson back")

	print("== Signed in")
	_start_story()
	await Account.sign_in_with_google_token("asha")
	_check(Wallet.balance == 30, "three finished missions give 30 diamonds (%d)" % Wallet.balance)
	lesson = await _enter()
	_miss()
	var screen := await _screen()
	_check(screen != null, "a miss shows the failure screen")
	await _wait(1.0)
	var request: String = SaveManager.data["failed"]["request"]
	await screen._retry()
	await _loaded()
	_check(Wallet.balance == 10, "one retry takes 20 diamonds (%d)" % Wallet.balance)
	_check(SaveManager.data["mission"] == "ch9_m06" and not SaveManager.data.has("failed"), "it restarts the failed mission")
	# The game closed after paying, before the retry was saved.
	SaveManager.data["failed"] = {"mission": "ch9_m06", "request": request, "reason": ""}
	SaveManager.save_game()
	GameManager.restart_checkpoint()
	await _loaded()
	await (await _screen())._retry()
	await _loaded()
	_check(Wallet.balance == 10 and not SaveManager.data.has("failed"), "the same failure is never charged twice (%d)" % Wallet.balance)
	lesson = await _enter(false)
	_miss()
	screen = await _screen()
	await _wait(1.0)
	_check(screen._pay != null and screen._pay.disabled, "not enough diamonds: paying is off")
	await screen._retry()
	_check(Wallet.balance == 10 and SaveManager.data.has("failed"), "and nothing is taken")
	screen._leave()
	await _loaded()
	_check(tree.current_scene.account_page.visible, "Get diamonds opens the account page")
	await Account.upload_save()
	DirAccess.remove_absolute("user://save_asha_1.json")
	await Account.sync_save()
	_check(SaveManager.stored().get("failed", {}).get("mission", "") == "ch9_m06", "progress and failure come back from the cloud")
	await Account.sign_out()

	print("== Older saves")
	SaveManager.new_game()
	for id in ["ch9_m01", "ch9_m02", "ch9_m03", "ch9_m04", "ch9_m05"]:
		SaveManager.complete_mission(id)
	SaveManager.data["mission"] = "ch10_m01"
	SaveManager.save_game()
	SaveManager.load_game()
	_check(SaveManager.is_chapter_complete(GameManager.chapter(9)), "a finished chapter 1 stays finished")

	print("RESULT: ", "ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	tree.quit(_failed)

func _start_story() -> void:
	SaveManager.new_game()
	for id in ["ch9_m01", "ch9_m02", "ch9_m03"]:
		SaveManager.complete_mission(id)
	SaveManager.data["mission"] = "ch9_m06"
	SaveManager.data["seen_lessons"] = ["ch9_m06"]
	SaveManager.save_game()

## Loads the lesson and presses "Start mission".
func _enter(load := true) -> AstraChallenge:
	if load:
		GameManager.continue_game()
		await _loaded()
	for i in 900:
		await get_tree().process_frame
		var scene := get_tree().current_scene
		if scene.has_node("MissionGuide"):
			scene.get_node("MissionGuide").close()
		var lessons := get_tree().get_nodes_in_group("astra_challenge").filter(func(n: Node) -> bool: return n.running)
		if not lessons.is_empty() and not MissionManager.is_switching():
			return lessons[0]
	_check(false, "the lesson starts")
	return null

func _miss() -> void:
	var arrow := Arrow.new()
	EventBus.arrow_shot.emit(arrow)
	arrow.missed.emit()
	arrow.free()

func _notice() -> GuestNotice:
	for i in 60:
		var found := get_tree().current_scene.get_node_or_null("GuestNotice") as GuestNotice
		if found:
			return found
		await _wait(0.1)
	return null

func _screen() -> ChallengeFailed:
	for i in 900:
		await get_tree().process_frame
		var scene := get_tree().current_scene
		if scene and scene.has_node("ChallengeFailed") and not SceneLoader.busy:
			return scene.get_node("ChallengeFailed")
	return null

func _loaded() -> void:
	await get_tree().process_frame
	while SceneLoader.busy or get_tree().current_scene == null:
		await get_tree().process_frame
	await _wait(1.0)

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_failed += 1
