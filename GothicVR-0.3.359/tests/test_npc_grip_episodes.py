"""Replay native episode predicates with alternating and overlapping hands."""
import re
from pathlib import Path
from types import SimpleNamespace

src = (Path(__file__).resolve().parents[1] / 'native/GothicVRBridge/Script/GothicVRRuntime.as').read_text(encoding='utf-8')
fn = src.split('void Provoke(',1)[1].split('bool SayProvocation(',1)[0]


def condition(name):
    expr = re.search(r'bool '+name+r' = (.*?);', fn).group(1)
    return compile(expr.replace('&&',' and ').replace('!P.', 'not P.').replace('0.8f','0.8').replace('1.5f','1.5'),
                   '<episode>', 'eval')


episode, approach = condition('Episode'), condition('Approach')
p = SimpleNamespace(LastTouch=-1000, LastEpisode=-1000, Count=0, LastWasGrip=False)
serials = [0, 0]


def touch(now, hand, serial=0):
    env = {'P':p, 'Now':now}
    new = eval(episode, env)
    if serial:
        fresh = serials[hand] != serial
        new = fresh and not eval(approach, env)
        serials[hand] = serial
        if fresh:
            p.LastWasGrip = True
    elif new:
        p.LastWasGrip = False
    if new and p.Count < 3:
        p.Count += 1
        p.LastEpisode = now
    p.LastTouch = now


touch(0, 0); touch(.02, 0, 1)
assert p.Count == 1
for index in range(1, 1001):
    touch(.02 + index/45, 0, 1)
assert p.Count == 1
touch(22.26, 0, 2)
assert p.Count == 2
touch(22.28, 1, 3)
assert p.Count == 3
touch(22.29, 0, 2); touch(22.30, 1, 3)
assert p.Count == 3
assert 'P.LeftGrip = GripSerial' in fn and 'P.RightGrip = GripSerial' in fn
assert 'Episode = FreshGrip && !Approach' in fn
voices = src.split('void ProvocationTick()',1)[1].split('void ObserveCombatVoices()',1)[0]
assert 'Now - P.GripSample < 0.15f' in voices and 'P.NextComplaint = Now + 8.0f' in voices
assert voices.index('P.NextComplaint = Now + 8.0f') < voices.index('SayProvocation(Target, P.Count)')
assert 'P.VoiceStage = 2' in fn and 'AI.StartFistFightImmediatelyNoLooting' in voices
assert 'ArmDrives[I].HandleGoal = Goal' in src and 'Math::Exp(-Rate * Delta)' in src
print('PASS: approach+grab, continuous hold, re-grab, concurrent hands, warning-only repeats and third episode')
