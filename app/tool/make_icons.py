#!/usr/bin/env python3
"""توليد أيقونات أندرويد من assets/images/icon.png.

شغّله من مجلد app/ بعد ما يتولد android/ (يعمل تلقائياً في GitHub Actions):
    python3 tool/make_icons.py
"""
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "images" / "icon.png"
RES = ROOT / "android" / "app" / "src" / "main" / "res"
BG_COLOR = "#2B1B5A"  # خلفية الأيقونة التكيفية (بنفسجي اللعبة)

LEGACY = {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}
FOREGROUND = {
    "mipmap-mdpi": 108,
    "mipmap-hdpi": 162,
    "mipmap-xhdpi": 216,
    "mipmap-xxhdpi": 324,
    "mipmap-xxxhdpi": 432,
}


def load_source() -> Image.Image:
    if SRC.exists():
        try:
            im = Image.open(SRC).convert("RGBA")
            w, h = im.size
            side = min(w, h)
            return im.crop(((w - side) // 2, (h - side) // 2, (w + side) // 2, (h + side) // 2))
        except Exception as exc:  # noqa: BLE001
            print("icon.png not usable, drawing fallback:", exc)
    canvas = Image.new("RGBA", (512, 512), (43, 27, 90, 255))
    draw = ImageDraw.Draw(canvas)
    colors = [(91, 214, 168, 255), (255, 200, 87, 255), (94, 78, 150, 255)]
    for i, color in enumerate(colors):
        x = 96 + i * 112
        draw.rounded_rectangle((x, 200, x + 88, 312), radius=16, fill=color)
    return canvas


def main() -> None:
    src = load_source()
    for folder, size in LEGACY.items():
        out_dir = RES / folder
        out_dir.mkdir(parents=True, exist_ok=True)
        icon = src.resize((size, size), Image.LANCZOS)
        icon.save(out_dir / "ic_launcher.png", "PNG", optimize=True)
        mask = Image.new("L", (size, size), 0)
        ImageDraw.Draw(mask).ellipse((0, 0, size - 1, size - 1), fill=255)
        round_icon = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        round_icon.paste(icon, (0, 0), mask)
        round_icon.save(out_dir / "ic_launcher_round.png", "PNG", optimize=True)
        print("wrote", out_dir / "ic_launcher.png")

    for folder, size in FOREGROUND.items():
        out_dir = RES / folder
        out_dir.mkdir(parents=True, exist_ok=True)
        canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        inner = int(size * 0.70)
        icon = src.resize((inner, inner), Image.LANCZOS)
        canvas.alpha_composite(icon, ((size - inner) // 2, (size - inner) // 2))
        canvas.save(out_dir / "ic_launcher_foreground.png", "PNG", optimize=True)

    anydpi = RES / "mipmap-anydpi-v26"
    anydpi.mkdir(parents=True, exist_ok=True)
    (anydpi / "ic_launcher.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@color/ic_launcher_background"/>\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
        "</adaptive-icon>\n",
        encoding="utf-8",
    )
    values = RES / "values"
    values.mkdir(parents=True, exist_ok=True)
    (values / "colors.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        "<resources>\n"
        f'    <color name="ic_launcher_background">{BG_COLOR}</color>\n'
        "</resources>\n",
        encoding="utf-8",
    )
    print("adaptive icon written")


if __name__ == "__main__":
    main()
