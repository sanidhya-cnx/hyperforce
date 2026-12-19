"""Run from project root with Blender -b --factory-startup -P tools/armored_robot.py."""
from pathlib import Path
from math import sin, cos, pi, copysign
import bpy
from mathutils import Vector, Euler

bpy.ops.wm.read_factory_settings(use_empty=True)
verts, faces, slots, weights, bones = [], [], [], {}, {}
materials = []
for name, rgb, metal, rough in [
    ('Cobalt', (.028,.049,.176), .58,.32), ('Crimson', (.48,.014,.069), .5,.31),
    ('Gunmetal', (.019,.032,.059), .66,.4), ('Titanium', (.29,.38,.5), .73,.27),
    ('Ion', (1,.59,.105), .1,.21), ('Cerulean', (.075,.135,.348), .54,.32),
    ('Brass',(.69,.386,.149),.56,.31)]:
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    shader = m.node_tree.nodes.get('Principled BSDF')
    for key, value in [('Base Color', (*rgb,1)),('Metallic',metal),('Roughness',rough)]:
        shader.inputs[key].default_value = value
    if name == 'Ion':
        shader.inputs['Emission Color'].default_value = (1,.49,.062,1)
        shader.inputs['Emission Strength'].default_value = 2
    materials.append(m)
B,R,D,S,G,C,A = range(7)

def joint(name, parent, pos):
    global current
    current = name
    bones[name] = (parent,pos)
    weights[name] = []

# Loft chamfered superellipse contours. Each tier is height, width factor,
# depth factor, optional longitudinal offset and lateral offset.
def plate(mat, pos, size, rot=(0,0,0), n=10, exponent=.53, tiers=None):
    if tiers is None:
        tiers = [(-.5,.77,.77),(-.36,1,1),(.33,1,1),(.5,.8,.8)]
    base = len(verts)
    matrix = Euler(rot).to_matrix()
    def power(x):
        return copysign(abs(x)**exponent,x)
    for i, (h,w,d,*offset) in enumerate(tiers):
        y,x = (offset+[0,0])[:2]
        for j in range(n):
            a = 2*pi*(j+.5)/n
            point = Vector(((x+w*.5*power(cos(a)))*size[0],
                            (y+d*.5*power(sin(a)))*size[1],h*size[2]))
            weights[current].append(len(verts))
            verts.append(Vector(pos)+matrix@point)
            if i:
                k = base+i*n+j
                l = base+i*n+(j+1)%n
                faces.append((k-n,l-n,l,k))
    faces.extend([tuple(reversed(range(base,base+n))),tuple(range(len(verts)-n,len(verts)))])
    slots.extend([mat]*(len(faces)-len(slots)))

def hub(mat, pos, diameter, thickness, axis='x', n=12):
    rot = {'x':(0,pi/2,0),'front':(pi/2,0,0),'z':(0,0,0)}[axis]
    plate(mat,pos,(diameter,diameter,thickness),rot,n,1)

# Reference silhouette: narrow face mask, high chest, tapering waist and long greaves.
def panel(mat, outline, y, thick=.025, bevel=.84):
    # Front-facing inset plate, outline supplied counterclockwise in XZ.
    x0,z0 = [sum(v)/len(outline) for v in zip(*outline)]
    n = len(outline)
    base = len(verts)
    for scale,depth in [(1,0),(1,.55),(bevel,1)]:
        for x,z in outline:
            weights[current].append(len(verts))
            verts.append(Vector((x0+(x-x0)*scale,y-thick*depth,z0+(z-z0)*scale)))
    for i in range(2*n):
        a = base+i
        b = a+1 if i%n != n-1 else a-n+1
        faces.append((a,b,b+n,a+n))
    faces.extend([tuple(range(base+2*n,base+3*n)),tuple(reversed(range(base,base+n)))])
    slots.extend([mat]*(len(faces)-len(slots)))

def oval(m,p,size,rot=(0,0,0)):
    plate(m,p,size,rot,14,.92,[(-.5,.39,.42),(-.4,.7,.71),(-.14,.95,.95),
                               (.13,1,1),(.35,.82,.8),(.47,.5,.55),(.5,.24,.22)])

joint('Root',None,(0,0,0))
joint('Pelvis','Root',(0,0,1.21))
oval(D,(0,0,1.18),(.392,.286,.262))
plate(B,(0,0,1.235),(.46,.306,.126),n=12)
panel(B,[(-.042,1.09),(.042,1.09),(.115,1.23),(.074,1.28),(-.074,1.28),(-.115,1.23)],-.123,.052)
for mat,d,y in [(D,.109,-.17),(C,.089,-.181),(B,.067,-.193)]:
    hub(mat,(0,y,1.222),d,.021,'front',6)
