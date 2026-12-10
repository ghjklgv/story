import bpy
import math
import json
import bmesh
from pathlib import Path
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
TILES = ROOT.parent / 'supplement' / 'tiles'
NAMES = {'B01': '北門樓與石拱門', 'B02': '北境石城牆段', 'B03': '瓦頂小崗亭', 'B04': '土地小祠'}

def material(name, color, texture=None, emission=0):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    p = m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value = (*color, 1)
    p.inputs['Roughness'].default_value = .86
    if texture:
        t = m.node_tree.nodes.new('ShaderNodeTexImage')
        t.image = bpy.data.images.load(str(TILES / (texture + '.png')), check_existing=True)
        t.interpolation = 'Closest'
        m.node_tree.links.new(t.outputs['Color'], p.inputs['Base Color'])
    if emission:
        p.inputs['Emission Color'].default_value = (*color, 1)
        p.inputs['Emission Strength'].default_value = emission
    return m

def uv_world(o, roof=False):
    uv = o.data.uv_layers.new(name='WorldScaleUV')
    for face in o.data.polygons:
        axis = max(range(3), key=lambda a: abs(face.normal[a]))
        axes = (0, 1) if roof or axis == 2 else ((0, 2) if axis == 1 else (1, 2))
        for li in face.loop_indices:
            v = o.matrix_world @ o.data.vertices[o.data.loops[li].vertex_index].co
            density = .8 if o.data.materials and o.data.materials[0].name.startswith('stone') else 2
            uv.data[li].uv = (v[axes[0]] / density, v[axes[1]] / density)

def mesh(name, verts, faces, mat, roof=False):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(mat)
    uv_world(o, roof)
    return o

def box(name, pos, size, mat, bevel=.025):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos)
    o = bpy.context.object
    o.name = name
    o.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(mat)
    uv_world(o)
    if bevel:
        b = o.modifiers.new('Edge highlights', 'BEVEL')
        b.width = bevel
        b.segments = 1
    return o

def beam(name, a, b, width, mat):
    a, b = Vector(a), Vector(b)
    o = box(name, (a+b)/2, (width, width, (b-a).length), mat, 0)
    o.rotation_euler = (b-a).to_track_quat('Z', 'Y').to_euler()
    return o

def roof(name, width, depth, base, rise, mat, trim):
    # Two curved roof slopes with a closed underside and lifted eave corners.
    for side in [-1, 1]:
        verts=[]
        for layer in [0, -.13]:
            for j in range(6):
                t=j/5
                y=side*depth/2*t
                z=base+rise*(1-t)**1.65+(.12 if j==5 else 0)
                for x in [-width/2, 0, width/2]:
                    verts.append((x,y,z+layer+(.12*t*t if x else 0)))
        faces=[]
        for j in range(5):
            for k in range(2):
                a=j*3+k
                faces.append((a,a+1,a+4,a+3))
                faces.append((a+18,a+21,a+22,a+19))
        for j in range(5):
            for k in [0,2]:
                a=j*3+k
                faces.append((a,a+3,a+21,a+18))
        for j in [0,5]:
            for k in range(2):
                a=j*3+k
                faces.append((a,a+18,a+19,a+1))
        mesh(name+str(side),verts,faces,mat,True)
        beam(name+' eave',(-width/2,side*depth/2,base+.14),(width/2,side*depth/2,base+.14),.14,trim)
        for x in [-width/2,width/2]:
            prev=(x,0,base+rise+.05)
            for j in range(1,6):
                t=j/5
                cur=(x,side*depth/2*t,base+rise*(1-t)**1.65+.12*t*t+(.12 if j==5 else 0))
                beam(name+' verge',prev,cur,.12,trim)
                prev=cur
    beam(name+' ridge',(-width/2,0,base+rise+.08),(width/2,0,base+rise+.08),.18,trim)

