#!/usr/bin/env python3
"""生成 App 图标、示例专辑封面、示例音频与 LRC 歌词。"""
import math
import os
import shutil
import struct
import wave
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
RES = ROOT / "LocalMusicPlayer" / "Resources"
DEMO = RES / "DemoMusic"
ICON = RES / "Assets.xcassets" / "AppIcon.appiconset"
PREVIEW_ASSETS = ROOT / "preview" / "assets"
for d in (DEMO, ICON, PREVIEW_ASSETS):
    d.mkdir(parents=True, exist_ok=True)


def font(size, bold=False):
    candidates = [
        "C:/Windows/Fonts/arialbd.ttf" if bold else "C:/Windows/Fonts/arial.ttf",
        "C:/Windows/Fonts/seguisb.ttf" if bold else "C:/Windows/Fonts/segoeui.ttf",
    ]
    for p in candidates:
        if os.path.exists(p):
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def gradient(size, c1, c2, diagonal=True):
    w, h = size
    img = Image.new("RGB", size)
    px = img.load()
    for y in range(h):
        for x in range(w):
            t = (x / max(1, w - 1) + y / max(1, h - 1)) / 2 if diagonal else y / max(1, h - 1)
            px[x, y] = lerp(c1, c2, t)
    return img


def rounded_mask(size, radius):
    mask = Image.new("L", size, 0)
    d = ImageDraw.Draw(mask)
    d.rounded_rectangle((0, 0, size[0] - 1, size[1] - 1), radius=radius, fill=255)
    return mask


# ---------- App 图标：绿底白圆 + 绿色音符（QQ音乐风格原创近似） ----------
S = 1024
ss = 3
big = Image.new("RGBA", (S * ss, S * ss), (0, 0, 0, 0))
bg = gradient((S * ss, S * ss), (48, 220, 112), (8, 152, 82), diagonal=True).convert("RGBA")
mask = rounded_mask((S * ss, S * ss), int(230 * ss))
big.paste(bg, (0, 0), mask)

d = ImageDraw.Draw(big)
cx, cy = S * ss // 2, int(S * ss * 0.49)
r = int(300 * ss)
d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(255, 255, 255, 255))

note = (16, 176, 96, 255)
# 两个符头
d.ellipse((cx - 205 * ss, cy + 105 * ss, cx - 65 * ss, cy + 205 * ss), fill=note)
d.ellipse((cx + 60 * ss, cy + 45 * ss, cx + 200 * ss, cy + 145 * ss), fill=note)
# 符干
d.rounded_rectangle((cx - 80 * ss, cy - 235 * ss, cx - 45 * ss, cy + 150 * ss), radius=12 * ss, fill=note)
d.rounded_rectangle((cx + 145 * ss, cy - 285 * ss, cx + 180 * ss, cy + 90 * ss), radius=12 * ss, fill=note)
# 连梁
d.polygon([
    (cx - 80 * ss, cy - 235 * ss),
    (cx + 180 * ss, cy - 285 * ss),
    (cx + 180 * ss, cy - 205 * ss),
    (cx - 80 * ss, cy - 155 * ss),
], fill=note)

icon = big.resize((S, S), Image.LANCZOS)
icon.save(ICON / "AppIcon.png")
print("icon:", ICON / "AppIcon.png")

# ---------- 示例封面 ----------
cover_specs = [
    ("cover1.png", ((18, 22, 48), (110, 38, 72)), "MIDNIGHT\nPLAYLIST", (255, 226, 180)),
    ("cover2.png", ((12, 58, 62), (36, 156, 132)), "OCEAN\nBREEZE", (220, 255, 245)),
    ("cover3.png", ((60, 24, 30), (196, 92, 42)), "GOLDEN\nHOUR", (255, 235, 200)),
]
for name, (c1, c2), text, tc in cover_specs:
    size = (600, 600)
    img = gradient(size, c1, c2, diagonal=True).convert("RGBA")
    # 柔和光斑
    glow = Image.new("RGBA", size, (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((300, 60, 620, 380), fill=(*tc, 70))
    gd.ellipse((-120, 300, 260, 680), fill=(*c2, 90))
    glow = glow.filter(ImageFilter.GaussianBlur(70))
    img = Image.alpha_composite(img, glow)
    d = ImageDraw.Draw(img)
    d.text((48, 430), text, font=font(58, bold=True), fill=(*tc, 255), spacing=8)
    d.text((52, 548), "LOCAL  MUSIC  PLAYER", font=font(18), fill=(*tc, 190))
    out = DEMO / name
    img.convert("RGB").save(out, quality=92)
    shutil.copyfile(out, PREVIEW_ASSETS / name)
    print("cover:", out)

# ---------- 示例音频（纯音，可直接播放测试） ----------
SR = 44100
tracks = [
    ("demo1.wav", 220.0, 14),
    ("demo2.wav", 277.18, 16),
    ("demo3.wav", 329.63, 13),
]
for name, freq, seconds in tracks:
    path = DEMO / name
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        frames = bytearray()
        for i in range(SR * seconds):
            t = i / SR
            env = min(1.0, t / 1.2) * min(1.0, (seconds - t) / 1.5)
            vib = 1 + 0.003 * math.sin(2 * math.pi * 4.5 * t)
            s = (
                math.sin(2 * math.pi * freq * vib * t) * 0.55
                + math.sin(2 * math.pi * freq * 2 * t) * 0.16
                + math.sin(2 * math.pi * freq * 3 * t) * 0.07
            ) * env
            frames += struct.pack("<h", int(max(-1, min(1, s)) * 26000))
        w.writeframes(bytes(frames))
    print("audio:", path)

# ---------- LRC 歌词 ----------
lyrics = [
    ("demo1.lrc", [
        (0.5, "♪ 深夜循环 · 本地播放演示"),
        (3.0, "把喜欢的音乐放进文件夹"),
        (6.0, "这里的每一首都属于你"),
        (9.0, "歌词会跟着时间轻轻亮起"),
        (12.0, "Local Music Player"),
    ]),
    ("demo2.lrc", [
        (0.5, "♪ Ocean Breeze"),
        (3.5, "海风掠过安静的午后"),
        (7.0, "耳机里是只属于你的节奏"),
        (10.5, "不依赖音乐库 也可以自由播放"),
        (14.0, "Enjoy the music"),
    ]),
    ("demo3.lrc", [
        (0.5, "♪ Golden Hour"),
        (3.0, "落日把房间染成橘色"),
        (6.5, "音符在光影里慢慢浮现"),
        (10.0, "这一刻 只听喜欢的歌"),
    ]),
]
for name, lines in lyrics:
    out = DEMO / name
    with open(out, "w", encoding="utf-8") as f:
        f.write("[ar:本地音乐]\n[al:Demo]\n[ti:Demo]\n[by:LocalMusicPlayer]\n")
        for t, text in lines:
            m = int(t // 60)
            s = t % 60
            f.write(f"[{m:02d}:{s:05.2f}]{text}\n")
    print("lrc:", out)

print("DONE")
