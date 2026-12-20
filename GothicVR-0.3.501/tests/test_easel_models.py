"""Check the model profiles and project both foam ends onto a canvas."""
import math
import re
from pathlib import Path

root = Path(__file__).resolve().parents[1] / "native/GothicVRBridge/Script"
src = (root / "GothicVRPaintTools.as").read_text(encoding="utf-8-sig")
art = (root / "GothicVREaselArt.as").read_text(encoding="utf-8-sig")


def rings(name):
    rows = re.findall(rf"\b{name}\.Ring\(([^,]+),([^,]+),([^,]+),", src)
    points = [(float(x), float(y), float(z)) for x, y, z in rows]
    assert len(points) >= 5
    assert all(a[0] < b[0] for a, b in zip(points, points[1:]))
    return points


wood, metal, hair, wet = map(rings, ("Wood", "Metal", "Hair", "Wet"))
assert wood[-1][0] > metal[0][0] and metal[-1][0] > hair[0][0]
assert hair[-1] == wet[0] and wet[-1][0] == 12
assert max(h[2] for h in hair) > 1.25  # more than twice the old 0.625 cm radius
assert max(h[1] for h in hair) > 1.7
assert "WetRGB=BrushRGB" in art and "Art.Pigment(Art.WetRGB)" in src
assert "Handle.SetVisibility(Round)" in art and "Round=Choice==0 || Choice==2" in art
assert "Sponge.SetVisibility(Choice==3)" in art
assert "if(Choice==3 && !IsValid(Sponge))" in art and "if(Choice==1 && !IsValid(WideBrush))" in art
assert "Model.SetCollisionEnabled(ECollisionEnabled::NoCollision)" in art
assert art.count("WideBrush=nullptr;Sponge=nullptr;") == 2
assert "SpongeContact(Sponge,Outward,Erasing)" in art
radius = float(re.search(r"double PadRadius\(\)\{return ([\d.]+);", src)[1])
half_length = float(re.search(r"double PadCentre\(\)\{return ([\d.]+)-PadRadius", src)[1])
assert (radius, half_length) == (2.45, 8)
centre = half_length - radius
for side in (-1, 1):
    for angle in range(79):
        x = side * math.cos(math.radians(angle))
        y = math.sin(math.radians(angle))
        assert abs(x) > .20
        end = -centre if x > 0 else centre
        hit = (end - x * radius, -y * radius)
        analytic = hit[0] * x + hit[1] * y
        nearest = min((end - side * radius * math.sin(i * math.pi / 16)) * x
                      - radius * math.cos(i * math.pi / 16) * y for i in range(9))
        assert 0 <= nearest - analytic + 1e-8 < .012
assert "Math::Abs(Facing)<.20" in art and "Erasing=Facing>0" in art
print("PASS: brush rim, tuft and wet tip, both foam ends at 158 angles, hidden handle and lifetime")
