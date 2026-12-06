from pathlib import Path
from lupa import LuaRuntime

build = Path(__file__).resolve().parents[1]
s = (build / 'scripts/gothic_vr.lua').read_text(encoding='utf8')
guard = s[s.index('    state.session_world=world\n'):s.index('    local finish_ok,finish_error')]
vm = LuaRuntime()
vm.globals().Core=vm.execute(s)
vm.execute('''
Core.begin_death_view=function(d,pawn) assert(pawn==player);d.camera={start={x=1,y=2,z=3,yaw=8},goal={x=-100,y=2,z=3},elapsed=0} end
Core.end_death_body=function() end;dt=.02
menu_pointer={update=function() end,note_death=function() deaths=deaths+1 end}; state={}; cfg={enabled=true}; world={}; actor={}; writes=0; resets=0; deaths=0
function actor:SetActorHiddenInGame(hidden) self.bHidden=hidden; writes=writes+1 end
rig={actors={[actor]=true}}; player={Mesh={}}; state.session_pawn=player
live=function(v) return v~=nil end
gaze_restores=0
label_restores=0
pickup={l={},bow={},gaze={clear=function(_,restore) assert(restore);gaze_restores=gaze_restores+1 end},
    target_label={clear=function(safe,forget) assert(safe and not forget);label_restores=label_restores+1 end},
    forget_water_session=function() end,runtime_version_checked=true,finishing_bridge={
    GetVRHeroStatus=function() return status end},
    forget_blade_session=function() resets=resets+1 end}
''')
vm.execute(s[s.index('function pickup.forget_bow_session()'):s.index('-- Read-only, once per script load with a bow equipped')])
vm.execute('function advance() ' + guard + ' return true end')
vm.execute('''
status=2; assert(not advance() and state.loading and actor.bHidden and writes==1)
assert(snapshot.x<1 and snapshot.yaw==8)
assert(not advance() and writes==1 and resets==1)
status=1; assert(advance() and not state.loading and not actor.bHidden and writes==2)
status=0; assert(not advance() and writes==2 and gaze_restores==1 and label_restores==1)
assert(snapshot==nil)
status=1; assert(advance() and writes==2)
status=2; assert(not advance() and writes==3)
player={Mesh={}}; status=1; assert(advance() and writes==3)
-- A release and an old audio mesh must not survive a repeated death/load.
state.session_pawn=player; restored_aim=0;forgot_crossbows=0
vr={set_aim_method=function(v)assert(v==4);restored_aim=restored_aim+1 end,
    set_mod_value=function(k,v)assert(k=='VR_AimModifyPlayerControlRotation' and v=='false')end}
pickup.clear_crossbow=function(p,forget)assert(p==nil and forget);pickup.crossbow_shot=nil;forgot_crossbows=forgot_crossbows+1 end
for cycle=1,4 do
    state.bow_trigger=true;state.bow_active=true;pickup.crossbow_shot={};pickup.bow_audio={mesh=player.Mesh}
    pickup.bow={aim={method=4,modify='false'},shot={lease=7,runtime={FinishVRBowRelease=function()error('outgoing runtime')end}},
        flights={{}},parked_aim={},carried=true}
    status=2;local before=deaths;assert(not advance() and deaths==before+1)
    assert(not pickup.bow.shot and not pickup.bow.flights and not pickup.bow_audio.mesh and pickup.bow.trigger_latch)
    assert(not state.bow_active and restored_aim==cycle and forgot_crossbows==cycle)
    assert(not advance() and deaths==before+1)
    status=1;assert(advance())
end
''')
vm.execute('''
local files={}
json={dump_file=function(name,row)
    if name~='gothic_vr_death_transition.json' then return end
    files[#files+1]=row.events[#row.events].phase
end}
menu_pointer.note_death=function(_,trace) menu_pointer.trace=trace end
menu_pointer.update=function()
    if scan then
        menu_pointer.trace('first_widget_scan_started')
        menu_pointer.trace('widget_scan_returned')
        menu_pointer.widget_menu=true;menu_pointer.menu_kind='death'
    end
end
for cycle=1,2 do
    files={};scan=false;menu_pointer.widget_menu=false
    state.session_pawn=player;status=2
    advance();advance();assert(#files==2 and files[1]=='prepared' and files[2]=='first_tick_complete')
    scan=true;advance();advance()
    assert(#files==5 and files[3]=='first_widget_scan_started' and files[4]=='widget_scan_returned' and files[5]=='death_menu_detected')
    status=1;advance();assert(#files==6 and files[6]=='gameplay_resumed')
end
''')
travel=s[s.index('    if state.session_world and state.session_world~=world then\n        pickup.gaze'):s.index('    state.session_world=world\n')]
assert 'pickup.forget_bow_session()' in travel and 'pickup.end_bow()' not in travel
print('PASS: death suspends gameplay once, unavailable state is read-only, revival and possession are distinct')
