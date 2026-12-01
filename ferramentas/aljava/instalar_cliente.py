#!/usr/bin/env python3
"""Poe a aljava T5 (4,30 Quiver T5) nos dados do cliente (godot/dados e fora do git: rode de novo depois do conversor,
do exportar_dados.py e, por ultimo, testes/icones.sh pro atlas da mochila).
Modelo: proposta 4 Espirito do vento (meshy_3d.py -> 3d/vento.glb, ~4.000 triangulos, como as joias da casa), textura
reduzida pra 256 (a das joias); o vento verde e efeito no jogo (Boneco._vento_aljava), nao geometria.
Tamanho e giro: os das Arrows (4,15), nas costas como elas (Boneco._municao). Sem o 3d/vento.glb, usa as Arrows.
Uso: python3 ferramentas/aljava/instalar_cliente.py
"""
import io
import json
import os
import struct

from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
D = os.path.join(AQUI, "..", "..", "godot", "dados")
CHAVE, NOME, MODELO, BASE = "4,30", "Quiver T5", "aljava_vento", "4,15"
ESCALA = 45.0   # o Meshy entrega ~1,9 de altura: ~0,85 m nas costas, um pouco maior que as Arrows
TEX = 256


def glb_pronto(src, matriz):
    b = open(src, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n])
    binc = b[20 + n + 8:]
    j["nodes"][0]["matrix"] = matriz
    # textura menor: refaz o buffer com a imagem nova no lugar e os bufferViews deslocados
    views = j["bufferViews"]
    imgs = {im["bufferView"] for im in j.get("images", [])}
    novo, pos = bytearray(), []
    for i, v in enumerate(views):
        dado = binc[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]
        if i in imgs:
            im = Image.open(io.BytesIO(dado)).convert("RGB").resize((TEX, TEX), Image.LANCZOS)
            s = io.BytesIO()
            im.save(s, "JPEG", quality=90)
            dado = s.getvalue()
        while len(novo) % 4:
            novo.append(0)
        v["byteOffset"] = len(novo)
        v["byteLength"] = len(dado)
        novo += dado
    while len(novo) % 4:
        novo.append(0)
    j["buffers"][0]["byteLength"] = len(novo)
    t = json.dumps(j, separators=(",", ":")).encode()
    t += b" " * ((4 - len(t) % 4) % 4)
    out = b"glTF" + struct.pack("<II", 2, 12 + 8 + len(t) + 8 + len(novo))
    out += struct.pack("<I", len(t)) + b"JSON" + t + struct.pack("<I", len(novo)) + b"BIN\x00" + bytes(novo)
    return out


def json_mexe(arq, f, **dump):
    d = json.load(open(arq))
    f(d)
    json.dump(d, open(arq, "w"), **dump)


src = os.path.join(AQUI, "3d", "vento.glb")
modelos = json.load(open(os.path.join(D, "modelos", "modelos.json")))
if os.path.exists(src):
    s = ESCALA
    dado = glb_pronto(src, [s, 0, 0, 0, 0, s, 0, 0, 0, 0, s, 0, 0, 0, 0, 1])
    for pasta in ("itens", "modelos"):
        open(os.path.join(D, pasta, MODELO + ".glb"), "wb").write(dado)
    entrada = [MODELO] + modelos[BASE][1:]
    print("modelo", MODELO, len(dado), "bytes")
else:
    MODELO, entrada = modelos[BASE][0], modelos[BASE]
    print("sem 3d/vento.glb: modelo das Arrows")
json_mexe(os.path.join(D, "itens.json"), lambda d: d.__setitem__(CHAVE, NOME), ensure_ascii=False, separators=(",", ":"), sort_keys=True)
# slots 0 ou 1 (o 2o slot de arma, do lado oposto do arco ou da crossbow), como no servidor (aljava_openmu.py)
json_mexe(os.path.join(D, "itens_info.json"), lambda d: d.__setitem__(CHAVE, d[BASE][:2] + [[0, 1]] + d[BASE][3:]),
          separators=(",", ":"), sort_keys=True)
json_mexe(os.path.join(D, "itens", "modelos.json"), lambda d: d.__setitem__(CHAVE, MODELO), separators=(",", ":"))
json_mexe(os.path.join(D, "modelos", "modelos.json"), lambda d: d.__setitem__(CHAVE, entrada), separators=(", ", ": "))
json_mexe(os.path.join(D, "icones.json"), lambda d: d.__setitem__(CHAVE, d.get(CHAVE, d[BASE])), separators=(",", ":"))
print("aljava", CHAVE, NOME, "; falta o atlas: testes/icones.sh")
