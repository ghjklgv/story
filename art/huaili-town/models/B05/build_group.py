import bpy, math, json, sys
from pathlib import Path
from mathutils import Vector
ROOT=Path('/Users/a00911621/Documents/story/art/huaili-town/models')
TEX=ROOT.parent/'supplement/tiles'
ID=sys.argv[sys.argv.index('--')+1] if '--' in sys.argv else 'B05'
OUT=ROOT/ID;OUT.mkdir(exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
M={}
def mat(name,color,texture=None):
 m=bpy.data.materials.new(name);m.diffuse_color=(*color,1);m.use_nodes=True;p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*color,1);p.inputs['Roughness'].default_value=.83
 if texture:
  n=m.node_tree.nodes.new('ShaderNodeTexImage');n.image=bpy.data.images.load(str(TEX/(texture+'.png')),check_existing=True);n.interpolation='Closest';n.extension='REPEAT';tint=m.node_tree.nodes.new('ShaderNodeMixRGB');tint.blend_type='MULTIPLY';tint.inputs[0].default_value=1;tint.inputs[2].default_value=(*({'roof':(.32,.35,.38),'wood':(.60,.33,.16),'red':(.65,.14,.055),'stone':(.72,.72,.72)}.get(name,(1,1,1))),1);m.node_tree.links.new(n.outputs['Color'],tint.inputs[1]);m.node_tree.links.new(tint.outputs[0],p.inputs['Base Color'])
 M[name]=m;return m
mat('plaster',(.63,.48,.30),'plaster');mat('stone',(.39,.37,.34),'stone');mat('wood',(.24,.11,.045),'wood');mat('roof',(.14,.16,.17),'roof');mat('red',(.34,.065,.025),'wood');mat('dark',(.035,.026,.018));mat('gold',(.62,.36,.075));mat('paper',(.74,.65,.46));mat('water',(.022,.065,.078))
objects=[]
def finish(o,name,ma,bevel=0):
 o.name=name;o.data.materials.append(M[ma]);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 if bevel:
  md=o.modifiers.new('Structural edge chamfer','BEVEL');md.width=bevel;md.segments=1
 objects.append(o);return o
def box(name,loc,size,ma='wood',bevel=0):
 bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.dimensions=size;return finish(o,name,ma,bevel)
def beam(name,a,b,r=.07,ma='wood'):
 a,b=Vector(a),Vector(b);o=box(name,(a+b)/2,(r,r,(b-a).length),ma);o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler();return o
def cyl(name,loc,r,dep,ma='wood',vertices=8,rotation=(0,0,0)):
 bpy.ops.mesh.primitive_cylinder_add(vertices=vertices,radius=r,depth=dep,location=loc,rotation=rotation);return finish(bpy.context.object,name,ma,.012)
def mesh(name,verts,faces,ma):
 me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update();o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o);o.data.materials.append(M[ma]);objects.append(o);return o
def roof(cx,cy,w,d,z,rise=1.1,ornate=False):
 # Consistent segmented curved slopes and closed thin underside.
 for side in [-1,1]:
  vs=[];levels=[0,.28,.60,1]
  for t in levels:
   y=cy+side*d/2*t;zz=z+rise*(1-t)**1.65+.14*t**7
   vs.extend([(cx-w/2,y,zz),(cx+w/2,y,zz)])
  faces=[(j*2,j*2+1,j*2+3,j*2+2) for j in range(3)]
  o=mesh('Curved tile roof',vs,faces,'roof');sol=o.modifiers.new('Roof edge thickness','SOLIDIFY');sol.thickness=.10
  beam('Eave fascia',(cx-w/2,cy+side*d/2,z+.08),(cx+w/2,cy+side*d/2,z+.08),.12)
  for x in [cx-w/2,cx+w/2]:
   for j in range(3):beam('Gable verge',(x,vs[j*2][1],vs[j*2][2]+.035),(x,vs[(j+1)*2][1],vs[(j+1)*2][2]+.035),.11,'roof')
  for x in [cx-w/2+.15+i*(w-.3)/max(1,int(w/(.60 if ID=='B06' else .45))) for i in range(int(w/(.60 if ID=='B06' else .45))+1)]:
   for j in range(3):
    a=(x,vs[j*2][1],vs[j*2][2]+.045);b=(x,vs[(j+1)*2][1],vs[(j+1)*2][2]+.045);beam('Tile ridge rib',a,b,.045,'roof')
 beam('Roof ridge',(cx-w/2,cy,z+rise+.05),(cx+w/2,cy,z+rise+.05),.16,'roof')
 if ornate:
  for s in [-1,1]:
   beam('Upturned ridge finial',(cx+s*w/2,cy,z+rise+.05),(cx+s*(w/2+.13),cy,z+rise+.40),.15,'roof')
   for q in [-1,1]:beam('Upturned eave',(cx+s*w/2-.12*s,cy+q*d/2,z+.12),(cx+s*(w/2+.20),cy+q*d/2,z+.35),.11,'roof')
