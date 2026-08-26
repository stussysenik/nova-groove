#!/usr/bin/env python3
"""NOVA GROOVE - generates all 16-bit retro sprites (PNG) and chiptune audio (WAV).
Run:  python3 assets/gen_assets.py
Pure stdlib except Pillow."""
import math, os, random, struct, wave
from PIL import Image

ROOT = os.path.dirname(os.path.abspath(__file__))
SPR = os.path.join(ROOT, "sprites")
SFX = os.path.join(ROOT, "sfx")
os.makedirs(SPR, exist_ok=True)
os.makedirs(SFX, exist_ok=True)

# ---------------------------------------------------------------- palette --
PAL = {
    "K": (20, 16, 28, 255),      # outline
    "W": (244, 244, 255, 255),   # white
    "S": (255, 203, 164, 255),   # skin
    "s": (226, 150, 112, 255),   # skin shadow
    "M": (255, 61, 165, 255),    # magenta hair
    "m": (255, 158, 208, 255),   # hair light
    "P": (123, 47, 190, 255),    # purple jacket
    "p": (170, 105, 238, 255),   # jacket light
    "C": (41, 230, 255, 255),    # cyan
    "c": (18, 132, 184, 255),    # cyan dark
    "N": (38, 44, 92, 255),      # navy pants
    "Y": (255, 214, 66, 255),    # yellow shoes/gloves
    "R": (237, 49, 73, 255),     # red
    "r": (148, 22, 42, 255),     # red dark
    "G": (122, 126, 146, 255),   # gray
    "g": (192, 196, 210, 255),   # gray light
    "V": (74, 222, 128, 255),    # green
}

def blank(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))

def stamp(img, rows, ox=0, oy=0):
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in PAL:
                img.putpixel((ox + x, oy + y), PAL[ch])

def outline(img):
    """Add dark outline around opaque pixels (classic 16-bit sprite finish)."""
    w, h = img.size
    px = img.load()
    edge = []
    for y in range(h):
        for x in range(w):
            if px[x, y][3] != 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] != 0:
                    edge.append((x, y))
                    break
    for x, y in edge:
        px[x, y] = PAL["K"]

# ------------------------------------------------------------ humanoid -----
# 16x16 dancer built from parts so every animation frame keeps proportions.
def human(pose):
    """pose: dict(bob, lh=(dx,dy), rh=(dx,dy), lf=(dx,dy), rf=(dx,dy),
                  lean=-1|0|1, spin=False)"""
    img = blank(16, 16)
    px = img.load()
    b = pose.get("bob", 0)
    hy = 2 + b          # head top y
    # head (6x5) -----------------------------------------------------------
    stamp(img, [
        "..mMMm.",
        ".MMMMMM",
        ".MMMMMM",
        ".KSSSSK",
        ".KSKSSK",   # eyes
    ], 5, hy)
    px[6, hy + 4] = PAL["s"]                      # chin shade
    if pose.get("lean"):
        # shift upper body horizontally for hurt pose handled below via rotate-ish cheat
        pass
    # torso (jacket + white tee) --------------------------------------------
    ty = hy + 5
    stamp(img, [
        "pPPPPp",
        "PWWWWP",
        "PWWWWP",
        "PNPPNP",
    ], 5, ty)
    # arms: shoulder -> hand line, 1px thick, yellow glove tip --------------
    sh_l = (5, ty + 1); sh_r = (10, ty + 1)
    for (sh, hd) in ((sh_l, pose["lh"]), (sh_r, pose["rh"])):
        x0, y0 = sh
        x1, y1 = sh[0] + hd[0], sh[1] + hd[1]
        steps = max(abs(x1 - x0), abs(y1 - y0)) or 1
        for i in range(steps + 1):
            x = round(x0 + (x1 - x0) * i / steps)
            y = round(y0 + (y1 - y0) * i / steps)
            if 0 <= x < 16 and 0 <= y < 16:
                px[x, y] = PAL["P"]
        gx, gy = min(max(x1, 0), 15), min(max(y1, 0), 15)
        px[gx, gy] = PAL["Y"]
    # legs: hip -> foot ------------------------------------------------------
    hip_y = ty + 4
    for hx, fd in ((6, pose["lf"]), (9, pose["rf"])):
        fx = hx + fd[0]
        fy = 15 + fd[1]
        for y in range(hip_y + 1, fy):
            px[hx + round((fx - hx) * (y - hip_y) / max(fy - hip_y, 1)), y] = PAL["N"]
        px[fx, fy - 1] = PAL["N"]
        px[fx, fy] = PAL["Y"]
        if fx + 1 < 16:
            px[fx + (1 if fd[0] >= 0 else -1), fy] = PAL["Y"]
    if pose.get("spin"):
        # motion arcs beside hands
        for yy in (ty, ty + 2):
            px[2, yy] = PAL["c"]; px[13, yy] = PAL["c"]
    return img

