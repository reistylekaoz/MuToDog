#!/usr/bin/env python3
"""Visual do MuDream no MuMain (17/11/2026, pedido do Murilo: "As alteracoes visuais feitas no mudream, teria como
fazer nesse mesmo motor?"). O mesmo do VisualDream do cliente Godot (godot/scripts/visual_dream.gd), so com dados:

- luz pintada (Data/World<N>/TerrainLight.OZJ): o preto sobe pro piso azulado, l' = piso + (1 - piso) * l, igual
  ao shader do Godot. Vale nos dois looks do MuMain (Classic e Enhanced) e o MuMain usa essa luz no chao, nos
  objetos e nos bonecos.
- chao claro da Lorencia (TileGround01/02/03): as texturas do chao_dream.py, com a marca MUX do MuMain (imagem 2x
  ou 4x maior que a original, docs/texture-packs.md), pra ele seguir medindo o tile pelo tamanho original.

- pecas do Tema 3 que levam arte do S6 (silhuetas dos slots de equipamento, moeda do zen; ferramentas/hud/tema_hud.mjs)
  em Data/Interface/RmlUi/themes/obsidiana/estudo/ (OZT): o tema obsidiana mora no git do MuToDog, a arte da Webzen
  so nesta camada (rodada 6 do MuMain).

- mapas do S20 (rodada 19 do MuMain): Deep Dungeon (World121) no lugar do Dungeon (World2) e Crimson Icarus
  (World133) no lugar do Icarus (World11), como no servidor (deep_dungeon.py, crimson_icarus.py). Modelos, .att,
  .map e .obj saem do ferramentas/s20_mumain (C#, cache em mumain-dist/s20conv); texturas, luz e altura daqui.
- Dungeon das 3 etapas (24/11): o mapa 90 do servidor e o Dungeon original do S6; vai pra World91/Object91 com o
  numero 91 no .map (o MuMain confere) e sem os objetos que so funcionam no Dungeon (dungeon_etapas()).

- modelos do estudo (rodada 20 do MuMain): Sephora (900), Zoak (905), goblins (910 a 912), monstros da Deep Dungeon
  (914 a 923), Guardiao (913) e Boneco de Treino (924), dos GLB do Godot (glb_mumain.py) nos slots ESTUDO do MuToDog,
  e as marcas do golpe especial da Sephora (Effect/estudo_golpe_*.OZT).

Grava a camada em mumain-dist/dream (por cima de mumain-dist/cliente no publicar_cliente.py).
Uso: python3 ferramentas/mumain_dream.py
"""
import glob
import io
import json
import os
import re
import shutil
import struct
import subprocess

import numpy as np
from PIL import Image

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
CLIENTE = os.path.join(RAIZ, 'mumain-dist', 'cliente', 'Data')
SAIDA = os.path.join(RAIZ, 'mumain-dist', 'dream')
GODOT = os.path.join(RAIZ, 'godot')
S20 = os.path.join(RAIZ, 's20', 'Data')
S20CONV = os.path.join(RAIZ, 'mumain-dist', 's20conv', 'Data')
MAPAS_S20 = {2: 121, 11: 133}   # pasta World do MuMain: mundo do S20
# o Tab desses mapas: o S20 nao traz, sai do terreno (deep_dungeon_minimapa.py, o mesmo do Godot)
MINIMAPA_S20 = {2: 'deep_dungeon/minimapa1.png', 11: 'crimson_icarus/minimapa10.png'}
LOOK = {
    'mood.base': 0.9,
    'mood.figures': 1.0,
    'mood.brightScale': 1.0,
    'mood.shadeCool': 0.35,
    'sky.fill': 0.7,
    'dynamic.shadowOpacity': 0.45,
    'clouds.strength': 0.2,
}


def cor(texto):
    return np.array([float(x) for x in texto.split(',')])


def pisos():
    """piso por mundo, lido do visual_dream.gd (uma fonte so pros dois clientes)"""
    gd = open(os.path.join(GODOT, 'scripts', 'visual_dream.gd')).read()
    abertos = [int(x) for x in re.search(r'const ABERTOS := \[([^\]]*)\]',
                                          open(os.path.join(GODOT, 'scripts', 'polido.gd')).read()).group(1).split(',')]
    piso = cor(re.search(r'const PISO := Color\(([^)]*)\)', gd).group(1))
    fechado = cor(re.search(r'const PISO_FECHADO := Color\(([^)]*)\)', gd).group(1))

    def tabela(nome):
        bloco = re.search(r'const %s := \{(.*?)\n\}' % nome, gd, re.S).group(1)
        return {int(n): cor(c) for n, c in re.findall(r'(\d+): Color\(([^)]*)\)', bloco)}

    por_mapa, fechados = tabela('PISO_MAPA'), tabela('FECHADOS')
    return lambda n: por_mapa.get(n, piso) if n in abertos else fechados.get(n, fechado)


def ler_ozj(caminho):
    dados = open(caminho, 'rb').read()
    return Image.open(io.BytesIO(dados[24:])).convert('RGB')


def gravar_ozj(caminho, img, escala=0):
    """OZJ = 24 bytes de cabecalho + JPEG; com escala, os 4 primeiros sao 'MUX' + escala (o MuMain pula os 24)"""
    jpg = io.BytesIO()
    img.save(jpg, 'JPEG', quality=95, subsampling=0)
    cab = (b'MUX' + bytes([escala])).ljust(24, b'\0') if escala else jpg.getvalue()[:24]
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    open(caminho, 'wb').write(cab + jpg.getvalue())


ESTUDO = ['inv_elmo', 'inv_armadura', 'inv_asa', 'inv_arma_esq', 'inv_arma_dir', 'inv_luvas', 'inv_calca', 'inv_botas',
          'inv_anel', 'inv_colar', 'inv_pet', 'inv_zen', 'inv_brinco', 'inv_pet_voa']


