import bpy
import bmesh
import json
import sys
from pathlib import Path
from mathutils import Vector

ROOT = Path(__file__).resolve().parent
ids = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [f'B{i:02}' for i in range(1,24)]
summary=[]
for id in ids:
    folder=ROOT/id
    bpy.ops.wm.open_mainfile(filepath=str(folder/(id+'.blend')))
    graph=bpy.context.evaluated_depsgraph_get()
    total=0
    zero=0
    duplicates=0
    seen=set()
    meshes=[]
    for instance in graph.object_instances:
        o=instance.object
        if o.type!='MESH':
            continue
        me=o.to_mesh()
        me.calc_loop_triangles()
        total+=len(me.loop_triangles)
        for tri in me.loop_triangles:
            if tri.area<1e-10:
                zero+=1
            key=tuple(sorted(tuple(round(x,5) for x in instance.matrix_world@me.vertices[v].co) for v in tri.vertices))
            if key in seen:
                duplicates+=1
            seen.add(key)
        meshes.append({'name':o.name,'tris':len(me.loop_triangles),'uv':bool(me.uv_layers)})
        o.to_mesh_clear()
    rays=[]
    samples={'B01':[(0,1)],'B03':[(-.9,1.76),(.9,1.76)],'B04':[(.65,2.5)]}
    for x,z in samples.get(id,[]):
        hit,loc,norm,face,obj,mat=bpy.context.scene.ray_cast(graph,Vector((x,-10,z)),Vector((0,1,0)),distance=25)
        rays.append({'origin':[x,-10,z],'direction':[0,1,0],'hit':hit,'hit_y':loc.y if hit else None,'object':obj.name if obj else None})
    # Reopen and render a real triangle-edge overlay from the saved camera.
    material_links=[]
    for m in bpy.data.materials:
        if not m.use_nodes:
            continue
        nodes=m.node_tree.nodes
        p=nodes.get('Principled BSDF')
        if not p:
            continue
        wire=nodes.new('ShaderNodeWireframe')
        wire.use_pixel_size=True
        wire.inputs['Size'].default_value=.65
        mix=nodes.new('ShaderNodeMixRGB')
        mix.inputs[2].default_value=(.015,.015,.015,1)
        base=p.inputs['Base Color']
        if base.is_linked:
            m.node_tree.links.new(base.links[0].from_socket,mix.inputs[1])
        else:
            mix.inputs[1].default_value=base.default_value
        m.node_tree.links.new(wire.outputs[0],mix.inputs[0])
        m.node_tree.links.new(mix.outputs[0],base)
    scene=bpy.context.scene
    scene.render.resolution_x=640
    scene.render.resolution_y=640
    scene.render.resolution_percentage=100
    scene.render.filepath=str(folder/'wireframe.png')
    bpy.ops.render.render(write_still=True)
    result={'id':id,'reopened_blend':True,'evaluated_tris':total,'within_6000':total<=6000,'zero_area_triangles':zero,'duplicate_world_triangles':duplicates,'all_meshes_have_uv':all(m['uv'] for m in meshes),'mesh_count':len(meshes),'ray_tests':rays,'components':meshes}
    (folder/'independent-audit.json').write_text(json.dumps(result,ensure_ascii=False,indent=2))
    summary.append(result)
(ROOT/'independent-audit.json').write_text(json.dumps(summary,ensure_ascii=False,indent=2))
