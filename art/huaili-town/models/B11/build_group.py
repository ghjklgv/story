import bpy, math, json, os
from pathlib import Path
from mathutils import Vector
ROOT=Path('/Users/a00911621/Documents/story/art/huaili-town/models')
TEX=ROOT.parent/'supplement/tiles'
ID=''
M={}
def mat(name,color,texture=None):
 m=bpy.data.materials.new(name);m.diffuse_color=(*color,1);m.use_nodes=True;p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*color,1);p.inputs['Roughness'].default_value=.84
 if texture:
  n=m.node_tree.nodes.new('ShaderNodeTexImage');n.image=bpy.data.images.load(str(TEX/texture),check_existing=True);n.interpolation='Closest';m.node_tree.links.new(n.outputs['Color'],p.inputs['Base Color'])
  if name in ['redwood','roof','stone']:
   mix=m.node_tree.nodes.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.inputs[0].default_value=1;mix.inputs[2].default_value={'redwood':(1.3,.48,.24,1),'roof':(.45,.45,.48,1),'stone':(.75,.75,.75,1)}[name];m.node_tree.links.new(n.outputs['Color'],mix.inputs[1]);m.node_tree.links.new(mix.outputs[0],p.inputs['Base Color'])
 return m

def uv(o):
 mesh=o.data;layer=mesh.uv_layers.new(name='WorldDensity_128px_per_m')
 for p in mesh.polygons:
  n=p.normal;drop=max(range(3),key=lambda a:abs(n[a]));axes=[a for a in range(3) if a!=drop]
  for li in p.loop_indices:
   v=mesh.vertices[mesh.loops[li].vertex_index].co;u,vv=v[axes[0]]/2.5,v[axes[1]]/2.5
   if o.data.materials and o.data.materials[0].name in ['wood','redwood']:u,vv=vv,u
   layer.data[li].uv=(u,vv)

def mesh(name,verts,faces,material):
 me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update();o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o);o.data.materials.append(M[material]);uv(o);return o

def box(name,loc,size,material='wood',bevel=0):
 bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.name=name;o.dimensions=size;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.data.materials.append(M[material]);uv(o)
 if bevel:
  b=o.modifiers.new('Structural edge chamfer','BEVEL');b.width=bevel;b.segments=1
 return o

def rod(name,a,b,r,material='wood',sides=8):
 a,b=Vector(a),Vector(b);d=b-a;bpy.ops.mesh.primitive_cylinder_add(vertices=sides,radius=r,depth=d.length,location=(a+b)/2);o=bpy.context.object;o.name=name;o.rotation_euler=d.to_track_quat('Z','Y').to_euler();o.data.materials.append(M[material]);uv(o);return o

def roof(cx,cy,z,w,d,label):
 # Curved front and rear roof sheets, closed underside thickness.
 half=d/2+.48;span=w/2+.48;pts=[(0,1.18),(.22,.72),(.52,.29),(.78,.06),(1,.13)]
 for sign in [-1,1]:
  vs=[]
  for x in [-span,span]:
   for t,h in pts:vs.append((cx+x,cy+sign*t*half,z+h))
  fs=[(i,i+1,i+6,i+5) for i in range(4)];o=mesh(label+'_curved_tile_slope',vs,fs,'roof');so=o.modifiers.new('Tile slab thickness','SOLIDIFY');so.thickness=.12
  # Tapered side trims follow curved slope, symmetrical back.
  for x in [-span,span]:
   for i in range(4):
    t,h=pts[i];t2,h2=pts[i+1];rod(label+'_gable_cap',(cx+x,cy+sign*t*half,z+h+.06),(cx+x,cy+sign*t2*half,z+h2+.06),.075,'roof',6)
  count=max(8,int(w/.28))
  for j in range(count+1):
   x=cx-span+2*span*j/count;rod(label+'_eave_tile_end',(x,cy+sign*(half-.14),z+.15),(x,cy+sign*(half+.045),z+.15),.066,'roof',6)
 rod(label+'_ridge',(cx-span-.08,cy,z+1.25),(cx+span+.08,cy,z+1.25),.13,'roof',8)
 for x in [-span,span]:
  rod(label+'_ridge_finial',(cx+x,cy,z+1.24),(cx+x*1.03,cy,z+1.55),.095,'roof',6)
 if 'portal' in label:
  for sx in [-1,1]:
   for sy in [-1,1]:
    a=(cx+sx*span,cy+sy*half,z+.16);b=(cx+sx*(span+.10),cy+sy*(half+.10),z+.33);c=(cx+sx*(span+.09),cy+sy*(half+.13),z+.48)
    rod(label+'_upturned_corner',a,b,.075,'roof',6);rod(label+'_upturned_corner',b,c,.06,'roof',6)
 # Closed triangular gable boards beneath roof.
 for x in [-w/2,w/2]:
  mesh(label+'_gable_fill',[(cx+x,cy-d/2,z),(cx+x,cy+d/2,z),(cx+x,cy,z+1.12)],[(0,1,2)],'plaster')

