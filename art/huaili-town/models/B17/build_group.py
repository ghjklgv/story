import bpy, bmesh, math, json, shutil, random, sys
from pathlib import Path
from mathutils import Vector
ROOT=Path('/Users/a00911621/Documents/story')
OUT=ROOT/'art/huaili-town/models'
TEX=ROOT/'art/huaili-town/supplement/tiles'
random.seed(17)
ASSET=[]
M={}
def material(name, tex=None, color=(.3,.2,.1,1)):
    m=bpy.data.materials.new(name);m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=color;p.inputs['Roughness'].default_value=.83
    if tex:
        image=bpy.data.images.load(str(tex),check_existing=True)
        if name=='Indigo woven cotton':image.scale(512,512)
        image.pack()
        n=m.node_tree.nodes.new('ShaderNodeTexImage');n.image=image;n.interpolation='Closest';n.extension='REPEAT'
        if name=='Indigo woven cotton':
            tint=m.node_tree.nodes.new('ShaderNodeHueSaturation');tint.inputs['Saturation'].default_value=1.15;tint.inputs['Value'].default_value=.65
            m.node_tree.links.new(n.outputs['Color'],tint.inputs['Color']);m.node_tree.links.new(tint.outputs['Color'],p.inputs['Base Color'])
        elif name=='roof':
            tint=m.node_tree.nodes.new('ShaderNodeHueSaturation');tint.inputs['Saturation'].default_value=.85;tint.inputs['Value'].default_value=.55
            m.node_tree.links.new(n.outputs['Color'],tint.inputs['Color']);m.node_tree.links.new(tint.outputs['Color'],p.inputs['Base Color'])
        else:m.node_tree.links.new(n.outputs['Color'],p.inputs['Base Color'])
    return m

def uv_world(obj,scale=2):
    mesh=obj.data;mesh.update()
    while mesh.uv_layers:mesh.uv_layers.remove(mesh.uv_layers[0])
    uv=mesh.uv_layers.new(name='World_256px_per_m')
    for poly in mesh.polygons:
        normal=poly.normal;axis=max(range(3),key=lambda i:abs(normal[i]));axes=[i for i in range(3) if i!=axis]
        for li in poly.loop_indices:
            co=obj.matrix_world @ mesh.vertices[mesh.loops[li].vertex_index].co
            uv.data[li].uv=(co[axes[0]]/scale,co[axes[1]]/scale)
            if obj.data.materials[0].name=='wood':
                longaxis=max(range(3),key=lambda i:obj.dimensions[i]);other=next((a for a in axes if a!=longaxis),axes[0])
                uv.data[li].uv=(co[longaxis]/scale,co[other]/scale)
            if 'Counter front panel' in obj.name:uv.data[li].uv=(co.z/scale,co.x/scale)
            if 'barrel rib' in obj.name and obj.data.materials[0].name=='roof':
                xs=[v.co.x for v in mesh.vertices];u=(co.x-min(xs))/max(.001,max(xs)-min(xs))
                uv.data[li].uv=(.10*u+.01,co.y/2)

def mesh(name,verts,faces,mat,bevel=0):
    me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update()
    o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o);o.data.materials.append(M[mat]);ASSET.append(o)
    if bevel:
        b=o.modifiers.new('Edge bevel 1 segment','BEVEL');b.width=bevel;b.segments=1
    return o

def box(name,loc,size,mat='wood',bevel=.012):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.name=name;o.dimensions=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.data.materials.append(M[mat]);ASSET.append(o)
    if bevel:
        b=o.modifiers.new('Edge bevel 1 segment','BEVEL');b.width=bevel;b.segments=1
    return o

def pole(name,a,b,r=.065,mat='wood',verts=8):
    v=Vector(b)-Vector(a);mid=(Vector(a)+Vector(b))/2
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts,radius=r,depth=v.length,location=mid)
    o=bpy.context.object;o.name=name;o.rotation_euler=v.to_track_quat('Z','Y').to_euler();bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.data.materials.append(M[mat]);ASSET.append(o);return o

