import bpy,json,struct,math
from pathlib import Path
from mathutils import Vector
ROOT=Path('/Users/a00911621/Documents/story/art/huaili-town/models')
for id in [f'B{i:02}' for i in range(17,24)]:
 d=ROOT/id;bpy.ops.wm.open_mainfile(filepath=str(d/(id+'.blend')))
 objects=[o for o in bpy.data.objects if o.type=='MESH' and not o.name.startswith('STUDIO')]
 tris=0;uv_missing=[];not_packed=[];keys=set();dups=0;degenerate=0
 for o in objects:
  me=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh();me.calc_loop_triangles();tris+=len(me.loop_triangles)
  if not o.data.uv_layers:uv_missing.append(o.name)
  for p in me.polygons:
   if p.area<1e-8:degenerate+=1
   k=tuple(sorted(tuple(round(c,5) for c in (o.matrix_world @ me.vertices[v].co)) for v in p.vertices))
   if k in keys:dups+=1
   keys.add(k)
  o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh_clear()
 for im in bpy.data.images:
  if im.source=='FILE' and not im.packed_file:not_packed.append(im.name)
 rays={}
 if id in ['B19','B20']:
  cx=0 if id=='B19' else .75;dpth=3.25 if id=='B19' else 3.5
  for key,origin,direction in [('door_center',(cx,-dpth/2-.55,1.3),(0,1,0)),('front_window_gap',(cx-(4.6 if id=='B19' else 5.65)*.32+.08,-dpth/2-.55,1.23),(0,1,0))]:
   hit,loc,norm,idx,obj,mat=bpy.context.scene.ray_cast(bpy.context.evaluated_depsgraph_get(),Vector(origin),Vector(direction),distance=20)
   rays[key]={'hit':hit,'distance_m':(loc-Vector(origin)).length if hit else None,'object':obj.name if hit else None}
  if id=='B19':
   origin=Vector((-2.9,.08,1.2));hit,loc,norm,idx,obj,mat=bpy.context.scene.ray_cast(bpy.context.evaluated_depsgraph_get(),origin,Vector((1,0,0)),distance=20);rays['side_window_gap']={'hit':hit,'distance_m':(loc-origin).length if hit else None,'object':obj.name if hit else None}
 # Count the exact triangles encoded in the exported binary glTF.
 data=(d/(id+'.glb')).read_bytes();length,kind=struct.unpack_from('<II',data,12);gltf=json.loads(data[20:20+length]);glbtris=0
 for mesh in gltf.get('meshes',[]):
  for p in mesh['primitives']:glbtris+=gltf['accessors'][p['indices']]['count']//3
 qa=json.loads((d/'qa.json').read_text());qa.update({'reopened_blend_triangles':tris,'glb_triangles':glbtris,'uv_missing_objects':uv_missing,'unpacked_images':not_packed,'duplicate_faces_exact_world':dups,'degenerate_faces':degenerate,'opening_rays':rays})
 (d/'qa.json').write_text(json.dumps(qa,ensure_ascii=False,indent=2))
 print(id,tris,glbtris,dups,rays,flush=True)