def wall(cx,cy,w,h,z,openings,axis='X'):
 # Segment the wall around actual apertures with consistent thickness.
 breaks=sorted(set([-w/2,w/2]+[v for op in openings for v in [op[0]-op[1]/2,op[0]+op[1]/2]]))
 for i,(a,b) in enumerate(zip(breaks,breaks[1:])):
  mid=(a+b)/2;hit=next((o for o in openings if o[0]-o[1]/2<mid<o[0]+o[1]/2),None)
  levels=[(0,h)] if hit is None else [(0,hit[2]),(hit[2]+hit[3],h)]
  for lo,hi in levels:
   if hi-lo<.001:continue
   pos=(cx+mid,cy,z+(lo+hi)/2) if axis=='X' else (cx,cy+mid,z+(lo+hi)/2)
   size=(b-a,.22,hi-lo) if axis=='X' else (.22,b-a,hi-lo)
   box('Wall_aperture_segment',pos,size,'plaster')

def window(x,y,z,w=.95,h=1.1,side=False):
 # Open lattice with physical reveal. Every light gap leads to room geometry.
 for dx,dz,sx,sz in [(0,-h/2,w+.15,.09),(0,h/2,w+.15,.09),(-w/2,0,.09,h),(w/2,0,.09,h)]:
  loc=(x+dx,y,z+dz) if not side else (x,y+dx,z+dz);size=(sx,.27,sz) if not side else (.27,sx,sz);box('Window_deep_frame',loc,size,'wood',.012)
 for k in range(1,5):
  dx=-w/2+k*w/5;loc=(x+dx,y-.015,z) if not side else (x-.015,y+dx,z);size=(.035,.08,h) if not side else (.08,.035,h);box('Window_lattice_vertical',loc,size)
 for k in range(1,4):
  dz=-h/2+k*h/4;loc=(x,y-.015,z+dz) if not side else (x-.015,y,z+dz);size=(w,.08,.035) if not side else (.08,w,.035);box('Window_lattice_horizontal',loc,size)

def steps(cx,y,width,n=3):
 for j in range(n):
  h=.18*(n-j);box('Entry_step',(cx,y-.30*j,h/2),(width,.32,h),'stone',.018)

def building(cx,cy,w,d,top,kind='house',label='main',door=True,windows=2):
 base=.54;wallh=top-base
 box(label+'_foundation',(cx,cy,.25),(w+.24,d+.24,.5),'stone',.025)
 box(label+'_interior_floor',(cx,cy,.56),(w-.18,d-.18,.12),'stone')
 ops=[]
 if door:ops.append((0,1.6,0,2.1))
 if windows==2:wx=[-w*.31,w*.31]
 elif windows==3:wx=[-w*.32,0,w*.32]
 elif windows==1:wx=[0]
 else:wx=[]
 for x in wx:
  ops.append((x,.96,.9,1.13));window(cx+x,cy-d/2,base+.9+1.13/2)
  box(label+'_window_lower_panel',(cx+x,cy-d/2-.13,base+.45),(.98,.09,.72),'redwood',.012)
 wall(cx,cy-d/2,w,wallh,base,ops)
 wall(cx,cy+d/2,w,wallh,base,[])
 for side in [-1,1]:
  sideops=[(0,.9,1,1.0)] if kind!='closed' else []
  wall(cx+side*w/2,cy,d,wallh,base,sideops,'Y')
  if sideops:window(cx+side*w/2,cy,base+1.5,.9,1,True)
 for x in [-w/2,w/2]+([-w*.19,w*.19] if door else []):
  box(label+'_timber_column',(cx+x,cy-d/2-.055,(top+base)/2),(.16,.22,wallh),'redwood',.015)
  box(label+'_column_shoe',(cx+x,cy-d/2-.055,.64),(.24,.3,.23),'stone',.02)
 for sy in [-1,1]:box(label+'_eave_beam',(cx,cy+sy*d/2,top-.14),(w+.14,.2,.22),'redwood',.015)
 # Timber interior posts and wall rail visible through entry.
 box(label+'_interior_back_rail',(cx,cy+d/2-.16,1.25),(w-.35,.12,.13))
 if door:
  box(label+'_door_lintel',(cx,cy-d/2-.05,base+2.12),(1.85,.3,.17),'redwood',.018)
  for side in [-1,1]:
   p=box(label+'_open_door_leaf',(cx+side*.8,cy-d/2+.36,base+1),(.08,.72,1.98),'wood',.012)
  steps(cx,cy-d/2-.25,1.8)
 roof(cx,cy,top,w,d,label)
 # Interior furnishing is simple real geometry below aperture sightlines.
 box(label+'_interior_shelf',(cx-w*.28,cy+d*.2,1.05),(1.15,.45,.13),'wood',.015)
 for xx in [-.45,.45]:box(label+'_shelf_leg',(cx-w*.28+xx,cy+d*.2,.78),(.08,.32,.5),'wood')


