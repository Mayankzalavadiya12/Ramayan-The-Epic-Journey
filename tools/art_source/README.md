# Art source

These Python scripts made the characters, scenery, textures, sounds and small scenes.
You do not need them to play or edit the game. They are here so that a model can be changed and made again.

- `cast.py`: colours and clothes of every character. Start here to change a look.
- `chars.py`: sculpts the characters on the shared skeleton.
- `props.py`: trees, buildings, objects. `anims.py`: bow and namaste clips.
- `textures.py`, `audio.py`: seamless textures, music and sounds.
- `scenes.py`: the first version of the small scenes (player, enemy, menus).

Needs Python with `bpy` (Blender as a module), `numpy`, `scipy`, `scikit-image`, `Pillow`, and `ffmpeg`.
Change the folder paths at the top of each file before running.
- `menu/`: the title picture (cleaned with LaMa, Real-ESRGAN and ISNet), the gold logo, icons and frames.
- `real/beasts.py`: Jatayu, the golden deer and the donkeys, with their clips. `props3.py`, `audio3.py`: objects and sound of chapter 3.
