"""Dungeon das 3 etapas (15/11): junta o 3D do Meshy (3d/<id>*.glb, meshy_3d.py) num GLB por monstro em
godot/dados/boss/dg_<id>.glb, com a textura em 256 px (JPEG), na faixa dos monstros originais do Deep Dungeon
(texturas de 16 a 256 px). Humanoides com esqueleto: parado, anda, ataque e morre (quadril travado no x/z do parado,
quem anda e o servidor), como os goblins. Sem esqueleto: so a malha (o cliente anima por codigo).
Grava 3d/medidas.json (triangulos, textura e tamanho de cada um) pro painel. Uso: python3 juntar.py [ids...]"""
import io, json, os, sys
import numpy as np
from PIL import Image, ImageEnhance, ImageFilter, ImageOps
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, "..", "sephora"))
import glb
from meshy_3d import MODELOS

D = os.path.join(AQUI, os.environ.get("MESHY_SAIDA", "3d3"))   # rodada 3 (15/11); a 2 em 3d2/, a 1 em 3d/
ACOES = {"parado": "parado", "andar": "anda", "atacar": "ataque", "morrer": "morre"}
TEX = int(os.environ.get("TEX", 1024))   # rodada 3: 1024 (rodada 2: 512, rodada 1: 256)


def juntar(i):
    rig = os.path.exists(os.path.join(D, f"{i}_parado.glb"))
    j, b = glb.ler(os.path.join(D, f"{i}_parado.glb" if rig else f"{i}.glb"))
    if rig:
        nomes = [n.get("name") for n in j["nodes"]]

        def anexar(arr, tipo):
            nonlocal b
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
        for nome, anim in ACOES.items():
            arq = os.path.join(D, f"{i}_{nome}.glb")
            if not os.path.exists(arq):
                continue
            js, bs = glb.ler(arq)
            an = js["animations"][0]
            smp, ch = [], []
            for c in an["channels"]:
                s = an["samplers"][c["sampler"]]
                ti = glb.acc(js, bs, s["input"]).ravel()
                vo = glb.acc(js, bs, s["output"])
                no = js["nodes"][c["target"]["node"]].get("name")
                if no not in nomes:
                    continue
                if no == "Hips" and c["target"]["path"] == "translation":
                    if hips0 is None:
                        hips0 = vo[0].copy()
                    vo[:, 0], vo[:, 2] = hips0[0], hips0[2]
                smp.append({"input": anexar(ti, "SCALAR"), "output": anexar(vo, js["accessors"][s["output"]]["type"]),
                            "interpolation": s.get("interpolation", "LINEAR")})
                ch.append({"sampler": len(smp) - 1, "target": {"node": nomes.index(no), "path": c["target"]["path"]}})
            novas.append({"name": anim, "samplers": smp, "channels": ch})
        j["animations"] = novas
    b = glb.compactar(j, b)
    # PBR (rodada 3): so a cor de base ganha contraste e brilho; normal e metal/rugosidade so reduzem
    cor = {j["textures"][m["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]
           for m in j.get("materials", []) if "baseColorTexture" in m.get("pbrMetallicRoughness", {})}
    for k, im in enumerate(j["images"]):
        bv = im["bufferView"]
        o = j["bufferViews"][bv].get("byteOffset", 0)
        img = Image.open(io.BytesIO(bytes(b[o:o + j["bufferViews"][bv]["byteLength"]]))).convert("RGB")
        out = io.BytesIO()
        # a arte e escura (dungeon): estica o contraste e clareia pra ficar no brilho dos monstros originais
        img = img.resize((TEX, TEX), Image.LANCZOS)
        if k in cor:
            img = ImageEnhance.Brightness(ImageOps.autocontrast(img, cutoff=1, preserve_tone=True)).enhance(1.15)
            img = img.filter(ImageFilter.UnsharpMask(radius=1.2, percent=60, threshold=2))   # detalhe depois de reduzir
        img.save(out, "JPEG", quality=92)
        b = glb.trocar_bv(j, b, bv, bytearray(out.getvalue()))
        im["mimeType"] = "image/jpeg"
    saida = os.path.join(AQUI, "..", "..", "godot", "dados", "boss", f"dg_{i}.glb")
    glb.escrever(saida, j, b)
    tri = sum(j["accessors"][p["indices"]]["count"] // 3 for m in j["meshes"] for p in m["primitives"])
    med = {"tri": tri, "tex": TEX, "mapas": len(j["images"]), "kb": os.path.getsize(saida) // 1024, "anims": [a["name"] for a in j.get("animations", [])]}
    print(i, med)
    return med


if __name__ == "__main__":
    arq = os.path.join(D, "medidas.json")
    medidas = json.load(open(arq)) if os.path.exists(arq) else {}
    for i in sys.argv[1:] or MODELOS:
        if os.path.exists(os.path.join(D, f"{i}.glb")):
            medidas[i] = juntar(i)
    json.dump(medidas, open(arq, "w"), indent=1)