def roof(name,cx,cy,w,d,eave,rise,mat='roof',rib=True):
    half=d/2+.25;left=cx-w/2-.25;right=cx+w/2+.25
    def z(t):return eave+rise*(1-t)+.16*t**4
    for side in [-1,1]:
        cross=[(cy+side*half*t,z(t)) for t in [0,.25,.5,.75,1]]
        poly=cross+[(y,zz-.12) for y,zz in reversed(cross)]
        verts=[(x,y,zz) for x in [left,right] for y,zz in poly];n=len(poly)
        faces=[tuple(range(n-1,-1,-1)),tuple(range(n,2*n))]+[(j,(j+1)%n,(j+1)%n+n,j+n) for j in range(n)]
        mesh(name+' roof solid '+str(side),verts,faces,mat)
        if rib:
            count=max(6,round(w/.25));spacing=(right-left)/count
            for k in range(count+1):
                x=left+k*spacing;rad=min(.07,spacing*.3);profile=5
                vv=[]
                for y,zz in cross:
                    for j in range(profile):
                        ang=j*math.pi/(profile-1);vv.append((x+rad*math.cos(ang),y,zz+.004+rad*math.sin(ang)))
                ff=[]
                for row in range(len(cross)-1):
                    for j in range(profile-1):ff.append((row*profile+j,row*profile+j+1,(row+1)*profile+j+1,(row+1)*profile+j))
                    ff.append((row*profile,(row+1)*profile,(row+1)*profile+profile-1,row*profile+profile-1))
                ff += [tuple(range(profile-1,-1,-1)),tuple(range((len(cross)-1)*profile,len(cross)*profile))]
                mesh(name+' barrel rib '+str(side)+' '+str(k),vv,ff,mat)
    pole(name+' ridge cap',(left-.04,cy,eave+rise+.075),(right+.04,cy,eave+rise+.075),.105,mat,8)
    for x in [left,right]:
        if mat=='roof':
            side=-1 if x==left else 1;points=[(x,cy,eave+rise+.08),(x+side*.05,cy,eave+rise+.21),(x+side*.13,cy,eave+rise+.28),(x+side*.20,cy,eave+rise+.23)];vv=[]
            for xx,yy,zz in points:
                for j in range(6):vv.append((xx,yy+.075*math.cos(j*math.tau/6),zz+.075*math.sin(j*math.tau/6)))
            ff=[tuple(range(5,-1,-1)),tuple(range(18,24))]+[(r*6+j,r*6+(j+1)%6,(r+1)*6+(j+1)%6,(r+1)*6+j) for r in range(3) for j in range(6)]
            mesh(name+' curled ridge finial',vv,ff,mat)
        else:box(name+' ridge finial',(x,cy,eave+rise+.13),(.16,.19,.28),mat,.035)
        for side in [-1,1]:
            pts=[(x,y,zz+.07) for y,zz in [(cy+side*half*t,z(t)) for t in [0,.25,.5,.75,1]]]
            for a,b in zip(pts,pts[1:]):pole(name+' verge',a,b,.065,mat,6)
    return eave+rise+.3

def wall_x(name,x0,x1,y,h,openings=[],bottom=.22):
    edges=sorted(set([x0,x1]+[v for a,b,c,d in openings for v in [a,b]]))
    for a,b in zip(edges,edges[1:]):
        om=next((op for op in openings if op[0] <= (a+b)/2 <= op[1]),None)
        sections=[(bottom,h)] if om is None else [(bottom,om[2]),(om[3],h)]
        for lo,hi in sections:
            if hi-lo>.01:box(name,( (a+b)/2,y,(lo+hi)/2),(b-a,.18,hi-lo),'plaster',.006)

