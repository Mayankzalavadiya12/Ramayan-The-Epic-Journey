# Game Design

**Project:** Ramayan – The Epic Journey
**Type:** 3D adventure, action, exploration, storytelling
**Engine:** Godot 4 (GDScript)
**Players:** single player, playable offline

## 1. The game in short

The player lives the journey of Lord Rama, from Ayodhya to exile, Lanka and the return home. They explore, complete missions, fight with a bow, and watch the main events as cinematic scenes.

**What the player does again and again:**

```mermaid
flowchart LR
    A[Get a mission] --> B[Explore the area]
    B --> C[Fight, solve or help]
    C --> D[See a story scene]
    D --> E[Unlock an ability or chapter]
    E --> A
```

## 2. Decisions already made

| Question | Decision | Why |
|---|---|---|
| Is it one huge open world? | No. Each chapter has its own medium-size open area. | One huge map is too heavy for phones and for an 8 GB MacBook. Separate areas still feel open. |
| Is it online? | No. Everything works offline. | Simpler, free to run, and good for players with weak internet. |
| Is login required? | No. Login is optional and only for cloud save. | See [Database and login](database_and_login.md). |
| Art style | Stylised: simple shapes, rich colours, good lighting | Realistic characters need far more work and stronger phones. Your brief asks for realistic environments; get that feeling from lighting, fog, sound and good textures. |
| First platform | **Android** | Confirmed. The Mac is only for development. See [Android guide](android_guide.md). |
| Story source | **Valmiki Ramayana** | Confirmed. See [Story and missions](story.md). |

## 3. Characters

| Character | Role | Playable? | Main actions |
|---|---|---|---|
| Lord Rama | Hero | Yes, main character | Bow, divine arrows, explore |
| Lord Hanuman | Hero | Yes, special missions | Mace, great leap, flight, change size |
| Lord Lakshmana | Companion | No. Computer controlled at first | Follows, shoots, protects |
| Sita | Central character | No | Story scenes, companion in exile |
| Sugriva, Jambavan, Angada, Vibhishana | Allies | No | Story, help in battle |
| Jatayu | Ally | No | Story scene, short battle |
| Ravana | Main enemy, final boss | No | Boss fight with several stages |
| Indrajit, Kumbhakarna | Bosses | No | Boss fights |

The brief lists Ravana under "Main Playable Characters" but describes him as the final boss. These documents treat him as a boss only.

## 4. Controls

| Action | Phone | Keyboard and mouse (for testing) |
|---|---|---|
| Move | Left virtual joystick | W A S D |
| Look | Drag on right side of screen | Mouse |
| Run | Push joystick fully | Shift |
| Jump | Jump button | Space |
| Aim | Hold bow button | Right mouse button |
| Shoot | Release bow button | Left mouse button |
| Dodge | Dodge button | Ctrl |
| Talk or pick up | Button appears when close | E |
| Change arrow | Tap arrow icon | Q |
| Pause | Pause icon | Esc |

## 5. Archery

1. Player holds **aim**. The camera moves closer over the shoulder and a crosshair appears.
2. The bow is drawn. A longer draw gives more damage and distance, up to a limit.
3. Player releases. The arrow flies and drops slightly with distance.
4. On hit: damage number, sound, enemy hit animation.

On phones, add light **aim assist**: the crosshair slows down near an enemy.

### Arrow types

| Arrow | Unlocked | Effect | Energy cost |
|---|---|---|---|
| Normal arrow | Start | Basic damage | 0 |
| Agni (fire) | Chapter 2 | Burns over time | 20 |
| Varuna (water) | Chapter 3 | Puts out fire, slows enemies | 20 |
| Vayu (wind) | Chapter 4 | Pushes a group back | 30 |
| Brahmastra | Chapter 7, story moment only | Ends the final battle | Not a normal attack |

Brahmastra should feel sacred. Use it once, in the story, not as a button the player presses often.

### Starting numbers

These are first guesses to test and change. Keep them in resource files, not inside code.

| Item | Value |
|---|---|
| Rama health / stamina / energy | 100 / 100 / 100 |
| Walk / run speed | 2.5 / 6 metres per second |
| Normal arrow damage | 15 short draw, 35 full draw |
| Head hit | Damage × 2 |
| Dodge cost | 20 stamina |
| Forest demon health / damage | 60 / 10 |
| Heavy demon health / damage | 150 / 25 |

## 6. Enemies

Every normal enemy uses the same simple brain:

```mermaid
stateDiagram-v2
    [*] --> Patrol
    Patrol --> Chase: sees player
    Chase --> Attack: close enough
    Attack --> Chase: player moves away
    Chase --> Patrol: loses player
    Attack --> Hurt: takes damage
    Hurt --> Chase
    Hurt --> Defeated: health is 0
    Defeated --> [*]
```

| Enemy | Behaviour | First seen |
|---|---|---|
| Forest demon | Runs in and strikes | Chapter 2 |
| Demon archer | Keeps distance and shoots | Chapter 2 |
| Heavy demon | Slow, strong, can be dodged | Chapter 3 |
| Lanka guard | Patrols, raises an alarm | Chapter 5 |
| Bosses | 2–3 stages, each with a new attack | Chapters 2 and 7 |

## 7. Missions, rewards and progress

**Mission types:** go to a place, collect, defeat, protect, follow, puzzle, stealth, boss, story scene.

- Finishing all main missions in a chapter opens the next chapter.
- Side missions give more health, stamina or energy, and pages of a **Ramayana Journal** with short facts about people and places.
- Progress saves automatically at every checkpoint and mission end.
- When health reaches 0, the screen fades and the player restarts from the checkpoint. Do not show Lord Rama or Lord Hanuman dying.

## 8. Areas

| Area | Look | Light and weather | Sound | Used in |
|---|---|---|---|---|
| Ayodhya | Palaces, markets, Sarayu river | Warm golden morning | Temple bells, crowd, flute | 1, 8 |
| Dandakaranya forest | Tall trees, streams, ashrams | Green light, mist, rain | Birds, insects, water | 2, 3 |
| Kishkindha | Caves, rocks, waterfalls | Bright day, then monsoon | Wind, vanara calls | 4 |
| Sea shore and Ram Setu | Beach, waves, growing bridge | Open sky, sea spray | Waves, army working | 6 |
| Lanka | Golden city, Ashoka Vatika, battlefield | Night with torches, red battle sky | Drums, fire, conches | 5, 7 |

## 9. Screens

**Main menu:** New Game, Continue, Chapter Selection, Settings, Credits. Continue is grey when there is no save.

**During play:**

```text
┌──────────────────────────────────────────────────────┐
│ Health ██████████               Mini-map   [Pause]   │
│ Stamina ███████                 (  N  )              │
│ Energy █████                                         │
│ Mission: Find the ashram · 120 m                     │
│                                                      │
│                         +                            │
│                                                      │
│   ( joystick )              [Interact]  [Dodge]      │
│                             [Arrow]  [Bow]  [Jump]   │
└──────────────────────────────────────────────────────┘
```

**Settings:** graphics (low, medium, high), sound, music, look speed, language, subtitles, optional cloud save.

## 10. Respect for the Ramayana

- Follow one main source for the story. See [Story and missions](story.md).
- Show Lord Rama, Sita, Lakshmana and Hanuman with dignity in design, movement and dialogue.
- No jokes, revealing costumes or random rewards involving divine characters.
- Ask one or two knowledgeable people to read the script before recording voices.
- Create original character designs. Do not copy the look of a TV serial, film or comic.