joint('Spine','Pelvis',(0,0,1.26))
plate(D,(0,0,1.487),(.5,.324,.494),n=14,tiers=[(-.5,.69,.74),(-.21,.78,.8),(.23,1,1),(.5,.81,.8)])
for i in range(3):
    w=.113+i*.033
    z=1.31+i*.104
    plate(B,(0,-.115-i*.022,z+.041),(w*2,.143,.161),(.12,0,0),8,.48,
          [(-.5,.69,.55),(-.41,.75,.8),(.26,1,1),(.5,.9,.72)])
    panel(C,[(-w*.55,z-.022),(w*.55,z-.022),(w*.72,z+.063),(0,z+.085),(-w*.72,z+.063)],-.184-i*.022,.012)
plate(B,(0,0,1.62),(.632,.412,.349),n=14,tiers=[(-.5,.72,.72),(-.18,.93,.9),(.15,1,1),(.38,.9,.87),(.5,.61,.64)])
for s in (-1,1):
    def mirror(mat, points, y, depth):
        panel(mat,[(s*x,z) for x,z in points[::s]],y,depth)
    mirror(B,[(.03,1.568),(.201,1.548),(.288,1.602),(.286,1.722),(.206,1.776),(.063,1.709)],-.151,.079)
    mirror(C,[(.039,1.585),(.122,1.6),(.255,1.745),(.201,1.764),(.088,1.69)],-.218,.019)
    mirror(B,[(.115,1.512),(.251,1.498),(.281,1.58),(.2,1.538),(.076,1.555)],-.162,.032)
    plate(S,(s*.151,-.072,1.344),(.052,.13,.186),(0,s*.36,0))
    plate(B,(s*.127,.162,1.624),(.221,.096,.302),(.1,s*.16,0))
    for i in range(4):
        plate(D,(s*.127,.212,1.591+.029*i),(.145,.02,.012))
for mat,w,y in [(B,.101,-.18),(D,.078,-.216),(S,.063,-.232),(G,.049,-.241)]:
    panel(mat,[(-w*.46,1.658-w*.64),(w*.46,1.658-w*.64),(w,1.658+w*.28),
               (w*.68,1.658+w*.58),(-w*.68,1.658+w*.58),(-w,1.658+w*.28)],y,.019)
hub(D,(0,0,1.787),.146,.127,'z')
joint('Head','Spine',(0,0,1.793))
oval(R,(0,0,1.9),(.203,.22,.222))
plate(D,(0,-.075,1.887),(.183,.106,.15),n=10)
plate(R,(0,-.011,1.958),(.218,.237,.111),n=16,exponent=.91,
      tiers=[(-.5,.99,1),(-.29,1,1),(.12,.84,.87),(.4,.57,.58),(.5,.25,.21)])
panel(R,[(-.096,1.917),(0,1.943),(.096,1.917),(.081,1.953),(0,1.981),(-.081,1.953)],-.119,.019)
for s in (-1,1):
    hub(D,(s*.092,0,1.882),.091,.034)
    mirror(A,[(.009,1.883),(.051,1.845),(.082,1.896),(.072,1.914),(.032,1.894),(.009,1.926)],-.126,.015)
    mirror(G,[(.025,1.905),(.058,1.912),(.069,1.923),(.028,1.918)],-.135,.009)
    mirror(R,[(.041,1.802),(.095,1.863),(.099,1.917),(.073,1.873),(.026,1.829)],-.091,.024)
