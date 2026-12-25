# Story and Missions

## 1. Our source: Valmiki Ramayana

**Decision:** the story follows the **Valmiki Ramayana**. When tellings differ, Valmiki's version is used. Name it in the credits, together with the translation you read while writing.

| Chapter | Read this part (Kanda) |
|---|---|
| 1. The Kingdom of Ayodhya | Ayodhya Kanda (Bala Kanda for background) |
| 2. The Fourteen Years of Exile | Ayodhya Kanda, Aranya Kanda |
| 3. The Abduction of Sita | Aranya Kanda |
| 4. Meeting Hanuman and Sugriva | Kishkindha Kanda |
| 5. Hanuman's Journey to Lanka | Sundara Kanda |
| 6. The Construction of Ram Setu | Yuddha Kanda |
| 7. The Great War of Lanka | Yuddha Kanda |
| 8. Return to Ayodhya | Yuddha Kanda |

The game ends with the coronation, so it does not cover the Uttara Kanda.

Many players know scenes that come from later tellings. This is how the game handles them:

| Scene | In Valmiki? | In the game |
|---|---|---|
| Lakshmana Rekha (the protective line) | No | Not shown. Lakshmana warns Sita and leaves with a heavy heart |
| Stones floating because Rama's name is written on them | No | Not shown. Nala leads the vanaras, who build with trees and rocks in five days |
| Ravana's life held in his navel | No | Not shown. The Brahmastra strikes his chest |

The Ramayana Journal can explain these as "other tellings say", so players do not think they were forgotten.

Before writing dialogue for a chapter, read that Kanda in a trusted translation. These documents are a summary, not a replacement. Modern translations are under copyright, so write your own dialogue instead of copying their sentences.

**Sensitive scenes.** Vali's death, Shurpanakha's punishment, Sita's abduction and Sita's trial by fire need care. Tell them through short narrated scenes, not gameplay, and show no cruelty on screen. Get the script reviewed.

## 2. Chapter overview

| Chapter | Main place | Play as | New skill | Main challenge |
|---|---|---|---|---|
| 1. The Kingdom of Ayodhya | Ayodhya | Rama | Move, talk, basic bow | Archery trial |
| 2. The Fourteen Years of Exile | Forest | Rama | Agni arrow, dodge | Viradha (boss) |
| 3. The Abduction of Sita | Panchavati | Rama | Varuna arrow, tracking | Khara's army |
| 4. Meeting Hanuman and Sugriva | Kishkindha | Rama | Vayu arrow, climbing | Seven trees trial |
| 5. Hanuman's Journey to Lanka | Ocean, Lanka | Hanuman | Leap, flight, size change | Escape from Lanka |
| 6. The Construction of Ram Setu | Sea shore | Rama and Hanuman | Building | Finish the bridge |
| 7. The Great War of Lanka | Battlefield | Rama and Hanuman | Brahmastra (story) | Ravana (final boss) |
| 8. Return to Ayodhya | Ayodhya | Rama | – | Celebration |

## 3. Missions

Mission IDs are used in code and in save files, for example `ch2_m03`. **Never change an ID after release**, or old saves will break.

### Chapter 1 – The Kingdom of Ayodhya
*Purpose: teach the controls and make the player love Ayodhya before leaving it.*

| ID | Mission | Type | Finished when |
|---|---|---|---|
| `ch1_m01` | Morning in Ayodhya | Go to a place | Player reaches the palace court |
| `ch1_m02` | Training with the brothers | Tutorial | 10 targets hit with the bow |
| `ch1_m03` | Voices of the people | Talk | Player speaks with 4 citizens |
| `ch1_m04` | Preparing the coronation | Collect | 5 items brought to the hall |
| `ch1_m05` | Kaikeyi's two boons | Story scene | Scene ends |
| `ch1_m06` | Leaving Ayodhya | Follow | Player walks through the city gate with Sita and Lakshmana |

### Chapter 2 – The Fourteen Years of Exile
*Purpose: the main forest gameplay. The first prototype comes from this chapter.*

| ID | Mission | Type | Finished when |
|---|---|---|---|
| `ch2_m01` | Crossing the Ganga | Go to a place, talk | Guha's boat reaches the other shore |
| `ch2_m02` | A home at Chitrakoot | Collect | Wood, leaves and water collected; hut appears |
| `ch2_m03` | Bharata's request | Story scene | Bharata leaves with Rama's sandals |
| `ch2_m04` | Protect the ashram | Defeat | 3 groups of demons defeated |
| `ch2_m05` | Viradha | Boss | Viradha defeated |
| `ch2_m06` | The blessing of Agastya | Puzzle, reward | Agni arrow received |

