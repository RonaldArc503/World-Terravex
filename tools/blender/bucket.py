"""Blender 5.3 -b --factory-startup --python tools/blender/bucket.py

Create the editable pail, animate the throw and bake 45 transparent
orthographic frames. World trajectories and splashes stay in Godot.
"""
from pathlib import Path
from math import radians, sin, cos, tau
import bpy

root = Path(__file__).resolve().parents[2]
lab = root / "build/lab/1651"
lab.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.samples = 6
scene.cycles.use_denoising = False
scene.cycles.max_bounces = 1
scene.render.film_transparent = True
scene.render.resolution_x = scene.render.resolution_y = 48
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
scene.render.fps = 20
scene.frame_end = 45
scene.view_settings.view_transform = "Standard"
scene.world = bpy.data.worlds.new("Luz del valle")
scene.world.color = (.58,.61,.68)
scene.render.use_persistent_data = True
scene.render.filepath = str(lab / "muestra.png")

def material(name, color):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color,1.)
    if bpy.app.version < (5,0,0): mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color,1.)
    bsdf.inputs["Roughness"].default_value = .68
    return mat

woods = [material("Duela %d" % i,col) for i,col in enumerate([
    (.49,.194,.053),(.64,.268,.082),(.39,.136,.043),(.54,.221,.081)])]
iron = material("Hierro",(.051,.062,.081))
edge = material("Bordes bruñidos",(.45,.51,.55))
brass = material("Latón",(.9,.51,.125))
dark = material("Interior",(.11,.041,.016))
water = material("Agua",(.03,.59,.93))

def pivot(name, parent=None):
    node = bpy.data.objects.new(name,None)
    scene.collection.objects.link(node)
    node.parent = parent
    return node

pail = pivot("Cubeta")
def cylinder(name, radius, height, pos, mat, parent=pail, rotation=(0,0,0), sides=16):
    bpy.ops.mesh.primitive_cylinder_add(vertices=sides,radius=radius,depth=height)
    obj = bpy.context.object
    obj.name, obj.parent = name,parent
    obj.location, obj.rotation_euler = pos,rotation
    obj.data.materials.append(mat)
    return obj

def ring(name,z,radius,tube,mat):
    bpy.ops.mesh.primitive_torus_add(major_radius=radius, minor_radius=tube, major_segments=16, minor_segments=6)
    obj = bpy.context.object
    obj.parent, obj.name = pail,name
    obj.location = (0,0,z)
    obj.data.materials.append(mat)

