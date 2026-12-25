"""Makes every voice recording with Kokoro (free, Apache 2.0, runs offline).

Needs: pip install kokoro-onnx soundfile, ffmpeg, and the two model files from
https://github.com/thewh1teagle/kokoro-onnx/releases/tag/model-files-v1.0
Run:   python3 make_voices.py <model folder> [id or speaker ...]
To use a real actor instead, put his recording at assets/voice/<language>/<id>.ogg
and list the id in KEEP below.
"""
import sys,os,re,json,subprocess,hashlib; import numpy as np, soundfile as sf
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
from story import LINES,PREVIEW; from cast import CAST,NAMES
GAME=os.path.join(HERE,'../..'); KEEP=set(); SR=24000
from kokoro_onnx import Kokoro
MODEL=sys.argv[1]; K=Kokoro(f'{MODEL}/kokoro-v1.0.onnx',f'{MODEL}/voices-v1.0.bin')
def sentences(t):
    """The same split is used for the subtitles. Returns (start, end) places."""
    out=[];a=0
    for m in re.finditer(r'(?:\.\.\.|[.!?।])+(?=\s|$)',t):
        if t[a:m.end()].strip().rstrip('.')!='' and (m.group()!='...' ): out.append((a,m.end())); a=m.end()
    if t[a:].strip(): out.append((a,len(t)))
    return out
def phonemes(t,lang):
    if lang=='hi': return K.tokenizer.phonemize(t,'hi')
    r=''
    for part in re.split('('+'|'.join(rf'\b{n}\b' for n in NAMES)+')',t):
        if part in NAMES: r+=NAMES[part]; continue
        if not part.strip(): r+=part; continue
        if not re.search(r'[A-Za-z]',part): r+=part; continue
        r+=(' ' if part[0]==' ' else '')+K.tokenizer.phonemize(part.strip(),'en-us' ).strip()+(' ' if part[-1]==' ' else '')
    return r
def trim(x,k=.012):
    e=np.abs(x)>k; i=np.nonzero(e)[0]; return x[max(0,i[0]-int(.03*SR)):i[-1]+int(.09*SR)] if len(i) else x
def speak(t,lang,c):
    v=c[lang]; st=sum(K.get_voice_style(n)*w for n,w in v['mix'].items())/sum(v['mix'].values()); parts=[];marks=[];at=.06
    for i,(a,b) in enumerate(sentences(t)):
        s=t[a:b].strip(); x,_=K.create(phonemes(s,lang),voice=st.astype(np.float32),speed=v['speed'],is_phonemes=True); x=trim(x); gap=np.zeros(int(SR*(.34 if i else .06)))
        if i: at+=.34
        parts+=[gap,x]; marks.append([round(at,2),a,b]); at+=len(x)/SR
    x=np.concatenate(parts+[np.zeros(int(.12*SR))]); return x,marks
def finish(x,marks,c,lang,path):
    p=c[lang]['pitch']; f=[]
    if abs(p-1)>.005: f+=[f'asetrate={int(SR*p)}',f'aresample={SR}',f'atempo={(1/p):.4f}']
    f+=['highpass=f=70','acompressor=threshold=-20dB:ratio=2.5:attack=8:release=140']
    if c.get('growl'): f+=[f'tremolo=f=31:d={c["growl"]}','bass=g=5:f=110']
    if c['room']>.02: r=c['room']; f+=[f'aecho=0.9:0.9:43|71|109:{r:.2f}|{r*.7:.2f}|{r*.45:.2f}']
    f+=['loudnorm=I=-17:TP=-2:LRA=9','aresample=24000']
    sf.write('/tmp/line.wav',x,SR); subprocess.run(['ffmpeg','-loglevel','error','-y','-i','/tmp/line.wav','-af',','.join(f),'-ac','1','-c:a','libvorbis','-q:a','3.5',path],check=True)
def main():
    want=set(sys.argv[2:])
    for lang in('en','hi'):
        d=f'{GAME}/assets/voice/{lang}'; os.makedirs(d,exist_ok=True); tp=f'{d}/timing.json'; T=json.load(open(tp)) if os.path.exists(tp) else {}
        for id_,who,en,hi in LINES:
            if want and id_ not in want and who not in want: continue
            if id_ in KEEP: continue
            c=CAST[who]; x,m=speak(en if lang=='en' else hi,lang,c); finish(x,m,c,lang,f'{d}/{id_}.ogg'); T[id_]=m
        json.dump(T,open(tp,'w'),indent=0,sort_keys=True)
if __name__=='__main__': main()
