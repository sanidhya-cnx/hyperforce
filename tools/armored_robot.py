"""Run from project root with Blender -b --factory-startup -P tools/armored_robot.py."""
from pathlib import Path
from math import sin, cos, pi, copysign
import bpy
from mathutils import Vector, Euler

bpy.ops.wm.read_factory_settings(use_empty=True)
verts, faces, slots, weights, bones = [], [], [], {}, {}
materials = []
for name, rgb, metal, rough in [
    ('Cobalt', (.018,.105,.51), .58,.32), ('Crimson', (.54,.011,.04), .5,.31),
    ('Gunmetal', (.019,.032,.059), .66,.4), ('Titanium', (.29,.38,.5), .73,.27),
    ('Ion', (.12,.95,1), .1,.21), ('Cerulean', (.04,.29,.78), .54,.32)]:
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    shader = m.node_tree.nodes.get('Principled BSDF')
    for key, value in [('Base Color', (*rgb,1)),('Metallic',metal),('Roughness',rough)]:
        shader.inputs[key].default_value = value
    if name == 'Ion':
        shader.inputs['Emission Color'].default_value = (.08,.95,1,1)
        shader.inputs['Emission Strength'].default_value = 2
    materials.append(m)
B,R,D,S,G,C = range(6)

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

joint('Root',None,(0,0,0))
joint('Pelvis','Root',(0,0,.94))
plate(D,(0,0,.94),(.49,.34,.28))
plate(B,(0,-.13,.93),(.34,.18,.23),tiers=[(-.5,.45,.7),(.2,1,1),(.5,.91,.86)])
plate(S,(0,0,1.045),(.48,.35,.075))
joint('Spine','Pelvis',(0,0,1.04))
plate(D,(0,0,1.31),(.54,.375,.55))
for i in range(3):
    plate(B if i!=1 else S,(0,-.173,1.105+i*.083),(.34+.045*i,.104,.092),(.1,0,0))
plate(B,(0,0,1.475),(.78,.49,.405),tiers=[(-.5,.6,.67),(-.25,.79,.91),(.25,1,1),(.5,.81,.78)])
for s in (-1,1):
    plate(R,(s*.204,-.204,1.524),(.32,.136,.189),(0,-.29*s,-.29*s))
    plate(C,(s*.224,-.197,1.61),(.25,.115,.045),(0,-.25*s,-.28*s))
    plate(D,(s*.179,.22,1.45),(.21,.15,.41),(.08,0,0))
    for i in range(4):
        plate(S,(s*.179,.303,1.38+.048*i),(.145,.026,.022))
    plate(R,(s*.21,.205,1.639),(.204,.2,.11))
    plate(D,(s*.158,-.199,1.655),(.12,.042,.04))
for mat,d,y in [(D,.289,-.231),(S,.25,-.259),(D,.213,-.278),(G,.174,-.293),(B,.119,-.305),(G,.08,-.317)]:
    hub(mat,(0,y,1.451),d,.042,'front',16)
hub(S,(0,0,1.68),.285,.125,'z')
joint('Head','Spine',(0,0,1.697))
plate(B,(0,0,1.84),(.362,.344,.31),n=12,tiers=[(-.5,.7,.76),(-.09,1,1),(.28,.95,.92),(.5,.61,.72,.04)])
plate(D,(0,-.147,1.835),(.318,.092,.145))
for s in (-1,1):
    hub(S,(s*.172,0,1.817),.164,.052)
    hub(R,(s*.2,0,1.817),.114,.032)
    plate(G,(s*.075,-.196,1.846),(.119,.024,.034),(0,-s*.22,-s*.12),8)
    plate(C,(s*.08,-.169,1.89),(.18,.076,.054),(0,-s*.24,-s*.19))
    plate(B,(s*.12,-.144,1.77),(.067,.102,.126),(0,s*.35,0))
plate(S,(0,-.165,1.761),(.164,.096,.116),tiers=[(-.5,.65,.7),(.18,1,1),(.5,.62,.8)])
for i in range(-1,2):
    plate(D,(.032*i,-.215,1.765),(.014,.014,.059),n=6)
