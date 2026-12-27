extends Node
## Sign-in, diamonds and cloud save against a local stand-in server on port
## 8765 that answers like Firebase. It does not test the Firestore rules.

var _failed := 0

func _ready() -> void:
	var base := "http://127.0.0.1:8765"
	FirebaseConfig.api_key = "test"
	FirebaseConfig.auth_url = base
	FirebaseConfig.token_url = base
	FirebaseConfig.store_url = base
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("save_") or file.begins_with("war") or file == "account.cfg":
			DirAccess.remove_absolute("user://" + file)

	# A guest has played two missions.
	SaveManager.new_game()
	SaveManager.complete_mission("ch1_m01")
	SaveManager.complete_mission("ch1_m02")
	SaveManager.save_game()
	_check(not Wallet.can_revive(), "a guest is offered no paid revive")

	await Account.sign_in_with_google_token("asha")
	_check(Account.uid == "asha", "signed in")
	_check(Wallet.balance == 20, "two missions pay 20 once (%d)" % Wallet.balance)
	await Wallet.claim_due()
	await Wallet.sync()
	_check(Wallet.balance == 20, "claiming again pays nothing")
	_check(await Wallet.apply("ch1_m01", 10) == Wallet.Result.DUPLICATE, "same reward is a duplicate")
	Wallet.ledger.erase("ch1_m01") # As on a second phone with an old list.
	_check(await Wallet.apply("ch1_m01", 10) == Wallet.Result.DUPLICATE and Wallet.balance == 20, "server copy also stops it")

	_check(await Wallet.claim_daily() == Wallet.Result.OK and Wallet.balance == 25, "daily reward")
	_check(await Wallet.claim_daily() == Wallet.Result.DUPLICATE and Wallet.balance == 25, "only once a day")

	var request := Wallet.new_request()
	_check(await Wallet.pay_revive(request) == Wallet.Result.OK and Wallet.balance == 5, "revive costs 20")
	_check(await Wallet.pay_revive(request) == Wallet.Result.DUPLICATE and Wallet.balance == 5, "one fall is charged once")
	_check(await Wallet.pay_revive(Wallet.new_request()) == Wallet.Result.NOT_ENOUGH and Wallet.balance == 5, "no debt")

	await _flag("down", true)
	_check(await Wallet.apply("ch1_m03", 10) == Wallet.Result.OFFLINE and Wallet.balance == 5, "offline changes nothing")
	await _flag("down", false)
	await _flag("lose", true)
	_check(await Wallet.apply("ch1_m03", 10) == Wallet.Result.OK and Wallet.balance == 15, "lost answer pays once (%d)" % Wallet.balance)

	SaveManager.load_game()
	SaveManager.complete_mission("ch1_m04")
	SaveManager.save_game()
	await Account.sign_out()
	_check(not Account.is_signed_in() and Wallet.balance == 0, "signed out")

	await Account.sign_in_with_google_token("ravi")
	_check(Wallet.balance == 0 and not SaveManager.has_save(), "second user starts fresh")
	SaveManager.new_game()
	SaveManager.save_game()
	await Account.sign_out()

	# A new phone: only the cloud has the story.
	DirAccess.remove_absolute("user://save_asha_1.json")
	await Account.sign_in_with_google_token("asha")
	_check(SaveManager.stored().get("completed_missions", []).has("ch1_m04"), "story comes back from the cloud")
	_check(Wallet.balance == 25, "balance comes back, new mission paid (%d)" % Wallet.balance)
	await Account.sign_out()

	print("RESULT: ", "ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	get_tree().quit(_failed)

func _flag(name_: String, on: bool) -> void:
	await Account.http(HTTPClient.METHOD_GET, "http://127.0.0.1:8765/flag/%s/%d" % [name_, int(on)])

func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_failed += 1
