"""Read-only inventory reports presence/absence; never calls a discovered setter."""
from test_prototype import lua, source
lua.execute('''
uevr.api.find_uobject=function(_,path)
 return {find_function=function(_,name)
  if name=='SetSkinnedAssetAndUpdate' then return {marker=true} end
  return nil end}
end
json={dump_file=function(name,value)
 if name=='gothic_mesh_api.json' then captured_api=value end
 return true end}
uevr.api.add_component_by_class=function() error('Probe must not create components') end
''')
lua.execute(source)
lua.execute('''
callbacks.tick(nil,0.01)
assert(captured_api and #captured_api.classes==3)
for _,entry in ipairs(captured_api.classes) do
 assert(entry.found==true)
 assert(entry.methods.SetSkinnedAssetAndUpdate==true)
 assert(entry.methods.SetSkeletalMesh==false)
end
''')
print('PASS: read-only method inventory preserves absent=false and does not spawn components.')
