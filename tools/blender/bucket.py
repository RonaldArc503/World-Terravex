"""Blender 5.3 -b --factory-startup --python tools/blender/bucket.py

Create the editable pail, animate the throw and bake 45 transparent
orthographic frames. World trajectories and splashes stay in Godot.
"""
from pathlib import Path
from math import radians, sin, cos, tau, sqrt
import bpy
from mathutils import Vector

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
    mat.use_nodes = True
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
for tick,angle,swing,fill in [(0,0,-36,1),(2,-14,-29,1),(4,12,-28,1),(6,60,-52,.64),
                              (8,100,-75,.17),(10,112,-89,.001),(13,83,-65,.001),
                              (16,21,-54,.001),(19,-9,-29,.001),(22,0,-35,.001)]:
    f = 1 + tick*2
    pail.rotation_euler.y = radians(angle)
    handle.rotation_euler.y = radians(swing)
    level.scale = (fill,fill,fill)
    level.location.z = 2.48*fill
    for obj,key in [(pail,'rotation_euler'),(handle,'rotation_euler'),(level,'scale'),(level,'location')]:
        obj.keyframe_insert(data_path=key,frame=f)

# A second, non-rendering control places the pail relative to the shoulder.
control = pivot("Arco de manos")
for tick,x,z in [(0,6,-2),(2,5,-3),(5,7.7,3.5),(8,8.8,3.3),(11,9.2,2.5),
                 (15,7.9,1.1),(19,6.3,-2.5),(22,6,-2)]:
    control.location = (x,0,z)
    control.keyframe_insert(data_path="location",frame=1+2*tick)
for f,name in [(1,"Agarre"),(5,"Impulso"),(13,"Verter"),(29,"Impacto"),(45,"Reposo")]:
    scene.timeline_markers.new(name,frame=f)
scene.frame_set(1)
bpy.ops.wm.save_as_mainfile(filepath=str(lab / "Cubeta.blend"))

N = 48
atlas = bpy.data.images.new("Cubetas",N*9,N*5,alpha=True,float_buffer=True)
pixels = [0.]*(N*N*45*4)
frames = []
up = Vector((0,9,32)).normalized()
for frame in range(45):
    scene.frame_set(frame+1)
    bpy.context.view_layer.update()
    center = Vector((control.location.x,-control.location.z))
    def project(co):
        v = pail.matrix_world @ Vector(co)
        return center + Vector((v.x,-v.dot(up)))
    # Contact on the front stud and a second hand below the base.
    grip = project((0,-3.31,.5))
    support = project((-.55,0,-2.52))
    lip = project((-.42,-.66,2.8))
    arm = grip - Vector((.6,0.))
    elbow = grip*.50 + Vector((-arm.y,arm.x)).normalized()*sqrt(max(.06,5.15**2-arm.length_squared*.25))
    frames.append([round(k,3) for v in (center,grip,support,lip,elbow) for k in v])
    bpy.ops.render.render(write_still=True)
    image = bpy.data.images.load(scene.render.filepath,check_existing=False)
    values = list(image.pixels)
    for y in range(N):
        offset = (((4-frame//9)*N+y)*9+frame%9)*N*4
        pixels[offset:offset+N*4] = values[y*N*4:(y+1)*N*4]
    bpy.data.images.remove(image)
atlas.pixels.foreach_set(pixels)
atlas.filepath_raw = str(root / "render/bucket.png")
atlas.file_format = 'PNG'
atlas.save()
with (root / "render/bucket_rig.gd").open('w',encoding="utf8",newline="\n") as out:
    out.write("extends RefCounted\n# Blender bake. Centre, hand, support, lip, elbow. tools/blender/bucket.py\nconst POSES:=[\n")
    for row in frames: out.write("\t"+str(row)+",\n")
    out.write("]\n")
print("Cubeta · 45 muestras de Blender")
