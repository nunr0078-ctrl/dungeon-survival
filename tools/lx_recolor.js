// LX 그림 색 돌리기 도구 (12-17) — 사용자 컴퓨터 내장 브라우저, create.roblox.com 탭에서 붙여 넣어 씀
//   window.PNG.decode(bytes) → {w,h,px(RGBA)} · window.PNG.encode(im) → PNG bytes (캔버스 안 거침)
//   window.HUE.rotate(im, target) — 픽셀마다 최대·최소·알파 그대로, 색상만 (주된 색상 → target) 만큼 돌림
//   window.LXR.get(id) · upImg(name, bytes) · doUp(list, hue, tag) → window.LX_UP[tag] = {번호: 새 id}
(() => {
  const CRC = (() => { const t = new Uint32Array(256); for (let n = 0; n < 256; n++) { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; t[n] = c >>> 0; } return t; })();
  const crc = (b) => { let c = 0xffffffff; for (let i = 0; i < b.length; i++) c = CRC[(c ^ b[i]) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
  const pipe = async (bytes, s) => new Uint8Array(await new Response(new Blob([bytes]).stream().pipeThrough(s)).arrayBuffer());
  const be32 = (b, o) => ((b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3]) >>> 0;
  async function decode(b) {
    let o = 8, w, h, bd, ct, il; const idat = []; let plte = null, trns = null;
    while (o < b.length) {
      const len = be32(b, o), type = String.fromCharCode(...b.slice(o + 4, o + 8)), d = b.slice(o + 8, o + 8 + len);
      if (type === 'IHDR') { w = be32(d, 0); h = be32(d, 4); bd = d[8]; ct = d[9]; il = d[12]; }
      else if (type === 'IDAT') idat.push(d); else if (type === 'PLTE') plte = d; else if (type === 'tRNS') trns = d; else if (type === 'IEND') break;
      o += 12 + len;
    }
    if (bd !== 8 || il !== 0) throw new Error('unsupported png bd=' + bd + ' il=' + il);
    const ch = { 0: 1, 2: 3, 3: 1, 4: 2, 6: 4 }[ct];
    const z = new Uint8Array(idat.reduce((a, x) => a + x.length, 0)); let p = 0; for (const x of idat) { z.set(x, p); p += x.length; }
    const raw = await pipe(z, new DecompressionStream('deflate'));
    const stride = w * ch, out = new Uint8Array(h * stride); let prev = new Uint8Array(stride);
    for (let y = 0; y < h; y++) {
      const f = raw[y * (stride + 1)], line = raw.subarray(y * (stride + 1) + 1, (y + 1) * (stride + 1)), cur = new Uint8Array(stride);
      for (let x = 0; x < stride; x++) {
        const a = x >= ch ? cur[x - ch] : 0, up = prev[x], c = x >= ch ? prev[x - ch] : 0; let v = line[x];
        if (f === 1) v += a; else if (f === 2) v += up; else if (f === 3) v += (a + up) >> 1;
        else if (f === 4) { const pp = a + up - c, pa = Math.abs(pp - a), pb = Math.abs(pp - up), pc = Math.abs(pp - c); v += pa <= pb && pa <= pc ? a : pb <= pc ? up : c; }
        cur[x] = v & 255;
      }
      out.set(cur, y * stride); prev = cur;
    }
    const px = new Uint8Array(w * h * 4);
    for (let i = 0; i < w * h; i++) {
      if (ct === 6) { px.set(out.subarray(i * 4, i * 4 + 4), i * 4); }
      else if (ct === 2) { px[i * 4] = out[i * 3]; px[i * 4 + 1] = out[i * 3 + 1]; px[i * 4 + 2] = out[i * 3 + 2]; px[i * 4 + 3] = 255; }
      else if (ct === 4) { px[i * 4] = px[i * 4 + 1] = px[i * 4 + 2] = out[i * 2]; px[i * 4 + 3] = out[i * 2 + 1]; }
      else if (ct === 0) { px[i * 4] = px[i * 4 + 1] = px[i * 4 + 2] = out[i]; px[i * 4 + 3] = 255; }
      else { const k = out[i]; px[i * 4] = plte[k * 3]; px[i * 4 + 1] = plte[k * 3 + 1]; px[i * 4 + 2] = plte[k * 3 + 2]; px[i * 4 + 3] = trns && k < trns.length ? trns[k] : 255; }
    }
    return { w, h, px, ct };
  }
  async function encode(im) {
    const { w, h, px } = im, stride = w * 4, raw = new Uint8Array(h * (stride + 1));
    for (let y = 0; y < h; y++) { raw[y * (stride + 1)] = 0; raw.set(px.subarray(y * stride, (y + 1) * stride), y * (stride + 1) + 1); }
    const z = await pipe(raw, new CompressionStream('deflate'));
    const chunk = (type, d) => { const b = new Uint8Array(12 + d.length), dv = new DataView(b.buffer); dv.setUint32(0, d.length); for (let i = 0; i < 4; i++) b[4 + i] = type.charCodeAt(i); b.set(d, 8); dv.setUint32(8 + d.length, crc(b.subarray(4, 8 + d.length))); return b; };
    const ih = new Uint8Array(13), dv = new DataView(ih.buffer); dv.setUint32(0, w); dv.setUint32(4, h); ih[8] = 8; ih[9] = 6;
    const parts = [new Uint8Array([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ih), chunk('IDAT', z), chunk('IEND', new Uint8Array(0))];
    const out = new Uint8Array(parts.reduce((a, x) => a + x.length, 0)); let p = 0; for (const x of parts) { out.set(x, p); p += x.length; } return out;
  }
  const hueOf = (r, g, b) => { const mx = Math.max(r, g, b), mn = Math.min(r, g, b), c = mx - mn; if (c === 0) return null; let hh; if (mx === r) hh = ((g - b) / c) % 6; else if (mx === g) hh = (b - r) / c + 2; else hh = (r - g) / c + 4; return ((hh * 60) + 360) % 360; };
  function dominant(im) { const hist = new Float64Array(360); const p = im.px; for (let i = 0; i < p.length; i += 4) { const h = hueOf(p[i], p[i + 1], p[i + 2]); if (h === null) continue; const c = Math.max(p[i], p[i + 1], p[i + 2]) - Math.min(p[i], p[i + 1], p[i + 2]); hist[Math.floor(h) % 360] += c * p[i + 3]; } let best = 0; for (let i = 1; i < 360; i++) if (hist[i] > hist[best]) best = i; return best + 0.5; }
  function rotate(im, target) {
    const d = target - dominant(im), p = im.px, out = new Uint8Array(p.length);
    for (let i = 0; i < p.length; i += 4) {
      const r = p[i], g = p[i + 1], b = p[i + 2], mx = Math.max(r, g, b), mn = Math.min(r, g, b), c = mx - mn;
      out[i + 3] = p[i + 3];
      if (c === 0) { out[i] = r; out[i + 1] = g; out[i + 2] = b; continue; }
      const h = ((hueOf(r, g, b) + d) % 360 + 360) % 360, hp = h / 60, x = c * (1 - Math.abs((hp % 2) - 1));
      let rr, gg, bb; if (hp < 1) [rr, gg, bb] = [c, x, 0]; else if (hp < 2) [rr, gg, bb] = [x, c, 0]; else if (hp < 3) [rr, gg, bb] = [0, c, x]; else if (hp < 4) [rr, gg, bb] = [0, x, c]; else if (hp < 5) [rr, gg, bb] = [x, 0, c]; else [rr, gg, bb] = [c, 0, x];
      out[i] = Math.round(rr + mn); out[i + 1] = Math.round(gg + mn); out[i + 2] = Math.round(bb + mn);
    }
    return { w: im.w, h: im.h, px: out };
  }
  window.PNG = { decode, encode }; window.HUE = { rotate, dominant };
  const get = async (id) => { const j = await (await fetch('https://assetdelivery.roblox.com/v2/assetId/' + id, { credentials: 'include' })).json(); return new Uint8Array(await (await fetch(j.locations[0].location)).arrayBuffer()); };
  let csrf = '';
  async function upImg(name, bytes) {
    const fd = () => { const f = new FormData(); f.append('request', JSON.stringify({ assetType: 'Image', displayName: name, description: 'LX recolor', creationContext: { creator: { userId: '2336826165' } } })); f.append('fileContent', new Blob([bytes], { type: 'image/png' }), name + '.png'); return f; };
    let r = await fetch('https://apis.roblox.com/assets/user-auth/v1/assets', { method: 'POST', credentials: 'include', headers: { 'x-csrf-token': csrf }, body: fd() });
    if (r.status === 403 && r.headers.get('x-csrf-token')) { csrf = r.headers.get('x-csrf-token'); r = await fetch('https://apis.roblox.com/assets/user-auth/v1/assets', { method: 'POST', credentials: 'include', headers: { 'x-csrf-token': csrf }, body: fd() }); }
    const j = await r.json(); if (!r.ok) throw new Error('upload ' + r.status + ' ' + JSON.stringify(j));
    return j.operationId || (j.path || '').split('/').pop();
  }
  async function opDone(op) { for (let i = 0; i < 40; i++) { const j = await (await fetch('https://apis.roblox.com/assets/user-auth/v1/operations/' + op, { credentials: 'include', headers: { 'x-csrf-token': csrf } })).json(); if (j.done) return j.response && j.response.assetId; await new Promise((s) => setTimeout(s, 1500)); } return null; }
  async function doUp(list, hue, tag) {
    window.LX_UP = window.LX_UP || {}; const res = (window.LX_UP[tag] = window.LX_UP[tag] || {});
    for (const [n, id] of list) {
      if (res[n]) continue;
      const im = await decode(await get(id)); const png = await encode(rotate(im, hue));
      const op = await upImg('lx_' + tag + '_' + n, png); const nid = await opDone(op);
      res[n] = nid; window.LX_LOG = (window.LX_LOG || []).concat([tag + ' ' + n + ' -> ' + nid]);
    }
    return res;
  }
  window.LXR = { get, upImg, opDone, doUp, crc };
  return 'LXR ready';
})();
