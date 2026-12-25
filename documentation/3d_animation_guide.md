# 3D Animation Guide

> **As built:** the game uses the free CC0 Universal Animation Library and our own bow clips in `assets/animations/humanoid.glb`, so **no Mixamo account is needed**. The mixing is done in `scripts/characters/humanoid_model.gd`. The Mixamo steps below stay useful if you want more movements later.

## 1. What is 3D animation?

3D animation makes a 3D model **appear to move** by changing its position or shape a little in every frame.

Think of a puppet:

| Puppet | 3D word | Meaning |
|---|---|---|
| The puppet's body | **Mesh** | The visible shape, made of triangles |
| Paint and cloth | **Material / texture** | Colours and surface |
| Joints inside | **Skeleton** (bones) | Invisible bones that move the body |
| Strings tied to joints | **Skinning** (weights) | Tells which part of the body follows which bone |
| Putting joints and strings in | **Rigging** | Making the skeleton and its controls |
| The hand moving it | **Animation** | Recorded bone movement over time |

**A keyframe** is one saved pose at one moment. You save only the important poses, and the computer fills in the rest:

```text
Time      0.0 s            0.5 s            1.0 s
Pose    left foot   →    right foot   →   left foot
        KEYFRAME         KEYFRAME         KEYFRAME
              (computer makes the poses between)
```

One finished movement, such as "walk" or "shoot", is an **animation clip**. A game has many clips and code chooses which one plays. That is the big difference from a film: in a film the order is fixed, in a game **the player decides**.

## 2. Types of animation in this game

| Type | What it is | Example here | Made with |
|---|---|---|---|
| Skeletal | Bones move a body | Rama walks, Hanuman jumps | Mixamo, Blender |
| Object (transform) | A whole object moves, turns or grows | Palace gate opens, boat moves | Godot AnimationPlayer |
| Facial (blend shapes) | The face changes between saved shapes | Speaking, blinking, sadness | Blender shape keys |
| Procedural and IK | Code moves bones during play | Head looks at a character, feet fit a slope | Godot |
| Physics | Movement is calculated | Hair, cloth, Hanuman's tail | Godot `SpringBoneSimulator3D` |
| Particles and effects | Many small images move | Fire arrow, rain, dust | Godot `GPUParticles3D` |
| Cinematic | Characters, camera and sound on one timeline | Leaving Ayodhya | Godot AnimationPlayer |

Start with **skeletal** and **object** animation. They are enough for the prototype.

## 3. Words you will meet

| Word | Meaning |
|---|---|
| T-pose | Standing with arms out. The normal pose for rigging |
| FPS | Frames per second. Download game animations at 30 |
| Loop | The end joins the start, so it can repeat: idle, walk, run |
| Blend | A smooth change from one clip to another |
| In place | The character walks without moving forward; code moves it |
| Root motion | The clip itself moves the character. Useful for special attacks |
| Retargeting | Using one character's animation on another |
| IK | You place the hand or foot, and the computer bends the arm or leg |

**Our rule:** use **in-place** clips and move the character with code. It is easier and feels better with a joystick.

## 4. From model to game

```mermaid
flowchart LR
    A[1. Model in Blender] --> B[2. Skeleton in Mixamo]
    B --> C[3. Pick clips in Mixamo]
    C --> D[4. Import to Godot]
    D --> E[5. AnimationTree]
    E --> F[6. Code controls it]
```

### Step 1: model (Blender)
- One human-shaped body in **T-pose**, facing forward, about 1.8 m tall.
- Apply transforms: select all, `Ctrl + A` → All Transforms.
- Keep the bow, arrows, crown and jewellery as **separate objects**. They confuse the automatic skeleton.
- Export as **FBX**.

For the prototype, skip this step and use a free Mixamo character. Do not wait for the perfect Rama model.

