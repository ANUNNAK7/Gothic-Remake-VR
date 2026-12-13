"""Replay both hands with real Lua palm, finger, support and collider functions."""
from pathlib import Path
from lupa.lua54 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT.parent / "GothicVR-0.3.387"


def replay(build, mode):
    source = (build / 'scripts/gothic_vr.lua').read_text(encoding='utf8')
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.globals().Core = lua.execute(source)
    lua.globals().mode = mode
    lua.execute("""
        cfg={enabled=true}; state={ticks=0,crossbow_input={}}
        wheel={}; dialogue_input={}; rig={anchors={},actors={}}
        pickup={l={},r={}}
        local function noop() end
        function live(v) return type(v)=='table' end
        json={dump_file=noop}; StructObject={new=function() return {} end}
        function hit_actor() end
        reads,vectors,sweeps,lookups,events,touches=0,0,0,0,0,0
        local function vec(x,y,z) return {X=x,Y=y,Z=z} end
        function engine_vec(...) vectors=vectors+1;return vec(...) end
        function diagnostic_vec(v) return {x=v.X,y=v.Y,z=v.Z} end
        function GothicVR_perf_event(key,n)
            assert(key=='fingers' and n==1); events=events+1
        end
        local zero=vec(0,0,0)
        pawn={K2_GetActorLocation=function() return zero end}
        local km={InverseTransformLocation=function(_,_,v) return v end,
            MakeRotFromXY=function(_,x,y) return x end,
            MakeTransform=function(_,p,r) return p end}
        local cls={get_class_default_object=function() return km end}
        uevr={api={find_uobject=function(_,s)
            if s:find('ItemVisualWorld',1,true) then lookups=lookups+1 end
            return cls
        end}}
        local anchor={K2_GetComponentToWorld=function() return {Translation=zero} end}
        hands={}; drivers={}; fingers={'index','middle','ring','pinky','thumb'}
        for _,side in ipairs({'l','r'}) do
            local d={wrist='w',palm_index='index',palm_pinky='pinky',fingers={}}
            drivers[side]=d
            local sign=side=='l' and -1 or 1
            local pos={w=zero}
            for i,f in ipairs(fingers) do
                local y=sign*(i==5 and -5 or 2*i-5)
                pos[f]=vec(8,y,0); pos[f..2]=vec(10,y,-1); pos[f..3]=vec(12+i*.4,y,-2)
                for j=1,3 do
                    d.fingers[#d.fingers+1]={segment=j,finger=f,bone=f..j,parent=f..2,surface_root=f}
                end
            end
            local obj={RelativeLocation=zero}
            function obj:GetSocketLocation(name)
                reads=reads+1
                local p,q=pos[name],self.RelativeLocation
                return vec(1000+self.x+p.X+q.X,20*sign+p.Y+q.Y,42+p.Z+q.Z)
            end
            function obj:K2_SetRelativeLocation(v) self.RelativeLocation=v end
            hands[side]=obj; rig.anchors[obj]=anchor
            pickup[side]={box_math=km,box_hand=obj,palm_box={SetCollisionEnabled=noop,
                K2_SetWorldTransform=function(self,p) self.pos=p end}}
        end
        local npc={get_full_name=function() return 'dummy' end}
        local bodies=mode=='npc' and {{actor=npc}} or {}
        function pickup.near_bodies() return bodies end
        function pickup.body_hit(_,a,b,limit,radius)
            if mode=='npc' and radius==1 and a.x<=-1 and b.x>=-1 and b.x>a.x then
                local t=(-1-a.x)/(b.x-a.x)
                return {actor=npc,exact=true,normal={x=-1,y=0,z=0},
                    point={x=0,y=a.y+(b.y-a.y)*t,z=a.z+(b.z-a.z)*t}},t
            end
        end
        function pickup.body_input() touches=touches+1 end
        pickup.recall_body_surface=noop; pickup.push_near=noop
        function pickup.world_sweep(_,_,a,b,r,_,hit)
            if r==1 then
                sweeps=sweeps+1
                if trace then trace[#trace+1]=string.pack('dddddd',a.X,a.Y,a.Z,b.X,b.Y,b.Z) end
            end
            if mode~='wall' or b.X < -r or a.X>b.X then return false,hit end
            local t=a.X>=-r and 0 or (-r-a.X)/(b.X-a.X)
            hit.Normal=vec(-1,0,0); hit.Time=t
            hit.ImpactPoint=vec(0,a.Y+(b.Y-a.Y)*t,a.Z+(b.Z-a.Z)*t)
            return true,hit
        end
    """)
    for start, end in (('contact_hand', 'end_pouch'), ('finger_contacts', 'weapon_hand'),
                       ('tip_support', 'forearm_guard')):
        lua.execute(source[source.index('function pickup.' + start + '('):
                           source.index('function pickup.' + end + '(')])
    return lua.execute("""
        local sides={'l','r'}
        local path={-34,-31,-11,-7,-4,-1,-1,-8,-14,-21,-31}
        sampled_base={x=1000,y=0,z=42,yaw=177}
        snapshot={x=0,y=0,z=3,yaw=-179}
        return function(frames,record,hz)
            reads,vectors,sweeps,lookups,events,touches=0,0,0,0,0,0
            trace=record and {} or nil
            local dt=1/hz
            local shifted=0
            for tick=1,frames do
                state.ticks=state.ticks+1
                snapshot.yaw=-179+math.sin(tick*.14)
                for i,side in ipairs(sides) do
                    local hand,d=hands[side],drivers[side]
                    hand.x=mode=='free' and (-35+math.sin(tick*.23)) or path[(tick+i)%#path+1]
                    pickup.contact_hand(pawn,side,d,hand,dt)
                    pickup.finger_contacts(pawn,d,hand,dt,side)
                    pickup.tip_support(side,d,hand)
                end
                for _,side in ipairs(sides) do
                    local h,d=pickup[side],drivers[side]
                    pickup.update_palm_box(side,d,hands[side])
                    if h.contact.shift then shifted=shifted+1 end
                    if trace then
                        assert(h.box_active and h.box_tick==state.ticks)
                        local b=h.palm_box.pos
                        trace[#trace+1]=string.pack('ddd',b.X,b.Y,b.Z)
                        for _,f in ipairs(fingers) do
                            local pad=d.finger_memory[f].last_pad
                            trace[#trace+1]=string.pack('dddd',pad.x,pad.y,pad.z,d.surface_bend[f])
                        end
                    end
                end
            end
            local result=trace and table.concat(trace):gsub('.',function(c)
                return string.format('%02x',string.byte(c))
            end) or ''
            return reads,vectors,sweeps,lookups,events,touches,shifted,result
        end
    """)


if __name__ == '__main__':
    for mode in ('free', 'wall', 'npc'):
        for hz in (30, 45, 90):
            new = replay(ROOT, mode)(96, True, hz)
            assert new[2] == 960
            assert new[4] == (4 if mode == 'npc' else 0)
            if mode == 'free':
                assert new[0] == 32 * 96 and new[3] == 0 and new[6] == 0
            else:
                assert new[6] > 0
            if mode == 'npc':
                assert new[5] > 0
            if BASE.is_dir():
                old = replay(BASE, mode)(96, True, hz)
                assert new[5:] == old[5:] and old[2] == new[2], (mode, hz)
                assert new[3] < old[3]
                assert new[0] < old[0] and new[1] == old[1] - 96 * 20 + 4
        print('PASS:', mode, 'two hands, 30/45/90 Hz, all ten exact sweeps per tick')