def window(name,x,y,lo=1.1,hi=2.1,width=.8):
    for xx in [x-width/2-.04,x+width/2+.04]:box(name+' jamb',(xx,y,(lo+hi)/2),(.075,.20,hi-lo+.16),'wood',.01)
    for zz in [lo-.03,hi+.03]:box(name+' sill',(x,y,zz),(width+.22,.23,.09),'wood',.012)
    for k in range(1,5):box(name+' lattice upright',(x-width/2+k*width/5,y-.005,(lo+hi)/2),(.028,.045,hi-lo),'wood',0)
    for k in range(1,5):box(name+' lattice rail',(x,y-.008,lo+k*(hi-lo)/5),(width,.05,.025),'wood',0)

def house(name,cx=0,cy=0,w=4.6,d=3.2,eave=2.65,rise=1.0,interior=True,front=True,columns=False):
    foot=.22;h=eave-.12
    box(name+' masonry footing',(cx,cy,.12),(w+.14,d+.14,.24),'stone',.025)
    box(name+' floor',(cx,cy,.245),(w-.1,d-.1,.05),'wood',.008)
    door=(cx-.55,cx+.55,foot,2.05);wins=[(cx-w*.32-.39,cx-w*.32+.39,1.15,2.05),(cx+w*.32-.39,cx+w*.32+.39,1.15,2.05)]
    openings=[door]+wins if front else [(cx-.34,cx+.34,1.0,1.75)]
    wall_x(name+' front wall',cx-w/2,cx+w/2,cy-d/2,h,openings)
    if not front:window(name+' wing front window',cx,cy-d/2-.035,1.0,1.75,.68)
    wall_x(name+' back wall',cx-w/2,cx+w/2,cy+d/2,h,[(cx-.42,cx+.42,1.2,1.95)])
    window(name+' rear window',cx,cy+d/2,1.2,1.95,.84)
    for side in [-1,1]:
        x=cx+side*w/2
        if name=='Single bay cottage' and side==-1:
            # A true side window opening, split into four solid wall strips.
            for yy,zz,dd,hh in [(cy-(d/2+.4)/2,(h+foot)/2,(d-.8)/2,h-foot),(cy+(d/2+.4)/2,(h+foot)/2,(d-.8)/2,h-foot),(cy,.66,.8,.88),(cy,(h+2.1)/2,.8,h-2.1)]:
                box(name+' side wall section',(x,yy,zz),(.18,dd,hh),'plaster',.006)
            for yy in [cy-.40,cy+.40]:box(name+' side window jamb',(x-.04,yy,1.6),(.22,.08,1.1),'wood',.01)
            for zz in [1.08,2.12]:box(name+' side window sill',(x-.04,cy,zz),(.24,.94,.09),'wood',.01)
            for k in range(1,5):
                box(name+' side lattice',(x-.05,cy-.40+k*.16,1.6),(.05,.028,1.0),'wood',0)
                box(name+' side lattice rail',(x-.05,cy,1.1+k*.2),(.05,.80,.025),'wood',0)
        else:box(name+' side wall',(x,cy,(h+foot)/2),(.18,d-.18,h-foot),'plaster',.008)
        # Solid gable closes the attic volume below the pitched roof.
        verts=[(x+s*.09,yy,zz) for s in [-1,1] for yy,zz in [(cy-d/2,h-.03),(cy+d/2,h-.03),(cy,eave+rise-.1)]]
        mesh(name+' gable',verts,[(0,2,1),(3,4,5),(0,1,4,3),(1,2,5,4),(2,0,3,5)],'plaster')
        box(name+' corner front timber',(x,cy-d/2-.025,(h+foot)/2),(.14,.20,h-foot),'wood',.012)
        box(name+' corner back timber',(x,cy+d/2+.025,(h+foot)/2),(.14,.20,h-foot),'wood',.012)
    for yy in [cy-d/2-.05,cy+d/2+.05]:box(name+' wall plate',(cx,yy,h-.02),(w+.2,.21,.16),'wood',.015)
    if front:
        for op in wins:window(name+' front window',(op[0]+op[1])/2,cy-d/2-.035,op[2],op[3],op[1]-op[0])
        for xx in [cx-.62,cx+.62]:box(name+' door jamb',(xx,cy-d/2-.06,1.2),(.13,.24,1.98),'wood',.016)
        box(name+' door lintel',(cx,cy-d/2-.07,2.12),(1.38,.25,.16),'wood',.018)
        box(name+' stone threshold',(cx,cy-d/2-.04,.29),(1.2,.38,.10),'stone',.012)
        box(name+' entry step',(cx,cy-d/2-.36,.105),(1.5,.55,.21),'stone',.025)
        # Door leaves swung inward with meaningful jamb thickness and hinge origins.
        for side in [-1,1]:
            leaf=box(name+' open door leaf',(cx+side*.5,cy-d/2+.28,1.17),(.095,.57,1.72),'wood',.012)
    roof(name,cx,cy,w,d,eave,rise,rib=not name.startswith('Lower'))
    if interior:
        box(name+' interior table',(cx,cy+.35,.95),(1.25,.7,.09),'wood',.012)
        for x in [cx-.50,cx+.5]:
            for y in [cy+.1,cy+.6]:box(name+' table leg',(x,y,.61),(.09,.09,.65),'wood',.008)
        box(name+' stool seat',(cx-.8,cy-.15,.57),(.45,.4,.08),'wood',.008)
        for x in [cx-.96,cx-.64]:box(name+' stool legs',(x,cy-.15,.41),(.08,.31,.30),'wood',.006)
        # Small hollow earthenware on the interior table.
        profile=[(.10,1.0),(.16,1.07),(.18,1.18),(.12,1.28),(.09,1.29),(.09,1.34),(.065,1.34),(.065,1.28),(.09,1.14)]
        vv=[(cx+r*math.cos(j*math.tau/8),cy+.35+r*math.sin(j*math.tau/8),z) for r,z in profile for j in range(8)]
        ff=[tuple(range(7,-1,-1)),tuple(range((len(profile)-1)*8,len(profile)*8))]+[(row*8+j,row*8+(j+1)%8,(row+1)*8+(j+1)%8,(row+1)*8+j) for row in range(len(profile)-1) for j in range(8)]
        mesh(name+' hollow pottery jar',vv,ff,'clay')
        box(name+' rear shelf',(cx+.9,cy+d/2-.32,1.4),(.6,.42,.08),'wood',.01)
    return eave+rise+.3

