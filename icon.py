# Lamp icon for the app and notifications
from pathlib import Path

res = Path("android/app/src/main/res/drawable")
res.mkdir(parents=True, exist_ok=True)

ring = "M46,26 a8,8 0 1,1 16,0"
shapes = [
    "M36,38 L48,26 H60 L72,38 Z",
    "M37,40 H42 L46,76 H41 Z",
    "M66,40 H71 L67,76 H62 Z",
    "M54,45 C62,55 64,60 62,65 C60,72 48,72 46,65 C44,60 46,55 54,45 Z",
    "M38,78 H70 L66,87 H42 Z",
]

def vector(size, color, background):
    out = ['<vector xmlns:android="http://schemas.android.com/apk/res/android"',
           f' android:width="{size}dp" android:height="{size}dp"',
           ' android:viewportWidth="108" android:viewportHeight="108">']
    if background:
        out.append(f'<path android:fillColor="{background}" android:pathData="M0,0 H108 V108 H0 Z"/>')
    out.append(f'<path android:strokeColor="{color}" android:strokeWidth="4" android:pathData="{ring}"/>')
    for d in shapes:
        out.append(f'<path android:fillColor="{color}" android:pathData="{d}"/>')
    out.append('</vector>')
    return "\n".join(out)

(res / "ic_lamp.xml").write_text(vector(48, "#FFD36B", "#0F4C4A"), encoding="utf-8")
(res / "ic_stat_lamp.xml").write_text(vector(24, "#FFFFFF", None), encoding="utf-8")

def patch(path, old, new):
    p = Path(path)
    text = p.read_text(encoding="utf-8")
    assert old in text, f"not found in {path}: {old}"
    p.write_text(text.replace(old, new), encoding="utf-8")

patch("android/app/src/main/AndroidManifest.xml", "@mipmap/ic_launcher", "@drawable/ic_lamp")
patch("lib/main.dart", "'@mipmap/ic_launcher'", "'ic_stat_lamp'")
