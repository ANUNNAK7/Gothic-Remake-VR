"""Exercise the actual Lua dispatch using the component that the renderer copies."""
from pathlib import Path
from lupa import LuaRuntime

version=Path(__file__).resolve().parents[1]
src=(version/"scripts/gothic_vr.lua").read_text(encoding="utf8")
start=src.index("local function curl_fingers(")
prefix=src[start:src.index("    local km=driver.finger_math",start)]
vm=LuaRuntime()
vm.execute("""
    Core={book_palm_fingers={}}
    state={}
    calls=0
    visible={}
    driver={}
    bridge={ApplyVRSupportPalm=function(s, target)
        assert(target==visible);calls=calls+1;return true
    end}
    uevr={api={find_uobject=function()return {get_class_default_object=function()return bridge end}end}}
    function live(c)return c~=nil end
    function bone_named(c,n)assert(c==visible);return n end
""" + prefix + """
    return 'ordinary'
    end
    function run(side)return curl_fingers(visible,driver,{},side)end
""")
vm.execute("""
    assert(run('l')=='ordinary')
    state.item_grip_l=Core.book_palm_fingers
    run('l');run('l');assert(run('r')=='ordinary' and calls==2)
    assert(driver.palm_index=='index_01_l' and driver.palm_pinky=='pinky_01_l')
    state.item_grip_l=nil;state.paint_hand_pose=true
    run('l');assert(run('r')=='ordinary' and calls==3)
    state.paint_hand_pose=false
    assert(run('l')=='ordinary')
""")
assert "cfg.live_pose or book_pose or driver.book_pose_last" in src
assert "copy_hand_pose(rig.clone,driver,driver.source)" in src
print("PASS: visible left clone receives book and palette poses on successive frames; right and free hands retain input")