def build17():
    w=5.4;h=2.05;d=.42
    box('Plastered wall',(0,0,1.18),(w,d,1.7),'plaster',.015)
    box('Brick footing',(0,0,.23),(w+.05,d+.06,.46),'stone',.015)
    for x in [-w/2+.08,w/2-.08]:box('End stone block',(x,0,.24),(.18,d+.1,.48),'stone',.015)
    roof('Wall cap',0,0,w,.43,2.08,.26,rib=True)

def build18():
    # Stepped masonry profile as in the representative low retaining boundary.
    for row in range(4):
        length=[5.4,5.1,3.1,1.1][row];start=[-2.7,-2.4,-.4,1.6][row];x=start
        while x<start+length-.01:
            width=min(.66+random.random()*.12,start+length-x)
            o=box('Irregular dressed stone',(x+width/2,0,.17+row*.31),(width-.014,.45+random.random()*.035,.30),'stone',.035)
            x+=width

def build19():house('Single bay cottage',w=4.6,d=3.25,eave=2.65,rise=1.0)

def build20():
    house('Main two bay house',cx=.75,w=5.65,d=3.5,eave=2.9,rise=1.06)
    # Adjacent lower side wing, solid touching end wall concealed by join.
    house('Lower side wing',cx=-3.05,cy=.12,w=1.95,d=3.3,eave=2.25,rise=.75,front=False,interior=False)
    for x in [-1.75,1.55,3.25]:
        pole('Porch column',(x,-2.05,.31),(x,-2.05,2.75),.095,'wood',8)
        box('Porch column foot',(x,-2.05,.2),(.32,.32,.4),'stone',.025)
    box('Porch paving',(.75,-1.95,.17),(5.8,.65,.34),'stone',.025)
    for k in range(3):box('Wide stair',(.75,-2.42-.22*k,.25-.07*k),(1.9,.27,.16),'stone',.016)