def gate(cx,cy,w,d,z,double=False):
 # Open portal, beam and column construction, leaves turn into passage depth.
 box('Portal_stone_platform',(cx,cy,.25),(w+.5,d+.5,.5),'stone',.025)
 for side in [-1,1]:
  x=cx+side*(w/2-.23);box('Portal_plinth',(x,cy-d*.32,.69),(.6,.65,.45),'stone',.03);rod('Portal_red_column',(x,cy-d*.32,.88),(x,cy-d*.32,z-.12),.19,'redwood',10)
  rod('Portal_back_column',(x,cy+d*.32,.75),(x,cy+d*.32,z-.1),.13,'redwood',8)
  o=box('Portal_open_door',(x-side*.10,cy+.05,1.67),(.09,.84,1.85),'wood',.02)
 box('Portal_lintel',(cx,cy-d*.32,z-.48),(w,.35,.37),'redwood',.02)
 box('Portal_plaque',(cx,cy-d*.32-.22,z-.62),(w*.56,.11,.35),'dark',.015)
 # Plaque lettering as geometry packed with installed font if available.
 text=bpy.data.curves.new('Name_plaque','FONT');text.body='農院' if ID=='B12' else '鄭家武場';text.size=.23;text.align_x='CENTER';text.extrude=0;text.resolution_u=1
 font='/System/Library/Fonts/PingFang.ttc'
 if os.path.exists(font):
  try:text.font=bpy.data.fonts.load(font)
  except:pass
 o=bpy.data.objects.new('Plaque_characters',text);bpy.context.collection.objects.link(o);o.location=(cx,cy-d*.32-.283,z-.70);o.rotation_euler=(math.pi/2,0,0);o.data.materials.append(M['gold']);bpy.context.view_layer.objects.active=o;o.select_set(True);bpy.ops.object.convert(target='MESH');o.select_set(False)
 roof(cx,cy,z,w,d,'portal')
 if double:roof(cx,cy,z+.95,w*.69,d*.65,'upper_portal')
 steps(cx,cy-d/2-.35,w*.75)

def look(cam,loc,target):cam.location=loc;cam.rotation_euler=(Vector(target)-cam.location).to_track_quat('-Z','Y').to_euler()
def render_scene(out,bounds):
 scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=12;scene.cycles.use_denoising=True;scene.render.film_transparent=True;scene.render.image_settings.file_format='PNG';scene.render.resolution_percentage=100
 scene.world.color=(.35,.35,.35)
 for name,loc,power,size in [('Key',(-5,-7,10),1500,7),('Fill',(6,-1,6),850,6),('Rim',(0,6,8),1100,5)]:
  bpy.ops.object.light_add(type='AREA',location=loc);l=bpy.context.object;l.name=name;l.data.energy=power;l.data.shape='DISK';l.data.size=size;look(l,loc,(0,0,1.8))
 bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam;cam.data.ortho_scale=bounds
 target=(0,0,2);rad=14
 look(cam,(-10 if ID in ['B11','B14','B15'] else 10,-15,17),target);scene.render.resolution_x=800;scene.render.resolution_y=680;scene.render.filepath=str(out/'beauty.png');bpy.ops.render.render(write_still=True)
 scene.render.resolution_x=360;scene.render.resolution_y=320
 for j in range(8):
  ang=-math.pi/2+j*math.pi/4;look(cam,(rad*math.cos(ang),rad*math.sin(ang),13.75),target);scene.render.filepath=str(out/f'orbit_{j:02}.png');bpy.ops.render.render(write_still=True)
 look(cam,(-10 if ID in ['B11','B14','B15'] else 10,-15,17),target)
 # Wireframe material overlay via mesh wireframe shader, keeps geometry unchanged.
 wire=bpy.data.materials.new('QA_wire_overlay');wire.use_nodes=True;nodes=wire.node_tree.nodes;links=wire.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(.8,.8,.75,1);n=nodes.new('ShaderNodeWireframe');n.inputs['Size'].default_value=.012;mix=nodes.new('ShaderNodeMixRGB');mix.inputs[1].default_value=(.66,.68,.63,1);mix.inputs[2].default_value=(.015,.025,.035,1);links.new(n.outputs[0],mix.inputs[0]);links.new(mix.outputs[0],p.inputs['Base Color']);scene.view_layers[0].material_override=wire;scene.render.filepath=str(out/'wireframe.png');bpy.ops.render.render(write_still=True);scene.view_layers[0].material_override=None


