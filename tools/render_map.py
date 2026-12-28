"""Offline geometry proof, not a Roblox screenshot. Run with Blender 4.3.2:
blender -b --factory-startup -t 8 --python-exit-code 1 -P tools/render_map.py -- Geroi_Winter.rbxlx preview
The optional third argument is 'rough', 'phone', 'final', 'tour' or 'tourtest'. Other arguments are view names.
"""
import bpy
from mathutils import Matrix, Vector
from pathlib import Path
from collections import Counter
import json, math, sys, hashlib, xml.etree.ElementTree as ET

args = sys.argv[sys.argv.index('--') + 1:]
src = Path(args[0])
out = Path(args[1])
after_play = '--built' in args
if after_play: args.remove('--built')
snapshot=Path("build/Evening.rbxmx")
quality = args[2] if len(args) > 2 else 'final'
out.mkdir(parents=True, exist_ok=True)
tour=quality in ('tour','tourtest')
assert quality in ('rough','phone','final','tour','tourtest')
rox = ET.parse(src).getroot()
workspace = next(x for x in rox.findall('Item') if x.get('class')=='Workspace')
lights = next(x for x in rox.findall('Item') if x.get('class')=='Lighting')
rep = next(x for x in rox.findall('Item') if x.get('class')=='ReplicatedStorage')
def props(x):
    return {e.get('name'): e for e in x.find('Properties')}
def number(p,key,default):
    return float(p[key].text) if key in p else default
def xyz(p,tags="XYZ"):
    return Vector([float(p.find(c).text) for c in tags])
def lin(c):
    return c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4
def rgb(x):
    return tuple(lin(k) for k in xyz(x,'RGB'))
def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()
light_settings=props(lights)
ambient=rgb(light_settings['OutdoorAmbient'])
fog=rgb(light_settings['FogColor'])
start=number(light_settings,'FogStart',12)
end=number(light_settings,'FogEnd',100)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.world=bpy.data.worlds.new('Twilight')
scene.render.engine='CYCLES'
scene.cycles.device='CPU'
scene.cycles.samples=5 if quality=='rough' else (24 if quality=='phone' else 86)
scene.cycles.use_denoising=False
scene.cycles.max_bounces=3
scene.cycles.seed=236
scene.cycles.sample_clamp_indirect=3.0
scene.render.threads_mode='FIXED'
scene.render.threads=5 if tour else 8
scene.render.resolution_percentage=100
scene.render.image_settings.file_format='JPEG'
scene.render.image_settings.color_mode='RGB'
scene.render.image_settings.quality=90 if tour else 95
if tour: scene.cycles.samples=4 if quality=='tourtest' else 30
scene.render.use_persistent_data=True
scene.view_settings.view_transform='AgX'
scene.view_settings.look='AgX - Medium High Contrast'
scene.view_settings.exposure=number(light_settings,'ExposureCompensation',0)+.253
scene.world.use_nodes=True
bg=scene.world.node_tree.nodes.get('Background')
bg.inputs[0].default_value=(*ambient,1)
bg.inputs[1].default_value=1.35
sun=bpy.data.lights.new('Dusk approximation','SUN')
sun.energy=number(light_settings,'Brightness',1)*.86
sun.color=(.93,.824,1.0)
sun.angle=math.radians(12)
so=bpy.data.objects.new('Dusk approximation',sun)
scene.collection.objects.link(so)
so.rotation_euler=(math.radians(33),math.radians(-41),math.radians(8))
# Match Roblox fog distances geometrically. The response curves, sky and bloom are approximations.
scene.view_layers[0].use_pass_mist=True
mist=scene.world.mist_settings
mist.start=start
mist.depth=end-start
mist.falloff='LINEAR'
scene.use_nodes=True
nodes=scene.node_tree.nodes
nodes.clear()
link=scene.node_tree.links.new
rl=nodes.new('CompositorNodeRLayers')
mix=nodes.new('CompositorNodeMixRGB')
link(rl.outputs['Mist'],mix.inputs[0])
link(rl.outputs['Image'],mix.inputs[1])
mix.inputs[2].default_value=(*[ch*1.18 for ch in fog],1)
bloom=nodes.new('CompositorNodeGlare')
bloom.glare_type='FOG_GLOW'
bloom.quality='HIGH'
bloom.threshold=1.3
bloom.size=7 if quality=='final' else 6
bloom.mix=-.28
link(mix.outputs[0],bloom.inputs[0])
composite=nodes.new('CompositorNodeComposite')
link(bloom.outputs[0],composite.inputs[0])
# Roblox +Y up, Blender +Z up. Geometry and axes come directly from the built file.
C=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
def conv(v):
    return C @ Vector(v)
