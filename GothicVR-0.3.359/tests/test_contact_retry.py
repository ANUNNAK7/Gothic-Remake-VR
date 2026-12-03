from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
a=s.index('            -- Retry only on a fresh trace contact')
b=s.index('        end\n        local samples,targets',a)
LuaRuntime().execute("""
local contact={swing={active=true,number=1},swing_events={npc={swing=1,attack_requested=false}},motion={row={direction='не определено'}}}
local state={ticks=10};local calls=0;local key='npc';local pawn,actor={},{}
local function request_contact_attack()
 if contact.motion.row.direction=='не определено' then return false end
 calls=calls+1;return true
end
local function try_direct_trial() return false end
local function retry()
"""+s[a:b]+"""
end
retry();assert(calls==0)
contact.motion.row.direction='снизу вверх';state.ticks=12
retry();retry();assert(calls==1 and contact.swing_events.npc.attack_tick==12)
contact.swing_events.npc.attack_requested=false;contact.swing.number=2
retry();assert(calls==1)
contact.swing.number=1;contact.swing.active=false
retry();assert(calls==1)
""")
print('PASS: late direction retries once; old and inactive swings cannot fire.')