DOWN  = lambda dx, dy: (dx, dy)
FRAMES = {
    # idle: subtle bob, hands on hips-ish
    "player_idle_0": dict(bob=0, lh=(-2, 1), rh=(2, 1), lf=(-1, 0), rf=(1, 0)),
    "player_idle_1": dict(bob=1, lh=(-2, 0), rh=(2, 0), lf=(-1, 0), rf=(1, 0)),
    # run: 4-frame stride
    "player_run_0": dict(bob=0, lh=(-3, 0), rh=(3, -1), lf=(-2, -1), rf=(2, 0)),
    "player_run_1": dict(bob=1, lh=(-1, 1), rh=(1, 1), lf=(-1, 0), rf=(-2, -1)),
    "player_run_2": dict(bob=0, lh=(-3, -1), rh=(3, 0), lf=(2, 0), rf=(-2, -1)),
    "player_run_3": dict(bob=1, lh=(-1, 1), rh=(1, 1), lf=(-2, -1), rf=(1, 0)),
    # spin attack: arms whipped out horizontal
    "player_spin_0": dict(bob=0, lh=(-4, 0), rh=(4, 0), lf=(-1, 0), rf=(1, 0), spin=True),
    "player_spin_1": dict(bob=1, lh=(-4, 1), rh=(4, 1), lf=(-1, 0), rf=(1, 0)),
    "player_spin_2": dict(bob=0, lh=(-4, 0), rh=(4, 0), lf=(-1, 0), rf=(1, 0), spin=True),
    "player_spin_3": dict(bob=1, lh=(-4, 1), rh=(4, 1), lf=(-1, 0), rf=(1, 0)),
    # hurt: flail back
    "player_hurt_0": dict(bob=0, lh=(-4, -2), rh=(4, -2), lf=(-2, 0), rf=(2, 0)),
}

# ------------------------------------------------------------- enemies -----
def drone(step):
    img = blank(16, 16)
    stamp(img, [
        "...gGGg...",
        "..GggggG..",
        ".GggggggG.",
        ".GgKKKKgG.",
        ".GgKCCKgG.",   # cyan visor
        ".GggggggG.",
        "..GggggG..",
    ], 3, 3)
    img.putpixel((8, 2), PAL["R"])                 # antenna tip
    img.putpixel((8, 3), PAL["G"])
    lx = 4 + step; rx = 9 - step
    for x in (lx, rx):
        img.putpixel((x, 11), PAL["G"]); img.putpixel((x, 12), PAL["g"])
    return img

