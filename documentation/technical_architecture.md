# Technical Architecture

## 1. Do we need another game engine?

**No. Godot is the only engine.** It already includes 3D rendering, physics, animation, sound, UI and Android export. Unity or Unreal are not needed, and Unreal would be heavy for an 8 GB MacBook.

The other programs below only *make content* that you import into Godot.

| Tool | Used for | Need it? | Login needed? | Cost |
|---|---|---|---|---|
| Godot 4.8 (standard version, not .NET) | The whole game | Yes | No | Free |
| Blender | 3D models, own animations | Yes | No | Free |
| Mixamo | Ready-made human animations, automatic skeleton | Yes | Adobe account (free) | Free |
| Git and GitHub | Backup and version history | Yes | GitHub account | Free |
| Audacity | Cut and clean sound | Yes | No | Free |
| Android and Java tools | Build the Android app | Yes. Godot 4.8 installs them itself ([Android guide](android_guide.md)) | No | Free |
| Firebase | Cloud save and player login | Optional, later | Google account | Free plan is enough to start |
| Google Play Console | Publish the game | Only at release | Google account | US$25 once |

So development costs ₹0, but **publishing on Google Play is not free**. Also, a new personal Play account must run a closed test with at least 12 testers for 14 days in a row before release ([Google's rule](https://support.google.com/googleplay/android-developer/answer/14151465)).

**Version rule:** Godot 4.8 became stable on 10 December 2026. Start with it, write the exact version here, and do not upgrade in the middle of a phase. Update only after committing everything to Git.

## 2. Project settings to choose on day one

| Setting (Project → Project Settings) | Value |
|---|---|
| Renderer (chosen when creating the project) | Mobile |
| Physics → 3D → Physics Engine | Jolt Physics |
| Rendering → Textures → VRAM Compression → Import ETC2 ASTC | On (needed for Android) |
| Display → Window → Stretch → Mode | `canvas_items` |
| Display → Window → Handheld → Orientation | Landscape |

## 3. Folders

This is the structure from the project brief, with a few additions marked `+`.

```text
Ramayan-The-Epic-Journey/
├── project.godot
├── .gitignore                 + ignore .godot/, builds and secret files
├── assets/
│   ├── characters/            one folder per character: rama/, hanuman/ ...
│   ├── environments/
│   ├── animations/            shared animation libraries
│   ├── weapons/
│   ├── textures/
│   ├── audio/                 music/, effects/, voice/
│   ├── effects/
│   └── LICENSES.md            + where every downloaded asset came from
├── scenes/
│   ├── main_menu/  player/  enemies/  npc/
│   ├── levels/     missions/  ui/
│   └── cinematics/            + story scenes
├── scripts/
│   ├── player/  combat/  camera/  enemies/
│   ├── missions/  progression/
│   └── managers/              the always-loaded scripts from section 4
├── resources/
│   ├── characters/  weapons/  missions/
└── documentation/
```

**Names:** files and folders in `snake_case`, nodes and classes in `PascalCase`. Android is strict about capital letters, so `Rama.png` and `rama.png` are different files there.

## 4. How the parts connect

```mermaid
flowchart TD
    GM[GameManager] --> SL[SceneLoader]
    SL --> LV[Current chapter level]
    LV --> PL[Player]
    LV --> EN[Enemies]
    LV --> NP[Characters to talk to]
    MM[MissionManager] --> UI[On-screen display]
    EB[EventBus] --> MM
    PL --> EB
    EN --> EB
    MM --> SM[SaveManager]
    SM --> FILE[(Save file on phone)]
    SM -. optional .-> CS[CloudSave]
    CS -.-> FB[(Firebase)]
```

These scripts are **Autoloads**: Godot loads them once and keeps them alive in every scene (Project Settings → Globals → Autoload).

| Autoload | One job |
|---|---|
| `EventBus` | Holds shared signals such as `enemy_defeated(id)` so parts do not depend on each other |
| `GameManager` | Playing, paused, in a story scene, game over |
| `SceneLoader` | Loads a chapter in the background and shows the loading screen |
| `MissionManager` | Current mission, steps, completion |
| `SaveManager` | Saves and loads the file on the device |
| `AudioManager` | Music and sound volume |
| `CloudSave` | Optional. Copies the save to Firebase |

**Example:** an enemy is defeated → it emits `EventBus.enemy_defeated` → `MissionManager` counts it → the mission finishes → `SaveManager` saves. The enemy script knows nothing about missions.

> **As built:** `EventBus`, `SettingsManager`, `SaveManager`, `AudioManager`, `SceneLoader`, `MissionManager` and `GameManager` exist. `CloudSave` does not: the place for it is a new class that extends `SaveBackend` (`scripts/core/save_backend.gd`). Enemies use simple obstacle avoidance (`scripts/core/steering.gd`) instead of `NavigationAgent3D`, because the areas are open and it is cheaper on phones. Touch controls use our own `touch_controls.gd`, which handles the stick, looking and buttons together.

## 5. Main scenes

```text
Player (CharacterBody3D)            player.gd
├── CollisionShape3D                capsule
├── Model (Node3D)                  the imported character goes in here
│   └── Skeleton3D
│       └── BoneAttachment3D        holds the bow in the left hand
├── AnimationPlayer                 the animation clips
├── AnimationTree                   chooses and mixes the clips
├── CameraPivot (Node3D)
│   └── SpringArm3D                 stops the camera going through walls
│       └── Camera3D
├── Health (Node)                   same script used by enemies
└── BowController (Node3D)

Enemy (CharacterBody3D)             enemy.gd
├── CollisionShape3D
├── Model
├── AnimationPlayer
├── AnimationTree
├── NavigationAgent3D               finds the path to the player
├── VisionArea (Area3D)             notices the player
└── Health (Node)

ChapterLevel (Node3D)
├── WorldEnvironment                sky, fog, colours
├── DirectionalLight3D              sun
├── NavigationRegion3D              where enemies can walk
├── Zones (Node3D)                  parts loaded only when the player is near
├── MissionPoints (Node3D)
└── SpawnPoint (Marker3D)
```

When you import a character, its `AnimationPlayer` may be inside the model scene. That is fine; point the `AnimationTree` to it.

## 6. Keep data out of code

Missions, weapons and enemies are Godot **Resource** files (`.tres`). You can then change damage or text in the editor without touching a script.

```gdscript
class_name MissionData
extends Resource

@export var id: String                      # "ch2_m04"
@export var title: String
@export var chapter: int = 1
@export_multiline var goal_text: String
@export var target_id: String               # "forest_demon"
@export var target_count: int = 1
@export var reward_ability: String = ""
@export var next_mission_id: String = ""
```

## 7. Performance limits

Starting targets for a mid-range Android phone. Measure with Godot's Profiler and Monitors, then adjust.

| Item | Target |
|---|---|
| Frame rate | 30 FPS minimum |
| Main character | 10,000–15,000 triangles |
| Enemy | 4,000–8,000 triangles |
| Tree or building part | 500–3,000 triangles |
| Character texture | 1024 × 1024 |
| Bones per character | About 65 or fewer |
| Animated enemies on screen | 8–10 |
| Lights with moving shadows | 1 (the sun) |

- For touch controls, use Godot's own `VirtualJoystick` node instead of a plugin.
- Use `MultiMeshInstance3D` for grass and repeated trees.
- Set a visibility range on small objects so they disappear far away.
- Big armies in Chapter 7: only the nearest fighters are real. The rest are simple distant models.
- On the 8 GB MacBook, close Blender and the browser while running a big Godot scene.

## 8. Free assets and licences

| Site | Good for | Licence |
|---|---|---|
| Poly Haven, ambientCG | Textures, skies | CC0: free, no credit needed |
| Kenney, Quaternius | Simple models for prototypes | CC0 |
| Sketchfab, Freesound | Models, sounds | **Different for each file. Check every one.** |
| Mixamo | Animations | Free in games, but do not share the raw files |

Write every download in `assets/LICENSES.md`: name, link, author, licence, date.

> **GitHub warning:** Mixamo allows its characters and animations inside a finished game, but not [sharing the raw files](https://community.adobe.com/t5/mixamo-discussions/mixamo-faq-licensing-royalties-ownership-eula-and-tos/m-p/13234775). Keep this repository **private**, or keep Mixamo files out of it.

GitHub also blocks files larger than 100 MB. Use Git LFS for `.blend`, `.fbx`, `.glb`, `.wav` and large textures.
