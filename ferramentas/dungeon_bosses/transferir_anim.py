"""Dungeon das 3 etapas (16/11, o dono: "consegue replicar padrao de movimentos das larvas, aranhas e lobos?").
A malha nova do Meshy (godot/dados/boss/dg_<id>.glb, ja com a textura 1024 do juntar.py) ganha o esqueleto e as
acoes do monstro original do MU (godot/dados/personagens/<original>.glb): alinha a malha nova ao original (giro
fixo pela frente de cada um, escala uniforme, centro da caixa), pesos por proximidade
(os 6 vertices do original mais perto, em coordenadas normalizadas pela caixa de cada um, peso 1/d^2, suavizado
pela malha nova, 4 ossos) e
grava dg_<id>.glb com parado, anda, ataque e morre do original (tempo em quadros do MU vira segundos).
Sem Blender: so numpy. Uso: python3 transferir_anim.py [ids...]"""
import itertools, json, os, struct, sys
import numpy as np
AQUI = os.path.dirname(os.path.abspath(__file__))
GD = os.path.join(AQUI, "..", "..", "godot", "dados")
# id -> (glb original, quadros por segundo de cada acao)
ALVOS = {"b1b": "monster07", "s2a": "monster09", "s2b": "monster44"}   # cao: o Bloody Wolf (60, de quatro patas); o Hell Hound do MU anda em pe
SUAVE = 12   # rodadas de suavizacao dos pesos
ACOES = {"parado": 8.0, "anda": 10.0, "ataque": 10.0, "morre": 10.0}
TIPOS = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def ler(p):
    b = open(p, "rb").read()
    jl = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + jl])
    bl = struct.unpack("<I", b[20 + jl:24 + jl])[0]
    return j, b[28 + jl:28 + jl + bl]


def acc(j, b, i):
    a = j["accessors"][i]
    bv = j["bufferViews"][a["bufferView"]]
    dt = np.dtype(TIPOS[a["componentType"]])
    n = NC[a["type"]]
    off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    st = bv.get("byteStride", 0) or dt.itemsize * n
    linhas = np.frombuffer(b, np.uint8, (a["count"] - 1) * st + dt.itemsize * n, off)
    linhas = np.lib.stride_tricks.as_strided(linhas, (a["count"], dt.itemsize * n), (st, 1))
    out = np.ascontiguousarray(linhas).view(dt).reshape(a["count"], n).astype(np.float64 if dt == np.float32 else np.int64)
    if a.get("normalized") and dt != np.float32:
        out = out / np.iinfo(dt).max
    return out


