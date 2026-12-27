extends Node
## Guest defeats and the War section's diamonds, against the local stand-in
## server on port 8765 (start it fresh).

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
		if file.begins_with("save_") or file in ["account.cfg", "war.cfg"]:
			DirAccess.remove_absolute("user://" + file)

	print("== A guest falls in the story")
	_progress(["ch9_m01", "ch9_m02"], "ch9_m03")
	GameManager.continue_game()
	await _loaded()
	await _wait(1.5)
	GameManager.state = GameManager.State.PLAYING
	(GameManager.player as Player).health.take(99999.0)
	await _wait(0.3)
	_check(SaveManager.stored()["mission"] == "ch9_m01" and SaveManager.stored()["completed_missions"].is_empty(), "the chapter is lost at once")
	var notice := await _named("GuestNotice")
	_check(notice != null, "the guest notice is shown")
	(notice.find_child("SignIn", true, false) as Button).pressed.emit()
	await _loaded()
	_check(tree.current_scene.account_page.visible, "Sign In opens the account page")
	_progress(["ch9_m01", "ch9_m02"], "ch9_m03")
	GameManager.continue_game()
	await _loaded()
	await _wait(1.5)
	GameManager.state = GameManager.State.PLAYING
	(GameManager.player as Player).health.take(99999.0)
	((await _named("GuestNotice")).find_child("Restart", true, false) as Button).pressed.emit()
	await _loaded()
	_check(MissionManager.mission.id == "ch9_m01", "Restart chapter begins at the first mission (%s)" % MissionManager.mission.id)
	var done: Array = []
	for entry: MissionData in GameManager.chapter(9).missions:
		done.append(entry.id)
	_progress(done, "ch9_m03")
	GameManager.lose_chapter()
	_check(SaveManager.is_chapter_complete(GameManager.chapter(9)), "a chapter finished before stays finished")

	print("== A guest falls in a war")
	var level := await _war()
	(GameManager.player as Player).health.take(99999.0)
	await _until(func() -> bool: return level.war_end.visible)
	_check(_button(level, "Next").text == "Fight again" and _button(level, "SignIn").visible, "only a free start, and Sign In is offered")
	_button(level, "SignIn").pressed.emit()
	await _loaded()
	_check(tree.current_scene.account_page.visible and not GameManager.in_war(), "Sign In from the war opens the account page")
	level = await _war()
	level._win(GameManager.player.global_position)
	_check(WarCatalog.stars("m1") > 0, "a guest's victory is kept")
	GameManager.to_menu()
	await _loaded()

	print("== Signed in")
	await Account.sign_in_with_google_token("asha")
	await _wait(1.0)
	_check(Wallet.ledger.has("war_m1") and Wallet.ledger["war_m1"].amount == 10, "the guest's war victory is paid to the first account (balance %d)" % Wallet.balance)
	var had := Wallet.balance
	await Wallet.sync()
	_check(Wallet.balance == had, "and only once")
	level = await _war()
	level._spawner.first = 2
	level._wave = 2
	(GameManager.player as Player).health.take(99999.0)
	await _until(func() -> bool: return level.war_end.visible)
	while Wallet.balance < Wallet.REVIVE_PRICE:
		await Wallet.apply("test_%d" % Wallet.balance, 0)
		break
	if had < Wallet.REVIVE_PRICE:
		_check(_button(level, "Next").text == "Fight again", "too few diamonds: only a free start")
		await Wallet.claim_daily()
		for n in range(1, 4):
			await Wallet.apply("ch10_m0%d" % n, 10)
		level.war_end.open(false, level, 0)
	had = Wallet.balance
	_check(_button(level, "Next").text.contains("20"), "the wave can be bought back: " + _button(level, "Next").text)
	_button(level, "Next").pressed.emit()
	await _until(func() -> bool: return SceneLoader.busy)
	await _loaded()
	_check(Wallet.balance == had - 20 and GameManager.battle.get("from_wave", 0) == 2, "20 diamonds are paid and the war goes on from wave 3 (%d)" % Wallet.balance)
	level = await _war(false)
	had = Wallet.balance
	(GameManager.player as Player).health.take(99999.0)
	await _until(func() -> bool: return level.war_end.visible)
	level.war_end._from_the_start("")
	await _loaded()
	_check(Wallet.balance == had and not GameManager.battle.has("from_wave"), "starting from the first wave is free")
	await Account.sign_out()
	await Account.sign_in_with_google_token("ravi")
	await _wait(1.0)
	_check(not Wallet.ledger.has("war_m1") and Wallet.balance == 0, "a second account is not paid for another's victory (%d)" % Wallet.balance)
	GameManager.to_menu()
	await _loaded()
	tree.current_scene._open_war()
	await _wait(0.5)
	_check((tree.current_scene.war_page.find_child("Purse", true, false) as Button).text == "\ue000 0", "the War page shows the balance")

	print("RESULT: ", "ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	tree.quit(_failed)

func _progress(done: Array, mission: String) -> void:
	SaveManager.new_game()
	SaveManager.data["completed_missions"] = done.duplicate()
	SaveManager.data["mission"] = mission
	SaveManager.data["seen_films"] = range(1, 13)
	SaveManager.save_game()

## Starts the first war mission (or takes the one loading) and brings it to the fight.
func _war(start := true) -> WarLevel:
	if start:
		GameManager.start_mission("m1")
		await _until(func() -> bool: return SceneLoader.busy)
		await _loaded()
	var level := get_tree().current_scene as WarLevel
	await _until(func() -> bool:
		if level._fighting and GameManager.state == GameManager.State.PLAYING:
			return true
		level.skip_scene()
		return false)
	await _wait(3.0)
	return level

func _button(level: WarLevel, what: String) -> Button:
	return level.war_end.get_node("Root/Center/Box/" + what)

func _named(what: String) -> Node:
	for i in 80:
		var found := get_tree().current_scene.get_node_or_null(what)
		if found:
			return found
		await _wait(0.1)
	return null

func _until(done: Callable) -> void:
	for i in 200:
		if done.call():
			return
		await _wait(0.1)

func _loaded() -> void:
	await get_tree().process_frame
	while SceneLoader.busy or get_tree().current_scene == null:
		await get_tree().process_frame
	await _wait(1.0)

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_failed += 1
