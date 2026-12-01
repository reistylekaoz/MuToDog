#!/usr/bin/env python3
"""Joia nova no formato da Cintilante: troca a cor da pedra na textura do GLB (as garras de prata, sem cor, ficam).
Gira o matiz dos pixels com cor (saturacao > LIMIAR) pro matiz pedido; o brilho e o desenho ficam iguais.
Uso: python3 ferramentas/joias/recolorir.py <nome> <matiz 0-360> [saturacao x] [brilho x]
     ex.: recolorir.py sorte 215 (azul), recolorir.py habilidade 50 (amarelo), recolorir.py excelente 130 (verde),
     recolorir.py corrompida 262 1.2 0.6 (roxo escuro: o brilho x escurece so a pedra)
Sai 3d/<nome>-256.glb e 3d/<nome>-textura.png (pra conferir). Depois: linha em JOIAS do instalar_cliente.py.
"""
import io
import json
import os
import struct
import sys

import numpy as np
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
LIMIAR = 0.18


def recolorir(img, matiz, sat_x, brilho_x=1.0):
    hsv = np.array(img.convert("RGB").convert("HSV")).astype(np.float32)
    s = hsv[..., 1] / 255
    peso = np.clip((s - LIMIAR) / 0.15, 0, 1)   # borda suave entre prata e pedra
    novo = hsv.copy()
    novo[..., 0] = matiz / 360 * 255
    novo[..., 1] = np.clip(hsv[..., 1] * sat_x, 0, 255)
    novo[..., 2] = np.clip(hsv[..., 2] * brilho_x, 0, 255)
    out = hsv * (1 - peso[..., None]) + novo * peso[..., None]
    # o matiz nao se mistura em linha reta: onde o peso e parcial, fica o matiz novo com a saturacao misturada
    out[..., 0] = np.where(peso > 0, novo[..., 0], hsv[..., 0])
    return Image.frombytes("HSV", img.size, out.astype(np.uint8).tobytes()).convert("RGB")


def main():
    nome, matiz = sys.argv[1], float(sys.argv[2])
    sat_x = float(sys.argv[3]) if len(sys.argv) > 3 else 1.0
    brilho_x = float(sys.argv[4]) if len(sys.argv) > 4 else 1.0
    b = open(os.path.join(AQUI, "3d", "cintilante-256.glb"), "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n])
    binc = b[20 + n + 8:]
    vistas = j["bufferViews"]
    cor = j["images"][j["textures"][j["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]]["bufferView"]
    pedacos = []
    for i, v in enumerate(vistas):
        dado = binc[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]
        if i == cor:
            img = recolorir(Image.open(io.BytesIO(dado)), matiz, sat_x, brilho_x)
            img.save(os.path.join(AQUI, "3d", nome + "-textura.png"))
            f = io.BytesIO()
            img.save(f, "JPEG", quality=92)
            dado = f.getvalue()
        pedacos.append(dado)
    novo = b""
    for v, dado in zip(vistas, pedacos):
        novo += b"\0" * ((4 - len(novo) % 4) % 4)
        v["byteOffset"] = len(novo)
        v["byteLength"] = len(dado)
        novo += dado
    novo += b"\0" * ((4 - len(novo) % 4) % 4)
    j["buffers"][0]["byteLength"] = len(novo)
    t = json.dumps(j, separators=(",", ":")).encode()
    t += b" " * ((4 - len(t) % 4) % 4)
    out = (b"glTF" + struct.pack("<II", 2, 12 + 8 + len(t) + 8 + len(novo)) + struct.pack("<I", len(t)) + b"JSON" + t
           + struct.pack("<I", len(novo)) + b"BIN\0" + novo)
    open(os.path.join(AQUI, "3d", nome + "-256.glb"), "wb").write(out)
    print(nome, "matiz", matiz, "sat x", sat_x, "brilho x", brilho_x, len(out), "bytes")


main()