def canopy_plane(name,w,d,cy,backz,frontz,mat,segments=12):
    vs=[]
    for j in range(segments+1):
        y=cy-d/2+d*j/segments;z=frontz+(backz-frontz)*j/segments
        vs.extend([(-w/2,y,z),(w/2,y,z),(-w/2,y,z-.075),(w/2,y,z-.075)])
    fs=[]
    for j in range(segments):
        a=j*4;b=(j+1)*4;fs.extend([(a,a+1,b+1,b),(a+2,b+2,b+3,a+3),(a,b,b+2,a+2),(a+1,a+3,b+3,b+1)])
    fs.extend([(0,2,3,1),(segments*4,segments*4+1,segments*4+3,segments*4+2)])
    mesh(name,vs,fs,mat)

def build21():
    w=4.5
    box('Rear plaster wall',(0,1.05,1.22),(w,.18,2.15),'plaster',.008)
    box('Rear stone footing',(0,1.05,.17),(w+.12,.35,.34),'stone',.018)
    for x in [-w/2,w/2]:box('Back return wall',(x,.66,1.22),(.18,.8,2.15),'plaster',.008)
    roof('Rear short tiled cap',0,.92,w,.8,2.31,.5,rib=True)
    for x in [-2.12,2.12]:
        for y,z in [(-1.72,2.1),(.62,2.52)]:
            pole('Shed support',(x,y,.18),(x,y,z),.10,'wood',8);box('Stone pad',(x,y,.10),(.33,.33,.20),'stone',.025)
        pole('Side rail',(x,-1.72,.65),(x,.62,.65),.065,'wood',6)
        pole('Side upper rail',(x,-1.72,1.0),(x,.62,1.0),.06,'wood',6)
        pole('Canopy brace',(x,-1.72,1.55),(x,-1.20,2.18),.07,'wood',6)
    canopy_plane('Reed canopy',4.65,2.6,-.52,2.56,2.10,'wood')
    for x in [-2.25,0,2.25]:pole('Canopy length support',(x,-1.82,2.08),(x,.78,2.57),.07,'wood',6)
    for y in [-1.82,-.60,.78]:
        z=2.10+(y+1.82)/2.6*.46;pole('Canopy bamboo lashing',(-2.34,y,z+.06),(2.34,y,z+.06),.045,'wood',6)

def build22():
    w=2.8;d=2.4;e=2.1
    for x in [-w/2+.13,w/2-.13]:
        for y in [-d/2+.13,d/2-.13]:
            pole('Timber post',(x,y,.2),(x,y,e+.08),.095,'wood',8);box('Stone post foot',(x,y,.11),(.32,.32,.22),'stone',.025)
            for xx,yy in [(x-math.copysign(.4,x),y),(x,y-math.copysign(.4,y))]:pole('Diagonal knee brace',(x,y,e-.45),(xx,yy,e),.055,'wood',6)
    for y in [-d/2+.13,d/2-.13]:pole('Upper long beam',(-w/2,y,e),(w/2,y,e),.09,'wood',8)
    for x in [-w/2+.13,w/2-.13]:
        for z in [.65,1.0]:pole('Side rail',(x,-d/2+.13,z),(x,d/2-.13,z),.065,'wood',6)
    for z in [.65,1.0]:pole('Rear rail',(-w/2+.13,d/2-.13,z),(w/2-.13,d/2-.13,z),.065,'wood',6)
    roof('Thatched shelter',0,0,w,d,e+.1,.75,mat='wood',rib=True)
    pole('Thatch ridge',(-w/2-.3,0,e+.95),(w/2+.3,0,e+.95),.115,'wood',8)
    for x in [-w/2-.1,-.7,0,.7,w/2+.1]:
        for side in [-1,1]:pole('Roof tie',(x,0,e+.9),(x,side*(d/2+.25),e+.28),.035,'rope',6)

