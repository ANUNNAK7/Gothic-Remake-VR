from pathlib import Path
import re
from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
main = (root/'scripts/gothic_vr.lua').read_text(encoding='utf8')
guard = (root/'native/GothicVRBridge/Script/GothicVRGuard.as').read_text(encoding='utf8')
lua = LuaRuntime()
lua.execute("pickup={l={},r={},runtime_pawn={}};live=function(o)return o~=nil end;engine_vec=function(x,y,z)return{x=x,y=y,z=z}end")
lua.execute(main[main.index('function pickup.forearm_guard('):main.index('function pickup.segment_collider(')])
lua.execute("""
cfg={enabled=true};state={ticks=5};dialogue_input={};wheel={}
reports={}
pickup.runtime={SubmitVRForearmGuard=function(_,...)table.insert(reports,{...})end}
pickup.r.forearm={active=true,tick=5,a={x=1,y=3,z=8},b={x=2,y=7,z=26}}
pickup.l.box_active=true;pickup.l.box_tick=5;pickup.l.box_wrist={x=10,y=0,z=9};pickup.l.box_center={x=14,y=0,z=9}
pickup.forearm_guard(pickup.runtime_pawn);assert(not reports[1][1] and reports[1][4] and reports[1][6].z==26)
assert(reports[1][7] and math.abs(reports[1][9].x-18)<.001 and not reports[1][10])
state.grip_l=true;pickup.forearm_guard(pickup.runtime_pawn);assert(reports[2][9].x==18)
state.menu_active=true;pickup.forearm_guard(pickup.runtime_pawn);assert(not reports[3][4] and not reports[3][7])
state.menu_active=false;state.ticks=6;pickup.forearm_guard(pickup.runtime_pawn);assert(#reports==3)
""")
# Execute the actual native segment calculation with FVector math doubles.
class V:
    def __init__(self,*xyz): self.xyz=xyz
    def __add__(self,v): return V(*(a+b for a,b in zip(self.xyz,v.xyz)))
    def __sub__(self,v): return V(*(a-b for a,b in zip(self.xyz,v.xyz)))
    def __mul__(self,v): return V(*(a*v for a in self.xyz))
    def DotProduct(self,v): return sum(a*b for a,b in zip(self.xyz,v.xyz))
    def Size(self): return self.DotProduct(self)**.5
env={'clamp':lambda x,a,b:min(b,max(a,x))}
body=guard.split('float SegmentDistance(',1)[1].split('    }',1)[0].split('{',1)[1]
body=re.sub(r'\b(?:FVector|float) ', '',body).replace('Math::Clamp','clamp').replace('||','or')
body=re.sub(r'(\d)f\b',r'\1',body)
body=re.sub(r'if \((.*?)\) return (.*?);',r'if \1: return \2;',body)
body=re.sub(r'= (Denom .*?) \? (.*?) : ([^;]+);',r'= \2 if \1 else \3;',body)
exec('def distance(A,B,C,D):\n'+''.join('    '+s.strip()+'\n' for s in body.split(';') if s.strip()),env)
hit=env['distance']
# A fast translated blade crosses this incoming segment in the first
# quarter-frame. Both endpoints and the old midpoint miss it by >=9 cm.
def contact_at(t, offset):
    y = -9 + 36*t
    return hit(V(0,y,-20), V(0,y,30), V(-15,offset,0), V(15,offset,0)) <= 4
assert not any(contact_at(t,0) for t in (0,.5,1))
assert 'int Steps=1+int(Travel/(Runtime.GuardBladeRadius+2.0f))' in guard
steps=1+int(36/4)
assert any(contact_at(i/steps,0) for i in range(steps+1))
assert not any(contact_at(i/steps,42) for i in range(steps+1))
# Use the guard's actual overlap reconstruction and segment distance for paths
# whose velocity has zero projection on the attacker's forward radial vector.
reconstruction=guard.split('if (ImpactKnown && HitVelocity.SizeSquared()',1)[1].split('if (Animal)',1)[0]
length=float(re.search(r'Incoming\*\(Fist \? ([0-9.]+)f',reconstruction)[1])
assert 'Incoming.DotProduct(Hit.ImpactNormal.GetSafeNormal())<=0.10f' in reconstruction
assert 'Source.GetActorLocation()' not in reconstruction
assert 'Incoming.DotProduct(Travel)<-0.85f' in reconstruction
# Digger03's second real sphere hit in run-8y3ae5i5. The impact projection
# lies beyond the recorded end, and the reported velocity has the opposite sign.
sweep=V(7.087,-19.127,9.268)-V(10.080,-32.949,18.459)
travel=sweep*(1/sweep.Size())
reported=V(.177,-.819,.545)
assert reported.DotProduct(travel)<-.99
assert V(-10.080,32.949,-18.459).DotProduct(sweep)>1.15*sweep.DotProduct(sweep)
for incoming,across in ((V(0,1,0),V(0,0,13)),(V(0,-1,0),V(0,0,13)),(V(0,0,-1),V(0,13,0))):
    impact=V(0,0,60)
    arm=impact-incoming*26
    assert hit(arm-across,arm+across,impact-incoming*length,impact)<7.3
    arm=impact+incoming*26
    assert hit(arm-across,arm+across,impact-incoming*length,impact)>7.3
