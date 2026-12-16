import sys, struct, re
sys.path.insert(0, '/home/claude/rbxread')
from rbxm_dump import parse

def attrs(b):
    if not isinstance(b, (bytes, bytearray)) or len(b) < 4: return {}
    out = {}; p = 0
    n = struct.unpack_from('<I', b, p)[0]; p += 4
    try:
        for _ in range(n):
            l = struct.unpack_from('<I', b, p)[0]; p += 4
            k = b[p:p+l].decode(); p += l
            t = b[p]; p += 1
            if t == 2:
                l = struct.unpack_from('<I', b, p)[0]; p += 4; v = b[p:p+l].decode(errors='replace'); p += l
            elif t == 3: v = bool(b[p]); p += 1
            elif t == 5: v = round(struct.unpack_from('<f', b, p)[0], 3); p += 4
            elif t == 6: v = round(struct.unpack_from('<d', b, p)[0], 3); p += 8
            else: out[k] = f'type{t}'; break
            out[k] = v
    except Exception: pass
    return out

def ns(s):
    if not isinstance(s, str) or not s.startswith('NS['): return s
    pts = re.findall(r'([\d.\-]+):([\d.\-]+)', s)
    v = [float(b) for a, b in pts]
    if not v: return s
    return f'{v[0]:g}→max{max(v):g}→{v[-1]:g} ({len(v)}pt)'

def main(path):
    import rbxm_dump
    # re-parse keeping AttributesSerialize
    inst, props, parent = parse(path)
    def name(i):
        segs = []
        while i in inst:
            segs.append(props[i].get('Name', inst[i])); i = parent.get(i, -1)
        return '/'.join(reversed(segs))
    counts = {}
    for i, c in inst.items(): counts[c] = counts.get(c, 0) + 1
    print('CLASSES', counts)
    for i, c in inst.items():
        p = props[i]
        a = attrs(p.get('AttributesSerialize'))
        if c == 'ParticleEmitter':
            print(f"PE {name(i)} tex={p.get('Texture')} life={p.get('Lifetime')} size={ns(p.get('Size'))} transp={ns(p.get('Transparency'))} bright={p.get('Brightness')} LE={p.get('LightEmission')} LI={p.get('LightInfluence')} color={p.get('Color')} speed={p.get('Speed')} drag={p.get('Drag')} acc={p.get('Acceleration')} orient={p.get('Orientation')} rot={p.get('Rotation')} rotS={p.get('RotSpeed')} squash={ns(p.get('Squash'))} spread={p.get('SpreadAngle')} z={p.get('ZOffset')} flip={p.get('FlipbookLayout')}/{p.get('FlipbookMode')} fps={p.get('FlipbookFramerate')} shape={p.get('Shape')} lock={p.get('LockedToPart')} timeScale={p.get('TimeScale')} attrs={a}")
        elif c in ('Beam', 'Trail'):
            print(f"{c} {name(i)} tex={p.get('Texture')} color={p.get('Color')} transp={ns(p.get('Transparency'))} w={p.get('Width0')}/{p.get('Width1')} LE={p.get('LightEmission')} bright={p.get('Brightness')} life={p.get('Lifetime')} texLen={p.get('TextureLength')} texSpeed={p.get('TextureSpeed')} curve={p.get('CurveSize0')}/{p.get('CurveSize1')} attrs={a}")
        elif c in ('MeshPart', 'SpecialMesh', 'Part', 'Model', 'Folder', 'Attachment', 'PointLight', 'Highlight', 'Decal', 'Sound', 'Script', 'ModuleScript', 'LocalScript', 'KeyframeSequence', 'Animation', 'Bone'):
            extra = ''
            if c == 'MeshPart': extra = f"mesh={p.get('MeshId') or p.get('MeshContent')} tex={p.get('TextureID') or p.get('TextureContent')} size={p.get('size')} transp={p.get('Transparency')} mat={p.get('Material')} color={p.get('Color3uint8')}"
            if c == 'SpecialMesh': extra = f"mesh={p.get('MeshId')} tex={p.get('TextureId')} scale={p.get('Scale')}"
            if c == 'Part': extra = f"size={p.get('size')} transp={p.get('Transparency')} mat={p.get('Material')} color={p.get('Color3uint8')}"
            if c == 'PointLight': extra = f"bright={p.get('Brightness')} range={p.get('Range')} color={p.get('Color')}"
            if c == 'Sound': extra = f"id={p.get('SoundId')}"
            if c in ('Script','ModuleScript','LocalScript'): extra = f"src<{len(p.get('Source') or '')}>"
            if a or extra or c in ('Model','Folder','Script','ModuleScript','LocalScript'):
                print(f"{c} {name(i)} {extra} attrs={a}")
        elif a:
            print(f"{c} {name(i)} attrs={a}")

main(sys.argv[1])