def trs(n):
    if "matrix" in n:
        return np.array(n["matrix"], float).reshape(4, 4).T
    m = np.eye(4)
    x, y, z, w = n.get("rotation", [0, 0, 0, 1])
    m[:3, :3] = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                 [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                 [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
    m[:3, :3] *= np.array(n.get("scale", [1, 1, 1]))
    m[:3, 3] = n.get("translation", [0, 0, 0])
    return m


def globais(j):
    g = [None] * len(j["nodes"])

    def vai(i, pai):
        g[i] = pai @ trs(j["nodes"][i])
        for c in j["nodes"][i].get("children", []):
            vai(c, g[i])
    for r in j["scenes"][j.get("scene", 0)]["nodes"]:
        vai(r, np.eye(4))
    return g


def rotacoes():
    out = []
    for p in itertools.permutations(range(3)):
        for s in itertools.product([1, -1], repeat=3):
            m = np.zeros((3, 3))
            for k in range(3):
                m[k, p[k]] = s[k]
            if np.linalg.det(m) > 0 and m[2, 1] == 1:   # o Y (cima) do Meshy vira o Z (cima) do MU: so o giro em volta dele
                out.append(m)
    return out


def caixa01(p):
    lo, hi = p.min(0), p.max(0)
    return (p - lo) / np.maximum(hi - lo, 1e-9)


def perto(a, b, k):
    """indices e distancias dos k pontos de b mais perto de cada ponto de a (forca bruta em blocos)."""
    idx, dis = [], []
    for i in range(0, len(a), 2048):
        d = ((a[i:i + 2048, None, :] - b[None, :, :]) ** 2).sum(-1)
        o = np.argsort(d, 1)[:, :k]
        idx.append(o)
        dis.append(np.take_along_axis(d, o, 1))
    return np.vstack(idx), np.sqrt(np.vstack(dis))


def transferir(i):
    jo, bo = ler(os.path.join(GD, "personagens", ALVOS[i] + ".glb"))
    jn, bn = ler(os.path.join(GD, "boss", f"dg_{i}.glb"))
    if jn.get("skins"):
        raise SystemExit(f"dg_{i}.glb ja tem esqueleto: rode python3 juntar.py {i} antes")
    go = globais(jo)
    sk = jo["skins"][0]
    ibm = acc(jo, bo, sk["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    M = np.array([go[n] @ ibm[k] for k, n in enumerate(sk["joints"])])
    # original no repouso (pele aplicada)
    P0, J0, W0 = [], [], []
    for pr in jo["meshes"][0]["primitives"]:
        v = acc(jo, bo, pr["attributes"]["POSITION"])
        jt = acc(jo, bo, pr["attributes"]["JOINTS_0"]).astype(int)
        w = acc(jo, bo, pr["attributes"]["WEIGHTS_0"])
        mv = np.einsum("nkab,nb->nka", M[jt], np.c_[v, np.ones(len(v))])[..., :3]
        P0.append((mv * w[..., None]).sum(1))
        J0.append(jt)
        W0.append(w)
    P0, J0, W0 = np.vstack(P0), np.vstack(J0), np.vstack(W0)
    # malha nova no mundo dela
    gn = globais(jn)
    no = next(k for k, n in enumerate(jn["nodes"]) if "mesh" in n)
    prn = jn["meshes"][jn["nodes"][no]["mesh"]]["primitives"][0]
    Pn = acc(jn, bn, prn["attributes"]["POSITION"])
    Nn = acc(jn, bn, prn["attributes"]["NORMAL"])
    UV = acc(jn, bn, prn["attributes"]["TEXCOORD_0"])
    IX = acc(jn, bn, prn["indices"]).ravel()
    Pn = Pn @ gn[no][:3, :3].T + gn[no][:3, 3]
    Nn = Nn @ gn[no][:3, :3].T
    # giro: o de menor chanfro em coordenadas normalizadas
    a0 = caixa01(P0)
    amostra = Pn[np.linspace(0, len(Pn) - 1, min(len(Pn), 1500)).astype(int)]
    melhor = None
    for R in rotacoes():
        a1 = caixa01(amostra @ R.T)
        d = perto(a1, a0, 1)[1].mean() + perto(a0, a1, 1)[1].mean()
        if melhor is None or d < melhor[0]:
            melhor = (d, R)
    # a frente decide o giro (o chanfro confunde frente e costas em bicho simetrico): o MU entra no jogo com
    # (-90, 180, 0) e a frente dele e o -Y; o Meshy olha pro +Z e fica em pe no Y
    R = np.array([[1.0, 0, 0], [0, 0, -1], [0, 1, 0]])
    melhor = (melhor[0] if (melhor[1] == R).all() else -1, R)
    Pr, Nr = Pn @ R.T, Nn @ R.T
    e0, e1 = np.ptp(P0, 0), np.ptp(Pr, 0)
    s = float(np.prod(e0 / e1) ** (1 / 3))
    Pr = (Pr - (Pr.min(0) + Pr.max(0)) / 2) * s + (P0.min(0) + P0.max(0)) / 2
    # pesos: 6 vizinhos do original
    ix, dd = perto(caixa01(Pr), a0, 6)
    wv = 1.0 / np.maximum(dd, 1e-4) ** 2
    acum = np.zeros((len(Pr), len(sk["joints"])))
    for k in range(6):
        for m in range(4):
            np.add.at(acum, (np.arange(len(Pr)), J0[ix[:, k], m]), wv[:, k] * W0[ix[:, k], m])
    # suaviza os pesos pela malha (vizinhos por aresta, vertices iguais da costura juntos): sem rasgo nas juntas
    _, uniq = np.unique(np.round(Pr, 4), axis=0, return_inverse=True)
    uniq = uniq.ravel()
    tri = uniq[IX.reshape(-1, 3)]
    ar = np.vstack([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]])
    ar = np.vstack([ar, ar[:, ::-1]])
    nu = uniq.max() + 1
    wu = np.zeros((nu, acum.shape[1]))
    np.add.at(wu, uniq, acum / acum.sum(1, keepdims=True))
    wu /= np.bincount(uniq, minlength=nu)[:, None]
    grau = np.bincount(ar[:, 0], minlength=nu)[:, None].clip(1)
    for _ in range(SUAVE):
        viz = np.zeros_like(wu)
        np.add.at(viz, ar[:, 0], wu[ar[:, 1]])
        wu = 0.5 * wu + 0.5 * viz / grau
    acum = wu[uniq]
    J = np.argsort(-acum, 1)[:, :4]
    W = np.take_along_axis(acum, J, 1)
    W /= W.sum(1, keepdims=True)
    # do mundo pro espaco da malha (inverso da mistura de matrizes no repouso)
    Mv = np.einsum("nk,nkab->nab", W, M[J])
    Pm = np.einsum("nab,nb->na", np.linalg.inv(Mv), np.c_[Pr, np.ones(len(Pr))])[:, :3]
    Nm = np.einsum("nab,nb->na", np.linalg.inv(Mv[:, :3, :3]), Nr)
    Nm /= np.maximum(np.linalg.norm(Nm, axis=1, keepdims=True), 1e-9)
    # o MU e Z pra cima: gira tudo -90 no X (vertices, matrizes de ligacao e um no raiz) pra caixa da malha ficar Y pra cima
    FIX = np.eye(4)
    FIX[1:3, 1:3] = [[0, 1], [-1, 0]]
    Pm = Pm @ FIX[:3, :3].T
    Nm = Nm @ FIX[:3, :3].T
    ibm = ibm @ np.linalg.inv(FIX)
    # glb novo: nos, pele e acoes do original; malha, material e imagens do novo
    buf = bytearray()
    views, accs = [], []

    def por(arr, dt, tipo, alvo=None, minmax=False):
        d = np.ascontiguousarray(arr.astype(dt)).tobytes()
        buf.extend(b"\0" * (-len(buf) % 4))
        v = {"buffer": 0, "byteOffset": len(buf), "byteLength": len(d)}
        if alvo:
            v["target"] = alvo
        buf.extend(d)
        views.append(v)
        a = {"bufferView": len(views) - 1, "componentType": {np.float32: 5126, np.uint32: 5125, np.uint16: 5123}[dt],
             "count": len(arr), "type": tipo}
        if minmax:
            a["min"], a["max"] = np.atleast_2d(arr.reshape(len(arr), -1)).min(0).tolist(), np.atleast_2d(arr.reshape(len(arr), -1)).max(0).tolist()
        accs.append(a)
        return len(accs) - 1
    at = {"POSITION": por(Pm, np.float32, "VEC3", 34962, True), "NORMAL": por(Nm, np.float32, "VEC3", 34962),
          "TEXCOORD_0": por(UV, np.float32, "VEC2", 34962), "JOINTS_0": por(J, np.uint16, "VEC4", 34962),
          "WEIGHTS_0": por(W, np.float32, "VEC4", 34962)}
    prim = {"attributes": at, "indices": por(IX, np.uint32, "SCALAR", 34963), "material": prn.get("material", 0)}
    imagens = []
    for im in jn["images"]:
        v = jn["bufferViews"][im["bufferView"]]
        d = bn[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]
        buf.extend(b"\0" * (-len(buf) % 4))
        views.append({"buffer": 0, "byteOffset": len(buf), "byteLength": len(d)})
        buf.extend(d)
        imagens.append({"bufferView": len(views) - 1, "mimeType": im.get("mimeType", "image/jpeg")})
    ib = por(ibm.transpose(0, 2, 1).reshape(-1, 16), np.float32, "MAT4")
    anims = []
    for a in jo["animations"]:
        if a["name"] not in ACOES:
            continue
        smp, ch = [], []
        for c in a["channels"]:
            sp = a["samplers"][c["sampler"]]
            t = acc(jo, bo, sp["input"]).ravel() / ACOES[a["name"]]
            o = acc(jo, bo, sp["output"])
            smp.append({"input": por(t, np.float32, "SCALAR", minmax=True), "output": por(o, np.float32, jo["accessors"][sp["output"]]["type"]),
                        "interpolation": sp.get("interpolation", "LINEAR")})
            ch.append({"sampler": len(smp) - 1, "target": c["target"]})
        anims.append({"name": a["name"], "samplers": smp, "channels": ch})
    nos = json.loads(json.dumps(jo["nodes"])) + [{"name": "mu_z_cima", "rotation": [-0.7071068, 0, 0, 0.7071068],
                                                  "children": list(jo["scenes"][0]["nodes"])}]
    mn = next(k for k, n in enumerate(nos) if "mesh" in n)
    nos[mn]["mesh"], nos[mn]["skin"] = 0, 0
    for n in nos:
        if "mesh" in n and n is not nos[mn]:
            del n["mesh"]
    j = {"asset": {"version": "2.0", "generator": "transferir_anim.py"}, "scene": 0, "scenes": [{"nodes": [len(jo["nodes"])]}],
         "nodes": nos, "skins": [{"joints": sk["joints"], "inverseBindMatrices": ib, **({"skeleton": sk["skeleton"]} if "skeleton" in sk else {})}],
         "meshes": [{"name": f"dg_{i}", "primitives": [prim]}], "materials": jn["materials"], "textures": jn["textures"],
         "images": imagens, "animations": anims, "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": 0}]}
    if "samplers" in jn:
        j["samplers"] = jn["samplers"]
    buf.extend(b"\0" * (-len(buf) % 4))
    j["buffers"][0]["byteLength"] = len(buf)
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    saida = os.path.join(GD, "boss", f"dg_{i}.glb")
    with open(saida, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(buf)) + struct.pack("<I4s", len(js), b"JSON") + js
                + struct.pack("<I4s", len(buf), b"BIN\0") + bytes(buf))
    print(i, ALVOS[i], "giro", R.astype(int).tolist(), "escala %.3f" % s, "chanfro %.3f" % melhor[0], len(Pm), "vertices",
          [(a["name"], round(float(max(accs[s_["input"]]["max"][0] for s_ in a["samplers"])), 2)) for a in anims],
          os.path.getsize(saida) // 1024, "KB")


NOME_MU = {"monster07": "Larva", "monster09": "Hell Spider", "monster44": "Bloody Wolf"}

if __name__ == "__main__":
    arq = os.path.join(AQUI, "3d3", "medidas.json")
    med = json.load(open(arq))
    for i in sys.argv[1:] or ALVOS:
        transferir(i)
        j, _ = ler(os.path.join(GD, "boss", f"dg_{i}.glb"))
        med[i].update(kb=os.path.getsize(os.path.join(GD, "boss", f"dg_{i}.glb")) // 1024,
                      anims=[a["name"] for a in j["animations"]], mu=NOME_MU[ALVOS[i]])
    json.dump(med, open(arq, "w"), indent=1)
