from pathlib import Path

from lupa import LuaRuntime


def replay(path):
    source=path.read_text(encoding="utf-8")
    vm=LuaRuntime(unpack_returned_tuples=True)
    vm.globals().Core=vm.execute(source)
    start=source.index("        if cfg.enabled and not dialogue_input.active then\n            local ok,drawn,crossbow=")
    end=source.index("        pickup.update_camera_turn",start)
    reset=source[source.index("local function clear_rig()"):source.index("local function bind_visual(")]
    vm.execute("""
        cfg={enabled=true};dialogue_input={};state={};rig={owned={},actors={}}
        function restore_body_attachments() end
        function clear_weapon() end
        function live(v) return v and not v.dead end
        finds,types,names,visuals=0,0,0,0
        local cls={}
        uevr={api={find_uobject=function(_,name)
            assert(name=='Class /Script/G1R.WeaponMeleeDefinition')
            finds=finds+1;if available then return cls end
        end}}
        function definition(name,melee)
            return {get_full_name=function()names=names+1;return name end,
                    is_a=function(_,c)assert(c==cls);types=types+1;return melee end}
        end
        item={};sword=definition('Weapon_Sword',true);bolt=definition('ItRw_Crossbow_02',false)
        bread=definition('Bread',false);selected=sword;available=true
        carry={GetItemVisual=function()visuals=visuals+1;return item end,
               GetEquippedItemDefinition=function()return selected end}
        pawn={GetCarryComponent=function()return carry end}
    """ + reset + "\nreset_rig=clear_rig\nfunction tick()\n"+source[start:end]+"end")
    return vm.execute("""
        for i=1,240 do tick();assert(state.melee_drawn and not state.crossbow_active) end
        local steady_finds,steady_types=finds,types
        selected=bread;for i=1,120 do tick();assert(not state.melee_drawn and not state.crossbow_active) end
        selected=bolt;for i=1,120 do tick();assert(not state.melee_drawn and state.crossbow_active) end
        item=nil;tick();assert(not state.melee_drawn and not state.crossbow_active)
        reset_rig();item={};selected=sword;available=false
        tick();assert(not state.melee_drawn and not state.crossbow_active)
        available=true;tick();assert(state.melee_drawn)
        selected.dead=true;tick();assert(not state.melee_drawn and not state.crossbow_active)
        return steady_finds,steady_types,finds,types,names,visuals
    """)


if __name__=="__main__":
    root=Path(__file__).resolve().parents[1]
    after=replay(root/"scripts/gothic_vr.lua")
    assert after==(1,1,3,3,4,484),after
    old=root.parent/"GothicVR-0.3.348/scripts/gothic_vr.lua"
    if old.is_file():
        before=replay(old)
        assert before==(240,240,483,361,4,484),before
    print("PASS: drawn equipment type cache, weapon switches, hidden item, rig reset and delayed reflection")
