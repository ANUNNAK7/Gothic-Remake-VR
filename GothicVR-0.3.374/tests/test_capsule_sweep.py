"""Closest-point reference for limb contacts; optional paired local CPU benchmark."""
import math
import random
import statistics
import sys
import time
from pathlib import Path

from lupa import LuaRuntime

build = Path(__file__).resolve().parents[1]
lua = LuaRuntime(unpack_returned_tuples=True)


def load_solver(root):
    source = (root / 'scripts' / 'gothic_vr.lua').read_text(encoding='utf-8')
    return lua.execute(source).capsule_sweep


def vec(p):
    return lua.table_from(dict(zip(('x', 'y', 'z'), p)))


def closest(a, b, c, d, t):
    ray = tuple(a[i] - c[i] + (b[i] - a[i]) * t for i in range(3))
    axis = tuple(d[i] - c[i] for i in range(3))
    length2 = sum(x*x for x in axis)
    u = max(0, min(1, sum(x*y for x, y in zip(ray, axis)) / length2)) if length2 else 0
    normal = tuple(x - u*y for x, y in zip(ray, axis))
    return math.hypot(*normal), normal, u


def first_contact(a, b, c, d, radius, limit):
    # Distance to a convex segment is convex along the sweep. Locate its minimum
    # independently of the production quadratic solver, then bisect the entry.
    def gap(t):
        return closest(a, b, c, d, t)[0] - radius
    if gap(0) <= 0:
        return 0
    lo, hi = 0.0, limit
    for _ in range(48):
        left = (2*lo+hi)/3
        right = (lo+2*hi)/3
        if gap(left) <= gap(right):
            hi = right
        else:
            lo = left
    upper = min((lo, hi, limit), key=gap)
    if gap(upper) > 0:
        return None
    lo, hi = 0.0, upper
    for _ in range(40):
        mid = (lo+hi)/2
        if gap(mid) <= 0:
            hi = mid
        else:
            lo = mid
    return hi


solver = load_solver(build)
rng = random.Random(238)
cases = []
for i in range(2048):
    # Local centimetres at Gothic world coordinates. Mix sweeps near the mesh,
    # fast blade sweeps, broad-phase misses, limits from earlier world hits.
    origin = (112730, -89083, -4813)
    c = tuple(o+rng.uniform(-30,30) for o in origin)
    d = tuple(x+rng.uniform(-32,32) for x in c) if i % 17 else c
    a = tuple(x+rng.uniform(-36,36) for x in c)
    width = (6, 22, 85)[i % 3]
    b = tuple(x+rng.uniform(-width,width) for x in a) if i % 37 else a
    radius = rng.uniform(2,18)
    limit = rng.choice((1, 1, .75, .2, 0))
    case = [vec(p) for p in (a,b,c,d)]+[radius,limit]
    cases.append(lua.table_from(case))
    expected = first_contact(a,b,c,d,radius,limit)
    result = solver(*case)
    if expected is None:
        assert result is None, (i,result)
        continue
    t,n,u = result
    assert abs(t-expected) < 1e-7, (i,t,expected)
    distance,normal,projected = closest(a,b,c,d,t)
    assert abs(u-projected) < 1e-7
    for axis,value in zip(('x','y','z'), normal):
        assert abs(n[axis]-value/max(distance,.001)) < 1e-7


for a,b,c,d,r,limit,expected in (
    ((-9,1,1),(6,1,1),(0,0,0),(0,0,2),1,1,.6),        # side tangent
    ((0,1,-9),(0,1,6),(0,0,0),(0,0,0),1,1,.6),          # sphere tangent
    ((0,0,-15),(0,0,5),(0,0,0),(0,0,8),5,.5,.5),       # exact limit, end cap
    ((-1000,0,3),(900,0,3),(0,0,0),(0,0,6),1,1,999/1900),
    ((9,0,3),(1,0,3),(0,0,0),(0,0,6),1,1,1),           # exact end, side
):
    assert abs(solver(vec(a),vec(b),vec(c),vec(d),r,limit)[0]-expected) < 1e-8
print('PASS: 2048 seeded capsule sweeps against convex-distance reference, cap/side tangencies and clipped endpoints')

if '--bench' in sys.argv:
    parent = Path(sys.argv[sys.argv.index('--bench')+1])
    old = load_solver(parent)
    corpus = lua.table_from(cases)
    run = lua.eval('''function(fn,cases)
        local hits=0
        for repeat_count=1,8 do
            for _,c in ipairs(cases) do
                if fn(c[1],c[2],c[3],c[4],c[5],c[6]) then hits=hits+1 end
            end
        end
        return hits
    end''')
    run(old,corpus);run(solver,corpus)
    timings = {'old': [], 'new': []}
    counts = {}
    for i in range(7):
        pairs = [('old',old), ('new',solver)]
        for name,func in pairs[::1 if i%2==0 else -1]:
            start = time.perf_counter_ns()
            counts[name] = run(func,corpus)
            timings[name].append((time.perf_counter_ns()-start)/1e6)
    for name,t in timings.items():
        print(f'{name}: 16384 calls, {counts[name]} hits, median {statistics.median(t):.2f} ms, range {min(t):.2f}..{max(t):.2f} ms')