panel(A,[(-.024,1.882),(.024,1.882),(.019,1.937),(-.019,1.937)],-.131,.022)
panel(A,[(-.047,1.853),(0,1.867),(.047,1.853),(.032,1.885),(-.032,1.885)],-.122,.014)
panel(R,[(-.042,1.791),(.042,1.791),(.034,1.835),(-.034,1.835)],-.102,.03)
for s,tag in [(-1,'R'),(1,'L')]:
    x=s*.137
    joint('Thigh'+tag,'Pelvis',(x,0,1.18))
    hub(D,(x,0,1.16),.192,.199)
    oval(R,(x,0,.99),(.228,.269,.452))
    oval(R,(x+s*.055,-.073,1.021),(.149,.151,.326),(.09,-s*.21,0))
    plate(D,(x-s*.085,0,1.131),(.05,.165,.158),(0,-s*.13,0))
    for i in range(3):
        plate(D,(x+s*.073,-.089,.871+i*.016),(.039,.018,.009),(0,-s*.39,0),6)
    joint('Shin'+tag,'Thigh'+tag,(x,0,.786))
    hub(D,(x,0,.786),.18,.218)
    hub(S,(x+s*.103,0,.786),.121,.02)
    plate(B,(x,-.103,.786),(.157,.106,.182),(.1,0,0),8)
    plate(B,(x,.016,.472),(.263,.313,.563),n=12,exponent=.78,
          tiers=[(-.5,.95,.94),(-.38,.8,.79),(-.17,.78,.83),(.11,1,1,.057),(.3,.93,.9,.04),(.5,.64,.68)])
    plate(C,(x,-.11,.473),(.137,.092,.48),n=8,
          tiers=[(-.5,1,.92),(-.29,.8,.91),(.29,.68,1),(.5,.81,.61)])
    hub(D,(x,0,.165),.206,.26)
    for m,d,dx in [(B,.185,.126),(D,.142,.137),(B,.111,.145)]:
        hub(m,(x+s*dx,0,.164),d,.023)
    joint('Boot'+tag,'Shin'+tag,(x,0,.17))
    plate(D,(x,-.071,.032),(.26,.407,.064))
    plate(B,(x,-.074,.115),(.26,.408,.174),tiers=[(-.5,.96,1),(-.17,1,.97),(.16,.95,.8,.068),(.5,.87,.61,.15)])
    plate(B,(x,-.21,.087),(.252,.168,.104),(.3,0,0))
    plate(C,(x,-.144,.176),(.213,.166,.077),(.36,0,0))
    x=s*.364
    joint('Arm'+tag,'Spine',(x,0,1.655))
    hub(D,(x,0,1.649),.242,.217)
    oval(R,(x,0,1.486),(.19,.204,.315))
    plate(B,(x,0,1.691),(.302,.341,.21),(0,s*.46,0),14,.91,
          [(-.5,1,1),(-.36,.99,1),(.09,.91,.95),(.39,.64,.68),(.5,.34,.43)])
    plate(C,(x-s*.024,-.03,1.709),(.104,.319,.204),(0,s*.45,0),12,.94,
          [(-.5,1,1),(-.2,1,1),(.17,1,.89),(.5,.73,.51)])
    joint('Forearm'+tag,'Arm'+tag,(x,0,1.322))
    hub(D,(x,0,1.322),.141,.174)
    hub(S,(x+s*.087,0,1.322),.103,.02)
    plate(D,(x,0,1.169),(.127,.141,.286))
    oval(B,(x,-.036,1.152),(.196,.202,.311),(-.12,0,0))
    plate(C,(x,-.124,1.164),(.073,.046,.245),(-.12,0,0),8)
    joint('Hand'+tag,'Forearm'+tag,(x,0,.998))
    hub(D,(x,0,.998),.127,.095,'z')
    oval(B,(x,0,.921),(.179,.112,.194))
    for mat,d,y in [(D,.111,-.046),(A,.094,-.06),(G,.076,-.071)]:
        hub(mat,(x,y,.919),d,.022,'front')
    for i in range(4):
        fx=x+(i-1.5)*.04
        joint('Digit'+str(i)+tag,'Hand'+tag,(fx,0,.858))
        for k in range(3):
            plate(B if k!=1 else S,(fx,-.004*k,.839-.04*k),(.036,.052,.043),n=6)
    joint('Thumb'+tag,'Hand'+tag,(x-.073*s,-.017,.936))
    plate(B,(x-.091*s,-.032,.886),(.047,.057,.124),(-.32,.4*s,0),8)

mesh = bpy.data.meshes.new('Aegis')
mesh.from_pydata(verts,[],faces)
mesh.update()
assert not mesh.validate()
# Keep chamfers and seams sharp but smooth shallow curvature on armor.
import bmesh
bm = bmesh.new()
bm.from_mesh(mesh)
for face in bm.faces:
    face.smooth = True
for edge in bm.edges:
    edge.smooth = edge.calc_face_angle(pi) < .63
bm.to_mesh(mesh)
bm.free()
body = bpy.data.objects.new('Armor',mesh)
bpy.context.collection.objects.link(body)
for m in materials:
    mesh.materials.append(m)
for poly, slot in zip(mesh.polygons,slots):
    poly.material_index = slot
arm = bpy.data.armatures.new('Servo')
rig = bpy.data.objects.new('Sentinel',arm)
bpy.context.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode='EDIT')
for name,(parent,pos) in bones.items():
    bone = arm.edit_bones.new(name)
    bone.head = pos
    bone.tail = Vector(pos)+Vector((0,0,.06))
    if parent:
        bone.parent = arm.edit_bones[parent]
bpy.ops.object.mode_set(mode='OBJECT')
for name,indices in weights.items():
    if indices:
        body.vertex_groups.new(name=name).add(indices,1.0,'REPLACE')