def take():
    o=bpy.context.object
    m=o.data
    m.use_fake_user=True
    bpy.data.objects.remove(o,do_unlink=True)
    return m
bpy.ops.mesh.primitive_cube_add(size=1)
cube=take()
bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=12,radius=.5)
sphere=take()
for f in sphere.polygons: f.use_smooth=True
bpy.ops.mesh.primitive_cylinder_add(vertices=32,radius=.5,depth=1)
cyl=take()
cyl.transform(Matrix.Rotation(math.pi/2,4,'Y'))
wedge=bpy.data.meshes.new('WedgePart')
wedge.from_pydata([(-.5,-.5,-.5),(.5,-.5,-.5),(.5,-.5,.5),(-.5,-.5,.5),(-.5,.5,.5),(.5,.5,.5)],[],[(0,1,2,3),(2,5,4,3),(0,4,5,1),(1,5,2),(0,3,4)])
wedge.update()
palette={}
mesh_cache={}
def material(p):
    col=int(p['Color3uint8'].text)
    token=int(number(p,'Material',256))
    key=(col,token)
    if key in palette: return palette[key]
    m=bpy.data.materials.new('Color_%06x_%d'%key)
    m.use_nodes=True
    sh=m.node_tree.nodes.get('Principled BSDF')
    c=tuple(lin(((col>>k)&255)/255) for k in (16,8,0))
    sh.inputs['Base Color'].default_value=(*c,1)
    sh.inputs['Roughness'].default_value=.84 if token not in (288,1568,1088) else .39
    if token==288:
        sh.inputs['Emission Color'].default_value=(*c,1)
        sh.inputs['Emission Strength'].default_value=1.88
        if hasattr(m.cycles,'emission_sampling'): m.cycles.emission_sampling='NONE'
    if token==1088:
        sh.inputs['Metallic'].default_value=.38
        sh.inputs['Roughness'].default_value=.34
    if token==1568:
        sh.inputs['Roughness'].default_value=.21
    palette[key]=m
    return m
def lamp(p,loc,collection):
    light=bpy.data.lights.new('Native point light','POINT')
    light.color=rgb(p['Color'])
    light.energy=number(p,'Brightness',1)*61.
    light.shadow_soft_size=.61
    light.use_custom_distance=True
    light.cutoff_distance=number(p,'Range',13)
    light.use_shadow=p.get('Shadows') is None or p['Shadows'].text=='true'
    o=bpy.data.objects.new('Light',light)
    collection.objects.link(o)
    o.location=loc
def construct(xml,collection,shift):
    stats=Counter()
    for i in xml.iter('Item'):
        kind=i.get('class')
        if kind not in ('WedgePart','Part','SpawnLocation'):
            assert kind in ('Workspace','Model','Fire','PointLight','Folder','ParticleEmitter'),kind
            continue
        p=props(i)
        cf=p['CFrame']
        loc=conv(xyz(cf)+Vector(shift))
        for child in i.findall('Item'):
            if child.get('class')=='PointLight':
                lamp(props(child),loc,collection)
                stats['lights']+=1
        if number(p,'Transparency',0)>=.99:
            stats['hidden']+=1
            continue
        shape='wedge' if kind=='WedgePart' else int(number(p,'shape',1))
        original={0:sphere,1:cube,2:cyl,'wedge':wedge}[shape]
        m=material(p)
        key=(original.name,m.name)
        if key not in mesh_cache:
            mesh=original.copy()
            mesh.materials.clear()
            mesh.materials.append(m)
            mesh_cache[key]=mesh
        r=Matrix([[float(cf.find(f'R{a}{b}').text) for b in range(3)] for a in range(3)])
        assert abs(r.determinant()-1)<.001,(p['Name'].text,r.determinant())
        o=bpy.data.objects.new(p['Name'].text,mesh_cache[key])
        collection.objects.link(o)
        tr=(C @ r @ Matrix.Diagonal(xyz(p['size']))).to_4x4()
        tr.translation=loc
        o.matrix_world=tr
        o.visible_shadow=not ('CastShadow' in p and p['CastShadow'].text=='false')
        stats['visible']+=1
        stats[kind]+=1
    return dict(stats)