for i in range(16):
    verts = []
    for z, outer in [(-2.78,2.54),(2.77,3.26)]:
        for r in [outer,outer-.27]:
            for k in [-.498,.498]:
                a = tau*(i+k)/16
                verts.append((r*cos(a),r*sin(a),z))
    faces = [(0,1,5,4),(3,2,6,7),(2,0,4,6),(1,3,7,5),(4,5,7,6),(0,2,3,1)]
    mesh = bpy.data.meshes.new("Roble")
    mesh.from_pydata(verts,[],faces)
    obj = bpy.data.objects.new("Tabla %02d" % i,mesh)
    scene.collection.objects.link(obj)
    obj.parent = pail
    mesh.materials.append(woods[(i*3+i//2)%4])
    mesh.materials.append(dark)
    mesh.polygons[1].material_index = 1
    bevel = obj.modifiers.new("Cantos","BEVEL")
    bevel.width, bevel.segments = .04,1
cylinder("Fondo",2.44,.27,(0,0,-2.65),dark)
for z,r in [(-1.98,2.65),(1.94,3.18)]:
    for delta,col,size in [(0,iron,.24),(.15,edge,.094)]:
        ring("Aro",z+delta,r,size,col)
ring("Boca",2.73,3.2,.15,iron)
ring("Base",-2.64,2.54,.11,dark)
for side in [-1,1]:
    cylinder("Perno",.49,.44,(0,3.02*side,.5),iron,rotation=(radians(90),0,0))
    cylinder("Remache",.31,.54,(0,3.02*side,.5),brass,rotation=(radians(90),0,0))

handle = pivot("Asa articulada",pail)
handle.location.z = .5
curve = bpy.data.curves.new("Arco","CURVE")
curve.dimensions = "3D"
curve.bevel_depth = .155
curve.bevel_resolution = 2
spline = curve.splines.new("POLY")
spline.points.add(16)
for i in range(17):
    a = tau*i/32
    spline.points[i].co = (0,3.29*cos(a),4.59*sin(a),1.)
arc = bpy.data.objects.new("Asa",curve)
scene.collection.objects.link(arc)
arc.parent = handle
curve.materials.append(iron)
cylinder("Empuñadura",.36,2.21,(0,0,4.5),woods[2],handle,(radians(90),0,0))
level = cylinder("Agua de pozo",2.94,.22,(0,0,2.48),water)
bpy.ops.object.camera_add(location=(0,-32,9))
camera = bpy.context.object
scene.camera = camera
camera.rotation_euler = (-camera.location).to_track_quat('-Z','Y').to_euler()
camera.data.type = 'ORTHO'
camera.data.ortho_scale = 14.
bpy.ops.object.light_add(type='SUN',location=(5,-4,10))
sun = bpy.context.object
sun.data.energy = 2.4
sun.rotation_euler = (radians(32),radians(-24),radians(-20))
# Hold low, scoop forward once, let the weight of the empty bucket settle.
for tick,angle,swing,fill in [(0,0,-35,1),(4,0,-35,1),(6,-9,-28,1),(8,20,-39,1),
                              (9,69,-70,.88),(10,104,-90,.001),(11,110,-96,.001),
                              (13,91,-85,.001),(16,27,-51,.001),(19,0,-35,.001),(22,0,-35,.001)]:
    f = 1 + tick*2
    pail.rotation_euler.y = radians(angle)
    handle.rotation_euler.y = radians(swing)
    level.scale = (fill,fill,fill)
    level.location.z = 2.48*fill
    for obj,key in [(pail,'rotation_euler'),(handle,'rotation_euler'),(level,'scale'),(level,'location')]:
        obj.keyframe_insert(data_path=key,frame=f)

# A second, non-rendering control places the pail relative to the shoulder.
control = pivot("Arco de manos")
for tick,x,z in [(0,6.6,-3),(4,6.6,-3),(6,6.2,-4),(8,7.4,-2),(9,8.1,-.8),(10,8.6,-.6),
                 (11,8.6,-.6),(13,8.1,-1.1),(16,7.2,-2),(19,6.6,-3),(22,6.6,-3)]:
    control.location = (x,0,z)
    control.keyframe_insert(data_path="location",frame=1+2*tick)
for f,name in [(1,"Agarre"),(13,"Impulso"),(19,"Lanzar"),(29,"Impacto"),(45,"Reposo")]:
    scene.timeline_markers.new(name,frame=f)
scene.frame_set(1)
bpy.ops.wm.save_as_mainfile(filepath=str(lab / "Cubeta.blend"))

# Stepped silhouettes match the carried farming bucket at native resolution.
# Blender controls the timing and tilt. A fixed palette keeps the game free
# of subpixel shimmer, reflections and realistic rendering on this small prop.
N = 14
palette = dict(k="2b2026",b="96603d",d="683e2d",w="99dfe4",g="ffdc96")
def linear(channel):
    c = int(channel,16)/255
    return c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4
colors = {key:[linear(hex[i:i+2]) for i in (0,2,4)]+[1.] for key,hex in palette.items()}
profiles = [
    ["kkkkkkkkkk","kwwwwwwwwk","kwwwwwwwwk","kdbbbbbbbk","kdbbbbbbbk",
     "kdbbbbbbbk","kggggggggk","kdbbbbbbbk","kkkkkkkkkk"],
    ["..kkkk....","..kwwwkkkk",".kkwwwwwwk",".kdbbbwwwk",".kbbbbbbkk",
     "kkbbbbbbk.","kgggbbbbk.","kdbbgggkk.","kkkkbbbk..","....kkkk.."],
    [".....kk...","....kwkk..","...kbwwkk.","..kdbbwwkk",".kgdbbbwwk",
     "kbbgbbbbkk","kbbbgbbkk.",".kdbbgkk..","..kdbkk...","...kkk...."],
    ["..kkkkkkkk","kkdbbbbbwk","kbgbbbbbwk","kbgbbbbbwk","kbgbbbbbwk",
     "kbgbbbbbwk","kbgbbbbbwk","kkdbbbbbwk","..kkkkkkkk"],
    ["......kkkk","..kkkkbbdk","kkbgbbbbkk","kdbgbbbbdk","kbbgbbbbkk",
     "kbbgbbbdk.","kbbgbbbdk.",".kbgbbbkk.",".kkbkkk...","...kk....."]
]
atlas = bpy.data.images.new("Cubetas",N*9,N*5,alpha=True,float_buffer=True)
pixels = [0.]*(N*N*45*4)
frames = []
for frame in range(45):
    scene.frame_set(frame+1)
    bpy.context.view_layer.update()
    x,z = round(control.location.x),round(control.location.z)
    angle = pail.rotation_euler.y
    pose = sum(angle>=radians(a) for a in (13,34,68,101))
    mask = profiles[pose]
    frames.append([x,-z,x+5,-z+1])
    for row,pattern in enumerate(mask):
        y = (4-frame//9)*N+N-1-(N-len(mask))//2-row
        for col,ch in enumerate(pattern):
            if ch=='.': continue
            if ch=='w' and level.scale.x<.1: ch='d'
            offset = (y*9*N+frame%9*N+(N-len(pattern))//2+col)*4
            pixels[offset:offset+4] = colors[ch]
atlas.pixels.foreach_set(pixels)
atlas.filepath_raw = str(root / "render/bucket.png")
atlas.file_format = 'PNG'
atlas.save()
with (root / "render/bucket_rig.gd").open('w',encoding="utf8",newline="\n") as out:
    release = (scene.timeline_markers["Lanzar"].frame-1)/2
    out.write("extends RefCounted\n# Blender bake. Centre and lip. tools/blender/bucket.py\n")
    out.write(f"const RELEASE:={release}\nconst TILE:={N}\nconst POSES:=[\n")
    for row in frames: out.write("\t"+str(row)+",\n")
    out.write("]\n")
print("Cubeta · 45 muestras de Blender")
