class_name BattleSwarm
extends Node3D
## Two armies fighting by the hundred. A warrior here is only a few numbers and
## a place in a MultiMesh, with no physics body, so hundreds can march, strike,
## block, fall and be replaced. The player's arrows, astras and gada strike
## them, and rakshasas near the player turn on him.

signal tally_changed

enum { MARCH, FIGHT, ATTACK, BLOCK, HURT, BACK, DEAD, GONE }
enum { SWORD, ARCHER, CHAMPION }
const VANARA := 0
const RAKSHASA := 1
const CELL := 3.5
const REACH := 1.5
const LOOKS := ["vanara", "rakshasa", "rakshasa_archer"]
## Share of the army that each quality setting puts on the field.
const QUALITY := [0.45, 0.72, 1.0]

class Fighter:
	var side := 0
	var rank := SWORD
	var look := 0
	var index := 0
	var at := Vector2.ZERO
	var home := Vector2.ZERO
	var face := 0.0
	var state := MARCH
	var time := 0.0
	var wait := 0.0
	var think := 0.0
	var health := 40.0
	var size := 1.0
	var foe: Fighter
	var after_player := false
	var struck := false
	var push := Vector2.ZERO
	var burn := 0.0
	var soak := 0.0
	var flash := 0.0
	var phase := 0.0
	var clip := "idle"
	var height := 0.0

## The middle of the field and its width (x) and depth (z). The vanaras come
## from +z, the rakshasas from -z.
var centre := Vector2.ZERO
var field := Vector2(60, 40)
## A lane down the middle left open, for a duel.
var lane := 0.0
## How many of each side stand at once, and how many wait to replace the fallen.
var strength := [80, 100]
var reserve := [60, 90]
## Harm done by one rakshasa blow on the player.
var harm := 4.0
## How hard each side strikes the other, vanaras and rakshasas. Slow wear keeps
## the battle going; vanaras give a little more than they get: it is their war.
var blows := [1.0, 0.55]
## How many rakshasas of the ranks may go for the hero at once.
var attackers := 3
## In a chapter the armies step aside while a story film plays.
var hide_in_films := false
## True where the hero has no army with him.
var _alone := false

var fighters: Array[Fighter] = []
var struck_by_player := 0
var routed := false
var _looks: Array[CrowdLook] = []
var _meshes: Array[MultiMesh] = []
var _shadows := MultiMesh.new()
var _tracers := MultiMesh.new()
var _flying: Array[Dictionary] = []
var _grid := {}
var _grid_wait := 0.0
var _heights := PackedFloat32Array()
var _blocked := PackedByteArray()
var _columns := 0
var _rows := 0
var _attackers := 0
var _noise_wait := 0.0
var _cry_wait := 6.0
var _frame := 0
var _slow := 0.0
var _ready_to_fight := false
var _random := RandomNumberGenerator.new()

func _ready() -> void:
	add_to_group("swarm")
	_random.seed = 7
	# The ground has to be in the physics world before it can be measured.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	_measure_ground()
	_alone = strength[VANARA] + reserve[VANARA] == 0
	_raise_armies()
	_ready_to_fight = true
	var hud := get_parent().get_node_or_null("Hud") as Hud
	if hud:
		hud.watch(self)
	tally_changed.emit()

## Stands of each side still able to fight, those waiting included.
func alive(side: int) -> int:
	var count: int = reserve[side]
	for f in fighters:
		if f.side == side and f.state < DEAD:
			count += 1
	return count

## The battle is won: the rakshasas run.
func rout() -> void:
	routed = true
	reserve = [0, 0]
	for f in fighters:
		f.foe = null
		f.after_player = false
		if f.state < DEAD:
			f.state = MARCH if f.side == RAKSHASA else FIGHT
	tally_changed.emit()

# ------------------------------------------------------------------ raising

func _measure_ground() -> void:
	_columns = int(field.x / 2.0) + 9
	_rows = int(field.y / 2.0) + 9
	var space := get_world_3d().direct_space_state
	var found := []
	for row in _rows:
		for column in _columns:
			var at := _corner() + Vector2(column, row) * 2.0
			var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x, 60, at.y), Vector3(at.x, -40, at.y), 1)
			var hit := space.intersect_ray(ray)
			_heights.append(hit.position.y if hit else 0.0)
			found.append(_heights[-1])
	found.sort()
	var usual: float = found[found.size() / 2]
	for i in _heights.size():
		# A roof, a tree or a rock: nobody stands there. Nor under the sea.
		var out := absf(_heights[i] - usual) > 1.8
		_blocked.append(1 if out else 0)
		if out:
			_heights[i] = usual

