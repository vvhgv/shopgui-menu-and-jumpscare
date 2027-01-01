"""Packs the PDHM123g avatar (OBJ + textures) into PDHM123gData*.luau, so the game needs no uploads.
usage: python3 tools/pack_avatar.py <folder with PDHM123g.obj>      (needs numpy and pillow)

Unpacked layout, little endian:
  u8 image count, then for each: u16 width, u16 height, 256 x RGB palette, width*height palette indexes
  u8 mesh count, then for each: u8 length + name, u8 image, 6 x f32 (low corner, size),
    u16 vertices, u16 triangles, vertices x (u16 x,y,z  u16 u,v  i8 nx,ny,nz), triangles x 3 x u16
It is then LZ packed (see `unpack` in MurkhideDance) and written as base64."""
import base64, os, struct, sys
import numpy as np
from PIL import Image

CHUNK = 150_000  # Studio refuses scripts over 200,000 characters
KNEE = 101.9
src = sys.argv[1]
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')

IMAGES = [('PDHM123g1Tex.png', (640, 396)), ('PDHM123g9Tex.png', (256, 256)), ('PDHM123g4Tex.png', (128, 128)),
          ('PDHM123g7Tex.png', (256, 256)), ('PDHM123g5Tex.png', (128, 128)), ('PDHM123g8Tex.png', (256, 256)),
          ('PDHM123g10Tex.png', (128, 128))]
# group in the OBJ -> name in the game, image
PARTS = {'Player1': ('Head', 1), 'Player2': ('LowerTorso', 0), 'Player3': ('UpperLeg', 0), 'Player4': ('UpperTorso', 0),
         'Player5': ('LowerLeg', 0), 'Player6': ('Foot', 0), 'Player7': ('UpperArmR', 0), 'Player8': ('UpperArmL', 0),
         'Player9': ('LowerArmR', 0), 'Player10': ('LowerArmL', 0), 'Player11': ('HandR', 0), 'Player12': ('HandL', 0),
         'Handle1': ('Spikes', 6), 'Handle2': ('Hair', 2), 'Handle3': ('Scarf', 3), 'Handle4': ('Ghost', 4), 'Handle5': ('Blade', 5)}

V, T, N, G, g = [], [], [], {}, None
for line in open(os.path.join(src, 'PDHM123g.obj')):
    p = line.split()
    if not p: continue
    if p[0] == 'v': V.append([float(x) for x in p[1:4]])
    elif p[0] == 'vt': T.append([float(x) for x in p[1:3]])
    elif p[0] == 'vn': N.append([float(x) for x in p[1:4]])
    elif p[0] == 'g': g = G.setdefault(p[1], [])
    elif p[0] == 'f': g.append([[int(x) - 1 for x in q.split('/')] for q in p[1:4]])
V, T, N = np.array(V), np.array(T), np.array(N)

blob = bytearray([len(IMAGES)])
for name, size in IMAGES:
    im = Image.open(os.path.join(src, name)).convert('RGB').resize(size, Image.LANCZOS)
    im = im.quantize(256, dither=Image.Dither.NONE)
    pal = bytes(im.getpalette() or [])[:768].ljust(768, b'\0')
    blob += struct.pack('<HH', *size) + pal + im.tobytes()

meshes = []
for group, (name, image) in PARTS.items():
    f = np.array(G[group])
    if name == 'Spikes':  # the bands sit on both halves of the leg
        upper = V[f[:, :, 0]][:, :, 1].mean(1) > KNEE
        meshes += [('SpikesUpper', image, f[upper]), ('SpikesLower', image, f[~upper])]
    else:
        meshes.append((name, image, f))
blob.append(len(meshes))
total = 0
for name, image, f in meshes:
    c = f.reshape(-1, 3)
    pos, uv, nor = V[c[:, 0]], T[c[:, 1]], N[c[:, 2]]
    lo, span = pos.min(0), np.maximum(np.ptp(pos, 0), 1e-4)
    q = np.hstack([np.round((pos - lo) / span * 65535), np.round(np.clip(np.stack([uv[:, 0], 1 - uv[:, 1]], 1), 0, 1) * 65535),
                   np.round(np.clip(nor, -1, 1) * 127)]).astype(int)
    _, first, index = np.unique(q, axis=0, return_index=True, return_inverse=True)
    index = index.ravel()
    order = {}  # number the vertices as the triangles meet them: packs better
    tri = np.array([order.setdefault(i, len(order)) for i in index]).reshape(-1, 3)
    tri = tri[(tri[:, 0] != tri[:, 1]) & (tri[:, 1] != tri[:, 2]) & (tri[:, 0] != tri[:, 2])]
    verts = q[first[list(order)]]
    if name == 'Ghost':  # two-sided in the original
        back = verts.copy(); back[:, 5:] *= -1
        tri = np.vstack([tri, tri[:, ::-1] + len(verts)]); verts = np.vstack([verts, back])
    blob += bytes([len(name)]) + name.encode() + bytes([image]) + struct.pack('<6f', *lo, *span) + struct.pack('<HH', len(verts), len(tri))
    for v in verts: blob += struct.pack('<5H3b', *v)
    blob += tri.astype('<u2').tobytes()
    total += len(tri)


def lz(d):
    """groups of 8: a flag byte (bit set = copy), then a raw byte or u16 distance + u8 (length - 4)"""
    d = bytes(d); res = bytearray(struct.pack('<I', len(d))); seen = {}; i = 0; flags = 0; n = 0; group = bytearray()
    while i < len(d):
        best, far = 0, 0
        for j in reversed(seen.get(d[i:i + 4], [])[-48:]):
            if i - j > 65535: break
            k = 4
            while k < 259 and i + k < len(d) and d[j + k] == d[i + k]: k += 1
            if k > best: best, far = k, i - j
        step = best if best >= 4 else 1
        if step > 1: flags |= 1 << n; group += struct.pack('<HB', far, best - 4)
        else: group.append(d[i])
        for j in range(i, i + step): seen.setdefault(d[j:j + 4], []).append(j)
        i += step; n += 1
        if n == 8: res.append(flags); res += group; flags = n = 0; group = bytearray()
    if n: res.append(flags); res += group
    return res


packed = base64.b64encode(lz(blob)).decode()
count = 0
for i in range(0, len(packed), CHUNK):
    count += 1
    with open(os.path.join(out, f'PDHM123gData{count}.luau'), 'w') as o:
        o.write(f'-- Part {count} of the PDHM123g avatar, made by tools/pack_avatar.py. Not meant to be read.\nreturn "{packed[i:i + CHUNK]}"\n')
print(len(blob), 'bytes ->', len(packed), 'characters in', count, 'files;', total, 'triangles')
