"""Exercise the installed VR launcher with simulated game lifetimes."""
import os
import subprocess


def check_launcher(roots):
    # Exercise the installed .pyc using its own interpreter, replacing only
    # the OS launch/process boundary. Never start Gothic in this test.
    app = roots["app"]
    program = r"""
from pathlib import Path
from unittest.mock import patch, Mock
import json, os, play
base=Path(play.__file__).parent
game=Path(json.loads((base/"installation.json").read_text("utf8"))["game"])/"G1R/Binaries/Win64/G1R-Win64-Shipping.exe"
for already_open, external_mouse, attached in ((False,False,False),(True,False,False),(True,True,False),(True,True,True)):
    running=[already_open]; launches=[]; steam=[]; clock=[0]; mice=[]
    frontend = base/("UEVR-GothicVR" if external_mouse else "UEVR")/"UEVRInjector.exe"
    def processes(name):
        # The selector exits during startup. The second gap exercises handover
        # while the helper is running. After 47 s the game really closes.
        now=clock[0]
        if name==game.name and running[0] and not (4<=now<12 or 18<=now<30 or now>=47):
            bootstrap=game.parents[3]/game.name
            return [(7,bootstrap)] if now<4 else [(7,bootstrap),(21,game)]
        return []
    def start(url):
        steam.append(url); running[0]=True
    def wait(seconds):
        clock[0]+=seconds
        assert clock[0]<125, "launcher failed to shut down"
    def child(args,**options):
        launches.append(args)
        if str(args[0]).endswith("UEVRInjector.exe"):
            assert clock[0]>=15 and not attached
            assert options["cwd"]==frontend.parent
        p=Mock();p.poll.return_value=None
        if any(str(arg).endswith("mouse_bridge.pyc") for arg in args):
            mice.append(p)
            if len(mice)==1:
                p.poll.side_effect=lambda: 1 if clock[0]>=35 else None
        return p
    def modules(pid):
        assert pid==21
        if clock[0]<15: return set()
        return {"uevrbackend.dll"} if attached else {"xinput1_4.dll"}
    def prepare(args,**options):
        assert args==[str(base/"GothicVRRuntime.exe"),"--prepare",str(base/"UEVR/UEVRInjector.exe")]
        return Mock(returncode=0,stdout=str(frontend),stderr="")
    with patch.object(play,"processes",processes),patch.object(play,"module_names",modules),patch.object(play.os,"startfile",start),patch.object(play.time,"sleep",wait),patch.object(play.time,"monotonic",lambda:clock[0]),patch.object(play,"mouse_running",lambda:external_mouse),patch.object(play.subprocess,"Popen",child),patch.object(play.subprocess,"run",prepare):
        play.play()
    assert steam==([] if already_open else ["steam://rungameid/1297900"])
    assert len(mice)==(0 if external_mouse else 2)
    assert len(launches)==(1 if attached else 2)+len(mice)
    if not attached: assert launches[0]==[str(frontend),"--attach=G1R-Win64-Shipping.exe"]
    if mice:
        mice[-1].terminate.assert_called_once()
    for args in launches[(0 if attached else 1):]:
        assert Path(args[0]).is_file() and Path(args[2]).is_file(), args
assert "kernel32.dll" in play.module_names(os.getpid())
for entries in ([(1,base/game.name)],[(1,game),(2,game)]):
    with patch.object(play,"processes",lambda _:entries):
        try: play.game_instances(game)
        except RuntimeError: pass
        else: raise AssertionError("ambiguous game process accepted")
"""
    env = dict(os.environ, APPDATA=str(roots["profile"].parents[1]))
    subprocess.run([str(app/"python/python.exe"), "-B", "-c", program], cwd=app, env=env, check=True)
