#!/usr/bin/env python3
"""Rodada 28 (12/11/2026): Soul System, no jeito do SoulSystem.xml da MuDream (o desenho: pontos de alma por reset,
4 árvores de 4 elementos, marco aos 40, 70 e 100 pontos no elemento, refazer pagando). Os números são nossos, na ordem
de grandeza dos deles; o texto também.

python3 ferramentas/alma.py   -> openmu/src/Startup/bin/Release/alma.json e godot/dados/alma.json

Cada elemento: id (0 a 15, árvore x 4 + posição), nome, tipo do bônus por ponto, valor por ponto, se é %, e os 3
marcos [pontos, tipo, valor]. Vale o maior marco alcançado (não somam). Os tipos e onde entram: Alma.cs (Bonus).
"""
import json
import os

AQUI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAIDAS = [os.path.join(AQUI, "openmu", "src", "Startup", "bin", "Release", "alma.json"),
          os.path.join(AQUI, "godot", "dados", "alma.json")]

# nome e unidade de cada tipo (o texto da janela e da dica)
TIPOS = {
    "dano": ["Dano min. e max.", ""],
    "exc_taxa": ["Chance de dano excelente", "%"],
    "exc_dano": ["Dano excelente", "%"],
    "crit_taxa": ["Chance de dano critico", "%"],
    "crit_dano": ["Dano critico", "%"],
    "pvm": ["Dano contra monstros", "%"],
    "def": ["Defesa", ""],
    "reflete": ["Reflete dano", "%"],
    "hp_pct": ["Vida maxima", "%"],
    "hp": ["Vida maxima", ""],
    "reducao": ["Reducao de dano", "%"],
    "resist_exc": ["Resiste a dano excelente", "%"],
    "absorve_exc": ["Absorve dano excelente", "%"],
    "resist_crit": ["Resiste a dano critico", "%"],
    "absorve_crit": ["Absorve dano critico", "%"],
    "sd": ["SD maximo", "%"],
    "status": ["Todos os status", ""],
    "zen": ["Zen que cai", "%"],
    "exp": ["Experiencia", "%"],
    "exp_master": ["Experiencia master", "%"],
    "regen": ["Recupera vida", "%"],
}

# [arvore, [[nome, tipo, por ponto, [marco 40, marco 70, marco 100] como (tipo, valor)]]]
ARVORES = [
    ["Ataque", [
        ["Dano", "dano", 12, [("dano", 100), ("dano", 250), ("dano", 400)]],
        ["Golpe excelente", "exc_taxa", 0.1, [("exc_dano", 1), ("exc_dano", 2), ("exc_dano", 4)]],
        ["Golpe critico", "crit_taxa", 0.1, [("crit_dano", 1), ("crit_dano", 2), ("crit_dano", 4)]],
        ["Cacador", "pvm", 0.1, [("pvm", 1), ("pvm", 2), ("pvm", 4)]],
    ]],
    ["Defesa", [
        ["Defesa", "def", 20, [("def", 200), ("def", 450), ("def", 700)]],
        ["Espinhos", "reflete", 0.1, [("reflete", 1), ("reflete", 2), ("reflete", 3)]],
        ["Vigor", "hp_pct", 0.2, [("hp", 1000), ("hp", 2500), ("hp", 4000)]],
        ["Couraca", "reducao", 0.04, [("reducao", 1), ("reducao", 2), ("reducao", 3)]],
    ]],
    ["Suporte", [
        ["Contra excelente", "resist_exc", 0.1, [("absorve_exc", 1), ("absorve_exc", 3), ("absorve_exc", 6)]],
        ["Contra critico", "resist_crit", 0.1, [("absorve_crit", 1), ("absorve_crit", 3), ("absorve_crit", 6)]],
        ["Escudo", "sd", 0.2, [("sd", 3), ("sd", 5), ("sd", 8)]],
        ["Essencia", "status", 1, [("status", 20), ("status", 35), ("status", 50)]],
    ]],
    ["Diversos", [
        ["Fortuna", "zen", 0.1, [("zen", 3), ("zen", 6), ("zen", 10)]],
        ["Sabedoria", "exp", 0.025, [("exp", 0.5), ("exp", 1), ("exp", 1.5)]],
        ["Mestria", "exp_master", 0.025, [("exp_master", 1), ("exp_master", 1.5), ("exp_master", 2)]],
        ["Renovacao", "regen", 0.05, [("regen", 2), ("regen", 4), ("regen", 6)]],
    ]],
]
MARCOS = [40, 70, 100]


def dados():
    els = []
    for a, (arvore, lista) in enumerate(ARVORES):
        for k, (nome, tipo, por, marcos) in enumerate(lista):
            els.append({"id": a * 4 + k, "arvore": a, "nome": nome, "tipo": tipo, "por_ponto": por,
                        "marcos": [[MARCOS[i], t, v] for i, (t, v) in enumerate(marcos)]})
    return {
        "pontos_por_reset": 10,      # cada reset feito, contando os dos grand resets (50 por grand reset)
        "maximo": 100,               # pontos num elemento
        "refazer": {"zen": 100000000, "joia": [14, 13], "joias": 10},   # 100 mi de zen ou 10 Jewel of Bless
        "arvores": [a[0] for a in ARVORES],
        "tipos": TIPOS,
        "elementos": els,
    }


if __name__ == "__main__":
    d = dados()
    for s in SAIDAS:
        os.makedirs(os.path.dirname(s), exist_ok=True)
        with open(s, "w", encoding="utf-8") as f:
            json.dump(d, f, ensure_ascii=False, indent=1)
        print(s, len(d["elementos"]), "elementos")