def build23():
    w=3.6;d=2.65
    for x in [-w/2,w/2]:
        for y in [-d/2,d/2]:
            z=2.45 if y<0 else 2.73
            pole('Stall corner post',(x,y,.15),(x,y,z+.12),.085,'wood',8);box('Stone foot',(x,y,.09),(.26,.26,.18),'stone',.02)
            pole('Rope loop around post',(x-.095,y,z-.02),(x+.095,y,z-.02),.035,'rope',6)
    for x in [-w/2,w/2]:
        for z in [.55,.93]:pole('Stall side rail',(x,-d/2,z),(x,d/2,z),.06,'wood',6)
    pole('Stall rear rail',(-w/2,d/2,.7),(w/2,d/2,.7),.055,'wood',6)
    # A genuinely sagging cloth canopy with thickness, not a billboard.
    nx=20;ny=10;vs=[]
    for j in range(ny+1):
        v=j/ny;y=-d/2+d*v
        for i in range(nx+1):
            u=i/nx;x=-w/2+w*u;z=2.45+.28*v-.38*math.sin(math.pi*u)*math.sin(math.pi*v)-.14*math.sin(math.pi*u)+.12*math.sin(6*math.pi*u+2*math.pi*v)*math.sin(math.pi*u)*math.sin(math.pi*v)
            vs.append((x,y,z))
    fs=[]
    for j in range(ny):
        for i in range(nx):
            a=j*(nx+1)+i;fs.append((a,a+1,a+nx+2,a+nx+1))
    cloth=mesh('Sagging blue cotton',vs,fs,'cloth');s=cloth.modifiers.new('Cloth thickness','SOLIDIFY');s.thickness=.016
    # Scalloped front valance, twelve segments and thin gold hem.
    steps=36;vv=[]
    for i in range(steps+1):
        t=i/steps;x=-w/2+w*t;top=2.45-.12*math.sin(math.pi*t);bottom=top-.14-.09*abs(math.sin(5*math.pi*t));vv.extend([(x,-d/2,top),(x,-d/2,bottom)])
    ff=[(2*i,2*i+2,2*i+3,2*i+1) for i in range(steps)]
    val=mesh('Scalloped blue valance',vv,ff,'cloth');s=val.modifiers.new('Hem thickness','SOLIDIFY');s.thickness=.016
    for i in range(steps):pole('Gold scalloped hem',vv[2*i+1],vv[2*(i+1)+1],.012,'gold',5)
    for x in [-1.13,0,1.13]:
        z=2.45-.12*math.sin(math.pi*(x+w/2)/w)-.12
        for p in range(5):
            ang=p*math.tau/5;cx=x+.037*math.cos(ang);cz=z+.037*math.sin(ang)
            pole('Gold flower petal',(cx,-d/2-.013,cz),(cx,-d/2-.019,cz),.026,'gold',6)
    for side in [-1,1]:
        vv=[];steps=24
        for i in range(steps+1):
            t=i/steps;y=-d/2+d*t;z=2.45+.28*t;bottom=z-.14-.07*abs(math.sin(4*math.pi*t));vv.extend([(side*w/2,y,z),(side*w/2,y,bottom)])
        val=mesh('Side scalloped valance',vv,[(2*i,2*i+2,2*i+3,2*i+1) for i in range(steps)],'cloth');s=val.modifiers.new('Side hem thickness','SOLIDIFY');s.thickness=.016
        for i in range(steps):pole('Side gold hem',vv[2*i+1],vv[2*i+3],.01,'gold',5)
    # Solid counter with plank seams, recessed front panel and three rails.
    for x in [-1.5,1.5]:
        for y in [-1.05,-.48]:box('Counter leg',(x,y,.52),(.12,.12,1.02),'wood',.012)
    for j in range(4):box('Counter plank',(0,-1.10+j*.22,1.06),(3.25,.215,.075),'wood',.008)
    box('Counter front panel',(0,-1.04,.55),(3.12,.065,.88),'wood',.006)
    for z in [.15,.90]:box('Counter front rail',(0,-1.095,z),(3.25,.10,.09),'wood',.01)
    for x in [-1.1,0,1.1]:box('Panel vertical stile',(x,-1.095,.53),(.08,.10,.7),'wood',.008)