assert hit(V(30,0,0),V(30,0,28),V(100,2,18),V(0,2,18))<5.6
assert hit(V(30,16,0),V(30,16,28),V(100,2,18),V(0,2,18))>7.3
assert hit(V(-18,0,0),V(-18,0,28),V(100,0,18),V(0,0,18))>7.3
assert hit(V(20,0,0),V(30,0,0),V(26,-20,0),V(26,5,0))<4.5
assert hit(V(20,0,0),V(30,0,0),V(26,-20,0),V(26,-12,0))>7.3
assert 'Hit.Time > 0.0f && Hit.Time < EndT' in guard and 'Hit.GetActor() != Runtime.Hero' in guard
assert 'Source != Target' in guard and 'Age > 0.12f' in guard and 'Item_Property_Throwable' in guard
assert 'Item_Weapon_Fist' in guard and 'Causer != Carry.GetItemVisual()' in guard
assert guard.index('if (Measured>0) return Measured') < guard.index('GuardContactFallbacks += 1')
assert 'GuardLeftKnuckles' in guard and 'Runtime.PalmBlocks += 1' in guard
assert 'Runtime.GuardDeflections+=1' in guard and 'GameplayTag::Action_Parried,ToAttacker' in guard and 'GameplayTag::Action_Parry,ToDefender' in guard
print('PASS: fresh physical forearms, handoff on menu, intersecting/missed/beyond-impact swings and unarmed fallback')
lua.execute("""
cfg.enabled=true; state.menu_active=false; state.ticks=7
local count=0
pickup.l.box_tick=7
local samples=0
local drawn=false
local npc={HasDrawnFists=function() count=count+1;return drawn end}
local body={actor=npc,mesh={GetBoneIndex=function()return 1 end}}
pickup.body_cache={pawn=pickup.runtime_pawn,tick=7,list={body,{corpse=true}}}
pickup.body_socket=function(_,name)return{x=name=='middle_01_l' and 10 or 20,y=0,z=50}end
pickup.runtime.SampleVRIncomingFists=function(_,source,l,r)assert(source==npc and l.x==10 and r.x==20);samples=samples+1 end
pickup.forearm_guard(pickup.runtime_pawn); pickup.forearm_guard(pickup.runtime_pawn)
assert(samples==0 and count==1)
state.ticks=8;drawn=true
local pose={tick=8,points={{},{x=0,y=1,z=45},{x=0,y=3,z=56}}}
pickup.l.arm_pose=pose;pickup.r.arm_pose=pose
pickup.forearm_guard(pickup.runtime_pawn)
assert(reports[#reports][1] and reports[#reports][4] and reports[#reports][3].z==56)
assert(samples==1 and count==2)
state.ticks=9;pickup.forearm_guard(pickup.runtime_pawn)
assert(not reports[#reports][1] and not reports[#reports][4])
state.menu_active=true;pickup.forearm_guard(pickup.runtime_pawn);assert(samples==1)
""")
assert 'H.Source!=Source' in guard and 'Now-H.PreviousTime>0.095f' in guard and 'Sq>45.0f*45.0f' in guard
assert 'if (T<=0.0f) return 0' in guard and 'A+D*Math::Min(1.0f,T)' in guard
assert 'FistCrossing(Runtime,B,Source.Mesh.GetSocketLocation(Bone)' in guard

# The same decision function is reached from the local blade collision and GAS.
runtime = (root/'native/GothicVRBridge/Script/GothicVRRuntime.as').read_text(encoding='utf8')
chance = re.search(r'int GuardChance\(float Strength\).*?return (.*?);', runtime, re.S)[1]
chance = re.sub(r'(\d)f\b', r'\1', chance).replace('Math::Max','max').replace('Math::Clamp','clamp')
for strength,expected in ((0,50),(29,50),(30,50),(31,52),(42,74),(54,98),(55,100),(101,100)):
    assert eval(chance, {'clamp':env['clamp'],'max':max,'int':int,'Strength':strength}) == expected
decision = runtime.split('int GuardDecision(',1)[1].split('bool ResolveVRBladeClash',1)[0]
assert decision.index('if (A.Source!=Source) continue') < decision.index('Math::RandRange')
assert decision.count('Math::RandRange') == 1
assert 'Runtime.GuardDecision(Source,Part>0,Blade)' in guard
assert 'return GuardDecision(Source,true,true)==1' in runtime
assert 'GuardLane(' not in guard and 'GuardLane(' not in runtime
assert 'bool Fist=HumanFist || (Animal && Runtime.Hero.CharacterState.GetStrengthAttribute(10.0f)>100.0f)' in guard
assert guard.index('if (!Fist) return 0;') < guard.index('ArmInTrace(Runtime.GuardLeftElbow')
assert 'Runtime.GuardContactLeft ? Runtime.GuardLeftRaised : Runtime.GuardRightRaised' in guard
assert 'Mesh.GetSocketLocation(Bone)-Base' in guard and all(f'Digits.Add("{digit}")' in guard for digit in ("thumb","index","middle","ring","pinky"))
print('PASS: strength breakpoints, shared clash roll, natural weapon gate and hand-specific timing')

assert guard.index('if (!Runtime.ClaimGuardReaction(Source)) return;') < guard.index('Combat.Server_SetBlockState(Parry')
assert 'GuardAttacks[I].ReactionSent=true;' in runtime
