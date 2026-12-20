from pathlib import Path
from lupa import LuaRuntime

vm=LuaRuntime()
root=Path(__file__).resolve().parents[1]
vm.globals().package.preload['gothic_writing_quill']=vm.eval("function(m) return function() return m end end")(vm.execute((root/'scripts/gothic_writing_quill.lua').read_text(encoding='utf8')))
vm.globals().P=vm.execute((Path(__file__).resolve().parents[1]/'scripts/gothic_map_pencil.lua').read_text(encoding='utf-8'))
vm.execute("""
assert(P.on_paper(.89,false) and P.on_paper(1.49,true) and not P.on_paper(1.51,true))
assert(not P.on_paper(1.49,false) and not P.on_paper(-.66,true))
local lines,last={},nil
local changed
for x=50,230,4 do lines,changed,last=P.contact(lines,x,100,false,last);assert(changed) end
local n=#lines
lines,changed,last=P.contact(lines,230,100,false,last)
assert(not changed and #lines==n)
lines,changed,last=P.contact(lines,140,100,true,last)
assert(changed and not last and #lines<n)
assert(lines[1][1]==50 and lines[#lines][3]==230)
lines,changed,last=P.contact(lines,900,630,false,nil)
assert(lines[#lines][1]==900 and lines[#lines][3]==900)
""")

vm.execute("""
local function vec(x,y,z)return {X=x,Y=y,Z=z}end
local hand={GetSocketLocation=function(_,bone)
    return assert(({index_03_r=vec(10,1,0),thumb_03_r=vec(10,-1,0),thumb_01_r=vec(2,0,0),index_01_r=vec(5,0,0),pinky_01_r=vec(5,4,0),wrist_r=vec(0,0,0)})[bone])
end}
local m={}
local poses={}
local model={nodes={},material={},math={
    MakeRotFromZX=function(_,v)
        assert(math.abs(v.X^2+v.Y^2+v.Z^2-1)<.00001)
        return v
    end,
    MakeTransform=function(_,p,r,s)return {p=p,r=r} end,
    TransformLocation=function(_,t,v)return vec(t.p.X+t.r.X*v.Z+v.X,t.p.Y+t.r.Y*v.Z+v.Y,t.p.Z+t.r.Z*v.Z) end,
    InverseTransformLocation=function(_,pose,p)poses[#poses+1]=p;return vec(100,100,100) end},
    asset=function(_,path)return path end}
local function node()
    return {SetStaticMesh=function(n,m)n.mesh=m;return true end,K2_AttachToComponent=function()end,
        SetVisibility=function()end,K2_SetWorldTransform=function(n,p)n.pos=p end,K2_GetComponentToWorld=function(n)return n.pos end,
        SetCastShadow=function(n,v)n.casts=v end,
        SetMaterial=function(n,slot,mat)assert(slot==0);n.mat=mat end,
        CreateDynamicMaterialInstance=function(_,slot,mat)
            assert(slot==0 and mat:find('BasicShapeMaterial'))
            return {SetVectorParameterValue=function(_,k)assert(k=='Color')end,
                SetScalarParameterValue=function(_,k)assert(k=='Roughness')end}
        end}
end
P.install(m,{},function(o)return o~=nil end,vec,nil,nil,function(_,x,y)return {X=x,Y=y}end,function()return {}end,nil,node)
json={dump_file=function()end}
local map={ink=model,pen_toggle=true,paper={K2_GetComponentToWorld=function()return {}end}}
m.pencil(map,{obj=hand,wrist='wrist_r'},true,0)
assert(#model.pen_parts==1 and model.pen_visible and model.pen_parts[1].casts)
assert(model.pen_parts[1].mesh:find('SM_Writing_Feather_Anim',1,true))
assert(math.abs(poses[1].X-(10+6*.80901699))<.001 and math.abs(poses[1].Z+6*.58778525)<.00001)
assert(poses[2].Y < -2 and poses[2].Z>15)
for p=0,7 do for c=0,5 do
    local saved=P.encode({{1536,864,1501,843,c,p}})
    local l=P.decode(saved)[1]
    assert(#saved==12 and l[1]==1536 and l[2]==864 and l[3]==1501 and l[4]==843 and l[5]==c and l[6]==p)
end end
assert(P.pressure(-.45)==1 and P.pressure(0)==1 and P.pressure(.45)==4 and P.pressure(.9)==7)
local w0,a0=P.stroke_style(1);local w1,a1=P.stroke_style(7)
assert(w0<w1 and a0<a1)
map.pen_toggle=true
m.pencil(map,{obj=hand},true,1)
assert(not model.pen_visible and not map.pen_on)

-- Real pencil update: curved UV test, screen-space palette, lift after selection,
-- colored save entry and eraser all run through the same contact callbacks.
model.curved=true;model.bounds={};model.ink_generation=1;model.lines={}
model.ink_store={ChangeInkColor=function(self,gen,id,color)self.selected=color;return true end,ReadInkColor=function(self)return self.selected or 0 end,GetInkGeneration=function()return 1 end,ChangeInkSheet=function()return true end}
model.pen_tint={};model.pen_black={};model.pen_brushes={}
for i=0,5 do model.pen_brushes[i]={} end
local draws=0
local canvas={K2_DrawTexture=function()draws=draws+1 end}
model.pen_render={BeginDrawCanvasToRenderTarget=function(_,pawn,rt,out)out.result=canvas end,
    EndDrawCanvasToRenderTarget=function()end}
m.print_sheet=function()end;m.bind_sheet=function()end
m.paper_canvas=function()return {},3840,2160 end
m.coordinates=function(_,x,y,inverse)if inverse then return x*.9,y*.9 else return x/.9,y/.9 end end
local u,v=.935,.47
local contactEnd=1
local pointIndex=0
model.math.InverseTransformLocation=function()pointIndex=pointIndex+1;return vec(pointIndex,0,1.9)end
model.bridge={PaperUVAt=function(_,i)
    if i~=contactEnd then return vec(-1,-1,-1000)end
    return vec(u,v,1.9)
end}
local function touch(x,y,which)
    u,v=x,y;pointIndex=0;contactEnd=which or 1
    m.pencil(map,{obj=hand,wrist='wrist_r'},true,0)
end
map.pen_on=true
for row,color in ipairs({1,2,3,4,0,5}) do
    local y=.47+(row-1)*.062
    assert(P.palette_at(.935+.01599,y+.02199)==color and P.palette_at(.935-.01599,y-.02199)==color)
    assert(P.palette_at(.935+.01601,y)==nil and P.palette_at(.935,y+.02201)==nil)
    touch(.935,y)
    assert(model.ink_color==color and model.palette_contact and #model.lines==0)
    touch(.4,.5)
    assert(#model.lines==0,'dragging off palette drew a line')
    touch(-1,-1)
end
local layout=model.palette_layout
local count=draws
m.draw_palette(model,canvas,3840,2160)
assert(model.palette_layout==layout and draws-count==19)
m.draw_palette(model,canvas,1536,864)
assert(model.palette_layout~=layout)
model.document={};model.document_palette=false
local hidden_draws=draws
m.draw_palette(model,canvas,1536,864)
assert(draws==hidden_draws)
model.document_palette=true;m.draw_palette(model,canvas,1536,864)
assert(draws>hidden_draws);model.document=nil
touch(.4,.5)
assert(#model.lines==1 and model.lines[1][5]==5 and not model.palette_contact)
touch(.4,.5,2)
assert(#model.lines==0 and draws>0)
""")
