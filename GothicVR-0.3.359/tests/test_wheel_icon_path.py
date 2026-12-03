from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l=LuaRuntime()
l.execute('''
wheel={};state={ticks=1};live=function(o) return type(o)=='table' end
texture={get_full_name=function() return 'Texture2D /Game/UI/Custom/Real.Real' end}
uevr={api={find_uobject=function(_,path) if path=='Texture2D /Game/UI/Custom/Real.Real' then return texture end end}}
cls={get_class_default_object=function() return {m_Icon='/Game/UI/Custom/Real.Real'} end}
''')
l.execute(s[s.index('function wheel.icon('):s.index('function wheel.read_native(')])
l.execute("local t,p=wheel.icon('ItFo_Custom',cls);assert(t==texture and p:find('Real.Real',1,true))")
l.execute("""
    -- A GC-recycled reference in the live 311 report belonged to a RegionTrait.
    local actual=texture
    texture.get_full_name=function()return 'RegionTrait /Game/Maps/Old' end
    local replacement={get_full_name=function()return 'Texture2D /Game/UI/Custom/Real.Real' end}
    texture=replacement
    local result=wheel.icon('ItFo_Custom',cls,true)
    assert(result==replacement and result~=actual)
""")
ray=s[s.index('function menu_pointer.ray()'):s.index('function menu_pointer.draw(')]
assert "local d=menu_pointer.rotate(q,{x=0,y=0,z=-1})" in ray
assert "obj:GetSocketLocation(driver.pointer_tip)" in ray
wheel=s[s.index('function wheel.ensure_pool('):s.index('function pickup.can_stow(')]
assert '/BasicShapes/Plane.Plane' in wheel and '/BasicShapes/Cube.Cube' not in wheel
assert 'T_QuickWheel_Circle' not in wheel
print('PASS: declared icon path, plane icons, controller ray independent of bent fingers')
