"""A/B the real draw-input and final HUD pose reads; synthetic bridge, never a headset FPS claim."""
from pathlib import Path
from statistics import median
from time import perf_counter

from lupa import LuaRuntime


root = Path(__file__).resolve().parents[1]


def scenario(folder, fps):
    source = (folder / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.globals().Core = lua.execute(source)
    lua.globals().bridge_boundary = lambda: None
    setup = """
    cfg={enabled=true};state={hmd_active=true,ticks=0,advanced_ui=true};dialogue_input={};wheel={}
    local tally={reads=0,indices=0,objects=0,ids=0}
    local function object() tally.objects=tally.objects+1;bridge_boundary();return {} end
    UEVR_Vector3f={new=object};UEVR_Quaternionf={new=object}
    function live(x) return type(x)=='table' end
    local def={get_full_name=function() tally.ids=tally.ids+1;bridge_boundary();return 'ItRw_Bow_Long_04' end}
    local carry={GetEquippedItemDefinition=function() return def end}
    pawn={GetCarryComponent=function()return carry end}
    pickup={bow={carried=true,active=true,down=true,trigger_latch=true,start=.14,quiver_pawn=pawn,quiver_item='itrw_bow_long_04'}}
    function pickup.end_bow() error('unexpected cancellation') end
    local function index(n) tally.indices=tally.indices+1;bridge_boundary();return n end
    vr={get_left_controller_index=function()return index(1)end,get_right_controller_index=function()return index(2)end,
        get_hmd_index=function()return index(0)end,
        get_pose=function(i,p,q)
            tally.reads=tally.reads+1;bridge_boundary()
            p.x=i==2 and (.46+.11*math.sin(state.ticks*.01)) or 0;p.y=i*.01;p.z=i*.02
            q.x,q.y,q.z,q.w=0,0,0,1
        end}
    """
    pose = source[source.index("local function pose("):source.index("function pickup.bow_performance(")]
    bow = source[source.index("function pickup.bow_tick("):source.index("    pickup.bow_projectile(dt)", source.index("function pickup.bow_tick("))]
    final = source.split("state.message=state.message..'; '..state.magic_native_status end", 1)[1].split("        if head and left and right then", 1)[0]
    run = lua.execute(setup + pose + bow + 'return fire\nend\n' + """
    return function(frames,fps)
        local checksum=0
        for i=1,frames do
            state.ticks=i;state.bow_trigger=i~=frames
            local fired=pickup.bow_tick(pawn,{},1/fps)
            assert(fired==(i==frames))
    """ + final + """
            checksum=checksum+right.x+left.y+head.z
        end
        return checksum,tally.reads,tally.indices,tally.objects,tally.ids
    end
    """)
    started = perf_counter()
    result = run(1800, fps)
    return result, (perf_counter()-started)*1000


previous = root.parent / "GothicVR-0.3.251"
for hz in (24,45,90):
    latest, current_ms = scenario(root, hz)
    assert latest[1:] == (5400,5400,6,1), latest
    if previous.is_dir():
        baseline, old_ms = scenario(previous,hz)
        assert baseline[1:] == (9000,9000,18000,1800), baseline
        assert abs(latest[0]-baseline[0]) < 1e-8
        # Across repeated fresh sessions, do not require any wall-time ratio in CI.
        current = [current_ms]; old = [old_ms]
        for _ in range(4):
            old.append(scenario(previous,hz)[1]);current.append(scenario(root,hz)[1])
        print(f"{hz} Hz mock, 1800 frames, median 5 runs: {median(old):.2f} -> {median(current):.2f} ms; "
              f"pose/index/wrappers/item-name {baseline[1:]} -> {latest[1:]}")

lua = LuaRuntime()
lua.globals().Core = lua.execute((root/'scripts/gothic_vr.lua').read_text(encoding='utf-8'))
source = (root/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
block = source.split('local measure_hands=', 1)[1].split('        if head and left and right then', 1)[0]
sample = lua.execute("""
    return function(settings, diagnostics)
        local state={advanced_ui=settings,verbose_diagnostics=diagnostics}
        local reads=0
        local function pose() reads=reads+1;return {} end
        local measure_hands=""" + block + """
        return reads
    end
""")
assert sample(False, False) == 0
assert sample(True, False) == sample(False, True) == 3
lua.execute("""
local cache={};local t={new=function() return {} end};local id=2;local tracked=true
local v={get_right_controller_index=function()return id end,get_pose=function(_,p)
    if tracked then p.x,p.y,p.z=id,0,0 end
end}
local function step(frame) return Core.tracking_position(cache,'r',frame,v,t,t) end
assert(step(1).x==2)
tracked=false;assert(step(2)==nil and step(2)==nil)
tracked=true;id=-1;assert(step(3)==nil)
id=8;assert(step(4).x==8)
""")
print("PASS: frame freshness, tracking loss/reconnect, release, draw trajectory and repeated reads")
