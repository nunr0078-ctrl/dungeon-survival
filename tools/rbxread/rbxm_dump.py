"""Minimal Roblox binary model (.rbxm) reader -> readable tree dump (for study only).
usage: python3 -I rbxm_dump.py file.rbxm
"""
import struct, sys
import lz4.block, zstandard


def read_chunks(data):
    assert data[:8] == b"<roblox!", "not binary rbxm"
    pos = 32
    while pos < len(data):
        name = data[pos:pos + 4]
        clen, ulen, _ = struct.unpack_from("<III", data, pos + 4)
        pos += 16
        if clen == 0:
            body = data[pos:pos + ulen]
            pos += ulen
        else:
            raw = data[pos:pos + clen]
            pos += clen
            if raw[:4] == b"\x28\xb5\x2f\xfd":
                body = zstandard.ZstdDecompressor().decompress(raw, max_output_size=ulen)
            else:
                body = lz4.block.decompress(raw, uncompressed_size=ulen)
        yield name, body
        if name == b"END\0":
            break


class R:
    def __init__(s, b):
        s.b, s.p = b, 0

    def u8(s):
        v = s.b[s.p]; s.p += 1; return v

    def u32(s):
        v = struct.unpack_from("<I", s.b, s.p)[0]; s.p += 4; return v

    def i32(s):
        v = struct.unpack_from("<i", s.b, s.p)[0]; s.p += 4; return v

    def f32(s):
        v = struct.unpack_from("<f", s.b, s.p)[0]; s.p += 4; return v

    def string(s):
        n = s.u32(); v = s.b[s.p:s.p + n]; s.p += n
        try:
            return v.decode()
        except Exception:
            return v

    def raw(s, n):
        v = s.b[s.p:s.p + n]; s.p += n; return v

    def interleaved(s, n, size=4):
        blob = s.raw(n * size)
        out = []
        for i in range(n):
            out.append(bytes(blob[j * n + i] for j in range(size)))
        return out

    def ints(s, n):
        res = []
        for b in s.interleaved(n):
            u = int.from_bytes(b, "big")
            res.append((u >> 1) ^ -(u & 1))
        return res

    def uints(s, n):
        return [int.from_bytes(b, "big") for b in s.interleaved(n)]

    def floats(s, n):
        res = []
        for b in s.interleaved(n):
            u = int.from_bytes(b, "big")
            u = ((u >> 1) | (u << 31)) & 0xFFFFFFFF
            res.append(struct.unpack("<f", struct.pack("<I", u))[0])
        return res

    def refs(s, n):
        acc, out = 0, []
        for d in s.ints(n):
            acc += d
            out.append(acc)
        return out


def r3(x):
    return round(x, 3)


