# Voices and languages

## Where things are

| What | Where |
|---|---|
| English recordings | `assets/voice/en/<id>.ogg` |
| Hindi recordings | `assets/voice/hi/<id>.ogg` |
| When each sentence starts (for the subtitles) | `assets/voice/<language>/timing.json` |
| Story text in both languages | `localization/story.csv` |
| Menu and goal text in Hindi | `localization/ui.csv` |
| All lines, and the voice of each speaker | `tools/voice/story.py` and `tools/voice/cast.py` |

## One line, one id

A line in a mission or on a person is written as `Speaker|Text|id`, for example:

`Rama|Go in peace.|ch2_m05_step2_2`

The game finds the recording and the Hindi text with this id. A story scene (`CinematicShot`) has the same id in its **Voice** field.

## Add a new line

1. Add the line to `tools/voice/story.py` with a new id, in English and Hindi.
2. Run `python3 tools/voice/make_text.py` to update `story.csv`.
3. Make the recording (see below), or record a person.
4. Put `Speaker|Text|id` in the mission, or in the **Lines** of the person.
5. Run `tests/voice_test.tscn` with F6. It tells you if a recording or a text is missing.

## Add a new speaker

1. Add the speaker to `tools/voice/cast.py`. Hanuman and Ravana are already there.
2. Add the name in Hindi to `localization/ui.csv`.
3. A person moves the lips when the **Display Name** in the scene is the same as the speaker's name.

## Make recordings with the free voice program

The voices were made with Kokoro. It is free, works without internet, and needs no account and no API key.

1. `pip install kokoro-onnx soundfile`, and install `ffmpeg`.
2. Download `kokoro-v1.0.onnx` and `voices-v1.0.bin` from the kokoro-onnx releases page on GitHub into one folder.
3. `python3 tools/voice/make_voices.py <that folder> <id or speaker>`

## Use a real actor

1. Record the line and save it as `<id>.ogg`, with the same name as the old file.
2. Put it in `assets/voice/hi/` or `assets/voice/en/`.
3. Delete that id from `timing.json` in the same folder. The whole line is then shown as one subtitle.
4. Add the id to `KEEP` in `make_voices.py`, so that the program never replaces it.
