from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l=LuaRuntime();l.globals().Core=l.execute(s)
l.execute('''
local n={x=1,y=0,z=0}
assert(Core.weapon_glide({x=-.1,y=4,z=0},n)==1)
assert(Core.weapon_glide({x=-4,y=.1,z=0},n)==0)
assert(Core.weapon_glide({x=4,y=0,z=0},n)==1)
local mid=Core.weapon_glide({x=-1.732,y=1,z=0},n);assert(mid>0 and mid<1)
local a,b={x=0,y=0,z=0},{x=0,y=0,z=20}
local t,n=Core.capsule_sweep({x=12,y=0,z=10},{x=0,y=0,z=10},a,b,4,1)
assert(math.abs(t-2/3)<.003 and n.x>.99)
assert(Core.capsule_sweep({x=12,y=0,z=10},{x=6,y=0,z=10},a,b,4,1)==nil)
assert(Core.capsule_sweep({x=12,y=0,z=10},{x=0,y=0,z=10},a,b,4,.5)==nil)
assert(Core.blade_clearance({{x=-2,y=0,z=0},{x=2,y=0,z=10}},{x=0,y=0,z=0},{x=1,y=0,z=0},1.3)==3.3)
''')
# Execute actual mesh-first routing; a capsule overlap cannot override a mesh miss.
l.execute('''
pickup={};state={ticks=1};live=function(x)return type(x)=='table'end
engine_vec=function(x,y,z)return {X=x,Y=y,Z=z}end
diagnostic_vec=function(v)return {x=v.X,y=v.Y,z=v.Z}end
uevr={api={find_uobject=function()return {}end}};StructObject={new=function()return {}end}
json={dump_file=function()end};found=false;queries=0
mesh={get_class=function()return {find_function=function()return {}end}end}
function mesh:K2_SphereTraceComponent(a,b,r,complex,show,persist,loc,n,bone,hit)
 queries=queries+1;assert(complex and r==3) -- 2 cm probe plus 1 cm clothing clearance
 hit.Time=.9;hit.Normal={X=1,Y=0,Z=0};hit.ImpactPoint={X=1,Y=0,Z=10};return found
end
body={actor={get_full_name=function()return 'NPC'end},mesh=mesh,parts={{'a','b',4}}}
pickup.body_socket=function(_,name)return name=='a' and {x=0,y=0,z=0} or {x=0,y=0,z=20}end
''')
l.execute(s[s.index('function pickup.body_in_sweep('):s.index('function pickup.pull(')])
l.execute('''
local a,b={x=12,y=0,z=10},{x=0,y=0,z=10}
assert(pickup.body_hit({body},a,b,1,2)==nil and queries==1)
found=true;local hit,t=pickup.body_hit({body},a,b,1,2);assert(hit.exact and t==.9)
body.trace_supported=false;hit,t=pickup.body_hit({body},a,b,1,2);assert(hit and not hit.exact and t>.49 and t<.51)
body.nonhuman=true;body.trace_supported=true
body.actor.GetActorBounds=function(_,flag,c,e)c.X=40;c.Y=0;c.Z=10;e.X=45;e.Y=8;e.Z=12 end
local simple,complex=0,0
function mesh:K2_SphereTraceComponent(a,b,r,iscomplex,show,persist,loc,n,bone,hit)
 if iscomplex then complex=complex+1;return false end
 simple=simple+1;hit.Time=.5;hit.Normal={X=1,Y=0,Z=0};hit.ImpactPoint={X=43,Y=0,Z=10}
 hit.BoneName={to_string=function()return 'tail_04'end};return b.X<=44
end
local tip,tail={x=55,y=0,z=10},{x=30,y=0,z=10}
hit,t=pickup.body_hit({body},tip,tail,1,2,false,true)
assert(hit and hit.exact and hit.bone:to_string()=='tail_04' and t==.5 and simple==1 and complex==1)
assert(not pickup.body_hit({body},tip,tail,.1,2,false,true)) -- blocker before tail
assert(not pickup.body_hit({body},{x=200,y=0,z=10},{x=160,y=0,z=10},1,2,false,true) and simple==2)
''')
print('PASS: angle response, surface clearance, capsule sweep and mesh-first NPC routing')