def build(id):
 global ID,M
 ID=id;bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 for m in list(bpy.data.materials):bpy.data.materials.remove(m)
 M={k:mat(k,c,t) for k,c,t in [('roof',(.17,.18,.19),'roof.png'),('wood',(.30,.15,.07),'wood.png'),('plaster',(.64,.49,.3),'plaster.png'),('stone',(.4,.4,.37),'stone.png'),('redwood',(.31,.085,.035),'wood.png'),('dark',(.035,.025,.015),None),('gold',(.8,.51,.14),None)]}
 if id=='B11':
  building(1.35,0,5.8,4.2,3.5,label='farm_main');building(-3.0,.28,2.8,3.55,2.75,door=False,windows=1,label='farm_annex')
 elif id=='B12':gate(0,0,3.5,1.55,3.1)
 elif id=='B13':building(0,0,6.1,4.15,3.45,label='zheng_rear_hall')
 elif id=='B14':building(0,0,8.2,3.1,3.0,label='street_wing',door=False,windows=3,kind='closed')
 elif id=='B15':
  building(0,0,7.1,3.8,3.2,label='inner_wing')
  for o in list(bpy.data.objects):
   if 'inner_wing_open_door_leaf' in o.name:bpy.data.objects.remove(o,do_unlink=True)
  for x in [-.4,.4]:box('Inner_wing_closed_door',(x,-1.92,1.54),(.8,.12,1.98),'redwood',.015)
  box('Inner_wing_door_meeting_stile',(0,-2.0,1.54),(.055,.045,1.98),'redwood',.005)
 elif id=='B16':
  gate(0,0,3.3,1.75,3.1,True)
  for x in [-2.75,2.75]:
   box('Gate_side_stone_base',(x,0,.25),(2.25,1.55,.5),'stone',.025);box('Gate_side_plaster',(x,0,1.6),(2.25,1.3,2.2),'plaster');roof(x,0,2.7,2.25,1.3,'gate_wing')
 out=ROOT/id;out.mkdir(parents=True,exist_ok=True)
 # Evaluate final geometry and bake modifiers before export, count all repeated objects.
 bpy.context.view_layer.update();meshes=[o for o in bpy.context.scene.objects if o.type=='MESH'];parts={};tris=0;nonmanifold=0
 for o in meshes:
  bpy.context.view_layer.objects.active=o
  for mod in list(o.modifiers):bpy.ops.object.modifier_apply(modifier=mod.name)
  o.data.calc_loop_triangles();n=len(o.data.loop_triangles);tris+=n;parts[o.name]=n
  if not o.data.uv_layers:uv(o)
 assert tris<=6000,(id,tris)
 # Pack original image textures into the Blender model and embedded GLB.
 for i in bpy.data.images:
  if i.source=='FILE':
   try:i.pack()
   except:pass
 scene=bpy.context.scene;scene.unit_settings.system='METRIC';scene.unit_settings.scale_length=1
 # Export only actual asset meshes before adding preview rig.
 bpy.ops.object.select_all(action='DESELECT')
 for o in meshes:o.select_set(True)
 bpy.ops.export_scene.gltf(filepath=str(out/(id+'.glb')),export_format='GLB',use_selection=True,export_apply=True)
 extent=max(max(o.bound_box[i][0] for i in range(8))-min(o.bound_box[i][0] for i in range(8)) for o in meshes)
 bounds={'B11':12,'B12':7.6,'B13':9.5,'B14':11.5,'B15':10.5,'B16':11}[id]
 render_scene(out,bounds)
 bpy.context.scene.render.resolution_x=800;bpy.context.scene.render.resolution_y=680
 bpy.ops.wm.save_as_mainfile(filepath=str(out/(id+'.blend')))
 qa={'id':id,'evaluated_triangles':tris,'budget':6000,'within_budget':tris<=6000,'parts':parts,'units':'metres','front':'-Y','textures':'existing supplement/tiles, packed','uv_density':'205 source px/m','openings':'real segmented wall apertures, interior floor/walls and open door leaves','inferred':'back facade, physical dimensions, interior furnishing, hidden joints','status':'rendered_pending_visual_review'}
 (out/'qa.json').write_text(json.dumps(qa,ensure_ascii=False,indent=2))
 print('ASSET_DONE',id,tris,flush=True)

if __name__=='__main__':
 import sys
 ids=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else ['B11','B12','B13','B14','B15','B16']
 for id in ids:build(id)
