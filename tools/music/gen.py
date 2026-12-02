# 汪汪倖存者 原創配樂產生器
# 用法：python3 tools/music/gen.py [曲名...]   （不給曲名＝全部）
# 需要：pip install mido；apt install fluidsynth fluid-soundfont-gm；ffmpeg
# 流程：曲譜（本檔 SONGS）→ MIDI（連寫 3 遍）→ fluidsynth 算音檔 → 取中間那一遍（殘響自然接回開頭）
#       → 響度 -15 LUFS → audio/<名>.mp3，並印出 MLEN（循環長度，要貼回 index.html 的 MLEN）
import mido, random, subprocess, sys, os, json, re
PPQ = 480
SF2 = '/usr/share/sounds/sf2/FluidR3_GM.sf2'
OUT = os.path.join(os.path.dirname(__file__), '..', '..', 'audio')
NOTE = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}

def pitch(n):
    m = re.match(r'([A-G])([#b]?)(-?\d)', n)
    p = NOTE[m.group(1)] + (1 if m.group(2) == '#' else -1 if m.group(2) == 'b' else 0)
    return 12 * (int(m.group(3)) + 1) + p

QUAL = {'': [0, 4, 7], 'm': [0, 3, 7], '7': [0, 4, 7, 10], 'm7': [0, 3, 7, 10], 'maj7': [0, 4, 7, 11],
        'dim': [0, 3, 6], 'sus4': [0, 5, 7], 'aug': [0, 4, 8]}

def chord(sym):
    m = re.match(r'([A-G][#b]?)(maj7|m7|m|7|dim|sus4|aug)?', sym)
    r = pitch(m.group(1) + '0') - 12  # 0..11
    return r % 12, QUAL[m.group(2) or '']

def mel(s):
    """'C5:.5 F5:1 r:1' → [(pitch|None, beats)]"""
    out = []
    for t in s.split():
        n, d = t.split(':')
        out.append((None if n == 'r' else pitch(n), float(d)))
    return out

class Song:
    def __init__(s, name, bpm, beats, chords, melody, parts, drums=None, fill=None, crash=False, dsec=None, dyn=None):
        s.name, s.bpm, s.beats = name, bpm, beats
        s.chords = [c.split() for c in chords]       # 每小節 1～2 個和弦
        s.melody = [mel(b) for b in melody]
        for i, b in enumerate(s.melody):
            t = sum(d for _, d in b)
            assert abs(t - beats) < 1e-6, f'{name} 第 {i+1} 小節長度 {t}'
        assert len(s.chords) == len(s.melody), (name, len(s.chords), len(s.melody))
        s.parts, s.drums, s.fill, s.crash, s.dsec, s.dyn = parts, drums or {}, fill or {}, crash, dsec, dyn

    def chord_at(s, bar, beat):
        cs = s.chords[bar]
        k = min(len(cs) - 1, int(beat / (s.beats / len(cs))))
        return chord(cs[k])

def near(root, ivs, lo):
    """和弦音，從 lo 往上排"""
    out = []
    for o in range(-1, 9):
        for iv in ivs:
            p = 12 * o + root + iv
            if p >= lo: out.append(p)
    return sorted(out)

