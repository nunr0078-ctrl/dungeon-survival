# 구운 모형들을 제자리에 놓고 한 자리에서 바라봄(빛 없이 그림 그대로): sceneview.py <굽기 폴더> 이름,… <out.jpg> ex,ey,ez tx,ty,tz 세로화각 [폭 높이]
import sys, bpy, math, numpy as np
from mathutils import Vector
D,names,out=sys.argv[1],sys.argv[2].split(','),sys.argv[3]; E,T=[Vector([float(q) for q in a.split(',')]) for a in sys.argv[4:6]]; fov=float(sys.argv[6]); W,H=(int(sys.argv[7]),int(sys.argv[8])) if len(sys.argv)>8 else (1280,720)
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
def mat(n):
    m=bpy.data.materials.new(n); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear(); N=nt.nodes.new; e,o,t,g,tr,mx=N('ShaderNodeEmission'),N('ShaderNodeOutputMaterial'),N('ShaderNodeTexImage'),N('ShaderNodeNewGeometry'),N('ShaderNodeBsdfTransparent'),N('ShaderNodeMixShader'); t.image=bpy.data.images.load(f'{D}/tex/T_{n}.jpg'); L=nt.links.new; L(t.outputs[0],e.inputs[0]); L(g.outputs['Backfacing'],mx.inputs[0]); L(e.outputs[0],mx.inputs[1]); L(tr.outputs[0],mx.inputs[2]); L(mx.outputs[0],o.inputs[0]); return m
for k_,n in enumerate(names):
    d=np.load(f'{D}/mesh/{n}__Body.npz'); co,f,c,uv=d['co'],d['f'],d['n'],d['uv'].reshape(-1,2); st=np.concatenate([[0],np.cumsum(c)[:-1]]); co=co+np.array([(k_-(len(names)-1)/2)*-28.0,0,0]); me=bpy.data.meshes.new(n); me.from_pydata(co.tolist(),[],[f[a:a+k].tolist() for a,k in zip(st,c)]); me.uv_layers.new(name='UV').data.foreach_set('uv',uv.ravel()); me.materials.append(mat(n)); o=bpy.data.objects.new(n,me); sc.collection.objects.link(o)
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.01,.01,.012,1)
cam=bpy.data.cameras.new('c'); cam.sensor_fit='VERTICAL'; cam.angle_y=math.radians(fov); cam.clip_end=2000; o=bpy.data.objects.new('c',cam); sc.collection.objects.link(o); o.location=E; o.rotation_euler=(T-E).to_track_quat('-Z','Y').to_euler(); sc.camera=o
sc.render.resolution_x,sc.render.resolution_y=W,H; sc.render.engine='CYCLES'; sc.cycles.samples=12; sc.cycles.transparent_max_bounces=16; sc.cycles.max_bounces=1; sc.view_settings.view_transform='Standard'; sc.render.filepath=out; sc.render.image_settings.file_format='JPEG'; bpy.ops.render.render(write_still=True)
