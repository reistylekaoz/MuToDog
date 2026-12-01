#!/usr/bin/env python3
"""GLB do cliente Godot -> modelo de monstro do MuMain (rodada 20 do PLANO_MUMAIN).

O MuMain desenha um monstro de um .glb (docs/glb-models.md do MuToDog) quando o Data/Models/ModelFiles.json aponta o
arquivo; o BMD fica e dá as ações (quantas chaves cada uma tem). Este script deixa o GLB do jeito que o carregador
aceita e escreve o BMD mínimo que casa com ele:
  - uma junta raiz nova "mu_raiz" (o único osso do BMD) acima das raízes do esqueleto; modelo sem esqueleto (boneco,
    portal) ganha a pele com essa junta só
  - a escala do Armature (0,01 do Meshy) e a altura pedida saem do nó de cima e vão pras translações das juntas e pras
    matrizes inversas de bind (o carregador recusa escala em junta e acima do esqueleto)
  - pés no chão, centro no meio da caixa, giro em volta do eixo de cima (o MU desenha de frente pra -Y, o glTF +Z)
  - chave de escala sai, STEP vira LINEAR, o quadril não anda pro lado (quem anda é o servidor)
  - imagens em PNG de no máximo `lado` (1024 por padrão) (o MuMain não lê JPG dentro do GLB); normal map só com TANGENT
Uso como módulo: converter(origem, destino_glb, destino_bmd, altura_m, giro_graus, acoes) -> dict com o resumo.
"""
import io
import json
import math
import struct

import numpy as np
from PIL import Image

RAIZ = 'mu_raiz'
LADO_MAX = 1024
# velocidade padrão de cada ação de monstro no MuMain (MonsterAnimations.cpp): chaves por quadro de 1/25 s
VELOCIDADE = [0.25, 0.2, 0.34, 0.33, 0.33, 0.5, 0.55]
COMPONENTES = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}
TIPOS = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}


class Glb:
    def __init__(self, caminho):
        b = open(caminho, 'rb').read()
        assert b[:4] == b'glTF'
        n = struct.unpack('<I', b[12:16])[0]
        self.j = json.loads(b[20:20 + n])
        o = 20 + n
        m = struct.unpack('<I', b[o:o + 4])[0]
        self.bin = b[o + 8:o + 8 + m]
        # dados de cada bufferView (trocados quando um accessor é reescrito)
        self.views = []
        for v in self.j.get('bufferViews', []):
            ini = v.get('byteOffset', 0)
            self.views.append(self.bin[ini:ini + v['byteLength']])

    def ler(self, i):
        a = self.j['accessors'][i]
        v = self.j['bufferViews'][a['bufferView']]
        n = COMPONENTES[a['type']]
        t = np.dtype(TIPOS[a['componentType']])
        passo = v.get('byteStride', n * t.itemsize)
        dados = self.views[a['bufferView']]
        ini = a.get('byteOffset', 0)
        if passo == n * t.itemsize:
            arr = np.frombuffer(dados, t, a['count'] * n, ini).reshape(a['count'], n)
        else:
            arr = np.stack([np.frombuffer(dados, t, n, ini + k * passo) for k in range(a['count'])])
        arr = arr.astype(np.float64) if t == np.float32 else arr.copy()
        if a.get('normalized') and t != np.float32:
            arr = arr / float(np.iinfo(t).max)
        return arr

    def novo(self, arr, tipo, componente=5126, alvo=None):
        """Accessor novo com os dados de `arr`; devolve o índice."""
        t = TIPOS[componente]
        dados = np.ascontiguousarray(arr, dtype=t).tobytes()
        v = {'buffer': 0, 'byteLength': len(dados)}
        if alvo:
            v['target'] = alvo
        self.j['bufferViews'].append(v)
        self.views.append(dados)
        a = {'bufferView': len(self.views) - 1, 'componentType': componente, 'count': int(len(arr)), 'type': tipo}
        if tipo == 'VEC3' and componente == 5126 and len(arr):
            a['min'] = [float(x) for x in np.min(arr, 0)]
            a['max'] = [float(x) for x in np.max(arr, 0)]
        if tipo == 'SCALAR' and componente == 5126 and len(arr):
            a['min'] = [float(np.min(arr))]
            a['max'] = [float(np.max(arr))]
        self.j['accessors'].append(a)
        return len(self.j['accessors']) - 1

    def trocar(self, i, arr):
        """Reescreve o accessor `i` (mesmo tipo) num bufferView novo."""
        a = self.j['accessors'][i]
        novo = self.novo(arr, a['type'], a['componentType'])
        self.j['accessors'][i] = self.j['accessors'].pop(novo)

    def imagem_nova(self, i, png):
        self.j['bufferViews'].append({'buffer': 0, 'byteLength': len(png)})
        self.views.append(png)
        im = self.j['images'][i]
        im['bufferView'] = len(self.views) - 1
        im['mimeType'] = 'image/png'
        im.pop('uri', None)

    def gravar(self, caminho):
        j = self.j
        # só os bufferViews que alguém usa, na ordem, alinhados em 4
        usados = sorted({a['bufferView'] for a in j['accessors'] if 'bufferView' in a} |
                        {im['bufferView'] for im in j.get('images', []) if 'bufferView' in im})
        novo_indice = {v: k for k, v in enumerate(usados)}
        corpo = bytearray()
        views = []
        for v in usados:
            while len(corpo) % 4:
                corpo.append(0)
            d = dict(j['bufferViews'][v])
            d['byteOffset'] = len(corpo)
            d['byteLength'] = len(self.views[v])
            d.pop('byteStride', None) if d.get('byteStride') is None else None
            corpo += self.views[v]
            views.append(d)
        for a in j['accessors']:
            if 'bufferView' in a:
                a['bufferView'] = novo_indice[a['bufferView']]
                # os dados reescritos começam no 0 do bufferView; os velhos guardam o byteOffset deles
        for im in j.get('images', []):
            if 'bufferView' in im:
                im['bufferView'] = novo_indice[im['bufferView']]
        while len(corpo) % 4:
            corpo.append(0)
        j['bufferViews'] = views
        j['buffers'] = [{'byteLength': len(corpo)}]
        texto = json.dumps(j, separators=(',', ':')).encode()
        texto += b' ' * ((4 - len(texto) % 4) % 4)
        total = 12 + 8 + len(texto) + 8 + len(corpo)
        with open(caminho, 'wb') as f:
            f.write(struct.pack('<4sII', b'glTF', 2, total))
            f.write(struct.pack('<I4s', len(texto), b'JSON') + texto)
            f.write(struct.pack('<I4s', len(corpo), b'BIN\x00') + bytes(corpo))