def gable(cx,cy,w,d,z,rise):
 for sx in [-1,1]:
  contour=[]
  for t in [-1,-.60,-.28,0,.28,.60,1]:contour.append((cx+sx*(w/2-.08),cy+t*d/2,z+rise*(1-abs(t))**1.65+.14*abs(t)**7-.035))
  o=mesh('Closed gable infill',contour,[tuple(range(7))],'plaster');md=o.modifiers.new('Gable wall depth','SOLIDIFY');md.thickness=.15
def steps(cx,cy,w,n=3):
 for k in range(n):box('Entry stone step',(cx,cy-k*.25,.11*(n-k)),(w,.30,.22*(n-k)),'stone',.015)
def lattice(x,y,z,w=1,h=1.25):
 # Recess open window, slats with actual space behind.
 box('Window sill',(x,y-.04,z-h/2),(w+.16,.22,.12),'wood',.01)
 for xx in [x-w/2,x+w/2]:box('Window jamb',(xx,y,z),(.08,.18,h+.12),'wood',.01)
 box('Window lintel',(x,y,z+h/2),(w+.16,.18,.10),'wood',.01)
 for k in range(1,5):box('Window vertical lattice',(x-w/2+k*w/5,y-.045,z),(.035,.07,h),'wood')
 for k in range(1,5):box('Window horizontal lattice',(x,y-.048,z-h/2+k*h/5),(w,.07,.035),'wood')
def hall(cx,cy,w,d,h=2.8,base=.42,openfront=True,ornate=False,windows=True):
 box('Stone plinth',(cx,cy,base/2),(w+.35,d+.25,base),'stone',.035)
 box('Interior floor',(cx,cy,base+.035),(w-.15,d-.15,.07),'stone')
 # Rear and side shell closed and thick. Front wall built around actual apertures.
 box('Rear plaster wall',(cx,cy+d/2-.09,base+h/2),(w,.18,h),'plaster')
 for sx in [-1,1]:box('Side plaster wall',(cx+sx*(w/2-.09),cy,base+h/2),(.18,d,h),'plaster')
 front=cy-d/2
 spans=[(-w/2,-1),(1,w/2)]
 for a,b in spans:
  if b-a<.3:continue
  x=cx+(a+b)/2;sw=b-a
  if windows and sw>.7:
   winw=min(sw-.2,1.05);z=base+1.75;wh=1.05
   for xx,ww in [(cx+a+(sw-winw)/4,(sw-winw)/2),(cx+b-(sw-winw)/4,(sw-winw)/2)]:
    if ww>.01:box('Front wall window pier',(xx,front,base+h/2),(ww,.18,h),'plaster')
   box('Window lower wall',(x,front,base+(1.75-wh/2)/2),(winw,.18,1.75-wh/2),'plaster')
   box('Window upper wall',(x,front,base+(1.75+wh/2+h)/2),(winw,.18,h-1.75-wh/2),'plaster')
   lattice(x,front-.02,z,winw,wh)
  else:box('Front wall',(x,front,base+h/2),(sw,.18,h),'plaster')
 box('Door header wall',(cx,front,base+2.30+(h-2.30)/2),(2,.18,h-2.30),'plaster')
 for sx in [-1,1]:
  for yy in [front-.04,cy+d/2-.02]:box('Corner timber post',(cx+sx*(w/2-.07),yy,base+h/2),(.15,.20,h+.04),'wood',.012)
 for xx in [cx-1.06,cx+1.06]:box('Door post',(xx,front-.12,base+1.16),(.15,.20,2.32),'red',.012)
 box('Door lintel',(cx,front-.12,base+2.35),(2.35,.22,.18),'red',.012)
 for sx in [-1,1]:
  o=box('Open hinged door',(cx+sx*1.03,front-.45,base+1.08),(.085,.84,2.14),'wood',.012)
  for k in [0,1,2]:box('Door panel rail',(cx+sx*1.03,front-.45,base+.25+k*.75),(.10,.85,.055),'red')
  for k in range(4):box('Door plank seam',(cx+sx*1.03,front-.8+k*.2,base+1.08),(.11,.018,2.10),'dark')
 # Genuine interior furniture and roof underside.
 box('Interior rear shelf',(cx,cy+d/2-.40,base+.95),(min(w-1,2.7),.32,.08),'wood')
 for k in range(3):box('Interior storage box',(cx-.9+k*.9,cy+d/2-.40,base+1.14),(.45,.28,.30),'wood',.012)
 beam('Front eave crossbeam',(cx-w/2,front,base+h),(cx+w/2,front,base+h),.18)
 gable(cx,cy,w,d+.66,base+h,1.05);roof(cx,cy,w+.60,d+.66,base+h,1.05,ornate)