### Chapter 3 – The Abduction of Sita
*Purpose: turn from peaceful life to loss.*

| ID | Mission | Type | Finished when |
|---|---|---|---|
| `ch3_m01` | Life at Panchavati | Explore | Player meets Jatayu and visits 3 places |
| `ch3_m02` | Khara's army | Defeat | All waves defeated |
| `ch3_m03` | The golden deer | Follow | Maricha is revealed |
| `ch3_m04` | The empty hut | Story scene | Scene ends |
| `ch3_m05` | Jatayu's last words | Tracking | Player follows the clues to Jatayu |
| `ch3_m06` | Shabari's welcome | Talk | Shabari gives her blessing; the road to Kishkindha opens |

### Chapter 4 – Meeting Hanuman and Sugriva
*Purpose: find friends and hope.*

| ID | Mission | Type | Finished when |
|---|---|---|---|
| `ch4_m01` | A visitor on the hill | Story scene | Hanuman takes Rama to Sugriva |
| `ch4_m02` | Sita's jewels | Search | Jewels found and recognised |
| `ch4_m03` | One arrow, seven trees | Archery puzzle | One arrow passes through all seven |
| `ch4_m04` | Vali and Sugriva | Story scene | Scene ends |
| `ch4_m05` | After the rains | Collect, talk | Vanara leaders gathered |
| `ch4_m06` | The ring | Story scene | Rama gives Hanuman his ring |

### Chapter 5 – Hanuman's Journey to Lanka
*Purpose: a completely fresh way to play.*

| ID | Mission | Type | Finished when |
|---|---|---|---|
| `ch5_m01` | Remember your strength | Tutorial | Jambavan's trial of leaps done |
| `ch5_m02` | Across the ocean | Flying | Surasa and Simhika passed, Lanka reached |
| `ch5_m03` | The gate of Lanka | Small fight | Lanka's guardian lets Hanuman pass |
| `ch5_m04` | City of gold | Stealth | Ashoka Vatika found without an alarm |
| `ch5_m05` | Rama's message | Story scene | Ring given, Sita's jewel received |
| `ch5_m06` | Lanka on fire | Action, escape | Hanuman leaves Lanka |

### Chapter 6 – The Construction of Ram Setu
*Purpose: teamwork instead of fighting.*

| ID | Mission | Type | Finished when |
|---|---|---|---|
| `ch6_m01` | March to the sea | Follow | Army reaches the shore |
| `ch6_m02` | Vibhishana comes | Story scene | Rama accepts him |
| `ch6_m03` | The ocean answers | Story scene | Nala is chosen to build |
| `ch6_m04` | Stones and trees | Collect | Enough material carried |
| `ch6_m05` | Building the bridge | Building | All bridge parts placed |
| `ch6_m06` | Crossing to Lanka | Defeat, follow | Army reaches Lanka |

### Chapter 7 – The Great War of Lanka
*Purpose: the biggest battles and the victory of dharma.*

| ID | Mission | Type | Finished when |
|---|---|---|---|
| `ch7_m01` | Angada's message | Story scene | Ravana refuses peace |
| `ch7_m02` | The gates of Lanka | Defeat | Gate opened |
| `ch7_m03` | Kumbhakarna | Boss | Kumbhakarna defeated |
| `ch7_m04` | The mountain of herbs | Flying, timed | Hanuman returns with the mountain |
| `ch7_m05` | Lakshmana and Indrajit | Boss with companion | Indrajit defeated |
| `ch7_m06` | Rama and Ravana | Final boss | Brahmastra scene ends |

### Chapter 8 – Return to Ayodhya
*Purpose: joy and a calm ending.*

| ID | Mission | Type | Finished when |
|---|---|---|---|
| `ch8_m01` | Meeting Sita again | Story scene | Scene ends |
| `ch8_m02` | The Pushpaka Vimana | Flying view | Player sees the places of the journey from above |
| `ch8_m03` | Bharata's wait | Story scene | The brothers meet |
| `ch8_m04` | City of lamps | Explore | 20 lamps lit |
| `ch8_m05` | The coronation | Story scene | Credits start |

## 4. Writing one mission

Copy this for every mission before building it:

```text
ID:
Title:
Chapter and place:
Starts when:
Goal shown on screen:
Steps:
Enemies or characters needed:
Animations needed:
Dialogue (character: line):
Checkpoint:
Finished when:
Reward:
```
