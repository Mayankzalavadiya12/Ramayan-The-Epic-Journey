class_name AstraChallenge
extends Node3D
## One lesson with a divine arrow. Its AstraTarget children must all be struck
## with that arrow. One miss, or one wrong arrow, fails the mission.

@export var mission_id := ""
@export var arrow_id: StringName = &"agni"
## The arrows the player can choose from during the lesson.
@export var choice := PackedStringArray(["normal", "agni"])
## Arrows must be loosed from behind this line (it runs north to south).
@export var line_x := 64.0

var running := false
var failed := false

func _ready() -> void:
	add_to_group("astra_challenge")
	for child in get_children():
		if child is AstraTarget:
			child.struck.connect(_on_struck)
	EventBus.arrow_shot.connect(_on_shot)
	EventBus.mission_completed.connect(func(mission: MissionData) -> void:
		if mission.id == mission_id:
			end())

func _exit_tree() -> void:
	end()

## Puts the lesson's arrows in the quiver, with the plain arrow ready.
func begin() -> void:
	var player := GameManager.player as Player
	running = true
	failed = false
	player.bow.begin_lesson(choice)
	player.bow.gate = _may_shoot

func end() -> void:
	if not running:
		return
	running = false
	var player := GameManager.player as Player
	if is_instance_valid(player):
		player.bow.gate = Callable()
		player.bow.end_lesson()

func _may_shoot() -> bool:
	if GameManager.player.global_position.x <= line_x:
		return true
	EventBus.hint.emit("Stand behind the rope to shoot")
	return false

func _on_shot(arrow: Arrow) -> void:
	if running:
		arrow.missed.connect(_fail.bind("Your arrow missed the target."))

func _on_struck(target: AstraTarget, used: StringName) -> void:
	if not running or failed:
		return
	if used != arrow_id:
		_fail("That was the wrong arrow.")
		return
	target.succeed(GameManager.player.global_position)
	EventBus.progress.emit(&"hit", target.target_id)

func _fail(reason: String) -> void:
	if not running or failed:
		return
	# Arrows still in the air after the last target don't matter.
	if get_children().all(func(child: Node) -> bool: return not child is AstraTarget or child.done):
		return
	failed = true
	running = false
	# Saved at once, so that leaving the game doesn't undo the failure.
	if Account.is_signed_in():
		SaveManager.data["failed"] = {"mission": mission_id, "request": Wallet.new_request(), "reason": reason}
		SaveManager.save_game()
	else:
		GameManager.lose_chapter()
	GameManager.state = GameManager.State.DEFEATED
	await get_tree().create_timer(0.9).timeout
	show_failure()

func show_failure() -> void:
	GameManager.state = GameManager.State.DEFEATED
	if not Account.is_signed_in():
		GameManager.lose_chapter()
		get_tree().current_scene.add_child(GuestNotice.new())
		return
	var screen := ChallengeFailed.new()
	screen.name = "ChallengeFailed"
	get_tree().current_scene.add_child(screen)