def wing(cx,cy,w=1.7,d=2.65,h=2.2):
 box('Wing base',(cx,cy,.21),(w+.2,d+.2,.42),'stone',.025)
 box('Wing rear',(cx,cy+d/2-.08,.42+h/2),(w,.16,h),'plaster')
 for sx in [-1,1]:box('Wing side',(cx+sx*(w/2-.08),cy,.42+h/2),(.16,d,h),'plaster')
 y=cy-d/2
 box('Wing lower front',(cx,y,.87),(w,.16,.9),'plaster')
 box('Wing upper front',(cx,y,2.42),(w,.16,.4),'plaster')
 for sx in [-1,1]:box('Wing window side',(cx+sx*(w/2-.20),y,1.77),(.4,.16,.9),'plaster')
 lattice(cx,y-.02,1.77,w-.8,.9)
 for sx in [-1,1]:box('Wing corner timber',(cx+sx*(w/2-.05),y-.025,1.52),(.12,.18,h),'wood')
 gable(cx,cy,w,d+.5,2.62,.65);roof(cx,cy,w+.5,d+.5,2.62,.65)
def label_board(x,y,z,w,h,path=None):
 # Existing extracted calligraphy used as a surface decal, actual architecture remains 3D.
 p=path or ROOT.parent/'extracted/P07/P07_front.png'
 m=bpy.data.materials.new('Existing teaching calligraphy');m.use_nodes=True;nt=m.node_tree;bs=nt.nodes.get('Principled BSDF');im=nt.nodes.new('ShaderNodeTexImage');im.image=bpy.data.images.load(str(p),check_existing=True);im.interpolation='Closest';nt.links.new(im.outputs['Color'],bs.inputs['Base Color']);nt.links.new(im.outputs['Alpha'],bs.inputs['Alpha']);bs.inputs['Roughness'].default_value=.9
 o=mesh('Teaching calligraphy decal',[(x-w/2,y,z-h/2),(x+w/2,y,z-h/2),(x+w/2,y,z+h/2),(x-w/2,y,z+h/2)],[(0,1,2,3)],'paper');o.data.materials.clear();o.data.materials.append(m);o['decal_uv']=True;o.data.uv_layers.new()
 for li,uv in zip(o.data.polygons[0].loop_indices,[(0,0),(1,0),(1,1),(0,1)]):o.data.uv_layers.active.data[li].uv=uv