func _corner() -> Vector2:
	return centre - Vector2(field.x, field.y) * 0.5 - Vector2(8, 8)

func _cell_of(at: Vector2) -> int:
	var p := (at - _corner()) / 2.0
	return clampi(roundi(p.y), 0, _rows - 1) * _columns + clampi(roundi(p.x), 0, _columns - 1)

func _height(at: Vector2) -> float:
	var p := (at - _corner()) / 2.0
	var x := clampf(p.x, 0.0, _columns - 1.001)
	var z := clampf(p.y, 0.0, _rows - 1.001)
	var column := int(x)
	var row := int(z)
	var i := row * _columns + column
	if _blocked[i] or _blocked[i + 1] or _blocked[i + _columns] or _blocked[i + _columns + 1]:
		return _heights[_cell_of(at)]
	return lerpf(lerpf(_heights[i], _heights[i + 1], x - column), lerpf(_heights[i + _columns], _heights[i + _columns + 1], x - column), z - row)

func _raise_armies() -> void:
	var share: float = QUALITY[SettingsManager.quality]
	for name: String in LOOKS:
		_looks.append(load("res://assets/crowd/%s.res" % name))
	var counts := [0, 0, 0]
	for side in 2:
		var total := int(strength[side] * share)
		reserve[side] = int(reserve[side] * share)
		# Companies of sixteen, ranked four by four, side by side along the line.
		var companies := ceili(total / 16.0)
		var per_line := maxi(int(field.x / 8.0), 1)
		for n in total:
			var f := Fighter.new()
			f.side = side
			var company := n / 16
			var column := company % per_line
			var line := company / per_line
			var x := (column + 0.5) / mini(per_line, companies) * field.x - field.x * 0.5
			if companies < per_line:
				x *= 0.75
			x += (n % 4 - 1.5) * 1.35 + _random.randf_range(-0.3, 0.3)
			var depth := 2.0 + line * 7.0 + (n % 16) / 4 * 1.5 + _random.randf_range(-0.3, 0.3)
			depth = minf(depth, field.y * 0.5)
			if lane > 0.0 and absf(x) < lane:
				x = signf(x if x != 0.0 else 1.0) * (lane + absf(x) * 0.6)
			f.at = centre + Vector2(x, depth if side == VANARA else -depth)
			f.home = f.at
			# Every tenth is a great warrior, every sixth rakshasa an archer.
			f.rank = CHAMPION if n % 11 == 5 else (ARCHER if side == RAKSHASA and n % 6 == 3 else SWORD)
			f.look = 0 if side == VANARA else (2 if f.rank == ARCHER else 1)
			f.index = counts[f.look]
			counts[f.look] += 1
			_recruit(f)
			fighters.append(f)
	var shader: Shader = load("res://shaders/crowd.gdshader")
	for i in LOOKS.size():
		var look := _looks[i]
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("points", ImageTexture.create_from_image(look.points))
		material.set_shader_parameter("normals", ImageTexture.create_from_image(look.normals))
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.use_custom_data = true
		multi.mesh = look.mesh
		multi.instance_count = counts[i]
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = AABB(Vector3(-400, -40, -400), Vector3(800, 100, 800))
		add_child(node)
		_meshes.append(multi)
	for f in fighters:
		var tint := Color.WHITE
		if f.rank == CHAMPION:
			tint = Color(1.5, 1.15, 0.55) if f.side == VANARA else Color(1.4, 0.6, 0.55)
		else:
			tint = Color.WHITE.darkened(_random.randf_range(0.0, 0.22))
		_meshes[f.look].set_instance_color(f.index, tint)
	_shadows = _plain(_disc(), fighters.size())
	var shaft := BoxMesh.new()
	shaft.size = Vector3(0.05, 0.05, 0.9)
	var wood := StandardMaterial3D.new()
	wood.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wood.albedo_color = Color(0.2, 0.1, 0.05)
	shaft.material = wood
	_tracers = _plain(shaft, 40)
	for i in 40:
		_tracers.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	for f in fighters:
		_place(f)
		_pose(f)

