# Development Plan

## 1. The most important rule

**Finish one small, fun forest level before building the big game.** Eight chapters is a very large amount of work for one person. A good 10-minute prototype shows whether the game works, and it is something real to show people, partners or artists.

## 2. The prototype

**Included:** one forest area, Rama (temporary model is fine), walk/run/jump, bow, one demon type, one mission (`ch2_m04`, Protect the ashram), main menu, health bar, local save, Android build.

**Not included:** login, database, other characters, story films, side missions, final art.

**It is successful when** five people play it on a phone without help, finish it, and want to play again.

## 3. Phases

The order follows the roadmap in the brief. Phases 0 to 8 make the prototype. Do not start a phase until the one before it is **done**.

| Phase | Build | Done when |
|---|---|---|
| 0. Setup | Godot project, folders, Git, `.gitignore`, empty scene on an Android phone | A cube turns on your phone |
| 1. Menu | Main menu, settings, pause, scene loading | New Game opens a test level and Pause returns to the menu |
| 2. Movement | Third-person controller, camera, joystick, with a **capsule** as the character | Moving feels good and the camera never goes through a wall |
| 3. Character | Temporary human model with idle, walk, run, jump | Changes are smooth and feet do not slide much |
| 4. Forest | Ground, trees, river, ashram, light, fog, sound | 30 FPS on the test phone |
| 5. Archery | Aim camera, arrow, damage, bow animations | Hitting targets is fun with no enemies |
| 6. Enemies | One demon with patrol, chase, attack, defeated | A fight with 3 demons can be won and lost |
| 7. Missions and save | Mission data, goal display, checkpoint, local save | Close the game, open it, continue from the checkpoint |
| 8. Test | Five players, bug fixes, performance | The success line in section 2 is true |
| **Decision** | Continue, change or stop | Written answer, based on what players said |
| 9. Rama's real model | Original design, rig, all bow clips | Replaces the temporary model with no code change |
| 10. Chapter 2 complete | All 6 missions, Lakshmana, Sita, Viradha | Chapter playable from start to finish |
| 11. Story scenes | Camera, subtitles, voice, skip | `ch2_m03` works with skip and subtitles |
| 12. Chapters 1, 3, 4 | Reuse the same systems, new areas | Each chapter tested on a phone |
| 13. Chapter 5 | Hanuman: leap, flight, size, stealth | Feels like a different way to play |
| 14. Chapters 6, 7, 8 | Bridge, war, bosses, ending | Full story playable |
| 15. Cloud save | Firebase login and Firestore (optional) | Progress moves to a second phone |
| 16. Release | Store page, privacy policy, closed test | Live on Google Play |

You can release Chapters 1 and 2 first and add the rest as updates. You get players and feedback much sooner.

**Status, December 2026:** phases 1 to 7, 9, 10 and most of 11 have a first working version (see the [project guide](project_guide.md)). Chapter 1 from phase 12 is also playable. Still open: phase 0 on a real Android phone, phase 8 with real players, recorded voices, and Chapters 3 to 8.

## 4. First tasks

- [ ] Install Godot 4.8 (standard version) and Blender
- [x] Create the Godot project in this folder with the **Mobile** renderer
- [ ] Set the options in [Technical architecture, section 2](technical_architecture.md#2-project-settings-to-choose-on-day-one)
- [x] Create the folders and `.gitignore`
- [ ] Decide whether the GitHub repository is private
- [ ] Put a cube, a light and a camera in a scene and run it
- [ ] Set up Android in Godot and run the cube on your phone ([Android guide](android_guide.md), sections 2 and 3)
- [ ] Commit to Git

`.gitignore`:

```text
.godot/
.DS_Store
build/
*.apk
*.aab
*.keystore
*.jks
*.blend1
*service-account*.json
```

Keep a safe copy of your release keystore and its password outside the project. You need it to update the app.

## 5. Working method

1. Choose **one** task from the current phase and make a Git branch.
2. Build it with simple shapes first. Art comes after it works.
3. Test on the Mac, then on the phone.
4. Commit with a clear message, for example `Add arrow damage`.
5. At the end of every phase, record a short video and check FPS.

## 6. Main risks

| Risk | What to do |
|---|---|
| The game is too big | Prototype first. Release by chapters |
| No artist for characters | Temporary models now. For final Rama, Hanuman and Ravana, find or hire a 3D artist after the prototype |
| Slow on phones | Test on a real phone in every phase, not at the end |
| 8 GB MacBook gets slow | Small separate scenes, 1K textures, one heavy program at a time |
| Asset licence problem | Write every download in `assets/LICENSES.md` |
| Story upsets people | One main source, script review, careful scenes (see [Story](story.md)) |
| Lost work | Push to GitHub every day |

## 7. What costs money

| Item | Cost | When |
|---|---|---|
| Tools and prototype | ₹0 | Now |
| Google Play account | US$25 once | Release |
| Firebase | Free plan at first | Phase 15 |
| Character artist, voices, music | Depends on people you choose | After the decision point |

## 8. Decisions

- [x] First platform: **Android**
- [x] Main story source: **Valmiki Ramayana**
- [ ] Languages: English only, or also Hindi and Gujarati?
- [ ] Target age: does it include children under 13?
- [ ] Business model: free, paid, or free first chapter?