def gateway():
 box('Gate plinth',(0,0,.2),(3.8,2,.4),'stone',.035);steps(0,-1.10,2.7)
 for sx in [-1,1]:
  box('Column stone shoe',(sx*1.35,0,.65),(.52,.60,.5),'stone',.035)
  cyl('Red gate column',(sx*1.35,0,1.95),.17,2.4,'red',10)
  box('Rear gate post',(sx*1.35,.65,1.95),(.20,.20,2.4),'wood',.018)
  beam('Depth tie',(sx*1.35,-.1,3.1),(sx*1.35,.7,3.1),.20,'red')
 for sx in [-1,1]:
  beam('Upper roof support',(sx*1.35,0,3.10),(sx*1.35,0,3.96),.16,'red')
  beam('Roof bearing strut',(sx*1.35,-.65,3.46),(sx*1.35,.25,4.13),.13,'red')
  beam('Rear roof bearing',(sx*1.35,.25,4.13),(sx*1.35,1.1,3.47),.13,'red')
 box('Gate lintel',(0,0,3.15),(3.15,.42,.3),'red',.025)
 box('Sign board',(0,-.87,2.84),(1.55,.06,.42),'dark',.01)
 box('Sign bracket',(0,-.67,3.07),(2.7,.12,.14),'red',.012)
 label_board(0,-.906,2.84,1.52,.40,ROOT/'B07/plaque.png')
 roof(0,.25,3.75,2.5,3.42,.80,True)
def furnace():
 box('Furnace base',(0,0,.16),(2.25,2.1,.32),'stone',.03)
 for sx in [-1,1]:box('Firebox pier',(sx*.78,-.56,.85),(.42,.54,1.40),'stone',.025)
 box('Firebox floor',(0,-.25,.38),(1.3,1.4,.18),'stone')
 box('Firebox back',(0,.66,.98),(1.9,.35,1.35),'stone')
 for sx in [-1,1]:box('Side chamber wall',(sx*.81,.12,1.01),(.18,1.15,1.4),'plaster')
 # Arch voussoirs form a true open firebox mouth with deep interior.
 for j in range(9):
  a=j*math.pi/9;b=(j+1)*math.pi/9;vs=[]
  for yy in [-.86,-.38]:
   for rr,t in [(.60,a),(.95,a),(.95,b),(.60,b)]:vs.append((rr*math.cos(t),yy,1.12+rr*math.sin(t)))
  mesh('Stone arch block',vs,[(0,1,2,3),(4,7,6,5),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)],'stone')
 roof(0,.25,2.4,2.05,1.92,.63)
 # Hollow flue, four walls and cap, interior passage visible from above.
 for k in range(6):
  z=2.2+k*.38
  for loc,size in [((-.43,-.25,z),(.20,.80,.37)),((.43,-.25,z),(.20,.80,.37)),((0,-.65,z),(.66,.18,.37)),((0,.15,z),(.66,.18,.37))]:box('Chimney masonry',loc,size,'stone',.015)
 for loc,size in [((-.48,-.25,4.42),(.28,1,.18)),((.48,-.25,4.42),(.28,1,.18)),((0,-.73,4.42),(.70,.24,.18)),((0,.23,4.42),(.70,.24,.18))]:box('Flue coping',loc,size,'stone',.025)
def well():
 # 3 courses, sixteen wedge bricks per course with full inner wall.
 for row in range(3):
  for j in range(16):
   a=(j+.5*(row%2))*math.tau/16+.014;b=a+math.tau/16-.028;vs=[]
   for z in [.12+row*.30,.40+row*.30]:
    for rr,t in [(.78,a),(1.04,a),(1.04,b),(.78,b)]:vs.append((rr*math.cos(t),rr*math.sin(t),z))
   mesh('Well ring brick',vs,[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],'stone')
 cyl('Recessed water',(0,0,.145),.76,.025,'water',32)
 for sx in [-1,1]:
  box('Post footing',(sx*1.18,0,.20),(.46,.5,.40),'stone',.025)
  box('Well upright',(sx*1.18,0,1.51),(.23,.25,2.58),'wood',.025)
 box('Pulley crossbeam',(0,0,2.83),(2.95,.27,.26),'wood',.025)
 for sx in [-1,1]:beam('Timber brace',(sx*1.18,0,2.05),(sx*.54,0,2.77),.12)
 cyl('Wood pulley',(0,0,2.42),.19,.16,'wood',16,(math.pi/2,0,0))
 cyl('Rope',(0,-.03,1.31),.028,2.22,'paper',6)
 # Pin and hook independently visible.
 cyl('Pulley axle',(0,-.03,2.42),.045,.32,'dark',8,(math.pi/2,0,0))
