from pathlib import Path
import re
from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
s = (root/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
native = root/'native/GothicVRBridge/Script'
runtime = (native/'GothicVRRuntime.as').read_text(encoding='utf-8')
abilities = (native/'GothicVRSpellProjectiles.as').read_text(encoding='utf-8')
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute("Core={}; UEVR_Matrix4x4f={new=function() return {} end}")
lua.execute(s[s.index('function Core.chain_view_limits'):s.index('function pickup.magic_pose')])
lua.execute("""
local vr={get_ue_projection_matrix=function(eye,p)
 p[0]={eye==0 and 1.1 or 1.25,0,0,0};p[1]={0,1,0,0};p[2]={.1,.05,0,1}
end}
local x,y=Core.chain_view_limits(vr);assert(math.abs(x-.72)<.00001 and math.abs(y-.95)<.00001)
""")
# Execute the shipped first-link gates for both concrete item spells with an unrelated
# stick lock, invalid targets and a target that disappears before release.
def method(body, name):
    return re.search(r'\b'+name+r'\([^{}]*?\)(?: const)?\s*\{\s*(.*?)\n    \}',body,re.S).group(1)
for name,var in [('UGA_CastSpell_ChainLightning','VRFirstLink'),('UGA_CastSpell_Scroll_ChainLightning','VRScrollFirstLink')]:
    body=abilities.split('class '+name+'_GothicVR : '+name,1)[1].split('\n}',1)[0]
    for fn,params in [('GetFocusedTarget_Scriptable','AvatarActor'),('CanLaunchSpellAbilityServer_Scriptable',''),('GetTargetEventData_Scriptable','Actor')]:
        expr=method(body,fn)
        assert not re.search(r"\bauto\s+Target\s*=", expr), "local shadows native GetTarget accessor"
        expr=expr.replace('auto ','local ').replace('UGothicVRInventoryBridge.GetDefaultObject()', 'bridge')
        expr=expr.replace('Super::','stock.').replace('nullable','nil').replace('nullptr','nil')
        expr=expr.replace('GothicVRChainSight::','sight.')
        expr=expr.replace('Bridge.VRChainCasts += 1','Bridge.VRChainCasts = Bridge.VRChainCasts + 1')
        expr=expr.replace('!=','~=').replace('||',' or ').replace('&&',' and ').replace('!','not ')
        expr=re.sub(r'if\s*\((.*?)\)\s*(return [^;]+;|ActivateTarget\(\w+\);)',r'if (\1) then \2 end',expr,flags=re.S)
        lua.execute('function '+fn+'('+params+')\n'+expr+'\nend')
    lua.execute("""
local owner={GetWorld=function()return 1 end,GetActorLocation=function()return 0 end}
local function target(d)
 return {GetWorld=owner.GetWorld,GetPathName=function()return 'selected' end,GetActorLocation=function()return {Distance=function()return d end} end}
end
local front=target(700);local stick=target(500)
local active=true;local allowed=true
bridge={HasVRChainView=function(a)return active and a==owner end,VRChainTarget=front,VRChainCasts=0}
sight={AtRelease=function(b,o,t,r)return t~=nil and not t.occluded and t.GetActorLocation().Distance()<=r end}
stock={GetFocusedTarget_Scriptable=function()return stick end,CanLaunchSpellAbilityServer_Scriptable=function()return 'stock' end,
 GetTargetEventData_Scriptable=function(actor)return actor end}
IsValid=function(a)return a~=nil end;GetAvatarActorFromActorInfo=function()return owner end
GetTraceRangeFromConfig_Scriptable=function()return 1500 end;IsTargetValid_Script=function()return allowed end
GetTarget=function()return stick end;ActivateTarget=function(a) activated=a end
assert(GetFocusedTarget_Scriptable(owner)==front and CanLaunchSpellAbilityServer_Scriptable() and activated==front)
bridge.VRChainTarget=stick;assert(GetTargetEventData_Scriptable(stick)==front)
bridge.VRChainTarget=target(1600);assert(not CanLaunchSpellAbilityServer_Scriptable())
front.occluded=true;bridge.VRChainTarget=front;assert(not CanLaunchSpellAbilityServer_Scriptable());front.occluded=false
bridge.VRChainTarget=nil;assert(not CanLaunchSpellAbilityServer_Scriptable())
bridge.VRChainTarget=front;allowed=false;assert(not CanLaunchSpellAbilityServer_Scriptable())
active=false;assert(CanLaunchSpellAbilityServer_Scriptable()=='stock' and GetFocusedTarget_Scriptable(owner)==stick)
""")
sample=runtime[runtime.index('void SampleVRChainFocus('):runtime.index('void SuspendOwner()')]
assert all(x in sample for x in ('FindActorsOfClassInRadius2D','GetTraceRangeFromConfig_Scriptable','GothicVRChainSight::Rank',
    'GothicVRChainSight::Visible','!Spell.IsTargetValid_Script(Hero, NPC)'))
assert 'ETraceTypeQuery::Visibility' in abilities and 'Hit.GetActor() == NPC' in abilities
rank=method(abilities,'Rank')
rank=re.sub(r'\b(FVector|float) ', 'local ',rank).replace('Math::Abs','math.abs').replace('||',' or ')
rank=rank.replace('0.1f','0.1').replace('-1.0f','-1.0')
rank=re.sub(r'if \((.*?)\) return -1.0;',r'if (\1) then return -1.0 end',rank,flags=re.S)
for fn in ('DotProduct','CrossProduct','Size'):
    rank=rank.replace('.'+fn+'(',':'+fn+'(')
lua.execute('function rank(Bridge,Point,Range) '+rank+' end')
lua.execute("""
local mt={};mt.__index=mt
local function v(x,y,z)return setmetatable({x=x,y=y,z=z},mt)end
mt.__sub=function(a,b)return v(a.x-b.x,a.y-b.y,a.z-b.z)end
mt.DotProduct=function(a,b)return a.x*b.x+a.y*b.y+a.z*b.z end
mt.Size=function(a)return math.sqrt(a:DotProduct(a))end
mt.CrossProduct=function(a,b)return v(a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x)end
local b={VRChainEye=v(0,0,130),VRChainForward=v(1,0,0),VRChainRight=v(0,1,0),VRChainHalfX=.8,VRChainHalfY=.65}
assert(rank(b,v(1000,0,130),1500)>rank(b,v(100,10,130),1500))
for _,p in ipairs({v(-100,0,130),v(100,90,130),v(100,0,200),v(1600,0,130)}) do assert(rank(b,p,1500)<0) end
""")
assert 'UGA_Spell_ChainLightning_GothicVR' not in abilities
print('PASS: HMD limits, two concrete first-link abilities, stick-free selection, blocked/out-of-range/no target and stock fallback')