def rusher(step):
    img = blank(16, 16)
    lean = step  # 0 or 1 -> forward tilt
    stamp(img, [
        "...RR...",
        "..RRRR..",
        ".RKWRKR.",   # angry eyes
        ".RRRRRR.",
        "..rRRr..",
        "...rr...",
    ], 4 + lean, 4)
    for i, y in enumerate(range(10, 15)):
        img.putpixel((6 + lean + i // 2, y), PAL["r"])
        img.putpixel((10 + lean - i // 2, y), PAL["r"])
    return img

def brute(step):
    img = blank(16, 16)
    sq = step  # squash frame
    stamp(img, [
        "g.GGGGGG.g",
        "gGGgGGgGGg",
        "GGgKKKKgGG",
        "GGRKKKKRGG",
        "GGGggggGGG",
        "gGGGGGGGGg",
        ".GGGGGGGG.",
    ], 3, 3 + sq)
    for x in (5, 10):
        img.putpixel((x, 11 + sq), PAL["G"]); img.putpixel((x, 12 + sq), PAL["g"])
    return img

# --------------------------------------------------------------- props ----
def gem(bright):
    img = blank(16, 16)
    rows = [
        "....CC....",
        "...CWCC...",
        "..CWWCCC..",
        "..CCCCCC..",
        "...cCCc...",
        "....cc....",
    ]
    stamp(img, rows, 3, 5)
    if bright:
        img.putpixel((7, 6), PAL["W"]); img.putpixel((8, 8), PAL["W"])
    return img

def ring():
    img = blank(32, 32)
    px = img.load()
    for y in range(32):
        for x in range(32):
            d = math.hypot(x - 15.5, y - 15.5)
            if 12.0 <= d <= 14.0:
                px[x, y] = PAL["C"]
            elif 14.0 < d <= 15.0:
                px[x, y] = PAL["c"]
    return img

def tile(kind):
    img = blank(16, 16)
    px = img.load()
    base = (26, 22, 46) if kind != "b" else (34, 30, 58)
    seam = (63, 43, 94)
    wall = (48, 40, 84); wall_hi = (86, 62, 140)
    for y in range(16):
        for x in range(16):
            if kind == "wall":
                c = wall_hi if y == 0 else (wall if (x + y) % 8 < 6 else (x + 8, y + 6, 30) if False else wall)
                if y == 0:
                    c = wall_hi
                elif y == 1:
                    c = (60, 50, 100)
                else:
                    c = wall if (x % 8 == 0 or y % 8 == 0) else (40, 34, 68)
            else:
                c = base
                if x == 0 or y == 0:
                    c = seam if (x // 8 + y // 8) % 2 == 0 else (52, 36, 78)
                if (x, y) in ((3, 11), (12, 4)):
                    c = (44, 38, 72)  # subtle speckle
            px[x, y] = (*c, 255)
    return img

# ---------------------------------------------------------------- audio ---
SR = 44100

def write_wav(name, samples):
    clipped = [max(-32767, min(32767, int(s * 32767))) for s in samples]
    with wave.open(os.path.join(SFX, name), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(struct.pack("<%dh" % len(clipped), *clipped))

def sec(t): return int(SR * t)

def mix_into(buf, start, sig, gain=1.0):
    for i, v in enumerate(sig):
        j = start + i
        if 0 <= j < len(buf):
            buf[j] += v * gain

def tone(dur, f, kind="sine", f_end=None, duty=0.5, decay=None):
    n = sec(dur); out = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        fr = f if f_end is None else f * (f_end / f) ** (t / dur)
        ph += fr / SR
        if kind == "sine":
            v = math.sin(ph * 2 * math.pi)
        elif kind == "square":
            v = 1.0 if (ph % 1.0) < duty else -1.0
        elif kind == "tri":
            p = ph % 1.0
            v = 4 * p - 1 if p < 0.5 else 3 - 4 * p
        else:  # saw
            v = 2 * (ph % 1.0) - 1
        env = 1.0 if decay is None else math.exp(-t / decay)
        out.append(v * env)
    return out

def noise(dur, decay):
    rnd = random.Random(hash(dur) & 0xffff)
    n = sec(dur); out = []; prev = 0.0
    for i in range(n):
        t = i / SR
        v = rnd.uniform(-1, 1)
        hp = v - prev * 0.85          # cheap high-pass
        prev = v
        out.append(hp * math.exp(-t / decay))
    return out

def normalize_tanh(buf, drive=1.0):
    return [math.tanh(v * drive) * 0.92 for v in buf]

BPM = 132
SPB = 60.0 / BPM

def make_music():
    spb = round(SPB * SPB)
    total = spb * 8
    buf = [0.0] * total
    rnd = random.Random(132)
    for beat in range(8):                       # kick every beat
        mix_into(buf, beat * spb, tone(0.13, 150, "sine", f_end=44, decay=0.05), 0.85)
    for beat in (2, 6):                         # snare
        mix_into(buf, beat * spb, noise(0.10, 0.04), 0.5)
        mix_into(buf, beat * spb, tone(0.08, 185, "tri", decay=0.03), 0.35)
    for e in range(16):                         # hats on off-eighths
        mix_into(buf, e * spb // 2 + spb // 4, noise(0.03, 0.012), 0.16)
    bass = [110, 0, 110, 130.81, 98, 98, 82.41, 130.81,
            110, 110, 0, 87.31, 98, 0, 130.81, 146.83]
    for e, f in enumerate(bass):
        if f:
            mix_into(buf, e * spb // 2, tone(spb / SR * 0.9, f, "square", duty=0.28, decay=0.22), 0.30)
    for beat, root in ((3, 440), (7, 523.25)):  # little lead stabs
        for k, mul in enumerate((1, 1.189, 1.498)):
            mix_into(buf, beat * spb + k * sec(0.05), tone(0.10, root * mul, "tri", decay=0.05), 0.20)
    write_wav("music_loop.wav", normalize_tanh(buf, 1.15))

def make_sfx():
    buf = tone(0.09, 310, "square", f_end=70, decay=0.045)
    write_wav("sfx_hit.wav", normalize_tanh([v * 0.8 for v in buf]))
    a = tone(0.06, 660, "sine", decay=0.05) ; b = tone(0.07, 990, "sine", decay=0.06)
    write_wav("sfx_pickup.wav", normalize_tanh(a + b, 0.9))
    seq = []
    for f in (523.25, 659.25, 784, 1046.5):
        seq += tone(0.09, f, "tri", decay=0.07)
    write_wav("sfx_level.wav", normalize_tanh(seq, 0.9))
    write_wav("sfx_death.wav", normalize_tanh(tone(0.8, 420, "saw", f_end=36, decay=0.5), 1.1))
    write_wav("sfx_blip.wav", normalize_tanh(tone(0.05, 880, "square", decay=0.03)))
    write_wav("sfx_dash.wav", normalize_tanh(noise(0.13, 0.05), 0.8))

# ---------------------------------------------------------------- main ----
def save(img, name):
    img.save(os.path.join(SPR, name))

def main():
    made = []
    for name, pose in FRAMES.items():
        img = human(pose); outline(img); save(img, name + ".png"); made.append(name)
    for i in (0, 1):
        for nm, fn in (("drone", drone), ("rusher", rusher), ("brute", brute)):
            img = fn(i); outline(img)
            save(img, "%s_walk_%d.png" % (nm, i)); made.append("%s_walk_%d" % (nm, i))
    for i in (0, 1):
        img = gem(i == 1); outline(img)
        save(img, "gem_%d.png" % i); made.append("gem_%d" % i)
    save(ring(), "ring_burst.png"); made.append("ring_burst")
    for k in ("a", "b"):
        save(tile(k), "floor_%s.png" % k); made.append("floor_%s" % k)
    save(tile("wall"), "wall.png"); made.append("wall")
    make_music(); make_sfx()

    # contact sheet for eyeballing
    names = sorted(set(made))
    cw = 40
    sheet = Image.new("RGBA", (cw * 6, ((len(names) + 5) // 6) * 48 + 8), (14, 12, 24, 255))
    for i, nm in enumerate(names):
        img = Image.open(os.path.join(SPR, nm + ".png"))
        img = img.resize((img.width * 2, img.height * 2), Image.NEAREST)
        sheet.paste(img, ((i % 6) * cw + 4, (i // 6) * 48 + 4), img)
    sheet.save(os.path.join(SPR, "_sheet.png"))
    print("sprites:", len(names), "| wavs:", len(os.listdir(SFX)))

if __name__ == "__main__":
    main()
