"""Run the actual Lua visibility loop with replayed mesh state changes."""
import argparse
from pathlib import Path
from lupa import LuaRuntime

parser=argparse.ArgumentParser()
here=Path(__file__).resolve().parent
root=here.parent if here.name=='tests' else here
parser.add_argument('--script',type=Path,default=root/'scripts/gothic_vr.lua')
parser.add_argument('--baseline',type=Path)
args=parser.parse_args()

def run(path):
    code=path.read_text(encoding='utf-8')
    section=code[code.index('local hidden_meshes={}'):code.index('local function fault(err)')]
    vm=LuaRuntime(unpack_returned_tuples=True)
    vm.execute("""
    Core={};cfg={enabled=true,hide_body=true,show_body=true}
    body={};stable_body={ready=true,obj=body};rig={owned={}}
    counters={body_checks=0,mesh_checks=0,flag_reads=0,flag_writes=0,heads_hidden=0,scans=0}
    function live(o) assert(o==body);counters.body_checks=counters.body_checks+1;return true end
    UEVR_UObjectHook={exists=function(o) counters.mesh_checks=counters.mesh_checks+1;return not o.dead end}
    function bone_named(m) return m.head and 'Head' or nil end
    uevr={api={find_uobject=function()return 'Class' end}}
    function mesh(head)
        local o={head=head,owner=false,hidden=false,headhidden=false,GetNumBones=function() return 1 end}
        function o:IsBoneHiddenByName() return self.headhidden end
        function o:HideBoneByName() counters.heads_hidden=counters.heads_hidden+1;self.headhidden=true end
        function o:UnHideBoneByName() self.headhidden=false end
        function o:SetHiddenInGame(v) counters.flag_writes=counters.flag_writes+1;self.hidden=v end
        function o:SetOwnerNoSee(v) counters.flag_writes=counters.flag_writes+1;self.owner=v end
        return setmetatable(o,{__index=function(t,key)
            if key=='bOwnerNoSee' then counters.flag_reads=counters.flag_reads+1;return t.owner end
            if key=='bHiddenInGame' then counters.flag_reads=counters.flag_reads+1;return t.hidden end
        end})
    end
    meshes={mesh(true),mesh(false),mesh(false),mesh(false),mesh(false),mesh(false)}
    excluded=mesh(false);rig.owned[excluded]=true
    pawn={K2_GetComponentsByClass=function()
        counters.scans=counters.scans+1
        local a={table.unpack(meshes)};a[#a+1]=excluded;return a
    end}
    """)
    vm.execute(section+"\ntick=function(dt) update_meshes(pawn,dt) end")
    vm.execute("""
    for i=1,100 do
        if i==42 then meshes[3].owner=false;meshes[4].hidden=false end
        tick(.025)
        for _,m in ipairs(meshes) do assert(m.owner and m.hidden) end
        assert(not excluded.owner and not excluded.hidden)
    end
    """)
    idle=dict(vm.globals().counters)
    vm.execute("""
    stable_body.ready=false
    tick(.025);assert(not meshes[1].hidden and meshes[1].headhidden)
    tick(.025);meshes[1].headhidden=false
    tick(.025);assert(meshes[1].headhidden)
    local old=meshes[2];meshes[2]=mesh(true);meshes[2].headhidden=true
    tick(.55);assert(not old.owner and not old.hidden and meshes[2].headhidden)
    meshes[3].dead=true;table.remove(meshes,3);tick(.025)
    cfg.hide_body=false;tick(.025)
    assert(not meshes[1].headhidden and meshes[2].headhidden)
    for _,m in ipairs(meshes) do assert(not m.owner and not m.hidden) end
    """)
    return idle,dict(vm.globals().counters)

idle,all_calls=run(args.script)
assert idle['body_checks']==100 and idle['flag_writes']==14 and all_calls['heads_hidden']==2
if args.baseline:
    old_idle,old_all=run(args.baseline)
    assert old_idle['flag_writes']==idle['flag_writes'] and old_idle['scans']==idle['scans']
    assert all(idle[k]<old_idle[k] for k in ('flag_reads','body_checks','mesh_checks'))
    print('252 normal:',old_idle)
print('253 normal:',idle)
print('PASS: exact-frame visibility repair, new, removed and dead meshes, head reset and pre-hidden head restoration')
