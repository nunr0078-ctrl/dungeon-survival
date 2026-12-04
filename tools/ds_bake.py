import bpy, os

OUTDIR = r"C:\Users\a0106\Documents\DungeonAssets\buildings_v1\bake"


def split_parts(o, prefix, nparts):
    cs = [p.center.copy() for p in o.data.polygons]
    groups = [list(range(len(cs)))]
    while len(groups) < nparts:
        groups.sort(key=len)
        g = groups.pop()
        ax = max(range(3), key=lambda a: max(cs[i][a] for i in g) - min(cs[i][a] for i in g))
        g.sort(key=lambda i: cs[i][ax])
        h = len(g) // 2
        groups += [g[:h], g[h:]]
    label = [0] * len(cs)
    for k, g in enumerate(groups):
        for i in g:
            label[i] = k
    if "lbl" in o.data.attributes:
        o.data.attributes.remove(o.data.attributes["lbl"])
    a = o.data.attributes.new("lbl", 'INT', 'FACE')
    a.data.foreach_set('value', label)
    for k in range(1, len(groups)):
        obj = bpy.data.objects[prefix]
        for x in bpy.data.objects:
            x.select_set(x == obj)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.select_all(action='DESELECT')
        bpy.ops.object.mode_set(mode='OBJECT')
        vals = [0] * len(obj.data.polygons)
        obj.data.attributes["lbl"].data.foreach_get('value', vals)
        for p in obj.data.polygons:
            p.select = vals[p.index] == k
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.separate(type='SELECTED')
        bpy.ops.object.mode_set(mode='OBJECT')
    return [x for x in bpy.data.objects if x.type == 'MESH']


def bake_parts(parts, prefix, res=1024, outdir=OUTDIR):
    os.makedirs(outdir, exist_ok=True)
    srcimg = max([i for i in bpy.data.images if i.size[0] > 0], key=lambda i: i.size[0])
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.samples = 1
    sc.cycles.device = 'CPU'
    sc.render.bake.use_pass_direct = False
    sc.render.bake.use_pass_indirect = False
    sc.render.bake.use_pass_color = True
    sc.render.bake.margin = 4
    out = []
    for i, p in enumerate(parts):
        p.name = prefix + "_" + str(i + 1)
        mat = p.active_material.copy()
        p.data.materials.clear()
        p.data.materials.append(mat)
        nt = mat.node_tree
        srcnode = [n for n in nt.nodes if n.type == 'TEX_IMAGE'][0]
        srcnode.image = srcimg
        orig = p.data.uv_layers[0].name
        uvn = nt.nodes.new('ShaderNodeUVMap')
        uvn.uv_map = orig
        nt.links.new(uvn.outputs[0], srcnode.inputs[0])
        bake = p.data.uv_layers.new(name="Bake")
        p.data.uv_layers.active = bake
        bake.active_render = True
        for x in bpy.data.objects:
            x.select_set(x == p)
        bpy.context.view_layer.objects.active = p
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.uv.smart_project(island_margin=0.004)
        bpy.ops.object.mode_set(mode='OBJECT')
        img = bpy.data.images.new(p.name + "_tex", res, res)
        tn = nt.nodes.new('ShaderNodeTexImage')
        tn.image = img
        for n in nt.nodes:
            n.select = False
        tn.select = True
        nt.nodes.active = tn
        bpy.ops.object.bake(type='DIFFUSE')
        path = os.path.join(outdir, p.name + ".png")
        img.filepath_raw = path
        img.file_format = 'PNG'
        img.save()
        bsdf = [n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'][0]
        nt.links.new(tn.outputs['Color'], bsdf.inputs['Base Color'])
        nt.nodes.remove(srcnode)
        nt.nodes.remove(uvn)
        p.data.uv_layers.remove(p.data.uv_layers[orig])
        out.append((p.name, len(p.data.polygons)))
    return out


def bake_current(prefix, nparts=8, res=1024):
    for ob in [x for x in bpy.data.objects if x.type != 'MESH']:
        bpy.data.objects.remove(ob, do_unlink=True)
    meshes = [x for x in bpy.data.objects if x.type == 'MESH']
    for x in bpy.data.objects:
        x.select_set(x in meshes)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = prefix
    parts = split_parts(o, prefix, nparts)
    return bake_parts(parts, prefix, res)


def export_fbx(path):
    for x in bpy.data.objects:
        x.select_set(x.type == 'MESH')
    bpy.context.view_layer.objects.active = [x for x in bpy.data.objects if x.type == 'MESH'][0]
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={'MESH'},
                             path_mode='COPY', embed_textures=True, mesh_smooth_type='FACE')
    return os.path.getsize(path)