func _plain(mesh: Mesh, count: int) -> MultiMesh:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-400, -40, -400), Vector3(800, 100, 800))
	add_child(node)
	return multi

## A soft dark spot under each warrior, far cheaper than a real shadow.
func _disc() -> Mesh:
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.2, 1.2)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = load("res://assets/textures/soft_dot.png")
	material.albedo_color = Color(0, 0, 0, 0.55)
	plane.material = material
	return plane

## A fresh warrior, or a fallen one's place taken by the next in line.
func _recruit(f: Fighter) -> void:
	f.health = 120.0 if f.rank == CHAMPION else 45.0
	f.size = (1.22 if f.rank == CHAMPION else 1.0) * _random.randf_range(0.93, 1.08) * (1.06 if f.side == RAKSHASA else 0.98)
	f.state = MARCH
	f.time = 0.0
	f.wait = _random.randf_range(0.3, 1.5)
	f.phase = _random.randf()
	f.face = PI if f.side == VANARA else 0.0
	f.foe = null
	f.after_player = false
	f.burn = 0.0
	f.soak = 0.0
	f.push = Vector2.ZERO
	f.height = _height(f.at)

# ------------------------------------------------------------------ fighting

func _physics_process(delta: float) -> void:
	if not _ready_to_fight:
		return
	if hide_in_films:
		visible = GameManager.state != GameManager.State.CINEMATIC
		if not visible:
			return
	_frame += 1
	_grid_wait -= delta
	if _grid_wait <= 0.0:
		_grid_wait = 0.2
		_index()
	var player := GameManager.player
	var at := Vector2.INF
	if is_instance_valid(player) and GameManager.state == GameManager.State.PLAYING and not player.health.is_dead():
		at = Vector2(player.global_position.x, player.global_position.z)
	var camera := get_viewport().get_camera_3d()
	var eye := Vector2.ZERO
	var look := Vector2(0, -1)
	if camera:
		eye = Vector2(camera.global_position.x, camera.global_position.z)
		var forward := -camera.global_basis.z
		look = Vector2(forward.x, forward.z).normalized()
	_attackers = 0
	for f in fighters:
		if f.after_player and f.state < DEAD:
			_attackers += 1
	var changed := false
	for i in fighters.size():
		var f := fighters[i]
		if f.state == GONE:
			continue
		var from_eye := f.at - eye
		var far := from_eye.length_squared()
		f.think -= delta
		if f.think <= 0.0 and f.state <= FIGHT:
			# Near warriors are clever and quick; far ones think seldom.
			f.think = (0.15 if far < 400.0 else (0.35 if far < 1600.0 else 0.7)) + _random.randf() * 0.1
			_decide(f, at)
		var before := f.state
		_act(f, delta, at)
		changed = changed or (before < DEAD and f.state >= DEAD)
		# Those behind the camera are not drawn anew.
		if far > 36.0 and from_eye.dot(look) < -0.25 * sqrt(far):
			continue
		var every := 1 if far < 900.0 else (2 if far < 2500.0 else 4)
		if (i + _frame) % every == 0:
			_place(f)
			_pose(f)
	_fly(delta)
	_sounds(delta, eye)
	_spare_the_phone(delta)
	if changed:
		tally_changed.emit()

func _index() -> void:
	_grid.clear()
	for f in fighters:
		if f.state < DEAD:
			var key := Vector2i((f.at / CELL).floor())
			if not _grid.has(key):
				_grid[key] = []
			_grid[key].append(f)

func _near(at: Vector2, rings: int) -> Array:
	var found: Array = []
	var key := Vector2i((at / CELL).floor())
	for x in range(-rings, rings + 1):
		for z in range(-rings, rings + 1):
			found.append_array(_grid.get(key + Vector2i(x, z), []))
	return found

