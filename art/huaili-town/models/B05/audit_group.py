import bpy,json,collections,math
from pathlib import Path
from mathutils import Vector
root=Path('/Users/a00911621/Documents/story/art/huaili-town/models')
for id in ['B05','B06','B07','B08','B09','B10']:
 d=root/id;bpy.ops.wm.open_mainfile(filepath=str(d/(id+'.blend')))
 total=0;bad_uv=[];boundary=[];duplicates=[];faces_seen=set();zero=0;objs=[]
 for o in bpy.data.objects:
  if o.type!='MESH':continue
  dg=bpy.context.evaluated_depsgraph_get();ev=o.evaluated_get(dg);me=ev.to_mesh();me.calc_loop_triangles();total+=len(me.loop_triangles);objs.append(o.name)
  if not me.uv_layers:bad_uv.append(o.name)
  count=collections.Counter()
  for p in me.polygons:
   if p.area<1e-10:zero+=1
   for e in p.edge_keys:count[tuple(sorted(e))]+=1
   key=tuple(sorted(tuple(round(c,5) for c in o.matrix_world@me.vertices[i].co) for i in p.vertices))
   if key in faces_seen:duplicates.append(o.name)
   faces_seen.add(key)
  b=sum(c==1 for c in count.values())
  if b:boundary.append({'object':o.name,'boundary_edges':b,'designed_surface_decal':bool(o.get('decal_uv'))})
  ev.to_mesh_clear()
 q=json.loads((d/'qa.json').read_text());q.update({'reopened_blend_triangle_count':total,'budget_pass':total<=6000,'all_meshes_have_uv':not bad_uv,'missing_uv':bad_uv,'zero_area_faces':zero,'exact_duplicate_world_faces':duplicates,'open_boundary_objects':boundary,'packed_images':[{'name':im.name,'packed':bool(im.packed_file)} for im in bpy.data.images if im.type=='IMAGE']})
 (d/'qa.json').write_text(json.dumps(q,indent=2));print(id,total,'UV',len(bad_uv),'boundaries',len(boundary),'duplicates',len(duplicates),flush=True)