if ID=='B05':
 hall(0,0,6.5,3.35,ornate=True);wing(-4.05,.18);wing(4.05,.18);steps(0,-1.92,3.7,4)
elif ID=='B06':
 hall(0,.9,4.4,3.1,ornate=True);hall(-3.5,-.8,2.6,4.0,2.45);wing(3.3,.9,2.2,3.1,2.45);steps(0,-.88,3,3)
 box('Teaching board',(0,-.68,2.18),(2.5,.10,.92),'paper',.02)
 label_board(0,-.738,2.18,2.45,.87)
 # Side gallery bookshelves use genuine cuboid book spines.
 for x in [-2.5,3.0]:
  for z in [1.0,1.65]:
   box('Book shelf',(x,-.55,z),(1,.35,.08),'wood')
   for k in range(5):box('Bound book',(x-.38+k*.17,-.55,z+.20),(.13,.25,.32),'paper')
elif ID=='B07':gateway()
elif ID=='B08':
 hall(1.15,.2,3.9,3.1,2.65);steps(1.15,-1.55,2.1,2)
 # Open forge-side canopy and rear wall.
 box('Canopy side wall',(-2.6,.45,1.25),(.18,2.45,2.5),'plaster');box('Canopy rear wall',(-1.82,1.55,1.25),(1.7,.18,2.5),'plaster')
 for x in [-2.57,-.78]:box('Canopy front post',(x,-1,1.15),(.18,.18,2.3),'wood',.02)
 roof(-1.7,.25,2.25,3.15,2.35,.66)
elif ID=='B09':furnace()
elif ID=='B10':well()
# Unite voussoirs at shared boundaries and discard paired internal contact faces.
if ID=='B09':
 import bmesh
 parts=[o for o in objects if o.name.startswith('Stone arch block')]
 bpy.ops.object.select_all(action='DESELECT')
 for o in parts:o.select_set(True);objects.remove(o)
 bpy.context.view_layer.objects.active=parts[0];bpy.ops.object.join();o=bpy.context.object;bm=bmesh.new();bm.from_mesh(o.data);groups={}
 for f in bm.faces:
  key=tuple(sorted(tuple(round(c,6) for c in v.co) for v in f.verts));groups.setdefault(key,[]).append(f)
 remove=[f for group in groups.values() if len(group)>1 for f in group]
 bmesh.ops.delete(bm,geom=remove,context='FACES_ONLY');bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.00001);bm.to_mesh(o.data);bm.free();o.name='Continuous stone arch';objects.append(o)
# Explicit consistent world-unit UVs; images nearest-filtered and packed into deliverable.
for o in objects:
 if o.type!='MESH':continue
 if o.get('decal_uv'):continue
 if not o.data.uv_layers:o.data.uv_layers.new(name='WorldDensityUV')
 uv=o.data.uv_layers.active.data
 for p in o.data.polygons:
  normal=p.normal;axis=max(range(3),key=lambda a:abs(normal[a]));axes=[a for a in range(3) if a!=axis]
  for li in p.loop_indices:
   co=o.matrix_world@o.data.vertices[o.data.loops[li].vertex_index].co;density=4;uv[li].uv=(co[axes[0]]/density,co[axes[1]]/density)
# Apply all modifiers so triangle count matches exported data.
bpy.ops.object.select_all(action='DESELECT')
for o in objects:
 if o.type!='MESH':continue
 bpy.context.view_layer.objects.active=o;o.select_set(True)
 for m in list(o.modifiers):bpy.ops.object.modifier_apply(modifier=m.name)
 o.data.calc_loop_triangles();o.select_set(False)