scene_stats=construct(ET.parse(snapshot).getroot().find("Item") if after_play else workspace,scene.collection,(0,0,0))
# Optional placement preview. Use the same Base, Frame and Canvas transforms as Scene.renderTent.
tent=next(x for x in rep.findall('Item') if props(x)['Name'].text=='Tent')
tent_collection=bpy.data.collections.new('Tent plot 1')
scene.collection.children.link(tent_collection)
tent_stats=construct(tent,tent_collection,(10,0,12))
cam=bpy.data.cameras.new('Eye')
camera=bpy.data.objects.new('Eye',cam)
scene.collection.objects.link(camera)
scene.camera=camera
cam.clip_end=350
cam.clip_start=.1
# Vertical field of view. Only views 01 and 05 use the unmodified client spawn and start direction.
angles={
 '33-window':((-14.24,5.14,4.22),(-17,9.17,-8.18),61,(1350,1480)),
 '34-wish':((-17.3,5.21,2.38),(-17.03,10.2,-8.1),48,(1210,1320)),
 '35-quay':((4.53,5.21,49.28),(-3.91,5.23,23.68),48,(1610,1020)),
 '36-east':((19.45,5.2,33.71),(-2.61,4.52,22.08),55,(1510,1030)),
 '37-feast':((-2.81,5.15,-21.11),(1.67,10.82,-39.55),79,(1460,1220)),
 '38-gables':((-13.21,5.2,49.18),(-13.7,5.43,28.74),49,(1680,1110)),
 '39-walk':((-21.49,5.2,50.44),(-22.6,6.04,29.8),55,(1650,1110)),
 '40-square':((0.07,5.2,-61.25),(-0.18,9,-28),66,(1360,1150)),
 '41-meadow':((-22.51,5.22,-5.39),(-0.12,5.17,1.12),63,(1490,1120)),
 '20-mill':((-105,5.19,33),(-121,11.73,3),60,(1350,1620)),
 '21-orbit':((-11.19,5.2,-89.17),(0,14.45,-121),65,(1280,1630)),
 '22-gate':((113.1,5.19,80.57),(119,10.2,55),63,(1420,1490)),
 '23-post':((-44,5.2,95),(-53,7.5,118),58,(1460,1180)),
 '24-town':((-3.83,5.16,45.12),(-9.55,5.38,23.85),52,(1540,1180)),
 '25-homes':((-17.63,5.2,42.1),(-14.48,4.9,25.33),55,(1620,1080)),
 '27-sweets':((-3.63,5.2,37.45),(-9,4.13,26),51,(1250,1440)),
 '28-hall':((-16.1,5.2,47.7),(-22,6.13,31),57,(1260,1575)),
 '29-glass':((12.34,5.2,36.5),(7,4.21,25),53,(1350,1350)),
 '30-town':((6.23,5.14,49.79),(-7.3,4.4,25.75),46,(1670,970)),
 '31-holiday':((1.13,5.18,-20.12),(2,11.84,-40),74,(1180,1530)),
 '32-millshop':((-29.8,5.18,36.17),(-33,3.86,24.5),53,(1380,1260)),
 '26-arcade':((4.85,5.2,-69.05),(0,15.19,-120),51,(1170,1560)),
 '01-spawn':((0,5.2,14),(-3,4.22,-1),70,(1600,900)),
 '02-book':((1.87,5.15,10.81),(0,3.11,5),55,(1200,1440)),
 '03-workshop':((-4.34,5.12,7.03),(-16.03,8.95,-12),71,(1440,1200)),
 '04-clearing':((11,23,31),(-5,4.81,-3),56,(1600,1000)),
 '05-mobile':((0,5.2,14),(-1.7,3.77,-1),math.degrees(2*math.atan(.87)),(900,1800)),
 '06-tent':((14.94,4.79,23.69),(10,3.59,12),56,(1400,1050)),
 '07-bookshop':((3.38,5.05,11.07),(-3.49,5.11,1.31),65,(1540,1140)),
 '09-tree':((-7.41,5.2,-22.35),(2,10.98,-40),73,(1216,1520)),
 '10-market':((-70.7,5.1,38.56),(-68.1,4.19,16.71),57,(1640,1030)),
 '11-chapel':((55,5.1,-26.8),(72,12.26,-54),63,(1320,1460)),
 '12-lake':((-60.5,5.2,-26),(-64,1.68,-47),59,(1560,1024)),
 '13-sleigh':((70.51,5.0,70.7),(58.54,2.52,61),51,(1440,960)),
 '14-winter':((0,247,43),(0,0,0),56,(1752,1460)),
 '16-pine':((1.1,5.16,-19.6),(0.72,9.09,-40),75,(1430,1536)),
 '17-fir':((2.7,5.19,-22.8),(2,9.4,-40),81,(1070,1410)),
 '18-sled':((60.3,5.15,70.32),(58,2.42,61),57,(1488,970)),
 '19-village':((-37.8,5.28,13.97),(-68.4,5.07,21.1),56,(1560,960)),
 '15-crossing':((46,5.2,12),(26,4.65,7.6),61,(1536,987)),
 '08-bridge':((36.24,5.12,11.15),(5.4,3.51,7.08),59,(1600,930)),
}
if tour:
    angles={
        name: (eye,(eye[0],eye[1],eye[2]-1),180,(1280,640) if quality=="tourtest" else (3072,1536))
        for name,eye in (("Camp",(0,5.2,14)),("Star",(1.1,5.16,-19.6)),
            ("Town",(5.18,5.2,42.61)),("Clock",(-10.3,5.2,-90.12)),("Rise",(-108.6,5.2,33.72)),("Market",(-70.7,5.1,38.56)),("Bridge",(41,5.18,10)),("Chapel",(55,5.1,-26.8)))
    }
    cam.type="PANO"
    cam.panorama_type="EQUIRECTANGULAR"