## Whom to fight.
func _decide(f: Fighter, player_at: Vector2) -> void:
	if routed:
		return
	# A few rakshasas at a time go for Rama himself.
	if f.side == RAKSHASA and player_at != Vector2.INF:
		var close := f.at.distance_squared_to(player_at) < (400.0 if f.rank == ARCHER or _alone else 100.0)
		if f.after_player and not close:
			f.after_player = false
		elif not f.after_player and close and _attackers < attackers:
			f.after_player = true
			_attackers += 1
	if f.after_player and player_at == Vector2.INF:
		f.after_player = false
	if f.foe and (f.foe.state >= DEAD or f.at.distance_squared_to(f.foe.at) > 150.0):
		f.foe = null
	var best := f.at.distance_squared_to(f.foe.at) if f.foe else INF
	for other: Fighter in _near(f.at, 1 if f.foe else 3):
		if other.side == f.side or other.state >= DEAD:
			continue
		var d := f.at.distance_squared_to(other.at)
		# Spread out: a foe already busy with another is less tempting.
		if other.foe != null and other.foe != f:
			d *= 1.6
		if d < best:
			best = d
			f.foe = other

func _act(f: Fighter, delta: float, player_at: Vector2) -> void:
	f.time += delta
	f.wait -= delta * (0.4 if f.soak > 0.0 else 1.0)
	f.flash = maxf(f.flash - delta * 4.0, 0.0)
	f.soak -= delta
	if f.burn > 0.0 and f.state < DEAD:
		f.burn -= delta
		f.flash = 0.45 + 0.25 * sin(f.time * 25.0)
		f.health -= 12.0 * delta
		if f.health <= 0.0:
			_fall(f)
	if f.push.length_squared() > 0.05:
		_move(f, f.push * delta)
		f.push = f.push.lerp(Vector2.ZERO, 1.0 - exp(-3.0 * delta))
	match f.state:
		ATTACK:
			var release := 0.75 if f.rank == ARCHER else 0.5
			if not f.struck and f.time >= release:
				f.struck = true
				_blow(f, player_at)
			if f.time >= (1.3 if f.rank == ARCHER else 1.0):
				_turn(f, FIGHT)
		BLOCK:
			if f.time > 0.55:
				_turn(f, FIGHT)
		HURT:
			if f.time > 0.4:
				_turn(f, FIGHT)
		BACK:
			_move(f, -Vector2.from_angle(PI / 2 - f.face) * 3.2 * delta)
			if f.time > 0.4:
				_turn(f, FIGHT)
		DEAD:
			if f.time > 6.0:
				_replace(f)
		_:
			_advance(f, delta, player_at)

## Marching, chasing and squaring up.
func _advance(f: Fighter, delta: float, player_at: Vector2) -> void:
	var goal := Vector2.ZERO
	var reach := REACH
	var chasing := false
	if routed:
		if f.side == RAKSHASA:
			goal = f.at + Vector2(signf(f.at.x - centre.x) * 0.3, -1) * 10.0
			if f.at.y < centre.y - field.y * 0.5 - 6.0:
				f.state = GONE
				_hide(f)
				return
		else:
			f.clip = "idle"
			return
	elif f.after_player:
		goal = player_at
		reach = 1.7
		chasing = true
	elif f.foe and f.foe.state < DEAD:
		goal = f.foe.at
		chasing = true
	elif _alone and f.side == RAKSHASA and player_at != Vector2.INF and f.at.distance_to(player_at) < 40.0:
		# No army stands against them: the host closes a ring round the hero.
		goal = player_at + Vector2.from_angle(f.phase * TAU) * (5.0 + fmod(f.phase * 37.0, 4.0) + (7.0 if f.rank == ARCHER else 0.0))
		reach = 1.2
	else:
		# The ranks press forward together, and the wings close in on the foe.
		var ahead := -10.0 if f.side == VANARA else 10.0
		goal = Vector2(f.home.x, f.at.y + ahead)
		var middle := centre.y + (-3.0 if f.side == VANARA else 3.0)
		if (f.side == VANARA and f.at.y < middle) or (f.side == RAKSHASA and f.at.y > middle):
			goal = Vector2(centre.x + (f.home.x - centre.x) * 0.5, centre.y)
			if lane > 0.0 and absf(goal.x - centre.x) < lane:
				goal.x = centre.x + signf(f.home.x - centre.x) * lane
	if f.rank == ARCHER and chasing:
		reach = 18.0
	var to := goal - f.at
	var distance := to.length()
	if distance > reach:
		var speed := (3.6 if f.rank != CHAMPION else 3.2) * (0.5 if f.soak > 0.0 else 1.0)
		var way := to / distance
		# Do not walk through one another.
		for other: Fighter in _grid.get(Vector2i((f.at / CELL).floor()), []):
			if other != f:
				var away := f.at - other.at
				var d := away.length_squared()
				if d < 0.8 and d > 0.001:
					way += away * (1.2 / d) * 0.6
		way = way.normalized()
		f.face = lerp_angle(f.face, atan2(way.x, way.y), 1.0 - exp(-10.0 * delta))
		var step := way * speed * delta
		# Nor through the hero: go round him.
		if player_at != Vector2.INF and not f.after_player:
			var off := f.at + step - player_at
			if off.length_squared() < 6.0 and off.length_squared() > 0.001:
				step = player_at + off.normalized() * 2.45 - f.at
		_move(f, step)
		f.clip = "run"
		f.state = MARCH
	else:
		f.state = FIGHT
		f.clip = "idle"
		if distance > 0.01:
			f.face = lerp_angle(f.face, atan2(to.x, to.y), 1.0 - exp(-10.0 * delta))
		if chasing and f.wait <= 0.0:
			if f.after_player and GameManager.player.global_position.y - f.height > 2.0:
				return
			_turn(f, ATTACK)
			f.struck = false
			f.wait = _random.randf_range(1.0, 2.2) + (1.6 if f.rank == ARCHER else 0.0)