def gravar_ozt(caminho, img):
    """TGA 32 bits sem compressao, BGRA, linha de baixo primeiro, com 4 bytes na frente (o .tga do MuMain)."""
    w, h = img.size
    r, g, b, a = img.convert('RGBA').transpose(Image.FLIP_TOP_BOTTOM).split()
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    open(caminho, 'wb').write(b'\0\0\0\0' + struct.pack('<BBBHHBHHHHBB', 0, 0, 2, 0, 0, 0, 0, 0, w, h, 32, 8)
                              + Image.merge('RGBA', (b, g, r, a)).tobytes())


def estudo(destino):
    for nome in ESTUDO:
        gravar_ozt(os.path.join(destino, nome + '.ozt'), Image.open(os.path.join(GODOT, 'dados/hud/tema3', nome + '.png')))


# Rodada 17 do MuMain: joias da casa (14,151/152/153/156/157, modelo Meshy convertido de GLB pra BMD v10 com uma
# textura por cor) e caixas (14,154 Box of Weapon = bau vermelho, 14,155 Box of Necklace = bau violeta).
JOIAS_3D = os.path.join(RAIZ, 'ferramentas', 'joias', '3d')
JOIAS_CASA = [
    (151, 'Jewel of Shimmer', 'cintilante', 'magenta',
     [{'en': 'Upgrades earrings, rings and pendants from +0 to +15',
       'pt': 'Sobe brinco, anel e pendente de +0 até +15'}]),
    (152, 'Jewel of Luck', 'sorte', 'blue',
     [{'en': '50% chance to add Luck to an item without it',
       'pt': '50% de chance de pôr Luck em um item sem Luck'}]),
    (153, 'Jewel of Skill', 'habilidade', 'gold',
     [{'en': '50% chance to add the skill to a weapon without it',
       'pt': '50% de chance de pôr a skill em uma arma sem ela'}]),
    (156, 'Jewel of Excellent', 'excelente', 'green',
     [{'en': 'Adds one excellent option to an excellent item, up to 4',
       'pt': 'Adiciona uma opção excelente a um item excelente, até 4'}]),
    (157, 'Jewel of Corruption', 'corrompida', 'purple',
     [{'en': 'Rolls all excellent options of an excellent item again',
       'pt': 'Sorteia de novo todas as opções excelentes de um item excelente'},
      {'en': 'New options, tiers and bonus options; the count stays',
       'pt': 'Novas opções, tiers e bônus; a quantidade continua igual'}]),
]
ESCALA_JOIA = 12.0  # mesma escala do ferramentas/joias/instalar_cliente.py (~20 de largura, igual a Jewel01.bmd)


def ler_glb(caminho):
    b = open(caminho, 'rb').read()
    n = struct.unpack_from('<I', b, 12)[0]
    return json.loads(b[20:20 + n]), b[20 + n + 8:]


def gravar_ozj_raw(caminho, jpg):
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    open(caminho, 'wb').write(jpg[:24] + jpg)


def extrair_textura_glb(caminho_glb, destino_ozj):
    j, binc = ler_glb(caminho_glb)
    tex_idx = j['materials'][0]['pbrMetallicRoughness']['baseColorTexture']['index']
    bv = j['bufferViews'][j['images'][j['textures'][tex_idx]['source']]['bufferView']]
    off = bv.get('byteOffset', 0)
    gravar_ozj_raw(destino_ozj, binc[off:off + bv['byteLength']])