chosen=args[3:] or list(angles)
report={'kind':'Geometry only, offline Blender Cycles. No Studio, Android, players, NPC, HUD or particles. Approximate light, fog, materials and bloom.',
        'file':src.name,'sha256':sha(src),'blender':bpy.app.version_string,'scene':scene_stats,'tent':tent_stats,'views':{}}
if after_play: report['snapshot']=dict(hash=sha(snapshot),source='Embedded scripts, synthetic controller test. No real player activity or avatars.')
print('GEOMETRY',scene_stats,tent_stats,flush=True)
for name in chosen:
    origin,target,fov,(w,h)=angles[name]
    report['projection']='equirectangular' if tour else 'perspective'
    tent_collection.hide_render=name!='06-tent'
    if quality=='rough': w,h=w//2,h//2
    elif quality=='phone': h=round(h/w*360); w=360
    scene.render.resolution_x=w
    scene.render.resolution_y=h
    cam.sensor_fit='VERTICAL'
    if not tour: cam.lens=cam.sensor_height/2/math.tan(math.radians(fov*.5))
    camera.location=conv(origin)
    camera.rotation_euler=(conv(target)-camera.location).to_track_quat('-Z','Y').to_euler()
    # Single high map survey switches off fog only. All eye-level views use the actual configured distances.
    mist.start=500 if name=='14-winter' else start
    shot=out/(name+'.jpg')
    scene.render.filepath=str(shot)
    bpy.ops.render.render(write_still=True)
    report['views'][name]=dict(eye=origin,target=target,vfov=fov,fog=(name!='14-winter'),pixels=[w,h],tent=not tent_collection.hide_render,sha256=sha(shot))
    (out/'render.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf8')
    print('SHOT',name,w,h,flush=True)
