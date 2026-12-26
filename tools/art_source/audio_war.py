"""War music and battle sounds, made from scratch. Run: python3 audio_war.py (needs numpy, ffmpeg)."""
import os, subprocess, wave
import numpy as np

SR = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/audio')
rng = np.random.default_rng(11)

def t(sec): return np.arange(int(SR * sec)) / SR

def noise(sec, low=1):
    x = rng.standard_normal(int(SR * sec))
    if low > 1:
        x = np.convolve(x, np.ones(low) / low, 'same') * np.sqrt(low)
    return x

def drum(f=70, sec=.6, hard=1.0):
    a = t(sec)
    body = np.sin(2 * np.pi * (f * a + f * .8 * (1 - np.exp(-a * 30)) / 30)) * np.exp(-a * 6)
    return (body + noise(sec, 6) * np.exp(-a * 38) * .35) * hard

def horn(f, sec):
    a = t(sec)
    x = sum(np.sin(2 * np.pi * f * k * a * (1 + .002 * np.sin(2 * np.pi * 5 * a))) / k for k in range(1, 8))
    env = np.minimum(a / .12, 1) * np.minimum((sec - a) / .25, 1)
    return x * env

def add(mix, x, at, gain):
    i = int(at * SR) % len(mix)
    j = (np.arange(len(x)) + i) % len(mix)  # wraps, so the loop has no seam
    np.add.at(mix, j, x * gain)

def save(name, x, peak=.85):
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    path = '/tmp/_war.wav'
    with wave.open(path, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype('<i2').tobytes())
    subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-i', path, '-c:a', 'libvorbis', '-q:a', '3', f'{OUT}/{name}.ogg'], check=True)

def music():
    beat = 60 / 104
    bars = 16
    mix = np.zeros(int(SR * beat * 4 * bars))
    roots = [73.4, 73.4, 77.8, 73.4, 98.0, 87.3, 77.8, 73.4]
    melody = [(0, 293.7, 2), (2, 311.1, 1), (3, 370.0, 1), (4, 392.0, 3), (7, 370.0, 1),
              (8, 440.0, 2), (10, 392.0, 1), (11, 370.0, 1), (12, 311.1, 2), (14, 293.7, 2)]
    for bar in range(bars):
        at = bar * beat * 4
        root = roots[bar % len(roots)]
        drone = horn(root, beat * 4.1) + horn(root * 1.5, beat * 4.1) * .5
        add(mix, drone, at, .07)
        for step, hard in [(0, 1), (1.5, .55), (2, .9), (3, .6), (3.5, .7)]:
            add(mix, drum(58, .8), at + step * beat, .55 * hard)
        for step in np.arange(0, 4, .5):
            add(mix, drum(170, .18), at + step * beat, .13 if step % 1 else .2)
        if bar % 8 == 7:
            for k in range(8):
                add(mix, drum(95 + k * 8, .3), at + (2 + k * .25) * beat, .3 + k * .04)
    for half in (1, 3):
        for step, f, length in melody:
            add(mix, horn(f, length * beat), half * beat * 16 + step * beat, .11)
    save('music_war', np.tanh(mix * 1.3))

def effects():
    a = t(2.2)
    boom = noise(2.2, 40) * np.exp(-a * 2.4) + np.sin(2 * np.pi * (48 * a - 9 * a * a)) * np.exp(-a * 2) * 2.5 + noise(2.2) * np.exp(-a * 14) * .6
    save('explosion', np.tanh(boom), .95)
    a = t(2.0)
    rise = np.sin(2 * np.pi * (180 * a + 260 * a * a)) * np.minimum(a / .8, 1)
    bells = sum(np.sin(2 * np.pi * f * a) for f in (523, 784, 1046, 1568)) * np.exp(-a * 1.4)
    save('astra', (rise * .5 + bells * .35 + noise(2.0, 3) * np.minimum(a / 1.2, 1) * .25) * np.minimum((2 - a) / .3, 1))
    a = t(.5)
    ring = sum(np.sin(2 * np.pi * f * a) for f in (1870, 2790, 4100)) * np.exp(-a * 16)
    save('clash', ring + noise(.5) * np.exp(-a * 45) * 1.5, .8)
    cry = np.zeros(int(SR * 2.4))
    for _ in range(26):
        sec = rng.uniform(.8, 1.7); a = t(sec); f = rng.uniform(150, 390)
        glide = f * a + f * .18 * np.sin(np.pi * a / sec) * a
        voice = sum(np.sin(2 * np.pi * glide * k) / k ** .7 for k in (1, 2, 3, 4)) * np.sin(np.pi * a / sec) ** .6
        add(cry, voice + noise(sec, 4) * np.sin(np.pi * a / sec) * .5, rng.uniform(0, .6), rng.uniform(.4, 1))
    save('war_cry', cry)
    drums = np.zeros(int(SR * 2.2))
    for at, hard in [(0, .7), (.28, .8), (.56, 1.0), (1.1, 1.0)]:
        add(drums, drum(55, 1.0), at, hard)
    save('war_drums', drums)

music()
effects()
