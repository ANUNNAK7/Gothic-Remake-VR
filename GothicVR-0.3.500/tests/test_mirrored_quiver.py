from pathlib import Path
from lupa import LuaRuntime

source = (Path(__file__).resolve().parents[1] / 'scripts/gothic_vr.lua').read_text(encoding='utf8')
lua = LuaRuntime()
lua.globals().Core = lua.execute(source)
lua.execute("""
rig={anchors={}}; state={ticks=3}; pickup={}
function live(x) return type(x)=='table' end
head={X=901,Y=-801,Z=700}
stable_body={ready=true,tracker={K2_GetComponentLocation=function() return head end}}
obj={GetSocketLocation=function(_,bone) assert(bone=='left_wrist');return lpos end}
""")
# Use the same left-hand constructor as update_rig. The 266 regression
# disappears in fixtures that manually supply a hand model for both hands.
init = next(line for line in source.splitlines() if 'rig.hand_driver={' in line)
lua.execute(init)
lua.execute("""
assert(rig.hand_driver.obj==obj)
rig.hand_driver.wrist='left_wrist';rig.right_driver={obj={},wrist='right_wrist'}
rig.anchors[obj]={K2_GetComponentLocation=function()return lpos end}
rig.anchors[rig.right_driver.obj]={K2_GetComponentLocation=function()return rpos end}
""")
lua.execute(source[source.index('function pickup.at_quiver('):source.index('function pickup.bow_aim_point(')])
lua.execute(source[source.index('function pickup.has_quiver_bolt('):source.index('function pickup.clear_crossbow(')])
lua.execute("""
for _,yaw in ipairs({0,90,-90,174}) do
    stable_body.body_yaw=yaw
    local a=math.rad(yaw)
    local function place(f,r,z)
        return {X=head.X+f*math.cos(a)-r*math.sin(a),Y=head.Y+f*math.sin(a)+r*math.cos(a),Z=head.Z+z}
    end
    for _,sample in ipairs({{-54,54,-31,true},{7,5,27,true},{-46,-18,30,true},
        {-35,24,4,true},{9,21,0,false},{-56,10,0,false},{-35,56,0,false},{-30,33,-34,false}}) do
        rpos=place(sample[1],sample[2],sample[3]); lpos=place(sample[1],-sample[2],sample[3])
        assert(pickup.at_quiver(rig.right_driver,'r')==sample[4])
        assert(pickup.at_quiver(rig.hand_driver,'l')==sample[4])
    end
end
rig.anchors[obj]=nil;stable_body.body_yaw=0;lpos={X=head.X-15,Y=head.Y-15,Z=head.Z+5}
assert(pickup.at_quiver(rig.hand_driver,'l')) -- wrist fallback against the real left-hand mesh
local ammo={};local hero={};local count=2;local notched=false;local reloading=false
uevr={api={find_uobject=function(_,path) assert(path:find('ItAm_Bolt',1,true));return ammo end}}
pickup.consume_count=function(p,def) assert(p==hero and def==ammo);return count end
local function native(read,name)
    return {get_class=function() return {find_function=function(_,n) return n==name end} end,[name]=read}
end
local component=native(function()return reloading end,'IsNotchingArrowOntoBow')
local visual=native(function()return notched end,'HasArrowNotched')
pickup.crossbow_component=function(p) assert(p==hero and count==0);return component,visual end
assert(pickup.has_quiver_bolt(hero));count=0;assert(not pickup.has_quiver_bolt(hero))
notched=true;assert(pickup.has_quiver_bolt(hero));notched=false;reloading=true;assert(pickup.has_quiver_bolt(hero))
assert(not pickup.has_quiver_bolt(hero,true)) -- the native bolt still tracked for the previous shot is not spare ammunition
""")
print("PASS: constructed left driver, mirrored bow boundaries at four headings, wrist fallback, inventory and last loaded bolt")
