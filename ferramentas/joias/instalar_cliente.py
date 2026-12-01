#!/usr/bin/env python3
"""Poe as joias da casa nos dados do cliente (godot/dados e fora do git: o conversor e o exportar_dados.py refazem
e apagam). Rode de novo depois deles e, por ultimo, testes/icones.sh (atlas da mochila).

Hoje: Jewel of Shimmer (Joia Cintilante, 14,151), modelo do Meshy (meshy_texto.py) em 3d/cintilante-256.glb;
Jewel of Luck (14,152, azul), Jewel of Skill (14,153, amarela), Jewel of Excellent (14,156, verde) e Jewel of
Corruption (14,157, roxo escuro) na mesma forma, cor por recolorir.py.
Joia nova no mesmo formato: outra linha em JOIAS (a cor muda na textura do GLB).
Uso: python3 ferramentas/joias/instalar_cliente.py
"""
import json
import os
import shutil
import struct

AQUI = os.path.dirname(os.path.abspath(__file__))
D = os.path.join(AQUI, "..", "..", "godot", "dados")
WEB = os.path.join(AQUI, "..", "..", "godot", "build", "web", "modelos")
# chave, nome, glb (em 3d/), copia de quem (tamanho, brilho)
JOIAS = [("14,151", "Jewel of Shimmer", "cintilante", "14,13"), ("14,152", "Jewel of Luck", "sorte", "14,13"),
         ("14,153", "Jewel of Skill", "habilidade", "14,13"), ("14,156", "Jewel of Excellent", "excelente", "14,13"),
         ("14,157", "Jewel of Corruption", "corrompida", "14,13")]
ESCALA = 12.0   # as joias do S6 tem ~20 de largura; o Meshy entrega ~1,7


def glb(src, dst, matriz):
    b = bytearray(open(src, "rb").read())
    n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n])
    j["nodes"][0]["matrix"] = matriz
    t = json.dumps(j, separators=(",", ":")).encode()
    t += b" " * ((4 - len(t) % 4) % 4)
    out = b[:12] + struct.pack("<I", len(t)) + b"JSON" + t + b[20 + n:]
    out[8:12] = struct.pack("<I", len(out))
    open(dst, "wb").write(out)


def json_mexe(arq, f, **dump):
    raw = open(arq).read()
    d = json.loads(raw)
    f(d)
    json.dump(d, open(arq, "w"), **dump)


for chave, nome, modelo, base in JOIAS:
    src = os.path.join(AQUI, "3d", modelo + "-256.glb")
    s = ESCALA
    # base do Meshy em y = -0,597: sobe pro 0. dados/itens (icone) e Y pra cima; dados/modelos (jogo) e Z pra cima, como o MU
    glb(src, os.path.join(D, "itens", modelo + ".glb"), [s, 0, 0, 0, 0, s, 0, 0, 0, 0, s, 0, 0, 0.597311 * s, 0, 1])
    glb(src, os.path.join(D, "modelos", modelo + ".glb"), [s, 0, 0, 0, 0, 0, s, 0, 0, -s, 0, 0, 0, 0, 0.597311 * s, 1])
    if os.path.isdir(WEB):
        shutil.copy(os.path.join(D, "modelos", modelo + ".glb"), WEB)
    json_mexe(os.path.join(D, "itens.json"), lambda d: d.__setitem__(chave, nome),
              ensure_ascii=False, separators=(",", ":"), sort_keys=True)
    json_mexe(os.path.join(D, "itens_info.json"), lambda d: d.__setitem__(chave, d[base]), separators=(",", ":"), sort_keys=True)
    json_mexe(os.path.join(D, "itens", "modelos.json"), lambda d: d.__setitem__(chave, modelo), separators=(",", ":"))
    json_mexe(os.path.join(D, "modelos", "modelos.json"), lambda d: d.__setitem__(chave, [modelo, "outro", [0, 0, 0], 0, 0]),
              separators=(", ", ": "))
    json_mexe(os.path.join(D, "brilho", "cores.json"), lambda d: d.__setitem__(chave, d[base]), separators=(",", ":"))
    print("joia", chave, nome)
print("feito; falta o atlas: testes/icones.sh")