### Step 2: skeleton (Mixamo)
1. Sign in at [mixamo.com](https://www.mixamo.com) with a free Adobe account.
2. **Upload Character** and choose your FBX.
3. Place the markers on chin, wrists, elbows, knees and groin.
4. Check that the test movement looks right.

Mixamo works only for bodies with **two arms and two legs**.

### Step 3: download clips (Mixamo)

| Download | Format | Skin | FPS |
|---|---|---|---|
| The character (once) | FBX Binary | **With Skin** | 30 |
| Every animation | FBX Binary | **Without Skin** | 30 |

Tick **In Place** for walk and run. Save files with clear names: `rama_base.fbx`, `walk.fbx`, `run.fbx`.

### Step 4: import (Godot)
1. Put the character in `assets/characters/rama/` and the clips in `assets/animations/humanoid/`.
2. Double-click `rama_base.fbx` to open the import window. Select **Skeleton3D**. Under **Retarget**, create a new `BoneMap`, and in it a new `SkeletonProfileHumanoid`. Green dots mean the bones were found. Click **Reimport**.
3. For each clip file, choose **Import As: Animation Library** in the Import dock, reimport, and set the **same bone map**.
4. In the import window, set **Loop Mode: Linear** for idle, walk and run. Do not loop jump or shoot.

The bone map gives every human character the same bone names. One walk clip then works for Rama, Lakshmana, guards and citizens. More detail: [Godot retargeting guide](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/retargeting_3d_skeletons.html).

### Step 5: AnimationTree (Godot)

`AnimationPlayer` **stores** clips. `AnimationTree` **decides** which one plays and mixes them.

1. Add an `AnimationTree` to the player. Set **Tree Root** to a new `AnimationNodeStateMachine`, set **Anim Player**, and turn **Active** on.
2. Add a `BlendSpace1D` and name it `Move`. Set its range from 0 to 6 and add three points: idle at `0`, walk at `2.5`, run at `6`.
3. Add the jump animation and name it `Jump`.
4. Connect Start → Move, Move → Jump and Jump → Move.
5. On all three connections, set Advance **Mode** to **Auto**. Set the **Condition** of Move → Jump to `in_air`, and of Jump → Move to `on_ground`.
6. Set **Xfade Time** to about `0.15` on Move → Jump and Jump → Move for smooth changes.

```mermaid
stateDiagram-v2
    [*] --> Move
    Move --> Jump: in_air
    Jump --> Move: on_ground
    note right of Move
        idle 0, walk 2.5, run 6
    end note
```

### Step 6: code

First add these actions in Project Settings → Input Map: `move_left`, `move_right`, `move_forward`, `move_back`, `run`, `jump`.

`scripts/player/player.gd`:

```gdscript
extends CharacterBody3D

const WALK_SPEED := 2.5
const RUN_SPEED := 6.0
const JUMP_VELOCITY := 4.5
const TURN_SPEED := 10.0

@onready var model: Node3D = $Model
@onready var camera_pivot: Node3D = $CameraPivot
@onready var anim_tree: AnimationTree = $AnimationTree

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_VELOCITY

	# Move relative to where the camera is looking.
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, camera_pivot.global_rotation.y)
	var speed := RUN_SPEED if Input.is_action_pressed("run") else WALK_SPEED
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed

	# Turn only the model, so the camera does not spin with it.
	if direction.length() > 0.1:
		var target := atan2(direction.x, direction.z)
		model.global_rotation.y = lerp_angle(model.global_rotation.y, target, TURN_SPEED * delta)

	move_and_slide()

	# 0 = idle, 2.5 = walk, 6 = run. Godot mixes the clips in between.
	var ground_speed := Vector2(velocity.x, velocity.z).length()
	anim_tree.set("parameters/Move/blend_position", ground_speed)
	anim_tree.set("parameters/conditions/in_air", not is_on_floor())
	anim_tree.set("parameters/conditions/on_ground", is_on_floor())
```

The script needs child nodes named `Model`, `CameraPivot` and `AnimationTree`. If the character runs backwards, turn the imported model 180° inside `Model`.

## 5. Bow animation

This is the most important animation in the game, so build it in small steps:

1. **Hold the bow.** Add a `BoneAttachment3D` under the skeleton, choose the `LeftHand` bone, and put the bow inside.
2. **Four clips:** draw, hold aim, release, put away. Search Mixamo for "longbow".
3. **Walk while aiming.** Use an `AnimationNodeOneShot` or `AnimationNodeBlend2` with a **filter** for spine, arms and head. The top half aims while the legs walk.
4. **Release at the right moment.** Add a *Call Method* track in the release clip that calls `fire_arrow()`. The arrow then leaves exactly when the fingers open.
5. **Look up and down.** Turn the spine bone a little with the camera angle.

## 6. Animation list

**P** = needed for the prototype.

| Character | Clips | Source |
|---|---|---|
| All humans (shared) | idle **P**, walk **P**, run **P**, jump **P**, talk, sit, pray, cheer | Mixamo |
| Rama | bow draw **P**, aim **P**, release **P**, hurt **P**, dodge, climb, bless | Mixamo + Blender |
| Lakshmana | Shares Rama's clips, own idle | Shared |
| Sita | Own idle and walk, sit, pick flowers, give jewel | Mixamo + Blender |
| Demons | idle **P**, walk **P**, attack **P**, hurt **P**, defeated **P**, heavy attack | Mixamo |
| Hanuman | idle, run, mace attack, great leap, fly, land, kneel, grow | Mixamo + Blender |
| Vanaras | idle, run, climb, carry stone, cheer | Mixamo |
| Ravana | idle, walk, 4 attacks, change stage, defeated | Mixamo + Blender |
| Jatayu, deer, horses | idle, move, special action | Blender only |

### Characters that need special work

- **Hanuman's tail:** Mixamo will not create it. Add 6–8 tail bones in Blender after Mixamo, connected to the hips, then use `SpringBoneSimulator3D` so it follows naturally.
- **Ravana's ten heads:** animate the middle head only. Attach the other nine to the head bone. For most scenes, use his single-head form and show ten heads at special moments.
- **Extra arms:** attach them to the upper body with simple own bones. Mixamo cannot rig them.
- **Dhoti, sari and long hair:** long cloth goes through the legs very easily. Use a shorter or closer shape first, and add spring bones later.
- **Jatayu and the deer:** Mixamo cannot do birds or animals. Look for an already animated model with a clear licence.

## 7. Story scenes

Make a scene in `scenes/cinematics/` with one `AnimationPlayer` that controls everything:

| Track | Controls |
|---|---|
| Animation | Which clip each character plays |
| Position and rotation | Where characters and the camera go |
| Audio | Voice and music |
| Call Method | Show subtitle, start mission, change level |

Always allow **skip** and **subtitles**. Two or three good camera angles with a narrator look better than a long scene with weak facial animation.

## 8. Common problems

| Problem | Reason | Fix |
|---|---|---|
| Character stays in T-pose | AnimationTree is not active, or bone names differ | Turn on **Active**; use the same bone map for model and clip |
| Feet slide | Code speed does not match the clip | Change walk/run speed or clip speed |
| Character moves away and jumps back | Clip is not in place | Download again with **In Place** |
| Animation plays once and stops | Loop is off | Loop Mode: Linear in the import window |
| Body bends strangely | Wrong skin weights | Correct weights in Blender, or place Mixamo markers again |
| Model is huge or tiny | Wrong scale | Apply transforms in Blender and export again |
| Change between clips is sudden | No blend time | Xfade Time 0.1–0.25 |

## 9. Practice before the real character

1. Bounce a ball in Blender with keyframes.
2. Open and close a palace gate in Godot's AnimationPlayer.
3. Bring one Mixamo character into Godot and play idle.
4. Mix idle, walk and run with an AnimationTree.
5. Add the bow.

After step 5 you know enough to build the prototype.