func _move(f: Fighter, by: Vector2) -> void:
	var to := f.at + by
	to.x = clampf(to.x, centre.x - field.x * 0.5 - 4.0, centre.x + field.x * 0.5 + 4.0)
	to.y = clampf(to.y, centre.y - field.y * 0.5 - 8.0, centre.y + field.y * 0.5 + 8.0)
	if _blocked[_cell_of(to)]:
		# Round the obstacle: try sideways.
		to = f.at + by.orthogonal()
		if _blocked[_cell_of(to)]:
			return
	f.at = to
	f.height = _height(to)

func _turn(f: Fighter, state: int) -> void:
	f.state = state
	f.time = 0.0

## A blow or an arrow arrives.
func _blow(f: Fighter, player_at: Vector2) -> void:
	if f.rank == ARCHER:
		var to := Vector3.ZERO
		if f.after_player and player_at != Vector2.INF:
			to = GameManager.player.global_position + Vector3.UP * 1.1
		elif f.foe:
			to = Vector3(f.foe.at.x, f.foe.height + 1.1, f.foe.at.y)
		else:
			return
		if _flying.size() < 40:
			var from := Vector3(f.at.x, f.height + 1.45 * f.size, f.at.y)
			_flying.append({"from": from, "to": to, "time": 0.0, "span": maxf(from.distance_to(to) / 26.0, 0.15), "foe": null if f.after_player else f.foe, "player": f.after_player})
		return
	if f.after_player:
		if player_at != Vector2.INF and f.at.distance_to(player_at) < 2.3:
			GameManager.player.take_hit(harm * (1.8 if f.rank == CHAMPION else 1.0), Vector3(f.at.x, f.height, f.at.y))
		return
	var foe := f.foe
	if foe == null or foe.state >= DEAD or f.at.distance_to(foe.at) > REACH + 0.8:
		return
	# The defender may block, spring back, or take it.
	var luck := _random.randf()
	var guard := 0.34 if foe.rank == CHAMPION else 0.2
	if foe.state != ATTACK and luck < guard:
		_turn(foe, BLOCK)
		foe.face = atan2(f.at.x - foe.at.x, f.at.y - foe.at.y)
		if _noise_wait <= 0.0:
			_noise_wait = 0.22
			AudioManager.play_at("clash", Vector3(f.at.x, f.height + 1.2, f.at.y), -10.0, _random.randf_range(0.85, 1.2))
	elif foe.state != ATTACK and luck < guard + 0.1:
		_turn(foe, BACK)
	else:
		hurt(foe, _random.randf_range(6.0, 11.0) * (1.6 if f.rank == CHAMPION else 1.0) * blows[f.side], Vector2.ZERO, false)

func _fall(f: Fighter) -> void:
	f.health = 0.0
	f.foe = null
	f.after_player = false
	f.burn = 0.0
	_turn(f, DEAD)

## The fallen lie a while, then their place is taken from the rear.
func _replace(f: Fighter) -> void:
	if reserve[f.side] <= 0 or routed:
		f.state = GONE
		_hide(f)
		return
	reserve[f.side] -= 1
	f.at = Vector2(f.home.x + _random.randf_range(-1.5, 1.5), centre.y + (field.y * 0.5 + 2.0) * (1.0 if f.side == VANARA else -1.0))
	_recruit(f)

