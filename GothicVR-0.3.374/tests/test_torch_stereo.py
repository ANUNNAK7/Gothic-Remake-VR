from pathlib import Path
from lupa import LuaRuntime

source = (Path(__file__).resolve().parents[1] / "scripts/gothic_torch_shadows.lua").read_text(encoding="utf-8")
lua = LuaRuntime()
lua.globals().m = lua.execute(source)
lua.execute("""
    local cvar='gothic_vr_torch_shadow_restore.json'
    local radius='gothic_vr_torch_radius_restore.json'
    local cv='r.Shadow.Virtual.OnePassProjection'
    local db,reads,writes,engine_calls={},0,0,0
    json={load_file=function(f) reads=reads+1;return db[f] end,
          dump_file=function(f,r) writes=writes+1;db[f]=r end}
    -- No UEVR globals are even present in this case.
    m.install();assert(reads==2 and writes==0)
    db[cvar]={}; db[radius]={session='7',world='9|A',values={}}
    m.install();assert(reads==4 and writes==0)
    local world={get_address=function() return 9 end,get_full_name=function() return 'A' end}
    local owner={get_outer=function() return {get_outer=function() return world end} end}
    local pawn=owner
    local full='PointLightComponent /Game/Map:PersistentLevel.TorchFire.PointLight_Fire'
    local key='107|'..full
    local light={SourceRadius=0,get_address=function() return 107 end,get_full_name=function() return full end,
        GetOwner=function() return owner end,SetSourceRadius=function(self,v) self.SourceRadius=v end}
    owner.PointLight_Fire=light
    local val,readback,commands,lookups=0,nil,0,0
    local lib={GetConsoleVariableIntValue=function() return val end,GetConsoleVariableFloatValue=function() return readback or val end,
        ExecuteConsoleCommand=function(_,_,cmd) assert(cmd==cv..' 1');commands=commands+1;val=1 end}
    local function cjournal(session) db[cvar]={session=session,original=1,applied=0} end
    local function rjournal(session,w) db[radius]={session=session,world=w,values={[key]=10}} end
    uevr={api={get_engine=function() engine_calls=engine_calls+1;return {get_address=function() return 7 end} end,
        get_local_pawn=function() return pawn end,get_player_controller=function() return pawn end,
        get_console_manager=function() return {find_variable=function(_,k) return k==cv end} end,
        find_uobject=function(_,name)
            if name=='Class /Script/Engine.KismetSystemLibrary' then return {get_class_default_object=function() return lib end} end
            assert(name==full);lookups=lookups+1;return light
        end}}
    UEVR_UObjectHook={exists=function(x) return x~=nil end}
    cjournal('old');rjournal('other','9|A');m.install();assert(commands==0 and lookups==0)
    rjournal('7','99|oldworld');m.install();assert(lookups==0)
    cjournal('7');rjournal('7','9|A');m.install()
    assert(commands==1 and val==1 and light.SourceRadius==10 and lookups==1)
    local count=engine_calls;m.install();assert(engine_calls==count and commands==1 and lookups==1)
    cjournal('7');rjournal('7','9|A');light.SourceRadius=6;m.install()
    assert(commands==1 and light.SourceRadius==6 and next(db[radius])==nil)
    val=0;readback=1;cjournal('7');m.install();assert(commands==1 and db[cvar].session=='7')
    rjournal('7','9|A');light.get_address=function() return 108 end;light.SourceRadius=0;m.install()
    assert(light.SourceRadius==0 and db[radius].values[key]==10)
""")
assert "on_post_engine_tick" not in source and "get_objects_matching" not in source
print("PASS: no background callbacks, empty 256 journals do no engine work, same-session/world-only one-shot restore")