def hiproof(name,width,depth,base,rise,mat,trim):
    top=[(-width*.34,0,base+rise),(width*.34,0,base+rise)]
    for j in range(1,6):
        t=j/5
        x=width*(.34+.16*t)
        y=depth*.5*t
        z=base+rise*(1-t)**1.65+.16*t*t
        top.extend([(-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)])
    faces=[(0,2,3,1),(1,4,5,0),(0,5,2),(1,3,4)]
    for j in range(4):
        a=2+4*j
        for k in range(4):
            faces.append((a+k,a+4+k,a+4+(k+1)%4,a+(k+1)%4))
    count=len(top)
    verts=top+[(x,y,z-.14) for x,y,z in top]
    faces+= [tuple(i+count for i in reversed(f)) for f in list(faces)]
    for k in range(4):
        a=18+k;b=18+(k+1)%4
        faces.append((a,b,b+count,a+count))
    mesh(name,verts,faces,mat,True)
    beam(name+' ridge',top[0],top[1],.15,trim)
    for sx in [-1,1]:
        for sy in [-1,1]:
            prev=(sx*width*.34,0,base+rise+.04)
            for j in range(1,6):
                t=j/5
                cur=(sx*width*(.34+.16*t),sy*depth*.5*t,base+rise*(1-t)**1.65+.16*t*t+.04)
                beam(name+' hip trim',prev,cur,.11,trim)
                prev=cur
    for sy in [-1,1]:
        beam(name+' eave',(-width/2,sy*depth/2,base+.14),(width/2,sy*depth/2,base+.14),.10,trim)


def window(name,x,y,z,w,h):
    # Wall opening is built around this window, with a deep reveal and actual slats.
    for dx in [-w/2,w/2]:
        box(name+' jamb',(x+dx,y,z),(.10,.19,h+.12),M['wood'],.012)
    for dz in [-h/2,h/2]:
        box(name+' lintel',(x,y,z+dz),(w+.1,.19,.10),M['wood'],.012)
    for j in range(1,4):
        box(name+' vertical',(x-w/2+w*j/4,y-.015,z),(.035,.07,h),M['wood'],.005)
    for j in range(1,3):
        box(name+' horizontal',(x,y-.02,z-h/2+h*j/3),(w,.07,.035),M['wood'],.005)

def hut():
    w,d,h=4.2,2.8,2.5
    box('Stone foundation',(0,0,.16),(w+.15,d+.15,.32),M['stone'])
    box('Interior floor',(0,0,.33),(w-.3,d-.3,.08),M['wood'])
    box('Back wall',(0,d/2,h/2+.32),(w,.2,h),M['plaster'])
    for x in [-w/2,w/2]:
        box('Side wall',(x,0,h/2+.32),(.2,d,h),M['plaster'])
        # Closed triangular gable under curved roof.
        mesh('Gable',[(x-.1,-d/2,2.82),(x-.1,d/2,2.82),(x-.1,0,3.67),(x+.1,-d/2,2.82),(x+.1,d/2,2.82),(x+.1,0,3.67)],[(0,1,2),(3,5,4),(0,3,4,1),(1,4,5,2),(2,5,3,0)],M['plaster'])
    y=-d/2
    box('Front sill wall',(0,y,.82),(w,.2,1),M['plaster'])
    box('Front upper wall',(0,y,2.51),(w,.2,.62),M['plaster'])
    for x,sw in [(-1.88,.44),(0,.9),(1.88,.44)]:
        box('Window dividing wall',(x,y,1.76),(sw,.2,.88),M['plaster'])
    for x in [-1.02,1.02]:window('Recessed lattice',x,y-.07,1.76,1.12,.88)
    for x in [-2.12,2.12]:
        for yy in [-1.42,1.42]:box('Corner post',(x,yy,1.58),(.16,.16,2.52),M['wood'])
    box('Interior bench',(0,.5,.62),(2.4,.45,.15),M['wood'])
    for x in [-.9,.9]:box('Bench leg',(x,.5,.47),(.1,.3,.3),M['wood'])
    roof('Gray tile roof',4.9,3.6,2.85,.94,M['roof'],M['dark'])

