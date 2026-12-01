"""Dungeon das 3 etapas (24/11, o Murilo: "Alguns Bosses estao sem armas e com ataques genericos, como o arqueiro,
melhore essas animacoes e coloque uma arma na mao deles, algo que ja tenha no jogo").
Passo 2 (o 1 e o ataques.py): em cima de godot/dados/boss/dg_<id>.glb (copia guardada em 3d3/antes_armas/, sempre o
ponto de partida, entao rodar de novo nao acumula):
  - a acao "ataque" vira a do Meshy em 3d3/<id>_atacar2.glb (mesmo rig, casa pelo nome do osso; quadril preso no x/z
    do parado, quem anda e o servidor)
  - a arma do jogo (godot/dados/itens/<item>.glb, a mesma que o jogador usa) entra como mais um pedaco da malha, presa
    100 % no osso da mao: o Godot e o MuMain (glb_mumain.py pelo mumain_dream.py) levam junto sem codigo novo
A arma: eixo comprido (Y do item) perpendicular ao antebraco e virado pra frente do boss, cabo no punho, tamanho em
fracao da altura do boss. Foto de conferencia (sem GPU, rasterizador simples): 3d3/armas_<id>.png com o parado e 3
quadros do ataque, de frente e de lado.
Uso: python3 armas.py [ids...]   depois: mumain_dream.py (MuMain) e o export do Godot."""
import json, math, os, shutil, sys
import numpy as np
from PIL import Image, ImageDraw
AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.join(AQUI, "..", "..")
sys.path.insert(0, os.path.join(RAIZ, "ferramentas"))
from glb_mumain import Glb

BOSS = os.path.join(RAIZ, "godot", "dados", "boss")
ITENS = os.path.join(RAIZ, "godot", "dados", "itens")
ANTES = os.path.join(AQUI, "3d3", "antes_armas")
# id -> (item ou None, mao, comprimento em fracao da altura, giro do item em volta do proprio eixo em graus,
#        cabo: onde o punho pega, em fracao do comprimento a partir da ponta de baixo do item,
#        e opcional o quadro do ataque (fracao) em que a arma fica em pe com o plano no braco: o arco no tiro)
ARMAS = {
    "s1a": (None, "Right", 0, 0, 0),              # Ciclope Carniceiro: a clava ja vem na malha do Meshy, so o ataque
    "s1b": (None, "Right", 0, 0, 0),              # Senhor dos Fantasmas: maos nuas (correntes), so o ataque novo
    "b2b": ("bow07", "Left", 0.62, 0, 0.5, 0.55),  # Lorde Arqueiro de Osso: arco na esquerda, pega no meio, em pe no tiro
    "s3a": ("staff04", "Right", 0.85, 0, 0.42),   # Arconte Lich do Trovao: Thunder Staff
    "s3b": ("axe09", "Right", 0.55, 0, 0.12),     # Behemoth Touro Venenoso: Crescent Axe
    "s3c": ("sword17", "Right", 0.62, 90, 0.1),   # Comandante Cavaleiro Sombrio: Sword of Destruction
    "b3b": ("staff05", "Right", 0.62, 0, 0.35),   # Rainha Gorgona do Abismo: Gorgon Staff (cetro)
}


def mat_trs(n):
    m = np.eye(4)
    if "matrix" in n:
        return np.array(n["matrix"], float).reshape(4, 4).T
    t, r, s = n.get("translation", [0, 0, 0]), n.get("rotation", [0, 0, 0, 1]), n.get("scale", [1, 1, 1])
    m[:3, :3] = quat(r) * np.array(s)
    m[:3, 3] = t
    return m


