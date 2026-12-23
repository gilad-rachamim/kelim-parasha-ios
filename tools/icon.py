"""אייקון: שני נרות שבת על יין. שימוש: python -I tools/icon.py"""
from pathlib import Path
from PIL import Image, ImageDraw
S = 4
W = 1024 * S
im = Image.new("RGB", (W, W), (109, 31, 54))
d = ImageDraw.Draw(im)
def box(x0, y0, x1, y1, r, c):
    d.rounded_rectangle([x0*S, y0*S, x1*S, y1*S], r*S, fill=c)
def oval(cx, cy, rx, ry, c):
    d.ellipse([(cx-rx)*S, (cy-ry)*S, (cx+rx)*S, (cy+ry)*S], fill=c)
def flame(cx, top, c, w, h):
    d.polygon([(cx*S, top*S), ((cx+w*.86)*S, (top+h*.62)*S), ((cx-w*.86)*S, (top+h*.62)*S)], fill=c)
    oval(cx, top+h*.68, w, h*.32, c)
# שולחן
box(96, 830, 928, 884, 27, (224, 165, 44))
for cx, top in ((362, 420), (662, 420)):
    box(cx-52, top, cx+52, 752, 22, (251, 243, 228))
    box(cx-7, top-34, cx+7, top+8, 7, (60, 20, 30))
    flame(cx, 150, (255, 181, 46), 76, 236)
    flame(cx, 232, (255, 236, 170), 36, 136)
    box(cx-92, 740, cx+92, 790, 24, (224, 165, 44))
    box(cx-34, 786, cx+34, 836, 10, (224, 165, 44))
im.resize((1024, 1024), Image.LANCZOS).save(Path(__file__).resolve().parent.parent / "Assets.xcassets/AppIcon.appiconset/icon.png")