def arch_gate():
    r,spring,outer=1.55,1.85,3.25
    depth=2.45
    box('Left masonry pier',(-2.4,0,1.05),(1.7,depth,2.1),M['stone'])
    box('Right masonry pier',(2.4,0,1.05),(1.7,depth,2.1),M['stone'])
    # Wedges reach a rectangular upper boundary, leaving a genuinely open barrel tunnel.
    verts=[];faces=[]
    for j in range(17):
        a=math.pi*j/16
        x=r*math.cos(a);z=spring+r*math.sin(a)
        for y in [-depth/2,depth/2]:verts.extend([(x,y,z),(x,y,3.85)])
    for j in range(16):
        a=j*4;b=(j+1)*4
        faces.extend([(a,b,b+1,a+1),(a+2,a+3,b+3,b+2),(a,a+2,b+2,b),(a+1,b+1,b+3,a+3)])
    faces.extend([(0,1,3,2),(64,66,67,65)])
    mesh('Continuous arch and vaulted soffit',verts,faces,M['stone'])
    for x in [-2.4,2.4]:box('Upper pier', (x,0,2.98),(1.7,depth,1.76),M['stone'])
    box('Parapet stringcourse',(0,0,3.95),(6.7,depth+.12,.18),M['stone'])
    for side in [-1,1]:
        for x in [-3,-2,-1,0,1,2,3]:box('Battlement',(x,side*1.24,4.22),(.52,.32,.45),M['stone'])
        # Arch voussoir ring distinct from brick surface.
        for j in range(12):
            a=math.pi*j/12;b=math.pi*(j+1)/12
            vs=[(rr*math.cos(t),side*(depth/2+.035)+dy,spring+rr*math.sin(t)) for dy in [0,side*.07] for rr,t in [(r,a),(r,b),(r+.25,b),(r+.25,a)]]
            mesh('Cut-stone voussoir',vs,[(0,1,2,3),(4,7,6,5),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)],M['stone'])
    # Open leaves along passage walls, pivot located at jamb.
    for side in [-1,1]:
        o=box('Open timber door', (side*1.48,-.15,1.15),(.13,1.8,2.3),M['wood'])
        for z in [.45,1.1,1.8]:box('Door iron strap',(side*1.4,-.15,z),(.05,1.65,.1),M['dark'],.005)
    box('Upper gatehouse floor',(0,0,4.16),(5.8,3.1,.16),M['wood'])
    box('Rear timber room',(0,.83,4.78),(5.7,.2,1.16),M['wood'])
    for x in [-2.8,2.8]:box('Upper side enclosure',(x,0,4.78),(.18,1.75,1.16),M['wood'])
    for x in [-2.75,-1.7,1.7,2.75]:box('Red gatehouse post',(x,-1.5,4.7),(.16,.16,1.0),M['red'])
    box('Plaque backing',(0,-1.62,4.84),(2.25,.13,.65),M['dark'])
    for x in [-2.17,2.17]:window('Upper window',x,-1.49,4.82,.7,.7)
    hiproof('Lower eaves',7.3,3.65,5.2,.45,M['roof'],M['dark'])
    hiproof('Upper double roof',6.7,3.5,5.9,1.1,M['roof'],M['dark'])
    # Raised ridge end ornaments are genuine low-poly curved silhouettes.
    for side in [-1,1]:
        points=[(side*2.28,0,7.08),(side*2.45,0,7.25),(side*2.58,0,7.53),(side*2.47,0,7.7),(side*2.28,0,7.6)]
        for a,b in zip(points,points[1:]):beam('Ridge end finial',a,b,.14,M['dark'])
    text('Town name','槐里鎮',(0,-1.705,4.68),.40)

def text(name,value,position,size):
    c=bpy.data.curves.new(name,'FONT');c.body=value;c.align_x='CENTER';c.size=size;c.extrude=.002;c.resolution_u=1
    for path in ['/System/Library/Fonts/PingFang.ttc','/System/Library/Fonts/STHeiti Medium.ttc']:
        if Path(path).exists():
            c.font=bpy.data.fonts.load(path);break
    o=bpy.data.objects.new(name,c);bpy.context.collection.objects.link(o);o.location=position;o.rotation_euler=(math.pi/2,0,0);c.materials.append(M['gold'])
    bpy.context.view_layer.objects.active=o;o.select_set(True)
    bpy.ops.object.convert(target='MESH');o.select_set(False)

