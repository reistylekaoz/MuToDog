#!/usr/bin/env python3
"""Modelo proprio dos brincos (24/11, o Murilo: "Os brincos estao sem modelo proprio no jogo"). Ate aqui o Rage
Earring usava o pendente do S6 (so_neck / Necklace01 e Necklace02).
O Meshy (meshy_texto.py brinco, 30 creditos) entregou o par num modelo so (3d/brinco.glb): a metade da esquerda vira o
Rage Earring (Left, 12,449) e a da direita o (Right, 12,457), cada uma centrada e com as texturas em 256 (JPEG, como
as joias da casa): 3d/brinco_esq-256.glb e 3d/brinco_dir-256.glb.
Depois poe no Godot como o instalar_cliente.py (dados/itens Y pra cima pro icone, dados/modelos Z pra cima pro jogo,
modelos.json dos dois); o MuMain pega pelo mumain_dream.py (brincos(), BMD v10 pelo glb_para_bmd).
Uso: python3 ferramentas/joias/brincos.py   depois testes/icones.sh (atlas da mochila)
"""
import io
import json
import os
import shutil
import sys

import numpy as np
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, ".."))
from glb_mumain import Glb

D = os.path.join(AQUI, "..", "..", "godot", "dados")
WEB = os.path.join(AQUI, "..", "..", "godot", "build", "web", "modelos")
BRINCOS = [("12,449", "brinco_esq", True), ("12,457", "brinco_dir", False)]   # chave, modelo, metade da esquerda
ESCALA = 13.0   # ~25 de altura no MU (as joias da casa, 12, tem ~20 de largura)
LADO = 256


def metade(esquerda, saida):
    g = Glb(os.path.join(AQUI, "3d", "brinco.glb"))
    p = g.j["meshes"][0]["primitives"][0]
    pos, nor, uv = (g.ler(p["attributes"][k]) for k in ("POSITION", "NORMAL", "TEXCOORD_0"))
    tri = g.ler(p["indices"]).ravel().astype(np.int64).reshape(-1, 3)
    meio = (pos[:, 0].min() + pos[:, 0].max()) / 2
    cx = pos[tri, 0].mean(1)
    tri = tri[cx < meio] if esquerda else tri[cx >= meio]
    usados = np.unique(tri)
    novo = np.full(len(pos), -1)
    novo[usados] = np.arange(len(usados))
    pos, nor, uv, tri = pos[usados], nor[usados], uv[usados], novo[tri]
    pos = pos - [(pos[:, 0].min() + pos[:, 0].max()) / 2, (pos[:, 1].min() + pos[:, 1].max()) / 2,
                 (pos[:, 2].min() + pos[:, 2].max()) / 2]
    pos = pos / (pos[:, 1].max() - pos[:, 1].min()) * 1.2   # altura 1,2 (a joia da casa tem ~1,2 de altura)
    for k, arr, tipo in (("POSITION", pos, "VEC3"), ("NORMAL", nor, "VEC3"), ("TEXCOORD_0", uv, "VEC2")):
        p["attributes"][k] = g.novo(arr, tipo, 5126, 34962)
    p["indices"] = g.novo(tri.ravel().astype(np.uint32), "SCALAR", 5125, 34963)
    for im in g.j["images"]:
        dados = g.views[im["bufferView"]]
        img = Image.open(io.BytesIO(dados)).convert("RGB").resize((LADO, LADO), Image.LANCZOS)
        out = io.BytesIO()
        img.save(out, "JPEG", quality=90)
        g.j["bufferViews"].append({"buffer": 0, "byteLength": len(out.getvalue())})
        g.views.append(out.getvalue())
        im["bufferView"] = len(g.views) - 1
        im["mimeType"] = "image/jpeg"
    # so os accessors que a malha usa (os do par inteiro ficariam no arquivo)
    usados = sorted(set(p["attributes"].values()) | {p["indices"]})
    g.j["accessors"] = [g.j["accessors"][k] for k in usados]
    p["attributes"] = {k: usados.index(v) for k, v in p["attributes"].items()}
    p["indices"] = usados.index(p["indices"])
    g.gravar(saida)
    return len(tri), float(-pos[:, 1].min())


def com_matriz(src, dst, matriz):
    g = Glb(src)
    g.j["nodes"][0]["matrix"] = matriz
    g.gravar(dst)


def json_mexe(arq, f, **dump):
    d = json.load(open(arq))
    f(d)
    json.dump(d, open(arq, "w"), **dump)


if __name__ == "__main__":
    for chave, modelo, esquerda in BRINCOS:
        src = os.path.join(AQUI, "3d", modelo + "-256.glb")
        ntri, base = metade(esquerda, src)
        s = ESCALA
        com_matriz(src, os.path.join(D, "itens", modelo + ".glb"), [s, 0, 0, 0, 0, s, 0, 0, 0, 0, s, 0, 0, base * s, 0, 1])
        com_matriz(src, os.path.join(D, "modelos", modelo + ".glb"), [s, 0, 0, 0, 0, 0, s, 0, 0, -s, 0, 0, 0, 0, base * s, 1])
        if os.path.isdir(WEB):
            shutil.copy(os.path.join(D, "modelos", modelo + ".glb"), WEB)
        json_mexe(os.path.join(D, "itens", "modelos.json"), lambda d: d.__setitem__(chave, modelo), separators=(",", ":"))

        def troca(d):
            velho = d.get(chave) or [modelo, "outro", [0, 0, 0], 0, 0]
            d[chave] = [modelo] + velho[1:]
        json_mexe(os.path.join(D, "modelos", "modelos.json"), troca, separators=(", ", ": "))
        print("brinco", chave, modelo, ntri, "triangulos", os.path.getsize(src) // 1024, "KB")
    print("feito; falta o atlas: testes/icones.sh")
