"""Deixa um GLB do Meshy leve pra luta: as imagens embutidas viram PNG de no maximo N px (padrao 256) e o resto fica igual.
python3 leve.py <entrada.glb> <saida.glb> [N]
Sem dependencia fora PIL: reconstroi o buffer binario com os bufferViews no lugar (alinhados em 4 bytes)."""
import io, json, struct, sys
from PIL import Image

ent, sai = sys.argv[1], sys.argv[2]
N = int(sys.argv[3]) if len(sys.argv) > 3 else 256
b = open(ent, 'rb').read()
jl = struct.unpack('<I', b[12:16])[0]
j = json.loads(b[20:20 + jl])
bl = struct.unpack('<I', b[20 + jl:24 + jl])[0]
binb = b[28 + jl:28 + jl + bl]

views = [binb[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']] for v in j['bufferViews']]
antes = sum(len(views[im['bufferView']]) for im in j.get('images', []) if 'bufferView' in im)
for im in j.get('images', []):
    if 'bufferView' not in im:
        continue
    i = im['bufferView']
    img = Image.open(io.BytesIO(views[i]))
    img.thumbnail((N, N), Image.LANCZOS)
    out = io.BytesIO()
    img.convert('RGBA' if img.mode in ('RGBA', 'LA', 'P') else 'RGB').save(out, 'PNG', optimize=True)
    views[i] = out.getvalue()
    im['mimeType'] = 'image/png'

novo = bytearray()
for v, dados in zip(j['bufferViews'], views):
    novo += b'\0' * (-len(novo) % 4)
    v['byteOffset'] = len(novo)
    v['byteLength'] = len(dados)
    novo += dados
novo += b'\0' * (-len(novo) % 4)
j['buffers'][0]['byteLength'] = len(novo)
js = json.dumps(j, separators=(',', ':')).encode()
js += b' ' * (-len(js) % 4)
total = 12 + 8 + len(js) + 8 + len(novo)
with open(sai, 'wb') as f:
    f.write(struct.pack('<III', 0x46546C67, 2, total))
    f.write(struct.pack('<II', len(js), 0x4E4F534A) + js)
    f.write(struct.pack('<II', len(novo), 0x004E4942) + bytes(novo))
depois = sum(len(views[im['bufferView']]) for im in j.get('images', []) if 'bufferView' in im)
tri = 0
for m in j['meshes']:
    for p in m['primitives']:
        tri += j['accessors'][p['indices']]['count'] // 3 if 'indices' in p else 0
print('%s: %d triangulos, imagens %d KB -> %d KB, arquivo %d KB' % (sai, tri, antes // 1024, depois // 1024, total // 1024))