# ------------------------------------------------------------------ the player's weapons

## Harm one warrior. `push` throws him.
func hurt(f: Fighter, amount: float, push: Vector2, by_player: bool) -> void:
	if f.state >= DEAD:
		return
	f.health -= amount
	f.flash = 0.8
	f.push += push
	if f.health <= 0.0:
		_fall(f)
		if by_player and f.side == RAKSHASA:
			struck_by_player += 1
			tally_changed.emit()
	elif f.state != ATTACK or by_player:
		_turn(f, HURT)

## Fresh warriors join the rear.
func reinforce(side: int, count: int) -> void:
	reserve[side] += count
	# Places left empty are filled again.
	for f in fighters:
		if f.side == side and f.state == GONE and reserve[side] > 0:
			_replace(f)
	tally_changed.emit()

## The first rakshasa an arrow's flight passes through, and where. Empty if none.
func pierced(from: Vector3, to: Vector3) -> Dictionary:
	var best := {}
	var nearest := INF
	var reach := from.distance_to(to) * 0.5 + 1.0
	var middle := (from + to) * 0.5
	for f in fighters:
		if f.side != RAKSHASA or f.state >= DEAD:
			continue
		if Vector2(f.at.x - middle.x, f.at.y - middle.z).length_squared() > reach * reach:
			continue
		var foot := Vector3(f.at.x, f.height + 0.25, f.at.y)
		var pair := Geometry3D.get_closest_points_between_segments(from, to, foot, foot + Vector3.UP * 1.55 * f.size)
		if pair[0].distance_to(pair[1]) < 0.48 * f.size:
			var d: float = from.distance_to(pair[0])
			if d < nearest:
				nearest = d
				best = {"fighter": f, "at": pair[0]}
	return best

## Strikes every rakshasa within a circle. effect: "", "burn", "soak", "fling".
func blast(at: Vector3, radius: float, amount: float, push := 0.0, effect := "") -> int:
	var reached := 0
	for f in fighters:
		if f.side != RAKSHASA or f.state >= DEAD:
			continue
		var away := f.at - Vector2(at.x, at.z)
		if away.length() > radius:
			continue
		if effect == "burn":
			f.burn = 3.5
		elif effect == "soak":
			f.soak = 7.0
			f.burn = 0.0
		hurt(f, amount, away.normalized() * push, true)
		reached += 1
	return reached

## Where the nearest rakshasa stands, for the aim of a touch screen.
func nearest(from: Vector3, direction: Vector3, angle: float) -> Vector3:
	var best := Vector3.INF
	for f in fighters:
		if f.side != RAKSHASA or f.state >= DEAD:
			continue
		var centre_of := Vector3(f.at.x, f.height + 1.1 * f.size, f.at.y)
		var off := direction.angle_to(centre_of - from)
		if off < angle:
			angle = off
			best = centre_of
	return best

# ------------------------------------------------------------------ showing

func _place(f: Fighter) -> void:
	if f.state == GONE:
		return
	var sink := maxf(f.time - 4.8, 0.0) * 0.55 if f.state == DEAD else 0.0
	var basis := Basis(Vector3.UP, f.face).scaled(Vector3.ONE * f.size)
	_meshes[f.look].set_instance_transform(f.index, Transform3D(basis, Vector3(f.at.x, f.height - sink, f.at.y)))
	var spot := 0.0 if f.state == DEAD else f.size
	_shadows.set_instance_transform(_shadow_of(f), Transform3D(Basis.from_scale(Vector3.ONE * spot), Vector3(f.at.x, f.height + 0.04, f.at.y)))

func _shadow_of(f: Fighter) -> int:
	# Shadows are numbered look by look, in the order of the instances.
	var before := 0
	for i in f.look:
		before += _meshes[i].instance_count
	return before + f.index

func _hide(f: Fighter) -> void:
	var nothing := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -50, 0))
	_meshes[f.look].set_instance_transform(f.index, nothing)
	_shadows.set_instance_transform(_shadow_of(f), nothing)