plate(R,(0,-.025,1.973),(.085,.346,.086),(.17,0,0))
for s,tag in [(-1,'R'),(1,'L')]:
    x = s*.171
    joint('Thigh'+tag,'Pelvis',(x,0,.945))
    hub(D,(x,0,.908),.25,.295)
    plate(B,(x,0,.72),(.273,.312,.378),tiers=[(-.5,.72,.8),(-.3,.84,.92),(.23,1,1),(.5,.86,.86)])
    plate(S,(x,-.138,.732),(.152,.065,.253),(.08,0,0))
    plate(R,(x+s*.114,0,.747),(.074,.254,.217))
    joint('Shin'+tag,'Thigh'+tag,(x,0,.526))
    hub(D,(x,0,.526),.216,.281)
    hub(S,(x+s*.139,0,.526),.137,.047)
    plate(R,(x,-.134,.518),(.22,.13,.19),(.13,0,0))
    plate(B,(x,.018,.337),(.299,.324,.346),tiers=[(-.5,.74,.72),(-.35,.82,.76),(.22,1,1),(.5,.86,.8)])
    plate(C,(x,-.136,.34),(.141,.08,.244),(.14,0,0))
    hub(D,(x,0,.172),.197,.261)
    joint('Boot'+tag,'Shin'+tag,(x,0,.164))
    plate(D,(x,-.073,.047),(.322,.49,.094))
    plate(R,(x,-.071,.129),(.31,.47,.143),tiers=[(-.5,.91,.93),(-.27,1,1),(.15,.96,.94),(.5,.79,.66,.11)])
    plate(S,(x,-.238,.132),(.264,.143,.081),(.18,0,0))
    x = s*.449
    joint('Arm'+tag,'Spine',(x,0,1.521))
    hub(D,(x,0,1.51),.337,.31)
    plate(B,(x,0,1.565),(.414,.442,.334),(0,s*.19,0),12,tiers=[(-.5,1,.95),(.06,1,1),(.38,.78,.81),(.5,.5,.6)])
    plate(R,(x,0,1.462),(.427,.45,.083),(0,s*.19,0))
    plate(C,(x,-.012,1.699),(.239,.314,.069),(0,s*.19,0))
    hub(S,(x+s*.193,0,1.562),.196,.054)
    hub(D,(x+s*.221,0,1.562),.143,.025)
    hub(G,(x+s*.237,0,1.562),.075,.015)
    plate(D,(x,0,1.285),(.211,.234,.30))
    plate(R,(x,-.078,1.304),(.20,.14,.19))
    joint('Forearm'+tag,'Arm'+tag,(x,0,1.127))
    hub(S,(x,0,1.127),.193,.249)
    hub(D,(x+s*.122,0,1.127),.128,.05)
    plate(B,(x,0,.948),(.266,.307,.302),tiers=[(-.5,.76,.72),(-.23,.84,.8),(.26,1,1),(.5,.78,.78)])
    plate(R,(x,0,.862),(.251,.28,.081))
    for i in range(3):
        plate(S,(x,-.149,.953+.032*i),(.137,.027,.015),n=6)
    joint('Hand'+tag,'Forearm'+tag,(x,0,.795))
    hub(S,(x,0,.795),.192,.092,'z')
    plate(D,(x,0,.701),(.214,.171,.169))
    plate(R,(x,.066,.705),(.218,.079,.146))
    for mat,d,y in [(S,.121,-.08),(G,.085,-.103)]:
        hub(mat,(x,y,.701),d,.036,'front')
    for i in range(4):
        fx = x+(i-1.5)*.049
        joint('Digit'+str(i)+tag,'Hand'+tag,(fx,0,.648))
        plate(S,(fx,-.008,.609),(.046,.088,.088),(-.28,0,0),6)
        plate(D,(fx,-.056,.569),(.044,.083,.063),(-.88,0,0),6)
    joint('Thumb'+tag,'Hand'+tag,(x-.09*s,-.044,.73))
    plate(S,(x-.111*s,-.068,.676),(.061,.072,.118),(-.3,.27*s,0),8)

mesh = bpy.data.meshes.new('Aegis')
mesh.from_pydata(verts,[],faces)
mesh.update()
assert not mesh.validate()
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
out = Path(__file__).resolve().parents[1]/'assets/enemies/armored_robot.glb'
out.parent.mkdir(exist_ok=True,parents=True)
bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_animations=False)
print('Robot:',len(bones),'bones,',sum(len(p.vertices)-2 for p in mesh.polygons),'triangles')