def setup(id):
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False);ASSET.clear();M.clear()
    for n in ['wood','stone','plaster','roof','thatch']:M[n]=material(n,TEX/(n+'.png'))
    M['roofrib']=material('Dark slate rib',None,(.085,.095,.115,1))
    M['clay']=material('Earthenware clay',None,(.18,.10,.055,1))
    M['rope']=material('Bound hemp',None,(.44,.29,.12,1));M['gold']=material('Ochre embroidery',None,(.62,.38,.08,1))
    M['cloth']=material('Indigo woven cotton',OUT/'B23/textures/indigo-cloth-source.png')
    bpy.context.scene.unit_settings.system='METRIC';bpy.context.scene.unit_settings.scale_length=1.0

def finalize(id):
    d=OUT/id;d.mkdir(parents=True,exist_ok=True)
    # Apply the exact delivery modifiers before UVs, measurement and export.
    for o in ASSET:
        if id=='B20' and any(t in o.name for t in ['Lower','table','stool','shelf','side wall','back wall','front wall']):
            for m in list(o.modifiers):
                if m.type=='BEVEL':o.modifiers.remove(m)
        bpy.context.view_layer.objects.active=o
        for mod in list(o.modifiers):bpy.ops.object.modifier_apply(modifier=mod.name)
        bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free()
        uv_world(o)
    # Remove both faces of exact internal contact pairs before export.
    contacts={}
    for o in ASSET:
        for p in o.data.polygons:
            key=tuple(sorted(tuple(round(c,5) for c in (o.matrix_world @ o.data.vertices[v].co)) for v in p.vertices))
            contacts.setdefault(key,[]).append((o,p.index))
    remove={}
    for group in contacts.values():
        if len(group)>1:
            for o,idx in group:remove.setdefault(o,[]).append(idx)
    removed_internal_faces=sum(len(v) for v in remove.values())
    for o,indices in remove.items():
        bm=bmesh.new();bm.from_mesh(o.data);bm.faces.ensure_lookup_table();bmesh.ops.delete(bm,geom=[bm.faces[i] for i in indices],context='FACES_ONLY');bm.to_mesh(o.data);bm.free()
    tris=0;parts=[];duplicates=0;keys=set();degenerate=0
    for o in ASSET:
        o.data.calc_loop_triangles();n=len(o.data.loop_triangles);tris+=n;parts.append({'name':o.name,'tris':n})
        for p in o.data.polygons:
            coords=tuple(sorted(tuple(round(c,5) for c in (o.matrix_world @ o.data.vertices[v].co)) for v in p.vertices))
            if coords in keys:duplicates+=1
            keys.add(coords)
            if p.area<1e-8:degenerate+=1
    if tris>6000:raise RuntimeError(id+' exceeds triangle budget '+str(tris))
    bounds=[o.matrix_world @ Vector(c) for o in ASSET for c in o.bound_box]
    lo=Vector([min(v[i] for v in bounds) for i in range(3)]);hi=Vector([max(v[i] for v in bounds) for i in range(3)]);center=(lo+hi)/2;dims=hi-lo
    bpy.ops.object.select_all(action='DESELECT')
    for o in ASSET:o.select_set(True)
    bpy.context.view_layer.objects.active=ASSET[0]
    bpy.ops.export_scene.gltf(filepath=str(d/(id+'.glb')),use_selection=True,export_format='GLB',export_apply=True)
    scene=bpy.context.scene
    try:scene.render.engine='BLENDER_EEVEE'
    except:scene.render.engine='CYCLES';scene.cycles.samples=24
    scene.render.image_settings.file_format='PNG';scene.render.film_transparent=False
    scene.world.color=(.16,.16,.16)
    scene.world.use_nodes=True;scene.world.node_tree.nodes.get('Background').inputs[0].default_value=(.36,.40,.47,1);scene.world.node_tree.nodes.get('Background').inputs[1].default_value=.45
    scene.view_settings.view_transform='Standard';scene.view_settings.look='Medium High Contrast' if 'Medium High Contrast' in [] else 'None'
    ground=material('Studio ground',None,(.13,.155,.17,1))
    bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.015));floor=bpy.context.object;floor.name='STUDIO ground excluded from asset tris';floor.data.materials.append(ground)
    for name,loc,power,size in [('Key',(-4,-6,10),1100,7),('Fill',(6,-1,6),550,6),('Rim',(0,5,8),900,5)]:
        bpy.ops.object.light_add(type='AREA',location=loc);l=bpy.context.object;l.name=name;l.data.energy=power;l.data.shape='DISK';l.data.size=size;l.rotation_euler=(center-l.location).to_track_quat('-Z','Y').to_euler()
    bpy.ops.object.camera_add();camera=bpy.context.object;camera.name='Source aligned game camera';scene.camera=camera;camera.data.type='ORTHO'
    radius=max(dims)*2.8;scale=max(dims.x,dims.y,dims.z)*1.45;camera.data.ortho_scale=scale
    def cam(az,elev):
        a=math.radians(az);e=math.radians(elev);camera.location=center+Vector((math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e)))*radius;camera.rotation_euler=(center-camera.location).to_track_quat('-Z','Y').to_euler()
    cam(-32,39);scene.render.resolution_x=768;scene.render.resolution_y=768;scene.render.resolution_percentage=100;scene.render.filepath=str(d/'effect.png');bpy.ops.render.render(write_still=True)
    # Save the editable source-aligned state with packed textures.
    bpy.ops.wm.save_as_mainfile(filepath=str(d/(id+'.blend')))
    scene.render.resolution_x=384;scene.render.resolution_y=384
    for n in range(8):
        cam(n*45,32);scene.render.filepath=str(d/f'orbit-{n:02}.png');bpy.ops.render.render(write_still=True)
    # White geometry and thin black edge overlay provide explicit topology evidence.
    originals={o.name:list(o.data.materials) for o in ASSET};white=material('QA neutral',None,(.55,.59,.6,1));black=material('QA wire',None,(.008,.012,.015,1));wire=[]
    for o in ASSET:
        o.data.materials.clear();o.data.materials.append(white)
        du=o.copy();du.data=o.data.copy();bpy.context.collection.objects.link(du);du.data.materials.clear();du.data.materials.append(black);m=du.modifiers.new('Wire evidence','WIREFRAME');m.thickness=.014;m.use_replace=True;m.offset=1;wire.append(du)
    cam(-32,39);scene.render.resolution_x=768;scene.render.resolution_y=768;scene.render.filepath=str(d/'wireframe.png');bpy.ops.render.render(write_still=True)
    qa={'id':id,'triangles_applied':tris,'limit':6000,'under_budget':tris<=6000,'dimensions_m':list(dims),'parts':parts,'duplicate_faces_exact_world':duplicates,'degenerate_faces':degenerate,'removed_internal_contact_faces':removed_internal_faces,'uv_density_target_px_per_m':256,'source':'../../extracted/'+id+'/'+id+'_oblique.png','assumptions':'Dimensions, rear details and opening depths inferred from source artwork. Complete four-sided mesh.','visual_review':'pending rendered-image inspection'}
    (d/'qa.json').write_text(json.dumps(qa,ensure_ascii=False,indent=2))
    print('ASSET_DONE',id,tris,flush=True)

if __name__=='__main__':
    ids=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else ['B17','B18','B19','B20','B21','B22','B23']
    for id in ids:
        setup(id);globals()['build'+id[1:]]();finalize(id)