def glb_para_bmd(caminho_glb, destino_bmd, textura_padrao, escala=ESCALA_JOIA):
    """Converte a malha estatica do GLB do Meshy pra BMD versao 10 (sem criptografia), com eixos glTF -> MU."""
    j, binc = ler_glb(caminho_glb)

    def ler_acc(idx):
        acc = j['accessors'][idx]
        bv = j['bufferViews'][acc['bufferView']]
        off = bv.get('byteOffset', 0) + acc.get('byteOffset', 0)
        comp = {5120: 'b', 5121: 'B', 5122: 'h', 5123: 'H', 5125: 'I', 5126: 'f'}[acc['componentType']]
        cnt = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[acc['type']]
        arr = np.frombuffer(binc, dtype='<' + comp, count=acc['count'] * cnt, offset=off)
        return arr.reshape(acc['count'], cnt) if cnt > 1 else arr

    prim = j['meshes'][0]['primitives'][0]
    pos = ler_acc(prim['attributes']['POSITION']).astype(np.float32)
    nrm = ler_acc(prim['attributes']['NORMAL']).astype(np.float32)
    uv = ler_acc(prim['attributes']['TEXCOORD_0']).astype(np.float32)
    idx = ler_acc(prim['indices']).astype(np.int32)

    y_min = float(pos[:, 1].min())
    # glTF (x, y, z) -> MU (x, -z, y), base apoiada em z = 0
    pos_mu = np.column_stack((pos[:, 0] * escala, -pos[:, 2] * escala, (pos[:, 1] - y_min) * escala))
    nrm_mu = np.column_stack((nrm[:, 0], -nrm[:, 2], nrm[:, 1]))
    normas = np.linalg.norm(nrm_mu, axis=1, keepdims=True)
    nrm_mu = np.where(normas > 1e-8, nrm_mu / np.maximum(normas, 1e-8), np.array([0.0, 0.0, 1.0], dtype=np.float32))

    # deduplica posicoes, normais e UVs pra manter o BMD enxuto e abaixo de MAX_VERTICES (15000)
    verts, v_map, v_idx = [], {}, []
    for x, y, z in pos_mu:
        k = (round(float(x), 4), round(float(y), 4), round(float(z), 4))
        i = v_map.get(k)
        if i is None:
            i = len(verts)
            v_map[k] = i
            verts.append((float(x), float(y), float(z)))
        v_idx.append(i)

    normals, n_map, n_idx = [], {}, []
    for vi, (nx, ny, nz) in zip(v_idx, nrm_mu):
        k = (round(float(nx), 4), round(float(ny), 4), round(float(nz), 4))
        i = n_map.get(k)
        if i is None:
            i = len(normals)
            n_map[k] = i
            normals.append((float(nx), float(ny), float(nz), vi))
        n_idx.append(i)

    texcoords, t_map, t_idx = [], {}, []
    for u, v in uv:
        k = (round(float(u), 5), round(float(v), 5))
        i = t_map.get(k)
        if i is None:
            i = len(texcoords)
            t_map[k] = i
            texcoords.append((float(u), float(v)))
        t_idx.append(i)

    ntris = len(idx) // 3
    assert len(verts) <= 15000 and len(normals) <= 15000 and len(texcoords) <= 32767 and ntris <= 32767

    out = bytearray()
    out += b'BMD\x0a'
    out += b'joia_casa.smd'.ljust(32, b'\0')
    out += struct.pack('<hhh', 1, 1, 1)  # 1 malha, 1 osso, 1 acao
    out += struct.pack('<hhhhh', len(verts), len(normals), len(texcoords), ntris, 0)
    for x, y, z in verts:
        out += struct.pack('<h2xfff', 0, x, y, z)
    for nx, ny, nz, bv in normals:
        out += struct.pack('<h2xfffh2x', 0, nx, ny, nz, bv)
    for u, v in texcoords:
        out += struct.pack('<ff', u, v)
    for t in range(0, ntris * 3, 3):
        a, b, c = int(idx[t]), int(idx[t + 1]), int(idx[t + 2])
        out += struct.pack('<Bx4h4h4h2x8fh2x', 3,
                           v_idx[a], v_idx[b], v_idx[c], 0,
                           n_idx[a], n_idx[b], n_idx[c], 0,
                           t_idx[a], t_idx[b], t_idx[c], 0,
                           0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0)
    out += textura_padrao.encode('ascii').ljust(32, b'\0')
    out += struct.pack('<hB', 1, 0)  # acao 0: 1 quadro, sem LockPositions
    out += b'\0' + b'Bone01'.ljust(32, b'\0') + struct.pack('<h6f', -1, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
    os.makedirs(os.path.dirname(destino_bmd), exist_ok=True)
    open(destino_bmd, 'wb').write(out)
    return len(verts), ntris, len(out)


def gravar_json(caminho, dados):
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    open(caminho, 'w', encoding='utf-8').write(json.dumps(dados, ensure_ascii=False, indent=2) + '\n')


def itens_casa():
    """Joias da casa (14,151/152/153/156/157) e caixas (14,154/155): definicoes, modelos 3D, texturas e estilo."""
    nv, ntri, tam = glb_para_bmd(os.path.join(JOIAS_3D, 'cintilante-256.glb'),
                                 os.path.join(SAIDA, 'Data', 'Item', 'joia_casa.bmd'),
                                 'joia_cintilante.jpg')
    for _, _, arq, _, _ in JOIAS_CASA:
        extrair_textura_glb(os.path.join(JOIAS_3D, arq + '-256.glb'),
                            os.path.join(SAIDA, 'Data', 'Item', 'joia_' + arq + '.OZJ'))

    # 1. Definicoes dos 7 itens no Group14_Potion.json (nome, descricao, tamanho 1x1, tags e etiquetas)
    g14 = json.load(open(os.path.join(CLIENTE, 'Items', 'Group14_Potion.json'), encoding='utf-8'))
    novos = {}
    for num, nome, _, _, desc in JOIAS_CASA:
        novos[num] = {
            'number': num,
            'name': {'en': nome, 'pt': nome},
            'tags': ['jewel', 'valuable'],
            'description': [{'text': d} for d in desc],
            'nameLines': [{'color': 'yellow'}],
            'groundLabels': [{'style': 'jewel'}],
            'width': 1,
            'height': 1,
            'level': 25,
            'sellValue': 150,
            'repairable': False,
        }
    novos[154] = {
        'number': 154,
        'name': {'en': 'Box of Weapon', 'pt': 'Box of Weapon'},
        'description': [
            {'text': {'en': 'Drop it on the ground to receive an excellent weapon',
                      'pt': 'Jogue no chão para receber uma arma excelente'}},
            {'text': '@cannotBeSold', 'color': 'red'},
        ],
        'nameLines': [
            {'text': {'en': '{name}'}, 'color': 'yellow', 'levels': [0, 0]},
            *[{'text': {'en': 'Box of Weapon +%d' % (lv - 7), 'pt': 'Box of Weapon +%d' % (lv - 7)},
               'color': 'yellow', 'levels': [lv, lv]} for lv in range(8, 13)],
        ],
        'groundLabels': [{'style': 'jewelryCase'}],
        'width': 1,
        'height': 1,
        'sellable': False,
        'repairable': False,
    }
    novos[155] = {
        'number': 155,
        'name': {'en': 'Box of Necklace', 'pt': 'Box of Necklace'},
        'description': [
            {'text': {'en': 'Drop it on the ground to receive an excellent ring or pendant',
                      'pt': 'Jogue no chão para receber um anel ou pendente excelente'}},
            {'text': '@cannotBeSold', 'color': 'red'},
        ],
        'nameLines': [{'color': 'yellow'}],
        'groundLabels': [{'style': 'jewelryCase'}],
        'width': 1,
        'height': 1,
        'sellable': False,
        'repairable': False,
    }
    g14['items'] = [it for it in g14['items'] if it['number'] not in novos] + list(novos.values())
    g14['items'].sort(key=lambda it: it['number'])
    gravar_json(os.path.join(SAIDA, 'Data', 'Items', 'Group14_Potion.json'), g14)

    # 2. Modelos compartilhados (joiaCasa + baus vermelho e violeta compartilhados com 14,141 e 14,142)
    sm = json.load(open(os.path.join(CLIENTE, 'Items', 'Models', 'SharedModels.json'), encoding='utf-8'))
    compartilhados = {
        'joiaCasa': {'name': 'joiaCasa', 'file': 'Data/Item/joia_casa.bmd', 'textureFolders': ['Item']},
        'requitalBoxRed': {'name': 'requitalBoxRed', 'file': 'Data/Item/requitalbox_red.bmd', 'textureFolders': ['Item']},
        'requitalBoxViolet': {'name': 'requitalBoxViolet', 'file': 'Data/Item/requitalbox_violet.bmd',
                              'textureFolders': ['Item']},
    }
    sm['models'] = [m for m in sm['models'] if m['name'] not in compartilhados] + list(compartilhados.values())
    sm['models'].sort(key=lambda m: m['name'])
    gravar_json(os.path.join(SAIDA, 'Data', 'Items', 'Models', 'SharedModels.json'), sm)

    # 3. RenderStyle da joia da casa: troca a textura por item sobre a mesma malha joia_casa.bmd
    rs = json.load(open(os.path.join(CLIENTE, 'Effects', 'RenderStyles.json'), encoding='utf-8'))
    estilo_joia = {
        'name': 'joiaCasa',
        'layers': [{
            'kind': 'texture',
            'meshes': [0],
            'texture': {'eachItem': 'texture', 'default': 'Item/joia_cintilante.jpg'},
        }],
    }
    rs['looks'] = [lk for lk in rs['looks'] if lk['name'] != 'joiaCasa'] + [estilo_joia]
    rs['looks'].sort(key=lambda lk: lk['name'])
    gravar_json(os.path.join(SAIDA, 'Data', 'Effects', 'RenderStyles.json'), rs)

    # 4. Modelos do grupo 14: 141/142 passam pros modelos compartilhados; entram 151..157
    m14 = json.load(open(os.path.join(CLIENTE, 'Items', 'Models', 'Group14_Potion.json'), encoding='utf-8'))
    modelos_novos = {
        141: {'number': 141, 'model': 'requitalBoxRed', 'inventory': {'anchor': [0.5, 0.95], 'scale': 0.0035},
              'renderStyle': 'jewelryCase'},
        142: {'number': 142, 'model': 'requitalBoxViolet', 'inventory': {'anchor': [0.5, 0.95], 'scale': 0.0035},
              'renderStyle': 'jewelryCase'},
        154: {'number': 154, 'model': 'requitalBoxRed', 'inventory': {'anchor': [0.5, 0.95], 'scale': 0.0035},
              'renderStyle': 'jewelryCase'},
        155: {'number': 155, 'model': 'requitalBoxViolet', 'inventory': {'anchor': [0.5, 0.95], 'scale': 0.0035},
              'renderStyle': 'jewelryCase'},
    }
    for num, _, arq, cor_brilho, _ in JOIAS_CASA:
        modelos_novos[num] = {
            'number': num,
            'model': 'joiaCasa',
            'inventory': {'anchor': [0.5, 0.78], 'rotation': [290, -10, 0], 'scale': 0.0035},
            'glow': {'level': 8, 'color': cor_brilho},
            'renderStyle': 'joiaCasa',
            'renderStyleValues': {'texture': 'Item/joia_' + arq + '.jpg'},
        }
    m14['models'] = [m for m in m14['models'] if m['number'] not in modelos_novos] + list(modelos_novos.values())
    m14['models'].sort(key=lambda m: m['number'])
    gravar_json(os.path.join(SAIDA, 'Data', 'Items', 'Models', 'Group14_Potion.json'), m14)
    return 'itens da casa: 5 joias (joia_casa.bmd %d verts/%d tris, %d KB, 5 OZJ) + 2 caixas' % (nv, ntri, tam // 1024)


# Rodada 18 do MuMain: brincos do S21 (12,449 Left na casa 238 e 12,457 Right na 237; ferramentas/brincos_openmu.py,
# godot/scripts/dica_item.gd BRINCOS). O modelo do brinco da MuDream é BMD versão 15, que o MuMain não lê: no lugar,
# os pendentes do S6 (Necklace01 e Necklace02). 24/11 (o Murilo: "Os brincos estao sem modelo proprio no jogo"): modelo
# proprio do Meshy, o par partido em esquerdo e direito (ferramentas/joias/brincos.py), BMD v10 pelo glb_para_bmd.
BRINCOS = [(449, 'Rage Earring (Left)', 'Brinco da Fúria (esquerdo)', 17, 20, 15, 'Left', 'esquerdo', 'brinco_esq'),
           (457, 'Rage Earring (Right)', 'Brinco da Fúria (direito)', 37, 40, 25, 'Right', 'direito', 'brinco_dir')]
ESCALA_BRINCO = 13.0  # a mesma do ferramentas/joias/brincos.py (~16 de altura)


def brincos():
    g12 = json.load(open(os.path.join(CLIENTE, 'Items', 'Group12_Wing.json'), encoding='utf-8'))
    m12 = json.load(open(os.path.join(CLIENTE, 'Items', 'Models', 'Group12_Wing.json'), encoding='utf-8'))
    itens, modelos = {}, {}
    for num, en, pt, dmin, dmax, defesa, lado, lado_pt, bmd in BRINCOS:
        itens[num] = {
            'number': num,
            'name': {'en': en, 'pt': pt},
            'tags': ['valuable'],
            'description': [
                {'text': {'en': 'Attack/Wizardry/Curse : %d~%d' % (dmin, dmax),
                          'pt': 'Ataque/Magia/Maldição : %d~%d' % (dmin, dmax)}},
                {'text': {'en': 'Defense : %d' % defesa, 'pt': 'Defesa : %d' % defesa}},
                {'text': {'en': 'Earring slot (%s)' % lado, 'pt': 'Casa do brinco (%s)' % lado_pt}, 'color': 'blue'},
            ],
            'width': 1,
            'height': 1,
            'level': 1,
            'durability': 130,
        }
        origem = os.path.join(JOIAS_3D, bmd + '-256.glb')
        glb_para_bmd(origem, os.path.join(SAIDA, 'Data', 'Item', bmd + '.bmd'), bmd + '.jpg', ESCALA_BRINCO)
        extrair_textura_glb(origem, os.path.join(SAIDA, 'Data', 'Item', bmd + '.OZJ'))
        modelos[num] = {'number': num, 'file': 'Data/Item/%s.bmd' % bmd, 'textureFolders': ['Item'],
                        'inventory': {'anchor': [0.5, 0.95], 'rotation': [270, 0, 0], 'scale': 0.0075}}
    g12['items'] = sorted([it for it in g12['items'] if it['number'] not in itens] + list(itens.values()),
                          key=lambda it: it['number'])
    m12['models'] = sorted([m for m in m12['models'] if m['number'] not in modelos] + list(modelos.values()),
                           key=lambda m: m['number'])
    gravar_json(os.path.join(SAIDA, 'Data', 'Items', 'Group12_Wing.json'), g12)
    gravar_json(os.path.join(SAIDA, 'Data', 'Items', 'Models', 'Group12_Wing.json'), m12)
    return 'brincos: 12,449 e 12,457 (modelo proprio, ferramentas/joias/brincos.py)'


def ler_ozb(caminho):
    """OZB = 4 bytes + BMP"""
    return open(caminho, 'rb').read()[4:]


def checksum2(dados, chave):
    """GenerateCheckSum2 do MuMain (ZzzInfomation.h)"""
    r = (chave << 9) & 0xFFFFFFFF
    for i in range(0, len(dados) - 3, 4):
        t = struct.unpack_from('<I', dados, i)[0]
        r = (r ^ t) if (i // 4 + chave) % 2 == 0 else (r + t) & 0xFFFFFFFF
        if i % 16 == 0:
            r ^= ((chave + r) & 0xFFFFFFFF) >> ((i // 4) % 8 + 1)
    return r


def minimapa_sem_marcas(dados):
    """Minimap_WorldN_<lingua>.bmd com as 100 marcas zeradas (MINI_MAP_FILE de 116 bytes, cada um com a mascara BUX)"""
    corpo = len(dados) - 4
    assert struct.unpack_from('<I', dados, corpo)[0] == checksum2(dados[:corpo], 0x2BC1), 'checksum do minimapa'
    bux = bytes((0xFC, 0xCF, 0xAB)[i % 3] for i in range(116))
    novo = bux * 100 + dados[116 * 100:corpo]
    return novo + struct.pack('<I', checksum2(novo, 0x2BC1))


def mapas_s20():
    """Deep Dungeon e Crimson Icarus por cima do Dungeon e do Icarus; devolve {pasta World: luz base (RGB)}."""
    if not os.path.isdir(S20CONV):
        subprocess.run(['dotnet', 'run', '-c', 'Release', '--project', os.path.join(RAIZ, 'ferramentas', 's20_mumain'),
                        '--', S20, S20CONV], check=True,
                       env=dict(os.environ, PATH=os.path.expanduser('~/.dotnet') + ':' + os.environ['PATH']))
    shutil.copytree(S20CONV, os.path.join(SAIDA, 'Data'), dirs_exist_ok=True)
    luzes = {}
    for para, de in MAPAS_S20.items():
        mundo = os.path.join(SAIDA, 'Data', 'World%d' % para)
        objeto = os.path.join(SAIDA, 'Data', 'Object%d' % para)
        # texturas dos modelos e dos tiles (o MuMain pede TileGrass01.jpg e acha o .OZJ)
        for pasta_s20, destino in (('Object%d' % de, objeto), ('World%d' % de, mundo)):
            for nome in os.listdir(os.path.join(S20, pasta_s20)):
                if nome.upper().endswith(('.OZJ', '.OZT')):
                    shutil.copy(os.path.join(S20, pasta_s20, nome), os.path.join(destino, nome))
        # altura: 8 bits (x 1,5) como no S6; a do Crimson e 24 bits (R + 256 G - 500, a conta do S20) e vira 8 bits
        alt = ler_ozb(os.path.join(S20, 'World%d' % de, 'TerrainHeight.OZB'))
        if struct.unpack_from('<H', alt, 28)[0] == 8:
            open(os.path.join(mundo, 'TerrainHeight.OZB'), 'wb').write(b'BM8\x04' + alt)
        else:
            off = struct.unpack_from('<I', alt, 10)[0]
            bgr = np.frombuffer(alt[off:off + 256 * 256 * 3], np.uint8).reshape(-1, 3).astype(np.float32)
            byte = np.clip(np.rint((bgr[:, 2] + 256 * bgr[:, 1] - 500) / 1.5), 0, 255).astype(np.uint8)
            modelo = open(os.path.join(CLIENTE, 'World2', 'TerrainHeight.OZB'), 'rb').read()
            open(os.path.join(mundo, 'TerrainHeight.OZB'), 'wb').write(modelo[:4 + 1080] + byte.tobytes())
        # Tab: a imagem 512 do Godot em 1024 (o tamanho do S6); as marcas (portais e NPCs do mapa velho) saem
        img = Image.open(os.path.join(RAIZ, 'ferramentas', MINIMAPA_S20[para])).convert('RGBA')
        gravar_ozt(os.path.join(mundo, 'mini_map.OZT'), img.resize((1024, 1024), Image.LANCZOS))
        for marcas in sorted(glob.glob(os.path.join(CLIENTE, 'Local', '*', 'Minimap', 'Minimap_World%d_*.bmd' % para))):
            destino = os.path.join(SAIDA, 'Data', os.path.relpath(marcas, CLIENTE))
            os.makedirs(os.path.dirname(destino), exist_ok=True)
            open(destino, 'wb').write(minimapa_sem_marcas(open(marcas, 'rb').read()))
        # luz: o BMP do S20 tem a mesma orientacao do OZJ do S6 (Lorencia conferida nas duas)
        luzes['World%d' % para] = Image.open(io.BytesIO(ler_ozb(os.path.join(S20, 'World%d' % de, 'TerrainLight.OZB'))))
    return luzes


# chave do MapFileDecrypt do MuMain (a mesma do s20_mumain/Program.cs)
CHAVE_MAPA = (0xD1, 0x73, 0x52, 0xF6, 0xD2, 0x9A, 0xCB, 0x27, 0x3E, 0xAF, 0x59, 0x31, 0x37, 0xB3, 0xE7, 0xA2)
# tipos do .obj do Dungeon com codigo que so roda no WD_1DUNGEON (ZzzObject.cpp): 52 solta pedra e se esconde,
# 60 cadeira escondida, 39/40/51 armadilhas. No World91 apareceriam crus, entao saem.
SO_NO_DUNGEON = {39, 40, 51, 52, 60}


def decifrar_mapa(dados):
    claro, chave = bytearray(len(dados)), 0x5E
    for i, c in enumerate(dados):
        claro[i] = ((c ^ CHAVE_MAPA[i % 16]) - chave) & 0xFF
        chave = (c + 0x3D) & 0xFF
    return bytes(claro)


def cifrar_mapa(claro):
    cifrado, chave = bytearray(len(claro)), 0x5E
    for i, c in enumerate(claro):
        cifrado[i] = ((c + chave) & 0xFF) ^ CHAVE_MAPA[i % 16]
        chave = (cifrado[i] + 0x3D) & 0xFF
    return bytes(cifrado)


def dungeon_etapas(piso_de):
    """Dungeon original do S6 (World2 do cliente) como World91: o mapa 90 da Dungeon das 3 etapas."""
    de, para = os.path.join(CLIENTE, 'World2'), os.path.join(SAIDA, 'Data', 'World91')
    os.makedirs(para, exist_ok=True)
    for nome in os.listdir(de):
        if nome.upper().endswith(('.OZJ', '.OZT', '.OZB')) and nome != 'TerrainLight.OZJ':
            shutil.copy(os.path.join(de, nome), os.path.join(para, nome))
    mapa = bytearray(decifrar_mapa(open(os.path.join(de, 'EncTerrain2.map'), 'rb').read()))
    assert mapa[1] == 2, 'numero do mapa no EncTerrain2.map'
    mapa[1] = 91
    open(os.path.join(para, 'EncTerrain91.map'), 'wb').write(cifrar_mapa(bytes(mapa)))
    # .att: cifra do mapa por fora e BUX por dentro; o MuMain tambem confere o numero do mundo no byte 1
    bux = lambda d: bytes(c ^ (0xFC, 0xCF, 0xAB)[i % 3] for i, c in enumerate(d))
    att = bytearray(bux(decifrar_mapa(open(os.path.join(de, 'EncTerrain2.att'), 'rb').read())))
    assert att[0] == 0 and att[1] == 2 and att[2] == 255 and att[3] == 255, ('att do Dungeon', bytes(att[:4]))
    att[1] = 91
    open(os.path.join(para, 'EncTerrain91.att'), 'wb').write(cifrar_mapa(bux(bytes(att))))
    obj = decifrar_mapa(open(os.path.join(de, 'EncTerrain2.obj'), 'rb').read())
    versao, total = obj[0], struct.unpack_from('<h', obj, 2)[0]
    assert versao == 0 and len(obj) >= 4 + total * 30, ('obj do Dungeon', versao, total, len(obj))
    ficam = [obj[4 + i * 30:4 + (i + 1) * 30] for i in range(total)]
    ficam = [o for o in ficam if struct.unpack_from('<h', o, 0)[0] not in SO_NO_DUNGEON]
    novo = bytes((0, 91)) + struct.pack('<h', len(ficam)) + b''.join(ficam)
    open(os.path.join(para, 'EncTerrain91.obj'), 'wb').write(cifrar_mapa(novo))
    shutil.copytree(os.path.join(CLIENTE, 'Object2'), os.path.join(SAIDA, 'Data', 'Object91'), dirs_exist_ok=True)
    l = np.asarray(ler_ozj(os.path.join(de, 'TerrainLight.OZJ')), dtype=np.float32) / 255.0
    p = piso_de(91)
    gravar_ozj(os.path.join(para, 'TerrainLight.OZJ'),
               Image.fromarray(np.clip((p + (1.0 - p) * l) * 255.0 + 0.5, 0, 255).astype(np.uint8)))
    return 'Dungeon das 3 etapas: World2 do S6 em World91 (%d de %d objetos)' % (len(ficam), total)


# Modelos do estudo (rodada 20 do MuMain): os GLB do cliente Godot (godot/dados/boss) no jeito que o MuMain le
# (docs/glb-models.md do MuToDog, conversor em glb_mumain.py), nos slots MONSTER_MODEL_ESTUDO_01..20 (217..236).
# [slot, numero, glb, altura em m, giro, kind, nome (en, pt), lado da textura]
MODELOS_ESTUDO = [
    (1, 900, 'sephora', 7.2, 0, 'monster', ('S\u00e9phora', 'S\u00e9phora'), 1024),
    (2, 905, 'zoak', 2.0, -18, 'npc', ('Zoak', 'Zoak'), 1024),
    (3, 910, 'goblin_verde', 1.6, 0, 'monster', ('Green Goblin', 'Goblin Verde'), 512),
    (4, 911, 'goblin_azul', 1.6, 0, 'monster', ('Blue Goblin', 'Goblin Azul'), 512),
    (5, 912, 'goblin_vermelho', 1.6, 0, 'monster', ('Red Goblin', 'Goblin Vermelho'), 512),
    (6, 914, 'dg_s1a', 2.8, 0, 'monster', ('Ciclope Carniceiro',) * 2, 512),
    (7, 915, 'dg_s1b', 2.6, 0, 'monster', ('Senhor dos Fantasmas',) * 2, 512),
    (8, 916, 'dg_b1b', 2.4, 0, 'monster', ('Rainha Larva',) * 2, 512),
    (9, 917, 'dg_s2a', 1.9, 0, 'monster', ('Matriarca Aranha Infernal',) * 2, 512),
    (10, 918, 'dg_s2b', 2.2, 0, 'monster', ('C\u00e3o Infernal Alfa',) * 2, 512),
    (11, 919, 'dg_b2b', 3.2, 0, 'monster', ('Lorde Arqueiro de Osso',) * 2, 512),
    (12, 920, 'dg_s3a', 2.9, 0, 'monster', ('Arconte Lich do Trov\u00e3o',) * 2, 512),
    (13, 921, 'dg_s3b', 3.1, 0, 'monster', ('Behemoth Touro Venenoso',) * 2, 512),
    (14, 922, 'dg_s3c', 2.9, 0, 'monster', ('Comandante Cavaleiro Sombrio',) * 2, 512),
    (15, 923, 'dg_b3b', 4.0, 0, 'monster', ('Rainha G\u00f3rgona do Abismo',) * 2, 512),
    (16, 913, 'dg_pb', 2.6, 0, 'npc', ('Guardi\u00e3o da Dungeon',) * 2, 512),
    (17, 924, 'dg_d1', 2.8, 0, 'monster', ('Training Dummy', 'Boneco de Treino'), 512),
]
# acao do MU (0 parado, 1 parado 2, 2 andar, 3 ataque 1, 4 ataque 2, 5 choque, 6 morte): clip do GLB
ACOES_SEPHORA = {0: 'parada', 1: 'parada', 2: 'furia', 3: 'ataque', 4: 'magia', 5: 'parada', 6: 'morte'}
ACOES_MESHY = {0: 'parado', 1: 'parado', 2: 'anda', 3: 'ataque', 4: 'ataque', 5: 'parado', 6: 'morre'}


def modelos_estudo():
    from glb_mumain import converter
    pasta = os.path.join(SAIDA, 'Data', 'Monster')
    os.makedirs(pasta, exist_ok=True)
    models = json.load(open(os.path.join(CLIENTE, 'Monsters', 'Models.json')))
    files = {'formatVersion': 1, 'models': []}
    mons = json.load(open(os.path.join(CLIENTE, 'Monsters', 'Monsters.json')))
    for slot, num, nome, alt, giro, kind, (en, pt), lado in MODELOS_ESTUDO:
        origem = os.path.join(GODOT, 'dados', 'boss', nome + '.glb')
        if nome == 'sephora':
            acoes, dur = ACOES_SEPHORA, {3: 1.5, 4: 2.0, 5: 0.6}
        elif nome == 'zoak':
            acoes, dur = {a: 'parado' for a in range(7)}, {}
        elif nome in ('dg_pb', 'dg_d1'):
            acoes, dur = {}, {}   # parados (o vortice do portal e o balanco do boneco sao codigo no Godot)
        else:
            acoes, dur = ACOES_MESHY, {3: 1.4, 4: 1.4, 5: 0.6}
        arquivo = 'estudo_%s' % nome
        converter(origem, os.path.join(pasta, arquivo + '.glb'), os.path.join(pasta, arquivo + '.bmd'),
                  alt, giro, acoes, dur, lado=lado)
        models['models'].append({'slot': 'MONSTER_MODEL_ESTUDO_%02d' % slot, 'file': 'Data/Monster/%s.bmd' % arquivo,
                                 'textureFolders': ['Monster']})
        files['models'].append({'model': 'MODEL_ESTUDO_%02d' % slot, 'file': 'Monster/%s.glb' % arquivo,
                                'actions': {str(a): {'clip': c} for a, c in acoes.items()}})
        mons['monsters'] = [e for e in mons['monsters'] if not any(n.get('number') == num for n in e.get('numbers', []))]
        mons['monsters'].append({'name': {'en': en, 'es': en, 'pt': pt}, 'kind': kind,
                                 'model': 'MONSTER_MODEL_ESTUDO_%02d' % slot, 'scale': 1.0, 'numbers': [{'number': num}]})
    gravar_json(os.path.join(SAIDA, 'Data', 'Monsters', 'Models.json'), models)
    gravar_json(os.path.join(SAIDA, 'Data', 'Models', 'ModelFiles.json'), files)
    gravar_json(os.path.join(SAIDA, 'Data', 'Monsters', 'Monsters.json'), mons)
    mb = sum(os.path.getsize(f) for f in glob.glob(os.path.join(pasta, 'estudo_*'))) / 1e6
    return 'modelos do estudo: %d nos slots ESTUDO (%.1f MB)' % (len(MODELOS_ESTUDO), mb)


def texturas_golpe():
    """As marcas do golpe da Sephora (UI/Estudo/GolpeBoss.cpp): disco e anel brancos no preto (o jogo pinta de
    vermelho ou azul e soma no chao)."""
    n = 256
    y, x = np.mgrid[0:n, 0:n]
    r = np.hypot(x - (n - 1) / 2, y - (n - 1) / 2) / (n / 2)
    borda = np.clip(1 - np.abs(r - 0.94) / 0.06, 0, 1)
    disco = np.where(r < 1, np.maximum(0.4, borda), 0)
    dentro = 0.32
    borda_in = np.clip(1 - np.abs(r - dentro - 0.03) / 0.05, 0, 1)
    anel = np.where((r > dentro) & (r < 1), np.maximum(0.4, np.maximum(borda, borda_in)), 0)
    pasta = os.path.join(SAIDA, 'Data', 'Effect')
    os.makedirs(pasta, exist_ok=True)
    for nome, a in (('disco', disco), ('anel', anel)):
        v = (np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)
        gravar_ozt(os.path.join(pasta, 'estudo_golpe_%s.OZT' % nome), Image.fromarray(np.dstack([v, v, v, v]), 'RGBA'))
    return 'golpe da Sephora: Effect/estudo_golpe_disco.OZT e estudo_golpe_anel.OZT'


BUX = bytes([0xFC, 0xCF, 0xAB])
# lista do Move (M) do MuMain: o OpenMU do estudo nao manda a lista dele (WarpListExtended), entao vale a do
# movereq_<lingua>.bmd. Dungeon 2 e 3 sairam da lista do servidor (os mapas viraram a Dungeon das 3 etapas, so pelo
# Guardiao); o 8 e o Deep Dungeon e o 23 o Crimson Icarus (24/11/2026, "na lista de mapas tem as 3 dungeons ainda").
MOVE_FORA = {9, 10}
MOVE_NOME = {8: 'Deep Dungeon', 23: 'Crimson Icarus'}


def lista_move():
    feitos = 0
    for f in sorted(glob.glob(os.path.join(CLIENTE, 'Local', '*', '[Mm]ove[Rr]eq_*.bmd'))):
        d = open(f, 'rb').read()
        n = struct.unpack('<i', d[:4])[0]
        bux = lambda b: bytes(x ^ BUX[i % 3] for i, x in enumerate(b))
        regs = []
        for i in range(n):
            r = bytearray(bux(d[4 + 84 * i:4 + 84 * (i + 1)]))
            idx = struct.unpack('<i', r[:4])[0]
            if idx in MOVE_FORA:
                continue
            if idx in MOVE_NOME:
                r[4:68] = MOVE_NOME[idx].encode().ljust(32, b'\0') * 2
            regs.append(bux(bytes(r)))
        destino = os.path.join(SAIDA, os.path.relpath(f, os.path.dirname(CLIENTE)))
        os.makedirs(os.path.dirname(destino), exist_ok=True)
        open(destino, 'wb').write(struct.pack('<i', len(regs)) + b''.join(regs) + d[4 + 84 * n:])
        feitos += 1
    return 'lista do Move: %d linguas sem Dungeon 2 e 3, Deep Dungeon e Crimson Icarus' % feitos


def main():
    if os.path.isdir(SAIDA):
        shutil.rmtree(SAIDA)
    piso_de = pisos()
    feitos = []
    luzes_s20 = mapas_s20()
    feitos.append('mapas do S20: ' + ', '.join('World%d no World%d' % (de, para) for para, de in MAPAS_S20.items()))
    feitos.append(dungeon_etapas(piso_de))
    for pasta in sorted(os.listdir(CLIENTE)):
        m = re.fullmatch(r'world(\d+)', pasta, re.I)
        luz = os.path.join(CLIENTE, pasta, 'TerrainLight.OZJ')
        if not m or not os.path.isfile(luz):
            continue
        n = int(m.group(1))
        p = piso_de(n)
        base = luzes_s20[pasta].convert('RGB') if pasta in luzes_s20 else ler_ozj(luz)
        l = np.asarray(base, dtype=np.float32) / 255.0
        novo = p + (1.0 - p) * l
        gravar_ozj(os.path.join(SAIDA, 'Data', pasta, 'TerrainLight.OZJ'),
                   Image.fromarray(np.clip(novo * 255.0 + 0.5, 0, 255).astype(np.uint8)))
        feitos.append('%d:%s' % (n, ','.join('%.2f' % x for x in p)))

    # chao claro da Lorencia: godot/dados/mundo1/dream/tiles/<N>.png (2 = TileGround01, 3 = 02, 4 = 03)
    for n, nome in ((2, 'TileGround01'), (3, 'TileGround02'), (4, 'TileGround03')):
        img = Image.open(os.path.join(GODOT, 'dados', 'mundo1', 'dream', 'tiles', '%d.png' % n)).convert('RGB')
        orig = ler_ozj(os.path.join(CLIENTE, 'World1', nome + '.OZJ')).size[0]
        escala = img.size[0] // orig
        assert escala in (2, 4) and img.size == (orig * escala, orig * escala), (nome, img.size, orig)
        gravar_ozj(os.path.join(SAIDA, 'Data', 'World1', nome + '.OZJ'), img, escala)
        feitos.append('%s %dx (%d px)' % (nome, escala, img.size[0]))

    # Enhanced claro: o Look.json oficial escurece a luz pintada (mood.base 0,6) pra realcar tocha e skill; o MuDream
    # e dia claro com sombra azulada. Sobe a luz e esfria a sombra, o resto (bloom, sol, nuvens) fica como veio.
    look = json.load(open(os.path.join(CLIENTE, 'Render', 'Look.json')))
    look['default'].update(LOOK)
    caminho = os.path.join(SAIDA, 'Data', 'Render', 'Look.json')
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    json.dump(look, open(caminho, 'w'), indent=2)
    feitos.append('Look.json: ' + ', '.join('%s %g' % kv for kv in LOOK.items()))

    # instalacao nova ja nasce no Enhanced (quem ja tem config.ini liga em Options > Graphics > Enhanced graphics)
    modelo = open(os.path.join(CLIENTE, '..', 'config.ini.template')).read()
    # e no tema Obsidiana e prata (rodada 4 do MuMain; quem ja tem config.ini troca em Option > Interface > UI Theme)
    modelo = re.sub(r'(?m)^RmlTheme=.*$', 'RmlTheme=obsidiana', modelo)
    open(os.path.join(SAIDA, 'config.ini.template'), 'w').write(re.sub(r'(?m)^Look=.*$', 'Look=Enhanced', modelo))

    feitos.append(modelos_estudo())
    feitos.append(texturas_golpe())

    estudo(os.path.join(SAIDA, 'Data', 'Interface', 'RmlUi', 'themes', 'obsidiana', 'estudo'))
    feitos.append('tema obsidiana: %d pecas do estudo (slots e zen)' % len(ESTUDO))

    feitos.append(itens_casa())
    feitos.append(brincos())
    feitos.append(lista_move())

    print('camada dream em %s:' % os.path.relpath(SAIDA, RAIZ))
    print('  ' + '\n  '.join(feitos))


if __import__('sys').argv[1:] == ['--so-move']:   # so a lista do Move, sem refazer a camada
    print(lista_move())
else:
    main()
