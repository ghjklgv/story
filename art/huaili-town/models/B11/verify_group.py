import bpy,json,math
from pathlib import Path
from mathutils import Vector
root=Path('/Users/a00911621/Documents/story/art/huaili-town/models')
for n in range(11,17):
 id=f'B{n}';d=root/id;bpy.ops.wm.open_mainfile(filepath=str(d/(id+'.blend')))
 report=json.loads((d/'qa.json').read_text());total=0;duplicates=0;zero=0;known=set();missing_uv=[];bounds=[]
 for o in bpy.context.scene.objects:
  if o.type!='MESH':continue
  m=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh();m.calc_loop_triangles();total+=len(m.loop_triangles)
  if not m.uv_layers:missing_uv.append(o.name)
  for tri in m.loop_triangles:
   vs=[o.matrix_world@m.vertices[i].co for i in tri.vertices]
   if (vs[1]-vs[0]).cross(vs[2]-vs[0]).length<1e-8:zero+=1
   key=tuple(sorted(tuple(round(float(c),5) for c in v) for v in vs))
   if key in known:duplicates+=1
   known.add(key)
  bounds.extend([o.matrix_world@Vector(v) for v in o.bound_box])
 textures=[{'name':i.name,'packed':bool(i.packed_file),'size':list(i.size)} for i in bpy.data.images if i.source=='FILE']
 rayhit=bpy.context.scene.ray_cast(bpy.context.evaluated_depsgraph_get(),Vector((1.35 if id=='B11' else 0,-8,1.45)),Vector((0,1,0)),distance=20)
 report['doorway_ray']={'hit':bool(rayhit[0]),'first_y':round(rayhit[1].y,3) if rayhit[0] else None,'object':rayhit[4].name if rayhit[0] else None}
 report.update({'reopened_triangles':total,'duplicate_world_triangles':duplicates,'zero_area_triangles':zero,'missing_uv_objects':missing_uv,'textures':textures,'dimensions_m':[round(max(v[a] for v in bounds)-min(v[a] for v in bounds),3) for a in range(3)],'review_status':'reopened_and_measured'})
 (d/'qa.json').write_text(json.dumps(report,ensure_ascii=False,indent=2));print(id,total,'duplicate',duplicates,'zero',zero,'missingUV',missing_uv)