## Which two frames to blend, from what the warrior is doing.
func _pose(f: Fighter) -> void:
	if f.state == GONE:
		return
	var clips := _looks[f.look].clips
	var name := f.clip
	var part := 0.0
	var loops := false
	match f.state:
		ATTACK:
			name = "attack"
			if f.rank == ARCHER:
				part = f.time / 0.75
				if f.struck:
					name = "release"
					part = (f.time - 0.75) / 0.5
			else:
				part = f.time / 1.0
		BLOCK:
			name = "block"
		HURT:
			name = "hit"
			part = f.time / 0.4
		BACK:
			name = "run"
			loops = true
			part = 1.0 - fposmod(f.time * 1.5, 1.0)
		DEAD:
			name = "fall"
			part = f.time / 1.3
		_:
			loops = true
			part = fposmod(f.time * (1.45 if name == "run" else 0.6) + f.phase, 1.0)
	var clip: Vector2i = clips[name]
	var frame := clampf(part, 0.0, 1.0) * (clip.y if loops else clip.y - 1)
	var first := int(frame)
	var next := (first + 1) % clip.y if loops else mini(first + 1, clip.y - 1)
	first = first % clip.y if loops else mini(first, clip.y - 1)
	_meshes[f.look].set_instance_custom_data(f.index, Color(clip.x + first, clip.x + next, frame - int(frame), f.flash))

func _fly(delta: float) -> void:
	for i in range(_flying.size() - 1, -1, -1):
		var shot := _flying[i]
		shot["time"] += delta
		if shot["time"] < shot["span"]:
			continue
		if shot["player"]:
			var player := GameManager.player
			if is_instance_valid(player) and GameManager.state == GameManager.State.PLAYING \
					and player.global_position.distance_to(shot["to"] - Vector3.UP * 1.1) < 0.9:
				player.take_hit(harm, shot["from"])
		elif shot["foe"] != null and (shot["foe"] as Fighter).state < DEAD:
			hurt(shot["foe"], _random.randf_range(4.0, 8.0) * blows[RAKSHASA] * 1.8, Vector2.ZERO, false)
		_flying.remove_at(i)
	for i in 40:
		var basis := Basis.from_scale(Vector3.ZERO)
		var at := Vector3.ZERO
		if i < _flying.size():
			var shot := _flying[i]
			var t: float = shot["time"] / shot["span"]
			var from: Vector3 = shot["from"]
			var to: Vector3 = shot["to"]
			var arc := from.distance_to(to) * 0.08
			at = from.lerp(to, t) + Vector3.UP * sin(t * PI) * arc
			var ahead := to - from + Vector3.UP * cos(t * PI) * arc * PI
			basis = Basis.looking_at(ahead.normalized())
		_tracers.set_instance_transform(i, Transform3D(basis, at))

## Cries, and now and then dust where the lines meet.
func _sounds(delta: float, eye: Vector2) -> void:
	_noise_wait -= delta
	_cry_wait -= delta
	if _cry_wait > 0.0 or routed or GameManager.state != GameManager.State.PLAYING:
		return
	_cry_wait = _random.randf_range(9.0, 16.0)
	if eye.distance_to(centre) < field.x:
		AudioManager.play(["war_cry", "war_cry", "war_drums", "conch"][_random.randi() % 4], -14.0, 0.1)
	var f: Fighter = fighters[_random.randi() % fighters.size()]
	if f.state < DEAD:
		WarFx.dust(self, Vector3(f.at.x, f.height, f.at.y), 2.5)

## A slow device gets a smaller army: some of the fighters leave for good.
func _spare_the_phone(delta: float) -> void:
	if DisplayServer.get_name() == "headless" or not OS.has_feature("mobile"):
		return
	_slow = _slow + delta if Engine.get_frames_per_second() < 24.0 else 0.0
	if _slow < 4.0:
		return
	_slow = 0.0
	var standing := 0
	for f in fighters:
		if f.state != GONE:
			standing += 1
	if standing <= fighters.size() * 0.5:
		return
	reserve = [reserve[0] / 2, reserve[1] / 2]
	var leave := int(fighters.size() * 0.15)
	for i in range(fighters.size() - 1, -1, -1):
		var f := fighters[i]
		if leave > 0 and f.state != GONE and not f.after_player and i % 3 == 0:
			f.state = GONE
			_hide(f)
			leave -= 1
	tally_changed.emit()