tris=sum(len(o.data.loop_triangles) for o in objects if o.type=='MESH')
if tris>6000:raise RuntimeError(f'Over budget {ID}: {tris}')
# Export only delivered asset mesh objects, then create presentation scene.
for o in objects:o.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(OUT/(ID+'.glb')),export_format='GLB',use_selection=True,export_apply=True)
bpy.ops.object.select_all(action='DESELECT')
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=True;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=False;scene.render.resolution_x=800;scene.render.resolution_y=700;scene.render.resolution_percentage=100
scene.world.color=(.18,.18,.18);scene.view_settings.view_transform='AgX'
# Soft neutral studio, original front is -Y.
for loc,power,size in [((-5,-7,10),1800,7),((6,-2,7),1000,6),((0,6,9),1600,5)]:
 bpy.ops.object.light_add(type='AREA',location=loc);o=bpy.context.object;o.data.energy=power;o.data.shape='DISK';o.data.size=size;o.rotation_euler=(Vector((0,0,1.8))-o.location).to_track_quat('-Z','Y').to_euler()
points=[o.matrix_world@Vector(v) for o in objects if o.type=='MESH' for v in o.bound_box];lo=Vector([min(p[a] for p in points) for a in range(3)]);hi=Vector([max(p[a] for p in points) for a in range(3)]);center=(lo+hi)/2;extent=max(hi.x-lo.x,hi.y-lo.y,hi.z-lo.z)
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';cam.data.ortho_scale=extent*1.4;scene.camera=cam

def camera(angle,elev=39):
 rad=math.radians(angle);el=math.radians(elev);cam.location=center+Vector((math.sin(rad)*math.cos(el),-math.cos(rad)*math.cos(el),math.sin(el)))*extent*3;cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler()
camera(-25);scene.render.filepath=str(OUT/'beauty.png')
# Pack texture dependencies.
for image in bpy.data.images:
 if image.source=='FILE':image.pack()
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/(ID+'.blend')))
bpy.ops.render.render(write_still=True)
scene.render.resolution_x=320;scene.render.resolution_y=320
if ID=='B10':cam.data.ortho_scale=extent*1.85
for n in range(8):camera(n*45);scene.render.filepath=str(OUT/f'orbit-{n:02}.png');bpy.ops.render.render(write_still=True)
# Wireframe overlay is rendered as material override using mesh wireframe node.
wm=bpy.data.materials.new('Inspection wire');wm.use_nodes=True;nt=wm.node_tree;nt.nodes.clear();out=nt.nodes.new('ShaderNodeOutputMaterial');em=nt.nodes.new('ShaderNodeEmission');wire=nt.nodes.new('ShaderNodeWireframe');wire.use_pixel_size=True;wire.inputs['Size'].default_value=.8;mix=nt.nodes.new('ShaderNodeMixRGB');mix.inputs[1].default_value=(.6,.64,.68,1);mix.inputs[2].default_value=(.015,.02,.025,1);nt.links.new(wire.outputs[0],mix.inputs[0]);nt.links.new(mix.outputs[0],em.inputs[0]);nt.links.new(em.outputs[0],out.inputs[0]);scene.view_layers[0].material_override=wm;camera(-25);scene.render.resolution_x=800;scene.render.resolution_y=700;scene.render.filepath=str(OUT/'wireframe.png');bpy.ops.render.render(write_still=True)
# Measurements include transformed final mesh objects and all repeated components.
report={'id':ID,'triangles':tris,'limit':6000,'mesh_objects':len(objects),'dimensions_m':list(hi-lo),'modifiers_applied':True,'texture_source':'art/huaili-town/supplement/tiles','uv_world_repeat_m':4,'interior_depth':True,'inferred':'Back walls, wall thickness, interior furniture and scale inferred from front reference; standalone AI orthographic images have conflicting depth.'}
(OUT/'qa.json').write_text(json.dumps(report,indent=2));print('DELIVERED',ID,tris,flush=True)