def wall():
    box('Solid stone wall',(0,0,1.2),(5,.7,2.4),M['stone'])
    box('Stone coping',(0,0,2.43),(5.1,.8,.15),M['stone'])
    for x in [-2.18,-.73,.73,2.18]:box('Crenel block',(x,0,2.76),(.66,.78,.55),M['stone'])
    box('Wall foundation',(0,0,.12),(5.14,.86,.24),M['stone'])

def shrine():
    box('Raised shrine platform',(0,0,.55),(2.9,2.8,1.1),M['stone'])
    for j in range(4):box('Stone access step',(0,-1.85+.24*j,.12*(j+1)),(1.65,.5,.24*(j+1)),M['stone'])
    box('Sanctum rear',(0,.88,2.3),(2.5,.18,2.4),M['plaster'])
    for x in [-1.16,1.16]:
        box('Side wall',(x,.12,2.3),(.16,1.65,2.4),M['plaster'])
        box('Stone column shoe',(x,-.72,1.25),(.34,.36,.30),M['stone'])
        box('Vermilion column',(x,-.72,2.33),(.22,.22,2.02),M['red'])
    box('Lintel',(0,-.72,3.38),(2.6,.25,.2),M['wood'])
    box('Offering altar',(0,-.05,1.47),(1.65,1.2,.7),M['stone'])
    box('Altar slab',(0,-.05,1.86),(1.85,1.35,.13),M['stone'])
    box('Statue pedestal',(0,-.40,2),( .7,.52,.17),M['gold'])
    # Low-poly seated tutelary deity occupies the deep sanctum.
    bpy.ops.mesh.primitive_uv_sphere_add(segments=10,ring_count=6,location=(0,-.45,2.32),scale=(.3,.22,.34));o=bpy.context.object;o.name='Seated deity robe';o.data.materials.append(M['gold']);uv_world(o)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=10,ring_count=6,location=(0,-.45,2.72),scale=(.16,.15,.19));o=bpy.context.object;o.name='Deity head';o.data.materials.append(M['gold']);uv_world(o)
    bpy.ops.mesh.primitive_cone_add(vertices=8,radius1=.02,radius2=.09,depth=.20,location=(0,-.61,2.57));o=bpy.context.object;o.name='Deity pointed beard';o.data.materials.append(M['gold']);uv_world(o)
    bpy.ops.mesh.primitive_cone_add(vertices=8,radius1=.18,radius2=.10,depth=.13,location=(0,-.45,2.94));o=bpy.context.object;o.name='Deity ceremonial hat';o.data.materials.append(M['gold']);uv_world(o)
    for x in [-.06,.06]:box('Deity eyes',(x,-.60,2.76),(.025,.022,.018),M['dark'],0)
    for x in [-.22,.22]:beam('Deity arms',(x,-.45,2.5),(x,-.65,2.28),.11,M['gold'])
    beam('Deity staff',(-.3,-.60,2.05),(-.3,-.60,2.95),.055,M['gold'])
    for x in [-.64,.64]:
        box('Candle holder',(x,-.05,2.02),(.14,.14,.18),M['gold'])
        box('Candle',(x,-.05,2.18),(.055,.055,.15),M['flame'],.005)
    hiproof('Shrine roof',3.25,2.4,3.5,.7,M['roof'],M['dark'])

def camera(location,target,scale):
    bpy.ops.object.camera_add(location=location)
    o=bpy.context.object;o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler();o.data.type='ORTHO';o.data.ortho_scale=scale;bpy.context.scene.camera=o;return o

