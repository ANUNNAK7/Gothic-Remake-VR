"""Verify the query transform against the placed tree's independent cooked world bounds."""
from pathlib import Path
import math
import re

root = Path(__file__).resolve().parents[1]
script = (root / "native/GothicVRBridge/Script/GothicVRWood.as").read_text(encoding="utf-8")
tree = script.split("void CacheYardTree(", 1)[1].split("bool SweepProps(", 1)[0]
def arguments(pattern):
    return tuple(float(value) for value in re.search(pattern, tree)[1].split(","))

translation = arguments(r"RebaseZeroOriginOntoLocal\(FVector\(([^)]+)")
quat = arguments(r"FTransform Pose\(FQuat\(([^)]+)")
scale = arguments(r"FQuat\([^)]+\),Root,\s*FVector\(([^)]+)")
assert abs(sum(n*n for n in quat) - 1) < 1e-8

def cross(a, b):
    return tuple(a[(i+1)%3]*b[(i+2)%3] - a[(i+2)%3]*b[(i+1)%3] for i in range(3))

local_center = (-6.160343, 21.631194, 311.211701)
v = tuple(s*c for s,c in zip(scale, local_center))
t = cross(quat[:3], v)
u = cross(quat[:3], t)
world_center = tuple(translation[i]+v[i]+2*(quat[3]*t[i]+u[i]) for i in range(3))
assert math.dist(world_center, (116770.936794,-101803.852235,-3798.711857)) < .01
assert 'Temperate/Flora/SM_DeadTree_01.SM_DeadTree_01' in tree
assert 'Ref.Get()' in tree and 'n"MainMap"' in tree and 'ReleaseYardTree(); return;' in tree
assert 'SetCollisionResponseToAllChannels(ECollisionResponse::ECR_Ignore)' in tree
assert 'CacheProp(YardTree,-1,Pose,Asset.GetBoundingBox(),Eye,Runtime)' in tree
assert 'CacheYardTree(Hero,Eye,Runtime)' in script
print("PASS: Old Camp yard cooked tree, world bounds, map scope and private mesh query")
