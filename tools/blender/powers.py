"""Original, low-poly props for Cuenca del Ámbar. Run in Blender background mode."""
import bpy
import math
from pathlib import Path

out = Path(__file__).resolve().parents[2] / "render" / "powers"
out.mkdir(exist_ok=True)
op = bpy.ops
op.wm.read_factory_settings(use_empty=True)

def mat(name, rgb, metal=.35, emission=0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    n = m.node_tree.nodes.get('Principled BSDF')
    c = tuple(pow(int(rgb[i:i+2],16)/255,2.2) for i in (0,2,4))+(1,)
    m.diffuse_color = c
    for key, value in [('Base Color',c),('Metallic',metal),('Roughness',.45),('Emission Color',c),('Emission Strength',emission)]:
        n.inputs[key].default_value = value
    return m

dark = mat("Obsidiana","25213e")
gold = mat("Latón","ffad39",.62,.24)
rim = mat("Luz del sol","ffed99",.32,.55)
cyan = mat("Cristal","32ecff",.1,2)
blue = mat("Añil","5555a8",.52)
ivory = mat("Marfil","e8e9db")
red = mat("Bermellón","d73322",.28,.26)

def finish(name,scale,m,angles=(0,0,0),bevel=0):
    o=bpy.context.object
    o.name=name
    o.scale=scale
    op.object.transform_apply(location=False,rotation=False,scale=True)
    o.rotation_euler=angles
    o.data.materials.append(m)
    if bevel:
        mod=o.modifiers.new("Bisel",'BEVEL')
        mod.width=bevel
        mod.segments=1
        op.object.modifier_apply(modifier=mod.name)
    return o

def box(name,pos,scale,m,angles=(0,0,0),edge=.035):
    op.mesh.primitive_cube_add(size=2,location=pos)
    return finish(name,scale,m,angles,edge)

def gem(pos,scale,m):
    op.mesh.primitive_ico_sphere_add(subdivisions=2,location=pos)
    return finish("Gema",scale,m)

def ring(z,r,h,m,top=None):
    op.mesh.primitive_cone_add(vertices=16,radius1=r,radius2=r if top==None else top,depth=h,location=(0,0,z))
    return finish('Anillo',(1,1,1),m)

def export(name):
    op.export_scene.gltf(filepath=str(out/(name+".glb")),export_format='GLB',export_animations=False,export_yup=True)
    op.object.select_all(action="SELECT")
    op.object.delete()

# Extrude the silhouette on a 10 cm grid. Each longitudinal band has a
# stepped cross-section, a lit ridge and a dark lower edge. Join the
# blocks, keeping face materials so the runtime renders a single prop.
for heavy in (True, False):
    body, stripe = (ivory,red) if heavy else (blue,gold)
    ink = mat("Tinta","241d28",.05,.12)
    shade = mat("Sombra","877985" if heavy else "302e48",.05,.12)
    light = mat("Reflejo","fff6c8" if heavy else "a0b9c6",.05,.32)
    profile = [1,3,4,5,5,5,5,5,5,5,5,5,5,5,4,4,3,2,2,1,1,1,1,1]
    for i,h in enumerate(profile):
        z=(i-11.5)*.10
        color = stripe if i in [4,5,12,13,18,19] else body
        if i in [0,6,14,17,23]: color=ink
        for row in range(-h,h+1):
            depth = max(1,round(math.sqrt((h+.4)**2-row**2)))
            paint = color
            if abs(row)==h: paint=ink
            elif color==body:
                if row< -1: paint=shade
                if row==h-2: paint=light
                if i in (8,9,10) and row==0: paint=ink
            box("Carcasa",(0,-row*.1,z),(.10*depth,.05,.05),paint,edge=0)
    for sign in (-1,1):
        for k in range(5):
            z=.75+.1*k
            h=2+k//2
            box("Aleta",(0,-sign*.1*(h+1)*.5,z),(.11,.05*(h+1),.05),stripe,edge=0)
            box("Borde",(0,-sign*.1*(h+1),z),(.115,.05,.05),ink,edge=0)
            box("Ala lateral",(.1*sign*(h+1)*.5,0,z),(.05*(h+1),.06,.05),ink if k==4 else stripe,edge=0)
    op.object.select_all(action='SELECT')
    op.object.join()
    bpy.context.scene.cursor.location=(0,0,0)
    op.object.origin_set(type='ORIGIN_CURSOR')
    export("zar" if heavy else "nuclear")

# Three cyan stones orbit an eclipsed sun. The finger pivots are exported
# separately so the middle finger can fall and the thumb release in Godot.
box("Palma",(0,0,0),(.62,.25,.56),dark,edge=.14)
box("Coraza",(0,-.16,.03),(.59,.16,.44),blue,edge=.09)
for z,r,h,m in [(-.78,.58,.58,blue),(-1.08,.76,.13,gold),(-.92,.66,.055,rim),(-.53,.68,.14,gold)]:
    ring(z,r,h,m)
for i in range(4):
    x=(i-1.5)*.299
    length=[.53,.48,.34,.28][i]
    angle=[.08,-.25,-.91,-1.04][i]
    box("Dedo"+str(i),(x,0,.48+length*.5),(.136,.205,length*.61),gold,(angle,0,0),.057)
    box("Nudillo",(x,-.22,.47),(.135,.11,.135),rim,edge=.05)
    box("Punta"+str(i),(x,math.sin(angle)*(-.35),.48+length+.125),(.127,.18,.18),gold,(angle,0,0),.06)
box("Pulgar",(-.69,-.07,.3),(.165,.19,.43),gold,(0,-.49,0),.08)
box("Yema",(-.54,-.11,.72),(.167,.18,.29),rim,(0,.97,0),.055)
gem((0,-.325,.01),(.37,.12,.37),gold)
gem((0,-.41,.01),(.305,.105,.305),cyan)
gem((.061,-.464,.03),(.238,.1,.238),dark)
for x in (-.425,0,.425):
    gem((x,-.37,-.28 if x else -.42),(.086,.071,.097),cyan)
export("eclipse")