body.parent = rig
body.modifiers.new('Rigid plates','ARMATURE').object = rig
# Local rigid joints. Convert model axes to Blender's Y-aligned bone space.
def pose(name, rx=0, ry=0, rz=0, offset=(0,0,0)):
    p = rig.pose.bones[name]
    rest = p.bone.matrix_local.to_quaternion()
    q = rest.inverted() @ Euler((rx,ry,rz)).to_quaternion() @ rest
    if p.rotation_quaternion.dot(q) < 0:
        q.negate()
    p.rotation_quaternion = q
    p.location = rest.inverted() @ Vector(offset)
    p.keyframe_insert('rotation_quaternion',frame=frame)
    if name == 'Pelvis':
        p.keyframe_insert('location',frame=frame)

def ease(t):
    v = min(1,max(0,t))
    return v*v*(3-2*v)

def pulse(t,a,b,c):
    return ease((t-a)/(b-a))*(1-ease((t-b)/(c-b)))

rig.animation_data_create()
bpy.context.scene.render.fps = 50
for clip,length in [('Idle',120),('Guard',72),('Run',32),('Punch',28),
                    ('Hit',15),('Death',37),('Project',50)]:
    action = bpy.data.actions.new(clip)
    rig.animation_data.action = action
    for frame in range(length+1):
        t = frame/length
        wave = sin(2*pi*t)
        running = clip == 'Run'
        stride = wave if running else 0
        guard = float(clip in ['Guard','Punch','Hit'])
        bob = wave if clip in ['Idle','Guard'] else 0
        coil = pulse(frame,0,8,16) if clip=='Punch' else 0
        hit = pulse(frame,8,16,28) if clip=='Punch' else 0
        recoil = pulse(frame,0,4,15) if clip=='Hit' else 0
        fall = ease((frame-3)/30) if clip=='Death' else 0
        reach = ease(frame/20) if clip=='Project' else 0
        sink = .018+.044*guard+.019*coil+.01*bob
        if running:
            sink = .061+.04*cos(4*pi*t)
        pose('Pelvis',-1.51*fall,0,-.09*stride+.14*hit,
             (.013*bob,.7*fall,-sink*(1-fall)-.96*fall))
        torso = .14*guard+.12*stride-.46*coil+.48*hit-.38*reach
        pose('Spine',.035+.11*guard+.19*running+.11*hit-.35*recoil,.025*bob+.14*recoil,torso)
        pose('Head',-.07*guard-.12*running-.19*recoil,.03*bob,-.79*torso)
        for s,tag in [(-1,'R'),(1,'L')]:
            phase = t if s==1 else (t+.5)%1
            # Solve the planted ankle against the descending hip.
            z = (.058*guard*s + .033*s)*(1-fall)
            lift = 0
            if running:
                z = .298*cos(2*pi*phase)
                lift = .24*max(0,-sin(2*pi*phase))**2
            from math import atan2,acos
            down = 1.01-sink-lift
            knee = acos(max(-1,min(1,(down**2+z**2-.394**2-.616**2)/(2*.394*.616))))
            thigh = -atan2(z,down)-atan2(.616*sin(knee),.394+.616*cos(knee))
            spread = (.079+.064*guard+.025*reach)*s
            pose('Thigh'+tag,thigh-.35*fall,-spread)
            pose('Shin'+tag,knee+.3*fall)
            pose('Boot'+tag,-thigh-knee-.64*lift,spread,.08*s)
            arm = .16-.64*guard+.73*stride*s+.21*running+.43*recoil
            elbow = -.38-1.44*guard-.61*running
            outward = -.19*s
            wrist = 0
            if s < 0:
                arm += .61*coil-1.02*hit
                elbow += 1.71*hit
                outward += .36*coil
            else:
                arm += .48*hit-1.04*reach
                elbow += .3*reach
                wrist = 1.32*reach
            pose('Arm'+tag,arm,outward-.8*s*fall,-.48*hit if s<0 else .64*reach)
            pose('Forearm'+tag,elbow)
            # Turn the palm normal toward the viewer while opening the fingers.
            pose('Hand'+tag,wrist,0,pi*reach if s>0 else 0)
            for i in range(4):
                opening = reach if s>0 else 0
                pose('Digit'+str(i)+tag,(-.45-guard*1.62-.37*running)*(1-opening),
                     (1.5-i)*.41*opening)
            pose('Thumb'+tag,-.19-.41*guard,.37*s*guard+.65*opening)
    rig.animation_data.action = None

out = Path(__file__).resolve().parents[1]/'assets/enemies/armored_robot.glb'
out.parent.mkdir(exist_ok=True,parents=True)
bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_animations=True, export_animation_mode="ACTIONS")
print('Robot:',len(bones),'bones,',sum(len(p.vertices)-2 for p in mesh.polygons),'triangles')