def finish(id):
    d=ROOT/id;d.mkdir(exist_ok=True)
    models=[o for o in bpy.context.scene.objects if o.type=='MESH']
    for o in models:
        bpy.context.view_layer.objects.active=o
        for mod in list(o.modifiers):bpy.ops.object.modifier_apply(modifier=mod.name)
    # Remove exactly coincident polygon faces at adjoining modular seams.
    seen_faces=set()
    for o in models:
        bm=bmesh.new();bm.from_mesh(o.data)
        remove=[]
        for face in bm.faces:
            key=tuple(sorted(tuple(round(c,5) for c in o.matrix_world@v.co) for v in face.verts))
            if key in seen_faces:
                remove.append(face)
            else:
                seen_faces.add(key)
        bmesh.ops.delete(bm,geom=remove,context='FACES_ONLY')
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        bm.to_mesh(o.data);bm.free();o.data.update()
    tris=0;components=[]
    for o in models:
        o.data.calc_loop_triangles();n=len(o.data.loop_triangles);tris+=n;components.append({'name':o.name,'tris':n})
    assert tris<=6000,(id,tris)
    bounds=[o.matrix_world@Vector(c) for o in models for c in o.bound_box]
    low=Vector([min(v[a] for v in bounds) for a in range(3)]);high=Vector([max(v[a] for v in bounds) for a in range(3)])
    target=Vector((0,0,(high.z+low.z)/2));extent=max(high.x-low.x,high.y-low.y,high.z-low.z);scale=extent*1.55
    scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=24;scene.cycles.use_denoising=True
    scene.render.resolution_x=640;scene.render.resolution_y=640;scene.render.resolution_percentage=100;scene.render.film_transparent=True
    scene.world=bpy.data.worlds.new('Studio world')
    scene.world.color=(.28,.28,.28)
    for location,power,size in [((-5,-8,13),1800,7),((6,-2,7),700,6),((0,8,9),1100,5)]:
        bpy.ops.object.light_add(type='AREA',location=location);o=bpy.context.object;o.data.energy=power;o.data.shape='DISK';o.data.size=size;o.rotation_euler=(target-o.location).to_track_quat('-Z','Y').to_euler()
    scene.view_settings.view_transform='AgX'
    cam=camera((extent*.35,-extent*1.5,target.z+extent*1.29),target,scale)
    scene.render.filepath=str(d/'beauty.png');bpy.ops.render.render(write_still=True)
    for j in range(8):
        a=math.pi*2*j/8;cam.location=(extent*1.5*math.sin(a),-extent*1.5*math.cos(a),target.z+extent*1.15);cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();scene.render.resolution_x=400;scene.render.resolution_y=400;scene.render.filepath=str(d/f'orbit-{j:02}.png');bpy.ops.render.render(write_still=True)
    for v,loc in [('front',(0,-extent*2,target.z)),('right',(extent*2,0,target.z)),('top',(0,0,extent*3))]:
        cam.location=loc;cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();scene.render.filepath=str(d/(v+'.png'));bpy.ops.render.render(write_still=True)
    # A stored wireframe view supports topology inspection in the editable file.
    for o in models:o.show_wire=True;o.show_all_edges=True
    cam.location=(extent*.7,-extent*1.3,target.z+extent);cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler()
    scene.render.resolution_x=640;scene.render.resolution_y=640
    for image in bpy.data.images:
        if image.source=='FILE':image.pack()
    bpy.ops.wm.save_as_mainfile(filepath=str(d/(id+'.blend')))
    bpy.ops.object.select_all(action='DESELECT')
    for o in models:o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(d/(id+'.glb')),use_selection=True,export_format='GLB',export_apply=True)
    qa={'id':id,'name':NAMES[id],'tris':tris,'limit':6000,'dimensions_m':list(high-low),'components':components,'packed_textures':True,'assumptions':['以全鎮及斜視決定比例，AI三視衝突處以可建造結構補全','所有尺寸依2公尺門高等視覺基準推定','背面與室內陳設依相鄰結構推定'],'status':'pending_render_review'}
    (d/'qa.json').write_text(json.dumps(qa,ensure_ascii=False,indent=2))

for id,build in [('B01',arch_gate),('B02',wall),('B03',hut),('B04',shrine)]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.unit_settings.system='METRIC'
    M={k:material(k,c,t,e) for k,c,t,e in [('stone',(.45,.42,.35),'stone',0),('wood',(.28,.13,.06),'wood',0),('plaster',(.65,.50,.32),'plaster',0),('roof',(.16,.17,.19),'roof',0),('red',(.35,.065,.025),None,0),('dark',(.075,.064,.052),None,0),('gold',(.62,.32,.06),None,0),('flame',(1,.34,.035),None,1.7)]}
    build();finish(id)