def parse(path):
    data = open(path, "rb").read()
    classes, inst = {}, {}
    props = {}
    parent = {}
    for name, body in read_chunks(data):
        r = R(body)
        if name == b"INST":
            cid = r.i32(); cname = r.string(); r.u8(); n = r.u32()
            ids = r.refs(n)
            classes[cid] = (cname, ids)
            for i in ids:
                inst[i] = cname
                props[i] = {}
        elif name == b"PROP":
            cid = r.i32(); pname = r.string(); t = r.u8()
            cname, ids = classes[cid]
            n = len(ids)
            vals = None
            try:
                if t == 1:
                    vals = [r.string() for _ in ids]
                elif t == 2:
                    vals = [bool(r.u8()) for _ in ids]
                elif t == 3:
                    vals = r.ints(n)
                elif t == 4:
                    vals = [r3(v) for v in r.floats(n)]
                elif t == 5:
                    vals = [r3(struct.unpack_from("<d", r.raw(8))[0]) for _ in ids]
                elif t == 12:
                    a, b, c = r.floats(n), r.floats(n), r.floats(n)
                    vals = [f"rgb({int(a[i]*255)},{int(b[i]*255)},{int(c[i]*255)})" for i in range(n)]
                elif t == 13:
                    a, b = r.floats(n), r.floats(n)
                    vals = [(r3(a[i]), r3(b[i])) for i in range(n)]
                elif t == 14:
                    a, b, c = r.floats(n), r.floats(n), r.floats(n)
                    vals = [(r3(a[i]), r3(b[i]), r3(c[i])) for i in range(n)]
                elif t == 16:
                    rots = []
                    for _ in ids:
                        k = r.u8()
                        if k == 0:
                            rots.append(tuple(r3(r.f32()) for _ in range(9)))
                        else:
                            rots.append(f"rot#{k}")
                    a, b, c = r.floats(n), r.floats(n), r.floats(n)
                    vals = [f"pos({r3(a[i])},{r3(b[i])},{r3(c[i])}) {rots[i] if isinstance(rots[i], str) else ''}" for i in range(n)]
                elif t == 18:
                    vals = r.uints(n)
                elif t == 19:
                    vals = r.refs(n)
                elif t == 21:
                    vals = []
                    for _ in ids:
                        k = r.u32()
                        vals.append("NS[" + " ".join(f"{r3(r.f32())}:{r3(r.f32())}" + ("" if (e := r.f32()) == 0 else f"±{r3(e)}") for _ in range(k)) + "]")
                elif t == 22:
                    vals = []
                    for _ in ids:
                        k = r.u32()
                        pts = []
                        for _ in range(k):
                            tm, cr, cg, cb, _e = (r.f32() for _ in range(5))
                            pts.append(f"{r3(tm)}:({int(cr*255)},{int(cg*255)},{int(cb*255)})")
                        vals.append("CS[" + " ".join(pts) + "]")
                elif t == 23:
                    vals = [f"{r3(r.f32())}~{r3(r.f32())}" for _ in ids]
                elif t == 26:
                    a, b, c = r.raw(n), r.raw(n), r.raw(n)
                    vals = [f"rgb({a[i]},{b[i]},{c[i]})" for i in range(n)]
                elif t == 34:  # Content: sourceType ints, then uris, then object refs ...
                    types = r.ints(n)
                    nuri = r.u32()
                    uris = [r.string() for _ in range(nuri)]
                    vals = []
                    ui = 0
                    for ty in types:
                        if ty == 1 and ui < len(uris):
                            vals.append(uris[ui]); ui += 1
                        else:
                            vals.append("" if ty == 0 else f"content#{ty}")
            except Exception as ex:  # unknown/odd layout: skip
                vals = None
            if vals is not None:
                for i, v in zip(ids, vals):
                    props[i][pname] = v
        elif name == b"PRNT":
            r.u8(); n = r.u32()
            ch = r.refs(n); pa = r.refs(n)
            for c, p in zip(ch, pa):
                parent[c] = p
    return inst, props, parent


SKIP = {"SourceAssetId", "Tags", "AttributesSerialize_", "HistoryId", "UniqueId", "Capabilities", "DefinesCapabilities", "Archivable"}


def dump(path):
    inst, props, parent = parse(path)
    kids = {}
    for c in inst:
        kids.setdefault(parent.get(c, -1), []).append(c)
    out = []

    def walk(i, d):
        p = props[i]
        out.append("  " * d + f"{inst[i]} \"{p.get('Name', '')}\"")
        for k in sorted(p):
            if k in SKIP or k == "Name":
                continue
            v = p[k]
            if isinstance(v, bytes):
                v = f"<{len(v)} bytes>"
            s = str(v)
            if len(s) > 220:
                s = s[:220] + "…"
            out.append("  " * d + f"   · {k} = {s}")
        for c in kids.get(i, []):
            walk(c, d + 1)

    for root in kids.get(-1, []):
        walk(root, 0)
    return "\n".join(out)


if __name__ == "__main__":
    print(dump(sys.argv[1]))