def quat(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def unit(v):
    return v / (np.linalg.norm(v) or 1)


def trocar_ataque(g, i):
    """A acao "ataque" de g passa a ser a de 3d3/<i>_atacar2.glb."""
    arq = os.path.join(AQUI, "3d3", f"{i}_atacar2.glb")
    if not os.path.exists(arq):
        return False
    a = Glb(arq)
    nomes = [n.get("name") for n in g.j["nodes"]]
    # quadril preso no x/z da primeira chave do parado
    hips0 = None
    for an in g.j["animations"]:
        if an["name"] == "parado":
            for c in an["channels"]:
                if nomes[c["target"]["node"]] == "Hips" and c["target"]["path"] == "translation":
                    hips0 = g.ler(an["samplers"][c["sampler"]]["output"])[0]
    an = a.j["animations"][0]
    smp, ch = [], []
    for c in an["channels"]:
        no = a.j["nodes"][c["target"]["node"]].get("name")
        if no not in nomes or c["target"]["path"] == "scale":
            continue
        s = an["samplers"][c["sampler"]]
        ti = a.ler(s["input"]).ravel()
        vo = a.ler(s["output"])
        if no == "Hips" and c["target"]["path"] == "translation" and hips0 is not None:
            vo[:, 0], vo[:, 2] = hips0[0], hips0[2]
        tipo = a.j["accessors"][s["output"]]["type"]
        smp.append({"input": g.novo(ti, "SCALAR"), "output": g.novo(vo, tipo), "interpolation": "LINEAR"})
        ch.append({"sampler": len(smp) - 1, "target": {"node": nomes.index(no), "path": c["target"]["path"]}})
    for k, velha in enumerate(g.j["animations"]):
        if velha["name"] == "ataque":
            g.j["animations"][k] = {"name": "ataque", "samplers": smp, "channels": ch}
    return True


def qmul(a, b):
    x1, y1, z1, w1 = a
    x2, y2, z2, w2 = b
    return np.array([w1 * x2 + x1 * w2 + y1 * z2 - z1 * y2, w1 * y2 - x1 * z2 + y1 * w2 + z1 * x2,
                     w1 * z2 + x1 * y2 - y1 * x2 + z1 * w2, w1 * w2 - x1 * x2 - y1 * y2 - z1 * z2])


def virar_ataque(g, i):
    """O Archery_Shot do Meshy vira o corpo e atira pro lado esquerdo: no jogo a flecha sairia 90 graus fora do alvo.
    Gira o quadril em volta do eixo de cima pra o braco do arco apontar pra frente (+Z) no quadro `ref`; o giro cresce
    junto com o giro do proprio corpo na animacao (0 no comeco, que ainda esta de frente)."""
    item, mao, frac, giro, cabo, ref = ARMAS[i]
    nomes = [n.get("name") for n in g.j["nodes"]]
    skin = g.j["skins"][0]
    junta = {nomes[n]: k for k, n in enumerate(skin["joints"])}
    ibm = g.ler(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    p_mao = np.linalg.inv(ibm[junta[mao + "Hand"]])[:3, 3]
    p_ante = np.linalg.inv(ibm[junta[mao + "ForeArm"]])[:3, 3]
    at = next(a for a in g.j["animations"] if a["name"] == "ataque")
    canal = next(c for c in at["channels"] if nomes[c["target"]["node"]] == "Hips" and c["target"]["path"] == "rotation")
    s = at["samplers"][canal["sampler"]]
    ti, qs = g.ler(s["input"]).ravel(), g.ler(s["output"])
    fim = ti.max()

    def yaw(q):   # pra onde a frente (+Z) do quadril aponta, no chao
        f = quat(q) @ np.array([0.0, 0.0, 1.0])
        return math.atan2(f[0], f[2])
    J = pose(g, at, fim * ref)
    d = (J[junta[mao + "Hand"]] @ np.append(p_mao, 1))[:3] - (J[junta[mao + "ForeArm"]] @ np.append(p_ante, 1))[:3]
    alvo = -math.atan2(d[0], d[2])   # quanto girar pra o braco ir pro +Z
    y0, yref = yaw(qs[0]), yaw(amostra(g, s, fim * ref))
    volta = (yref - y0 + math.pi) % (2 * math.pi) - math.pi
    novos = []
    for q in qs:
        dv = (yaw(q) - y0 + math.pi) % (2 * math.pi) - math.pi
        w = min(max(dv / volta, 0.0), 1.0) if abs(volta) > 0.2 else 1.0
        a = alvo * w
        novos.append(unit(qmul([0, math.sin(a / 2), 0, math.cos(a / 2)], q)))
    at["samplers"][canal["sampler"]] = {"input": s["input"], "output": g.novo(np.array(novos), "VEC4"), "interpolation": "LINEAR"}
    return round(math.degrees(alvo))


def por_arma(g, i):
    item, mao, frac, giro, cabo = ARMAS[i][:5]
    ref = ARMAS[i][5] if len(ARMAS[i]) > 5 else None
    if not item:
        return None
    w = Glb(os.path.join(ITENS, f"{item}.glb"))
    nomes = [n.get("name") for n in g.j["nodes"]]
    skin = g.j["skins"][0]
    ibm = g.ler(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    junta = {nomes[n]: k for k, n in enumerate(skin["joints"])}
    bind = {nome: np.linalg.inv(ibm[k]) for nome, k in junta.items()}
    prim0 = g.j["meshes"][0]["primitives"][0]
    corpo = g.ler(prim0["attributes"]["POSITION"])
    altura = corpo[:, 1].max() - corpo[:, 1].min()
    p_mao = bind[mao + "Hand"][:3, 3]
    p_ante = bind[mao + "ForeArm"][:3, 3]
    d = unit(p_mao - p_ante)                      # antebraco -> mao (dedos)
    frente = np.array([0.0, 0.0, 1.0])
    eixo = unit(frente - frente.dot(d) * d)       # o comprido da arma: pra frente, perpendicular ao antebraco
    lado = unit(np.cross(eixo, d))
    rot = np.radians(giro)
    lx = math.cos(rot) * lado + math.sin(rot) * d
    lz = np.cross(lx, eixo)
    R = np.stack([lx, eixo, lz], 1)               # colunas: X, Y e Z do item
    punho = p_mao + d * np.linalg.norm(p_mao - p_ante) * 0.28
    volta = None
    if ref is not None:
        # no quadro `ref` do ataque: comprido em pe (perpendicular ao braco), plano do item no braco; depois volta
        # pro espaco do parado pela matriz da mao naquele quadro (peso 1 na mao, entao no quadro fica exatamente assim)
        at = next(a for a in g.j["animations"] if a["name"] == "ataque")
        fim = max(g.ler(at["samplers"][c["sampler"]]["input"]).max() for c in at["channels"])
        J = pose(g, at, fim * ref)
        M = J[junta[mao + "Hand"]]
        ph = (M @ np.append(p_mao, 1))[:3]
        pf = (J[junta[mao + "ForeArm"]] @ np.append(p_ante, 1))[:3]
        d2 = unit(ph - pf)
        cima = np.array([0.0, 1.0, 0.0])
        eixo = unit(cima - cima.dot(d2) * d2)
        R = np.stack([d2, eixo, np.cross(d2, eixo)], 1)
        punho = ph + d2 * np.linalg.norm(p_mao - p_ante) * 0.1
        volta = np.linalg.inv(M)
    todos = np.concatenate([w.ler(p["attributes"]["POSITION"]) for m in w.j["meshes"] for p in m["primitives"]])
    y0, y1 = todos[:, 1].min(), todos[:, 1].max()
    s = frac * altura / (y1 - y0)
    pega = y0 + cabo * (y1 - y0)                  # onde o punho fecha, no Y do item
    kmao = junta[mao + "Hand"]
    # materiais e texturas do item entram no boss
    base_img, base_tex, base_mat = len(g.j.get("images", [])), len(g.j.get("textures", [])), len(g.j.get("materials", []))
    for im in w.j.get("images", []):
        dados = w.views[im["bufferView"]]
        g.j.setdefault("images", []).append({"mimeType": im.get("mimeType", "image/png")})
        g.views.append(dados)
        g.j["bufferViews"].append({"buffer": 0, "byteLength": len(dados)})
        g.j["images"][-1]["bufferView"] = len(g.views) - 1
    for t in w.j.get("textures", []):
        t = dict(t)
        t["source"] = t["source"] + base_img
        t.pop("sampler", None)
        g.j.setdefault("textures", []).append(t)
    for m in w.j.get("materials", []):
        m = json.loads(json.dumps(m))
        pbr = m.setdefault("pbrMetallicRoughness", {})
        if "baseColorTexture" in pbr:
            pbr["baseColorTexture"] = {"index": pbr["baseColorTexture"]["index"] + base_tex}
        pbr.setdefault("metallicFactor", 0.0)
        m.pop("normalTexture", None)
        g.j.setdefault("materials", []).append(m)
    for m in w.j["meshes"]:
        for p in m["primitives"]:
            pos = w.ler(p["attributes"]["POSITION"])
            nor = w.ler(p["attributes"]["NORMAL"])
            pos = (pos - [0, pega, 0]) * s
            pos = pos @ R.T + punho
            nor = np.array([unit(v) for v in nor @ R.T])
            if volta is not None:
                pos = pos @ volta[:3, :3].T + volta[:3, 3]
                nor = np.array([unit(v) for v in nor @ volta[:3, :3].T])
            idx = w.ler(p["indices"]).ravel() if "indices" in p else np.arange(len(pos))
            n = len(pos)
            attrs = {"POSITION": g.novo(pos, "VEC3", 5126, 34962), "NORMAL": g.novo(nor, "VEC3", 5126, 34962),
                     "JOINTS_0": g.novo(np.tile([kmao, 0, 0, 0], (n, 1)), "VEC4", 5123, 34962),
                     "WEIGHTS_0": g.novo(np.tile([1.0, 0, 0, 0], (n, 1)), "VEC4", 5126, 34962)}
            if "TEXCOORD_0" in p["attributes"]:
                attrs["TEXCOORD_0"] = g.novo(w.ler(p["attributes"]["TEXCOORD_0"]), "VEC2", 5126, 34962)
            if "TANGENT" in prim0["attributes"]:
                # a malha do boss tem TANGENT; o pedaco novo leva uma qualquer (sem normal map no material da arma)
                tg = np.array([np.append(unit(np.cross(v, [0, 1, 0]) if abs(v[1]) < 0.9 else np.cross(v, [1, 0, 0])), 1.0) for v in nor])
                attrs["TANGENT"] = g.novo(tg, "VEC4", 5126, 34962)
            novo = {"attributes": attrs, "indices": g.novo(idx.astype(np.uint32), "SCALAR", 5125, 34963)}
            if "material" in p:
                novo["material"] = p["material"] + base_mat
            g.j["meshes"][0]["primitives"].append(novo)
    return {"item": item, "mao": mao, "escala": round(float(s), 4), "altura": round(float(altura), 1)}


# ---------- foto de conferencia ----------
def amostra(g, s, t):
    ti = g.ler(s["input"]).ravel()
    vo = g.ler(s["output"])
    if t <= ti[0]:
        return vo[0]
    if t >= ti[-1]:
        return vo[-1]
    k = np.searchsorted(ti, t) - 1
    f = (t - ti[k]) / (ti[k + 1] - ti[k])
    v = vo[k] * (1 - f) + vo[k + 1] * f
    return unit(v) if len(v) == 4 else v


def pose(g, anim, t):
    nos = [dict(n) for n in g.j["nodes"]]
    if anim:
        for c in anim["channels"]:
            nos[c["target"]["node"]][c["target"]["path"]] = list(amostra(g, anim["samplers"][c["sampler"]], t))
    pai = {}
    for k, n in enumerate(nos):
        for c in n.get("children", []):
            pai[c] = k
    glob = {}

    def G(k):
        if k not in glob:
            glob[k] = (G(pai[k]) if k in pai else np.eye(4)) @ mat_trs(nos[k])
        return glob[k]
    skin = g.j["skins"][0]
    ibm = g.ler(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    return np.stack([G(n) @ ibm[k] for k, n in enumerate(skin["joints"])])


def foto(g, i, saida):
    anims = {a["name"]: a for a in g.j["animations"]}
    at = anims["ataque"]
    fim = max(g.ler(at["samplers"][c["sampler"]]["input"]).max() for c in at["channels"])
    quadros = [("parado", anims.get("parado"), 0.0)] + [("ataque", at, fim * f) for f in (0.3, 0.55, 0.8)]
    prims = g.j["meshes"][0]["primitives"]
    dados = []
    for k, p in enumerate(prims):
        a = p["attributes"]
        dados.append((g.ler(a["POSITION"]), g.ler(a["JOINTS_0"]).astype(int), g.ler(a["WEIGHTS_0"]),
                      g.ler(p["indices"]).ravel().astype(int).reshape(-1, 3), k > 0))
    L = 300
    img = Image.new("RGB", (L * len(quadros), L * 2), (18, 20, 26))
    dr = ImageDraw.Draw(img)
    for q, (nome, an, t) in enumerate(quadros):
        J = pose(g, an, t)
        tris = []
        for pos, jo, we, ix, arma in dados:
            M = np.einsum("vk,vkab->vab", we, J[jo])
            v = np.einsum("vab,vb->va", M[:, :3, :3], pos) + M[:, :3, 3]
            tris.append((v[ix], arma))
        tudo = np.concatenate([t_[0].reshape(-1, 3) for t_ in tris])
        c, r = (tudo.max(0) + tudo.min(0)) / 2, (tudo.max(0) - tudo.min(0)).max() / 2 * 1.05
        for vista in (0, 1):
            ox, oy = q * L, vista * L
            lista = []
            for tv, arma in tris:
                n = np.cross(tv[:, 1] - tv[:, 0], tv[:, 2] - tv[:, 0])
                n = n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-9)
                luz = np.abs(n @ unit(np.array([0.3, 0.6, 0.75])))
                prof = tv[:, :, 2].mean(1) if vista == 0 else tv[:, :, 0].mean(1)
                for k in range(len(tv)):
                    lista.append((prof[k], tv[k], luz[k], arma))
            lista.sort(key=lambda x: x[0])
            for _, tv, l, arma in lista:
                if vista == 0:
                    xy = [(ox + L / 2 + (p[0] - c[0]) / r * L / 2, oy + L / 2 - (p[1] - c[1]) / r * L / 2) for p in tv]
                else:
                    xy = [(ox + L / 2 + (p[2] - c[2]) / r * L / 2, oy + L / 2 - (p[1] - c[1]) / r * L / 2) for p in tv]
                base = (255, 150, 40) if arma else (170, 175, 190)
                dr.polygon(xy, fill=tuple(int(b * (0.35 + 0.65 * l)) for b in base))
            dr.text((ox + 6, oy + 4), f"{i} {nome} {'frente' if vista == 0 else 'lado'}", fill=(230, 230, 230))
    img.save(saida)


def fazer(i):
    os.makedirs(ANTES, exist_ok=True)
    alvo = os.path.join(BOSS, f"dg_{i}.glb")
    copia = os.path.join(ANTES, f"dg_{i}.glb")
    if not os.path.exists(copia):
        shutil.copy2(alvo, copia)
    g = Glb(copia)
    ataque = trocar_ataque(g, i)
    if ataque and len(ARMAS[i]) > 5:
        print(i, "giro no ataque", virar_ataque(g, i), "graus", flush=True)
    arma = por_arma(g, i)
    g.gravar(alvo)
    foto(Glb(alvo), i, os.path.join(AQUI, "3d3", f"armas_{i}.png"))
    print(i, "ataque novo" if ataque else "ataque de antes", arma, os.path.getsize(alvo) // 1024, "KB", flush=True)


if __name__ == "__main__":
    if "--voltar" in sys.argv:
        for i in ARMAS:
            if os.path.exists(os.path.join(ANTES, f"dg_{i}.glb")):
                shutil.copy2(os.path.join(ANTES, f"dg_{i}.glb"), os.path.join(BOSS, f"dg_{i}.glb"))
        sys.exit()
    for i in sys.argv[1:] or ARMAS:
        fazer(i)
