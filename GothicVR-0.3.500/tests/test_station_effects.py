from pathlib import Path
from lupa import LuaRuntime

root=Path(__file__).resolve().parents[1]
module=(root/'scripts/gothic_station_effects.lua').read_text(encoding='utf8')
vm=LuaRuntime()
vm.globals().module=vm.execute(module)
vm.execute("""
local plays,loads,stops,components={},{},{},{}
local backend={}
local function live(v) return type(v)=='table' and v.valid~=false end
function backend.load(path,is_sound)
    loads[path]=(loads[path] or 0)+1
    return {path=path}
end
local function emit(asset,mesh,pos,scale,vertical)
    plays[asset.path]=(plays[asset.path] or 0)+1
    local c={asset=asset,mesh=mesh,pos=pos,scale=scale,vertical=vertical,valid=true}
    components[#components+1]=c
    return c
end
backend.sound=emit;backend.visual=emit
function backend.stop(c) assert(c.valid);c.valid=false;stops[#stops+1]=c end
function backend.complete(c) return c.complete end
local fx=module.new({live=live,backend=backend})
local pan,flask,ladle={},{},{}
local cook='SFX/Objects/Cooking/SFX_OBJ_Cooking_'
local al='SFX/Objects/Crafting/Alchemy/SFX_OBJ_Alchemy_'
local puff='/Game/Assets/VFX/Particles/General/Particles/P_PanCook'
fx:update('pan',pan,false,0)
assert(#components==0)
local point={x=-3,y=0,z=41}
fx:update('pan',pan,true,.1,point)
for i=1,90 do fx:update('pan',pan,true,.1+i/90,point) end
assert(plays[cook..'Pan_FryLoop']==1 and plays[cook..'Pan_FryStart']==1 and plays[puff]==1)
assert(fx.steam.pos==point and fx.steam.vertical)
fx.steam.complete=true
fx:update('pan',pan,true,2.2,point)
assert(plays[puff]==2 and loads[puff]==1 and plays[cook..'Pan_FryLoop']==1)
assert(fx:trigger('toss',2.2) and not fx:trigger('toss',2.21))
fx:update('pan',pan,false,2.5)
assert(plays[cook..'Pan_FryEnd']==1 and not fx.loop and not fx.steam)
fx:update('pot',ladle,false,3)
assert(not fx:trigger('stir',3.1))
fx:update('pot',ladle,true,3.2)
assert(fx:trigger('stir',3.3) and fx.splash.mesh==ladle and fx.splash.pos.z==8)
assert(plays[cook..'Couldron_Stir']==1)
fx:update('alchemy',flask,false,4)
assert(not fx.splash and fx:trigger('shake',4))
assert(plays[al..'IngredientSplash']==1 and fx.splash.mesh==flask and fx.splash.pos.z==25 and not fx.splash.vertical)
assert(not fx:trigger('shake',4.15) and fx:trigger('shake',4.7))
fx:reset(true)
assert(not fx.mesh and not fx.active and not next(fx.assets))
for _,c in ipairs(components) do assert(not c.valid) end
fx:update('pan',pan,true,6)
local active=fx.steam
local count=#stops
fx:reset(false)
assert(not fx.mesh and #stops==count and active.valid)
assert(not fx:trigger('shake',7))
""")
print("PASS: owned station audio and particles, fry transitions, pot/flask gestures, bounded retrigger and safe world reset")
vm.execute("""
local sound={playing=true,paused=false}
function sound:IsPlaying() return self.playing end
function sound:GetPaused() return self.paused end
function sound:SetPaused(v) self.paused=v end
local smoke={bHiddenInGame=false}
function smoke:SetHiddenInGame(v) self.bHiddenInGame=v end
local fire={}
setmetatable(fire,{__index=function() error('campfire is independent') end})
local station={AudioComponent_PanFizzle=sound,VFX_PanSmoke=smoke,AudioComponent_Fire=fire}
local live=function(a) return type(a)=='table' and a.valid~=false end
local fx=module.new({live=live,backend={},station=function() return station end})
local pan={}
fx:update('pan',pan,false,1)
assert(sound.paused and smoke.bHiddenInGame)
sound.paused=false;smoke.bHiddenInGame=false
fx:update('pan',pan,false,1.17)
assert(sound.paused and smoke.bHiddenInGame)
sound.playing=false
fx:reset(true)
assert(not sound.playing and not sound.paused and not smoke.bHiddenInGame)
sound.playing=true;sound.paused=true;smoke.bHiddenInGame=true
fx:update('pan',pan,false,2)
fx:reset(true)
assert(sound.paused and smoke.bHiddenInGame)
sound.paused=false;smoke.bHiddenInGame=false
fx:update('pan',pan,false,3)
fx:reset(false)
assert(sound.paused and smoke.bHiddenInGame)
""")
print("PASS: station-owned hiss/steam masked across a BP restart and restored only when borrowed; campfire untouched")
