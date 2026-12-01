"""Zoak (NPC das main quests, 11/11): junta o parado e a conversa do Meshy (mesma malha e esqueleto) num GLB so,
com a textura em 1024 (JPEG) pra caber no index.pck, e grava godot/dados/boss/zoak.glb.
Na conversa o quadril anda ~20 cm de lado: fica travado no x/z do parado (quem anda e o servidor, e o Zoak nao anda).
Uso: python3 ferramentas/npc_quest/zoak_juntar.py"""
import io, os, sys
import numpy as np
from PIL import Image
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, "..", "sephora"))
import glb

j, b = glb.ler(os.path.join(AQUI, "sabio_parado.glb"))
nomes = [n.get("name") for n in j["nodes"]]


def anexar(arr, tipo):
    global b
    o = len(b) + (-len(b) % 4)
    b += b"\0" * (o - len(b))
    d = np.ascontiguousarray(arr.astype(np.float32)).tobytes()
    b += d
    j["bufferViews"].append({"buffer": 0, "byteOffset": o, "byteLength": len(d)})
    a = {"bufferView": len(j["bufferViews"]) - 1, "componentType": 5126, "count": len(arr), "type": tipo}
    if tipo == "SCALAR":
        a["min"], a["max"] = [float(arr.min())], [float(arr.max())]
    j["accessors"].append(a)
    return len(j["accessors"]) - 1


hips0 = None
novas = []
for arq, nome in (("sabio_parado.glb", "parado"), ("sabio_conversa.glb", "conversa")):
    js, bs = glb.ler(os.path.join(AQUI, arq))
    an = js["animations"][0]
    smp, ch = [], []
    for c in an["channels"]:
        s = an["samplers"][c["sampler"]]
        ti = glb.acc(js, bs, s["input"]).ravel()
        vo = glb.acc(js, bs, s["output"])
        no = js["nodes"][c["target"]["node"]].get("name")
        if no == "Hips" and c["target"]["path"] == "translation":
            if hips0 is None:
                hips0 = vo[0].copy()
            vo[:, 0], vo[:, 2] = hips0[0], hips0[2]
        smp.append({"input": anexar(ti, "SCALAR"), "output": anexar(vo, js["accessors"][s["output"]]["type"]),
                    "interpolation": s.get("interpolation", "LINEAR")})
        ch.append({"sampler": len(smp) - 1, "target": {"node": nomes.index(no), "path": c["target"]["path"]}})
    novas.append({"name": nome, "samplers": smp, "channels": ch})
    print(nome, len(ch), "canais", round(float(ti.max()), 2), "s")
j["animations"] = novas
b = glb.compactar(j, b)
for im in j["images"]:
    bv = im["bufferView"]
    o = j["bufferViews"][bv].get("byteOffset", 0)
    img = Image.open(io.BytesIO(bytes(b[o:o + j["bufferViews"][bv]["byteLength"]]))).convert("RGB")
    out = io.BytesIO()
    img.resize((1024, 1024), Image.LANCZOS).save(out, "JPEG", quality=88)
    b = glb.trocar_bv(j, b, bv, bytearray(out.getvalue()))
    im["mimeType"] = "image/jpeg"
saida = os.path.join(AQUI, "..", "..", "godot", "dados", "boss", "zoak.glb")
glb.escrever(saida, j, b)
print("zoak.glb", os.path.getsize(saida))