def render(song, loops=3):
    rnd = random.Random(7)
    mf = mido.MidiFile(ticks_per_beat=PPQ)
    bars = len(song.melody)
    T = lambda beats: int(round(beats * PPQ))
    conductor = mido.MidiTrack(); mf.tracks.append(conductor)
    conductor.append(mido.MetaMessage('set_tempo', tempo=mido.bpm2tempo(song.bpm)))
    conductor.append(mido.MetaMessage('time_signature', numerator=song.beats, denominator=4))
    ch = 0
    for part in song.parts:
        if ch == 9: ch = 10
        ev = []  # (tick, on/off, pitch, vel)
        kind, prog, vol = part['k'], part['p'], part.get('v', 90)
        secs = part.get('sec')  # 只在哪些小節出現（集合）
        for L in range(loops):
            for b in range(bars):
                if secs is not None and b not in secs: continue
                b0 = (L * bars + b) * song.beats
                if kind in ('lead', 'double', 'counter'):
                    t = 0
                    for p, d in song.melody[b]:
                        if p is not None:
                            q = p + part.get('oct', 0) * 12
                            if kind == 'counter':
                                r, ivs = song.chord_at(b, t)
                                cands = [x for x in near(r, ivs, q - 9) if q - 9 <= x <= q - 3]
                                q = cands[-1] if cands else q - 12
                            leg = part.get('leg', .92)
                            ev.append((T(b0 + t), 1, q, max(1, min(127, vol + rnd.randint(-6, 6)))))
                            ev.append((T(b0 + t + d * leg), 0, q, 0))
                        t += d
                elif kind == 'pad':
                    n = len(song.chords[b]); seg = song.beats / n
                    for k in range(n):
                        r, ivs = chord(song.chords[b][k])
                        for q in near(r, ivs, part.get('lo', 55))[:part.get('n', 3)]:
                            ev.append((T(b0 + k * seg), 1, q, vol)); ev.append((T(b0 + (k + 1) * seg - .05), 0, q, 0))
                elif kind == 'arp':
                    step = part.get('step', .5); pat = part.get('pat', [0, 1, 2, 3])
                    i = 0; t = 0
                    while t < song.beats - 1e-6:
                        r, ivs = song.chord_at(b, t)
                        tones = near(r, ivs, part.get('lo', 60))
                        q = tones[pat[i % len(pat)]]
                        ev.append((T(b0 + t), 1, q, max(1, vol + rnd.randint(-8, 4) + (8 if i % len(pat) == 0 else 0))))
                        ev.append((T(b0 + t + step * part.get('leg', .9)), 0, q, 0))
                        t += step; i += 1
                elif kind == 'hits':  # 指定拍點打和弦（反拍、oom-pah-pah 的 pah）
                    for at, d in part['at']:
                        r, ivs = song.chord_at(b, at)
                        for q in near(r, ivs, part.get('lo', 55))[:part.get('n', 3)]:
                            ev.append((T(b0 + at), 1, q, max(1, vol + rnd.randint(-6, 6)))); ev.append((T(b0 + at + d), 0, q, 0))
                elif kind == 'bass':
                    for at, deg, d in part['pat']:
                        r, ivs = song.chord_at(b, at)
                        base = near(r, [0], part.get('lo', 36))[0]
                        q = base + {'r': 0, '5': ivs[2], '8': 12, '3': ivs[1], '-5': ivs[2] - 12}[deg]
                        ev.append((T(b0 + at), 1, q, max(1, vol + rnd.randint(-5, 5)))); ev.append((T(b0 + at + d), 0, q, 0))
        tr = mido.MidiTrack(); mf.tracks.append(tr)
        c = ch; ch += 1
        tr.append(mido.Message('program_change', program=prog, channel=c, time=0))
        tr.append(mido.Message('control_change', control=7, value=part.get('cc7', 100), channel=c, time=0))
        tr.append(mido.Message('control_change', control=10, value=part.get('pan', 64), channel=c, time=0))
        tr.append(mido.Message('control_change', control=91, value=part.get('rev', 50), channel=c, time=0))
        _flush(tr, ev, c, song)
    # 鼓（第 10 軌）
    ev = []
    for L in range(loops):
        for b in range(bars):
            b0 = (L * bars + b) * song.beats
            pats = song.fill if (b % 8 == 7 and song.fill) else song.drums
            if song.dsec is not None and b not in song.dsec: continue
            if song.crash and b % 8 == 0:
                ev.append((T(b0), 1, 49, 100)); ev.append((T(b0 + .1), 0, 49, 0))
            for note, hits in pats.items():
                for h in hits:
                    at, v = (h, 90) if not isinstance(h, tuple) else h
                    ev.append((T(b0 + at), 1, note, max(1, min(127, v + rnd.randint(-8, 6))))); ev.append((T(b0 + at + .1), 0, note, 0))
    tr = mido.MidiTrack(); mf.tracks.append(tr)
    tr.append(mido.Message('control_change', control=91, value=40, channel=9, time=0))
    _flush(tr, ev, 9, song)
    loop_sec = bars * song.beats * 60 / song.bpm
    return mf, loop_sec

def _flush(tr, ev, c, song=None):
    ev.sort(key=lambda e: (e[0], e[1]))
    if song is not None and song.dyn:
        per = 8 * song.beats * PPQ; loopT = len(song.melody) * song.beats * PPQ
        ev = [(t, on, p, max(1, min(127, int(v * song.dyn[min(len(song.dyn) - 1, (t % loopT) // per)]))) if on else 0) for t, on, p, v in ev]
    last = 0
    for t, on, p, v in ev:
        tr.append(mido.Message('note_on' if on else 'note_off', note=p, velocity=v if on else 0, channel=c, time=t - last)); last = t

def build(song):
    mf, L = render(song)
    tmp = f'/tmp/mus_{song.name}'
    mf.save(tmp + '.mid')
    subprocess.run(['fluidsynth', '-ni', '-g', '0.6', '-r', '44100', '-F', tmp + '.wav', SF2, tmp + '.mid'], check=True, capture_output=True)
    # 取中間那一遍，量整體響度後「整首同一個增益」調到 -15 LUFS（不用 loudnorm 動態模式，才不會把漸強壓平）
    subprocess.run(['ffmpeg', '-y', '-v', 'error', '-ss', f'{L:.4f}', '-t', f'{L:.4f}', '-i', tmp + '.wav', tmp + '_cut.wav'], check=True)
    r = subprocess.run(['ffmpeg', '-hide_banner', '-i', tmp + '_cut.wav', '-af', 'loudnorm=print_format=json', '-f', 'null', '-'], capture_output=True, text=True).stderr
    I = float(json.loads(r[r.rindex('{'):r.rindex('}') + 1])['input_i'])
    subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', tmp + '_cut.wav', '-af', f'volume={-15 - I:.2f}dB,alimiter=limit=0.85:level=false',
                    '-ar', '44100', '-b:a', '128k', os.path.join(OUT, song.name + '.mp3')], check=True)
    return round(L, 4)

if __name__ == '__main__':
    from songs import SONGS
    want = sys.argv[1:] or list(SONGS)
    res = {n: build(SONGS[n]) for n in want}
    print(json.dumps(res))
