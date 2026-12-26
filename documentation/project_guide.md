# Project Guide

How to open, play, change and test the game that exists now (version 0.6).

## 1. Open it in Godot

1. Download **Godot 4.8** (standard version, macOS) from [godotengine.org](https://godotengine.org/download/macos/), and move it to Applications.
2. Open Godot. In the Project Manager, click **Import**.
3. Choose the file `project.godot` in this folder, then **Import**.
4. Wait for the first import to finish. It happens only once.
5. Press **F5** (or the play button at the top right).

To start one level directly, open it from `scenes/levels/` and press **F6**.

## 2. Controls

| Action | Keyboard and mouse | Phone |
|---|---|---|
| Move | W A S D | Left stick |
| Look | Mouse | Drag on the right side |
| Run fast | Shift | Push the stick far out |
| Jump | Space | Jump |
| Dodge | Ctrl or C | Dodge |
| Shoot | Hold left button, release | Hold Bow, release |
| Aim only | Right button | – |
| Change arrow | Q | Arrow |
| Talk, pick up | E | Button appears |
| Pause | Esc | II |

A gamepad also works. To see the phone buttons on the Mac, run from Terminal with `-- --touch` at the end (they need a touch screen to press).

## 3. What works

| Part | State |
|---|---|
| Main menu, chapters, settings, credits, pause | Working |
| Local save and Continue | Working |
| Movement, camera, jump, dodge, stamina | Working |
| Bow, 2 arrow types, fire damage, head shots | Working |
| 3 enemy types and the boss Viradha | Working |
| Lakshmana and Sita as companions | Working |
| Missions, dialogue, story scenes, marker, small map | Working |
| Chapter 1, Ayodhya (6 missions) | Playable |
| Chapter 2, Forest (6 missions) | Playable |
| Chapter 3, Panchavati (7 missions) | Playable |
| Chapter 4, Kishkindha (7 missions) | Playable |
| Chapters 5 to 8 | Missions are listed, levels are not built |
| Hanuman as a player, flying | Not started |
| Database, login | Not included, as decided. `SaveBackend` is ready for it |

## 4. Where things are

| I want to change... | Go to |
|---|---|
| Mission text, goals, dialogue | `resources/missions/*.tres` |
| Enemy health, damage, speed | `resources/enemies/*.tres` |
| Arrow damage and energy | `resources/arrows/*.tres` |
| Player speed, jump, dodge | constants at the top of `scripts/player/player.gd` |
| A level | `scenes/levels/*.tscn` |
| Menu colours, fonts and frames | `resources/ui_theme.tres` |
| Title picture | `assets/textures/menu/` |
| Gold logo, icons, buttons and frames | `assets/textures/ui/` |
| Materials (stone, leaves, water) | `resources/materials/` |

## 5. Add a new mission

1. Copy a file in `resources/missions/`, give it a new `id`, and fill in the objectives.
2. Add it to the `missions` list of its chapter in `resources/chapters/`.
3. In the level, add a `MissionContent` node and set `from_mission` to the new id.
4. Put people (`npc.tscn`), items (`scenes/world/`) or an `EnemySpawner` under that node. They appear only during that mission.
5. For a "reach" goal, add a `LocationTrigger` under `Places`. Its `location_id` must equal the goal's `target_id`.
6. Optional: add a `Marker3D` named `Spawn_<mission id>`. The player starts there after loading.

## 6. Add a new chapter

Make a scene with the script `scripts/world/level.gd` (copy `chapter_2_forest.tscn`), then set `level_scene` in `resources/chapters/chapter_4.tres`. The menu then opens it by itself.

`tools/build_levels.tscn` made the first version of the two levels. **Running it again replaces them.** After you edit a level by hand, add its name to `SKIP` in `tools/build_levels.gd`.

## 7. Test

This plays both chapters by itself and prints a list of passed and failed checks:

```text
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . res://tests/playthrough.tscn
```

Run it after every larger change. It uses its own save slot.

## 8. Put it on GitHub

This folder was downloaded as a ZIP, so it is not connected to GitHub yet. In Terminal:

```text
git clone <your repository link> ramayan
cp -R Ramayan-The-Epic-Journey-main/ ramayan/
cd ramayan
git add .
git commit -m "Add playable prototype: Ayodhya and the forest"
git push
```

From then on, open the `ramayan` folder in Godot.

## New in 0.2: realistic look

- All 14 people have real human bodies, faces, skin, hair and cloth. Rama has sky-blue skin and a prince's crown.
- The forest uses scanned plants, bark, rocks and ground. The palace and houses use marble and sandstone.
- To change the look of a person's skin, edit the picture `assets/textures/characters/<name>_skin.jpg`.
- To change how thick the jungle is, edit `_jungle` and `_path_sides` in `tools/build_levels.gd`, then open `tools/build_levels.tscn` and press F6.
- If the game is slow, choose **Settings > Graphics > Low**. It shows fewer plants and shorter shadows.
- The full-size downloads are in `free_assets/`. The game does not need them, and Git ignores them.

## New in 0.3: voices, Hindi and English

- Every story line is spoken in Hindi and in English: 68 lines in each language, by 17 speakers.
- **Settings** has: Language, Voices, Voice volume, Subtitles, Large subtitles. The language also changes all menus and goals. It can be changed at any time, also in the pause menu.
- While someone speaks, the lips and hands move, the camera shows the speaker, and the music becomes quieter.
- Chapters 1 and 2 start with a short film. Press **Skip** to leave it.

How to add or change a voice is in [voices_and_languages.md](voices_and_languages.md).

## New in 0.4: painted menu and golden theme

- The title screen is a painting that moves: river, sun rays, leaves, boat, birds and petals. Rama himself stands still. Code: `scripts/ui/menu_backdrop.gd` and `shaders/menu_backdrop.gdshader`. It is 2D, so it is lighter than the old 3D menu.
- One theme for every page: menu, chapters, settings, credits, pause, loading, conversation, chapter end, game screen and phone buttons.
- `scripts/managers/ui_effects.gd` gives every button its motion by itself. A new button needs no extra work.
- For a button style, set **Theme Type Variation** in the Inspector: `NavButton` (blue), `PrimaryButton` (red), `CardButton`, `RoundButton`.
- The round music button turns the music off and on.
- The menu is no longer made by `tools/build_levels.gd`. Edit `scenes/main_menu/menu_ui.tscn` directly in Godot.

## New in 0.5: Chapter 3, the abduction of Sita

Seven missions in Panchavati, after the Aranya Kanda of the Valmiki Ramayana: life at Panchavati, Khara's army, the golden deer, the false sage, the empty hut, Kabandha, and Shabari's welcome.

- **Level:** `scenes/levels/chapter_3_panchavati.tscn`. **Missions and films:** `resources/missions/ch3_*.tres`, first written in `tools/build_data.gd`.
- **People:** Ravana with ten heads and twenty arms, Ravana as a sage, Shurpanakha, Khara, Kabandha, Shabari.
- **Animals:** `scenes/characters/animal_npc.tscn` works like a person, but with an animal model (`scripts/characters/creature_model.gd`). Jatayu, the golden deer and the donkeys use it.
- **New kind of goal:** `CHASE`, for an animal that runs from place to place (`scripts/world/golden_deer.gd`).
- **Acting in films:** every film shot has `cues`, for example `show RavanaKing`, `clip JatayuSky Fly`, `move Chariot 5,0,45 4,19,33`. All of them are explained in `scripts/world/film_cues.gd`.
- To build only one level again: `godot res://tools/build_levels.tscn -- chapter_3`. This replaces the level scene.
- To test only chapter 3: `godot --headless res://tests/playthrough.tscn -- chapter_3`.
- Cloth now takes light correctly in every chapter.

## New in 0.6: Chapter 4, meeting Hanuman and Sugriva

Seven missions at Rishyamukha and Kishkindha, after the Kishkindha Kanda of the Valmiki Ramayana: the young monk, Sita's jewels, the seven sala trees, Vali and Sugriva, the fall of Vali, after the rains, and the ring.

- **Level:** `scenes/levels/chapter_4_kishkindha.tscn`. **Missions and films:** `resources/missions/ch4_*.tres`, first written in `tools/build_data.gd`.
- **People:** Hanuman (true form and as a young monk), Sugriva (with and without the garland), Vali, Angada, Nila, Jambavan and the vanara warriors.
- **Tails** move by themselves: `scripts/characters/tail_modifier.gd`.
- **The seven trees:** `scripts/world/seven_trees.gd`. The player must stand in line with the trees and draw the bow almost fully.
- **The bones of Dundubhi:** `scripts/world/kick_away.gd`.
- **Vali and Sugriva fighting:** `scripts/world/duel.gd`. Only an arrow that hits Vali counts. Sugriva wears the garland, and nothing happens to him.
- **Films in the middle of a mission:** a goal of the kind `WATCH` can now be any step, not only the first.
- To build only this level again: `godot res://tools/build_levels.tscn -- chapter_4`. This replaces the level scene.
- To test only this chapter: `godot --headless res://tests/playthrough.tscn -- chapter_4`.

## Splash screen and logo

- **Splash screen:** `scenes/main_menu/splash.tscn`, with `scripts/ui/splash.gd`. The time is `SHOWN_FOR`. A tap or any key skips it. The main menu loads behind it.
- The engine shows `assets/app_icon/boot_splash.png` first. The emblem is at the same place in both, so the change cannot be seen.
- **App icon:** `icon.png` and the files in `assets/app_icon/`. For Android they are set in **Project > Export > Android > Launcher Icons** and **Splash Screen**.
- **Logo for posters or a store page:** `documentation/logo/`, in Hindi and English, with a transparent background.
- All of them are drawn by `tools/art_source/menu/logo_emblem.py`.

## New: War section and chapter lock

- **Heroes and enemies** (health, damage, size): `scripts/war/war_catalog.gd`. A new entry there appears on the War page by itself.
- **Battle code:** `scripts/war/`, level `scenes/war/war_lanka.tscn`. Victories are kept in `user://war.cfg`; battles never change the story save.
- **Meghnad and Kumbhakarna** have no model of their own yet. They use the Khara and Viradha bodies, recoloured or enlarged.
- **Chapters:** a chapter opens only when every chapter before it is complete. **Settings > Unlock all chapters (testing)** is off until you turn it on, and exists only in debug builds.
- To test: `godot --headless res://tests/war_test.tscn`

- **War** (main menu): six missions that open one after another, each with 1 to 3 stars, and nine free battles (Rama, Lakshmana or Hanuman against Ravana, Meghnad or Kumbhakarna). Missions, waves, heroes and enemies are all listed in `scripts/war/war_catalog.gd`.
- **War page:** Ram Sena on the left, Ravan Sena on the right, the missions or free battles in the middle (`scripts/war/war_page.gd`). Character pictures are in `assets/textures/war/`.
- **Fighting:** bow or gada, dodge, shield (V), sword or gada blow (R), Divya Astra when its bar is full (F). On a phone each has a round button (`war_combat.gd`). In the last mission only the Brahmastra can finish Ravana.
- **Battlefield:** `war_field.gd` (sky, fortress, fires, mountains, forests), `war_crowd.gd` (background armies, fewer on Low quality), `war_volleys.gd`, `war_fx.gd`. Camera scenes are in `war_cinema.gd`.
- **War voices and sounds:** lines start with `war` in `tools/voice/story.py`; sounds are made by `tools/art_source/audio_war.py`.

## Chapters 5 and 6

Chapter 5 (Hanuman in Lanka) follows the Sundara Kanda, and Chapter 6 (the Ram
Setu) follows the Yuddha Kanda of Valmiki.

To change their words, goals or films, edit `tools/voice/story_5_6.py`, then:

1. `python3 tools/voice/make_text.py`
2. `godot --headless -s tools/build_chapters_5_6.gd`
3. `python3 tools/voice/make_voices.py <model folder> <line ids>`

To change the two worlds, edit `_build_chapter_5` and `_build_chapter_6` in
`tools/build_levels.gd` and build them with a display (not `--headless`, which
loses the trees and grass):
`godot res://tools/build_levels.tscn -- chapter_5 chapter_6`

## Chapters 7 and 8 (the war and the return)

* Script (English and Hindi), goals and films: `tools/voice/story_7_8.py`.
  Missions, chapters and enemies are built by `tools/build_chapters_5_6.gd`,
  the three levels by `tools/build_levels.gd` (`chapter_7`, `chapter_8_shore`,
  `chapter_8_ayodhya`; run it with a display, or the trees are lost).
* A mission can be played in another level than its chapter's (`MissionData.level`).
* `Sena` (allied warriors), `MissionFlight` (Hanuman's flight and the Pushpaka
  Vimana) and gentle `BurnSpot` lamps are in `scripts/world/`.
* The lamp festival is later tradition; it is not told in Valmiki's Ramayana.

## Android and touch

* `GameManager.is_touch()` turns on the touch controls (`scripts/ui/touch_controls.gd`).
  On a touch screen the mouse button is removed from `shoot` and `aim`, because
  Android also reports each finger as a mouse click.
* The wide action button calls `Interactor.interact()`, the same as E.
* Films and voices wait for `SceneLoader.until_revealed()`.
* Test with simulated fingers: `godot --headless res://tests/touch_test.tscn -- --touch`,
  and without `--touch` for the keyboard. Try the controls on a PC with `-- --touch`
  and "Emulate Touch From Mouse" turned on in Project Settings.