# --- matrizes (numpy 4x4, coluna como no glTF depois de transpor) ---
def quat_mat(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def mat_quat(m):
    t = np.trace(m)
    if t > 0:
        s = math.sqrt(t + 1.0) * 2
        q = [(m[2, 1] - m[1, 2]) / s, (m[0, 2] - m[2, 0]) / s, (m[1, 0] - m[0, 1]) / s, 0.25 * s]
    elif m[0, 0] > m[1, 1] and m[0, 0] > m[2, 2]:
        s = math.sqrt(1.0 + m[0, 0] - m[1, 1] - m[2, 2]) * 2
        q = [0.25 * s, (m[0, 1] + m[1, 0]) / s, (m[0, 2] + m[2, 0]) / s, (m[2, 1] - m[1, 2]) / s]
    elif m[1, 1] > m[2, 2]:
        s = math.sqrt(1.0 + m[1, 1] - m[0, 0] - m[2, 2]) * 2
        q = [(m[0, 1] + m[1, 0]) / s, 0.25 * s, (m[1, 2] + m[2, 1]) / s, (m[0, 2] - m[2, 0]) / s]
    else:
        s = math.sqrt(1.0 + m[2, 2] - m[0, 0] - m[1, 1]) * 2
        q = [(m[0, 2] + m[2, 0]) / s, (m[1, 2] + m[2, 1]) / s, 0.25 * s, (m[1, 0] - m[0, 1]) / s]
    q = np.array(q)
    return q / np.linalg.norm(q)


def local(nd):
    if 'matrix' in nd:
        return np.array(nd['matrix'], dtype=np.float64).reshape(4, 4).T
    m = np.eye(4)
    s = nd.get('scale', [1, 1, 1])
    m[:3, :3] = quat_mat(nd.get('rotation', [0, 0, 0, 1])) * np.array(s)
    m[:3, 3] = nd.get('translation', [0, 0, 0])
    return m


def trs(nd):
    """Passa um nó de `matrix` pra translação, rotação e escala."""
    if 'matrix' not in nd:
        return
    m = local(nd)
    del nd['matrix']
    s = np.linalg.norm(m[:3, :3], axis=0)
    nd['translation'] = [float(x) for x in m[:3, 3]]
    nd['rotation'] = [float(x) for x in mat_quat(m[:3, :3] / s)]
    nd['scale'] = [float(x) for x in s]


def png(dados, lado):
    im = Image.open(io.BytesIO(dados))
    im = im.convert('RGBA' if im.mode in ('RGBA', 'LA', 'P') else 'RGB')
    if max(im.size) > lado:
        f = lado / max(im.size)
        im = im.resize((max(1, round(im.size[0] * f)), max(1, round(im.size[1] * f))), Image.LANCZOS)
    out = io.BytesIO()
    im.save(out, 'PNG', optimize=True)
    return out.getvalue()


def converter(origem, destino_glb, destino_bmd, altura_m, giro=0.0, acoes=None, duracoes=None, lado=LADO_MAX):
    """acoes: {indice da ação do MU: nome do clip}; duracoes: {indice: segundos} (o clip é tocado nesse tempo);
    lado: o maior lado da textura (o normal map fica com a metade)."""
    g = Glb(origem)
    j = g.j
    nos = j['nodes']
    acoes = acoes or {}
    duracoes = duracoes or {}

    # --- 1 pele só, com uma junta raiz nova no topo ---
    if not j.get('skins'):
        estatico_sem_pele(g)
    j['skins'] = j['skins'][:1]
    for nd in nos:
        if nd.get('skin', 0) != 0:
            del nd['skin']
    pele = j['skins'][0]
    juntas = list(pele['joints'])
    pai = {}
    for i, nd in enumerate(nos):
        for c in nd.get('children', []):
            pai[c] = i

    def mundo(i):
        m = np.eye(4)
        while i is not None:
            m = local(nos[i]) @ m
            i = pai.get(i)
        return m

    raizes = [i for i in juntas if pai.get(i) not in juntas]
    acima = {pai.get(i) for i in raizes}
    assert len(acima) == 1, 'raízes do esqueleto em pais diferentes: %s' % acima
    acima = acima.pop()
    A = mundo(acima) if acima is not None else np.eye(4)

    # --- caixa da pose de descanso, pela pele (W * IBM * v) ---
    ibm = g.ler(pele['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1)
    W = np.stack([mundo(i) for i in juntas])
    S = W @ ibm
    pts = []
    malhas = [i for i, nd in enumerate(nos) if 'mesh' in nd and nd.get('skin') == 0]
    for i in malhas:
        for p in j['meshes'][nos[i]['mesh']]['primitives']:
            v = g.ler(p['attributes']['POSITION'])
            jj = g.ler(p['attributes']['JOINTS_0']).astype(int)
            ww = g.ler(p['attributes']['WEIGHTS_0'])
            vh = np.c_[v, np.ones(len(v))]
            acc = np.zeros((len(v), 4))
            for k in range(4):
                acc += ww[:, k:k + 1] * np.einsum('nij,nj->ni', S[jj[:, k]], vh)
            pts.append(acc[:, :3])
    pts = np.concatenate(pts)
    lo, hi = pts.min(0), pts.max(0)
    alto = hi[1] - lo[1]
    k = altura_m * 100.0 / alto
    centro = np.array([(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2])
    T = np.eye(4)
    T[:3, 3] = -centro
    E = np.diag([k, k, k, 1.0])
    gy = math.radians(giro)
    G = np.eye(4)
    G[:3, :3] = [[math.cos(gy), 0, math.sin(gy)], [0, 1, 0], [-math.sin(gy), 0, math.cos(gy)]]
    P = G @ E @ T @ A
    c = abs(np.linalg.det(P[:3, :3])) ** (1 / 3)
    Q = P[:3, :3] / c
    assert np.allclose(Q @ Q.T, np.eye(3), atol=1e-4), 'escala não uniforme acima do esqueleto'

    # --- nó de cima só gira e move; junta raiz nova; malhas e raízes penduradas nele ---
    for nd in nos:
        if 'children' in nd:
            nd['children'] = [x for x in nd['children'] if x not in raizes and x not in malhas]
            if not nd['children']:
                del nd['children']
    nos.append({'name': RAIZ, 'children': raizes})
    raiz = len(nos) - 1
    nos.append({'name': 'mu_base', 'rotation': [float(x) for x in mat_quat(Q)],
                'translation': [float(x) for x in P[:3, 3]], 'children': [raiz] + malhas})
    base = len(nos) - 1
    j['scenes'] = [{'nodes': [base]}]
    j['scene'] = 0
    for i in malhas:
        for key in ('matrix', 'translation', 'rotation', 'scale'):
            nos[i].pop(key, None)

    # --- juntas: translação vezes c, sem escala ---
    for i in juntas:
        nd = nos[i]
        trs(nd)
        if 'scale' in nd:
            assert np.allclose(nd['scale'], 1, atol=1e-3), 'junta %s com escala %s' % (nd.get('name'), nd['scale'])
            del nd['scale']
        if 'translation' in nd:
            nd['translation'] = [float(x) * c for x in nd['translation']]
    C = np.diag([c, c, c, 1.0])
    ibm = np.concatenate([C @ ibm, np.eye(4)[None]])
    pele['joints'] = juntas + [raiz]
    pele['skeleton'] = raiz
    pele['inverseBindMatrices'] = g.novo(ibm.transpose(0, 2, 1).reshape(-1, 16), 'MAT4')

    # --- animações ---
    resumo_clips = {}
    descanso = {i: np.array(nos[i].get('translation', [0, 0, 0])) for i in raizes}
    reescritos = set()
    for an in j.get('animations', []):
        canais = []
        for ch in an['channels']:
            alvo = ch['target'].get('node')
            caminho = ch['target']['path']
            s = an['samplers'][ch['sampler']]
            if alvo not in juntas or caminho == 'scale' or caminho == 'weights':
                continue
            if s.get('interpolation', 'LINEAR') == 'CUBICSPLINE':
                raise SystemExit('%s: clip %s com CUBICSPLINE' % (origem, an.get('name')))
            s['interpolation'] = 'LINEAR'
            if caminho == 'translation' and (s['output'], alvo) not in reescritos:
                reescritos.add((s['output'], alvo))
                t = g.ler(s['output']) * c
                if alvo in raizes:
                    # o quadril não sai do lugar na horizontal (no espaço de cima, o glTF tem Y pra cima)
                    w = t @ Q.T
                    w0 = Q @ descanso[alvo]
                    w[:, 0] = w0[0]
                    w[:, 2] = w0[2]
                    t = w @ Q
                g.trocar(s['output'], t)
            canais.append(ch)
        an['channels'] = canais
        tempos = [g.ler(an['samplers'][ch['sampler']]['input']) for ch in canais]
        resumo_clips[an.get('name')] = float(max(t.max() for t in tempos)) if tempos else 0.0
    # sampler que ninguém usa mais (escala) pode apontar pra dado velho: tira
    for an in j.get('animations', []):
        usados = sorted({ch['sampler'] for ch in an['channels']})
        novo = {v: k for k, v in enumerate(usados)}
        an['samplers'] = [an['samplers'][v] for v in usados]
        for ch in an['channels']:
            ch['sampler'] = novo[ch['sampler']]
    j['animations'] = [an for an in j.get('animations', []) if an['channels']]
    if not j['animations']:
        j.pop('animations')

    # --- materiais e imagens ---
    tangente = {}
    for m in j['meshes']:
        for p in m['primitives']:
            if 'material' in p:
                tangente.setdefault(p['material'], True)
                tangente[p['material']] &= 'TANGENT' in p['attributes']
            for extra in ('COLOR_0', 'TEXCOORD_1'):
                p['attributes'].pop(extra, None)
    usadas = {}
    for mi, mat in enumerate(j.get('materials', [])):
        pbr = mat.get('pbrMetallicRoughness', {})
        pbr.pop('metallicRoughnessTexture', None)
        pbr['metallicFactor'] = 0.0
        for key in ('occlusionTexture', 'emissiveTexture'):
            mat.pop(key, None)
        if 'normalTexture' in mat and not tangente.get(mi, False):
            del mat['normalTexture']
        if 'baseColorTexture' in pbr:
            usadas[j['textures'][pbr['baseColorTexture']['index']]['source']] = lado
        if 'normalTexture' in mat:
            usadas[j['textures'][mat['normalTexture']['index']]['source']] = lado // 2
        mat.pop('extensions', None)
    for i, im in enumerate(j.get('images', [])):
        if i in usadas:
            g.imagem_nova(i, png(g.views[im['bufferView']], usadas[i]))
        else:
            im.pop('bufferView', None)
            im['uri'] = 'data:,'
    # imagem sem uso sai (o carregador quer o arquivo sem URI de fora)
    if len(usadas) < len(j.get('images', [])):
        novo = {v: k for k, v in enumerate(sorted(usadas))}
        j['images'] = [j['images'][v] for v in sorted(usadas)]
        texturas = []
        mapa_tex = {}
        for ti, tx in enumerate(j.get('textures', [])):
            if tx.get('source') in novo:
                mapa_tex[ti] = len(texturas)
                tx['source'] = novo[tx['source']]
                texturas.append(tx)
        j['textures'] = texturas
        for mat in j.get('materials', []):
            pbr = mat.get('pbrMetallicRoughness', {})
            if 'baseColorTexture' in pbr:
                pbr['baseColorTexture']['index'] = mapa_tex[pbr['baseColorTexture']['index']]
            if 'normalTexture' in mat:
                mat['normalTexture']['index'] = mapa_tex[mat['normalTexture']['index']]
    for key in ('extensionsUsed', 'extensionsRequired'):
        j.pop(key, None)
    g.gravar(destino_glb)

    # --- BMD mínimo: o osso mu_raiz e as ações com as chaves no tempo de cada clip ---
    chaves = []
    for a in range(len(VELOCIDADE)):
        clip = acoes.get(a)
        dura = duracoes.get(a, resumo_clips.get(clip, 1.0) if clip else 1.0)
        chaves.append(max(2, round(dura * 25 * VELOCIDADE[a])))
    open(destino_bmd, 'wb').write(bmd_minimo(chaves))
    return {'altura_original': float(alto), 'c': float(c), 'clips': resumo_clips, 'chaves': chaves}


def estatico_sem_pele(g):
    """Modelo sem esqueleto: as malhas vão pro espaço do mundo e ganham uma pele com uma junta só."""
    j = g.j
    nos = j['nodes']
    pai = {}
    for i, nd in enumerate(nos):
        for c in nd.get('children', []):
            pai[c] = i

    def mundo(i):
        m = np.eye(4)
        while i is not None:
            m = local(nos[i]) @ m
            i = pai.get(i)
        return m

    nos.append({'name': 'osso'})
    osso = len(nos) - 1
    feitos = set()
    for i, nd in enumerate(nos):
        if 'mesh' not in nd:
            continue
        M = mundo(i)
        N = np.linalg.inv(M[:3, :3]).T
        for p in j['meshes'][nd['mesh']]['primitives']:
            at = p['attributes']
            if at['POSITION'] in feitos:
                continue
            feitos.add(at['POSITION'])
            v = g.ler(at['POSITION'])
            g.trocar(at['POSITION'], (np.c_[v, np.ones(len(v))] @ M.T)[:, :3])
            if 'NORMAL' in at:
                n = g.ler(at['NORMAL']) @ N.T
                g.trocar(at['NORMAL'], n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12))
            if 'TANGENT' in at:
                t = g.ler(at['TANGENT'])
                t[:, :3] = t[:, :3] @ M[:3, :3].T
                t[:, :3] /= np.maximum(np.linalg.norm(t[:, :3], axis=1, keepdims=True), 1e-12)
                g.trocar(at['TANGENT'], t)
            n = len(v)
            at['JOINTS_0'] = g.novo(np.zeros((n, 4)), 'VEC4', 5121)
            w = np.zeros((n, 4))
            w[:, 0] = 1
            at['WEIGHTS_0'] = g.novo(w, 'VEC4')
        nd['skin'] = 0
    j['skins'] = [{'joints': [osso], 'inverseBindMatrices': g.novo(np.eye(4).reshape(1, 16), 'MAT4')}]
    cena = j['scenes'][j.get('scene', 0)]
    cena['nodes'] = list(cena['nodes']) + [osso]


def bmd_minimo(chaves):
    """BMD versão 10 (sem cifra): 1 malha de 1 triângulo minúsculo, 1 osso mu_raiz, as ações com `chaves`."""
    out = bytearray(b'BMD\x0a')
    out += b'estudo.smd'.ljust(32, b'\0')
    out += struct.pack('<hhh', 1, 1, len(chaves))
    out += struct.pack('<hhhhh', 3, 1, 3, 1, 0)
    for p in ((0, 0, 0), (0.01, 0, 0), (0, 0.01, 0)):
        out += struct.pack('<hxx3f', 0, *p)
    out += struct.pack('<hxx3fhxx', 0, 0, 0, 1, 0)
    for uv in ((0, 0), (1, 0), (0, 1)):
        out += struct.pack('<2f', *uv)
    tri = struct.pack('<bx4h4h4h', 3, 0, 1, 2, 0, 0, 0, 0, 0, 0, 1, 2, 0)
    out += tri.ljust(64, b'\0')
    out += b'estudo.jpg'.ljust(32, b'\0')
    for n in chaves:
        out += struct.pack('<h?', n, False)
    out += struct.pack('<b', 0)
    out += RAIZ.encode().ljust(32, b'\0')
    out += struct.pack('<h', -1)
    for n in chaves:
        out += b'\0' * (12 * n) * 2
    return bytes(out)


if __name__ == '__main__':
    import sys
    print(json.dumps(converter(sys.argv[1], sys.argv[2], sys.argv[3], float(sys.argv[4]),
                               float(sys.argv[5]) if len(sys.argv) > 5 else 0.0), indent=1))
