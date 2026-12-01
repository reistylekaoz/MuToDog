#!/usr/bin/env python3
"""Coleções (rodada 27, 12/11/2026): os sets de armadura do S6 que viram bônus pra sempre no personagem.

No jeito do Collections.xml da MuDream (mu-ref/dpk): entrega as peças do set uma a uma (a peça some e paga zen), e com o
set completo o bônus liga. Os sets e os bônus seguem os deles; preço e requisito são nossos (servidor x5 com reset:
o zen deles dividido por 50, e o requisito de nível sobe com o preço).

python3 ferramentas/colecoes.py   -> colecoes.json do servidor (bin/Release) e godot/dados/colecoes.json
"""
import json
import os
import random

AQUI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# fator do preço (Collections.xml deles, conferido nas prints): base x (1 + 0,20 por nível) x (1 + 0,35 por opção
# excelente) x (1 + 0,20 por nível do adicional) x 1,5 se ancient: é o preço do carrinho (o item pedido).
FATOR = {"nivel": 0.20, "excelente": 0.35, "ancient": 0.5, "adicional": 0.20}

# tipo do bônus: [nome na tela, unidade]; o servidor (Colecoes.cs) sabe em que Stats cada um entra
TIPOS = {
    "vel": ["Velocidade de ataque", ""],
    "hp": ["Vida maxima", ""],
    "def": ["Defesa", "%"],
    "dano": ["Dano", "%"],
    "sd": ["SD maximo", "%"],
    "reducao": ["Reducao de dano", "%"],
    "exc": ["Chance de dano excelente", "%"],
    "ignora": ["Ignorar defesa", "%"],
    "reflete": ["Refletir dano", "%"],
    "duplo": ["Dano duplo", "%"],
}

# faixa de preço -> requisito de nível da peça
NIVEL = {5: 0, 10: 4, 15: 7, 20: 9, 30: 11}

# [numero do set, nome, zen por peça em milhões, tipo do bônus, valor]
SETS = [
    [0, "Bronze", 5, "vel", 15], [2, "Pad", 5, "hp", 1000], [5, "Leather", 5, "hp", 1000],
    [10, "Vine", 5, "hp", 1000], [4, "Bone", 5, "dano", 2], [6, "Scale", 5, "dano", 4],
    [11, "Silk", 5, "vel", 20], [7, "Sphinx", 10, "hp", 1500], [8, "Brass", 10, "sd", 2],
    [9, "Plate", 10, "reducao", 1], [12, "Wind", 10, "def", 2], [13, "Spirit", 10, "dano", 3],
    [25, "Light Plate", 10, "exc", 2], [1, "Dragon", 15, "hp", 1500], [3, "Legendary", 15, "def", 3],
    [14, "Guardian", 15, "vel", 25], [15, "Storm Crow", 15, "exc", 4], [26, "Adamantine", 15, "hp", 1500],
    [16, "Black Dragon", 20, "vel", 30], [17, "Dark Phoenix", 20, "sd", 6], [18, "Grand Soul", 20, "def", 5],
    [19, "Divine", 20, "reducao", 2], [20, "Thunder Hawk", 20, "hp", 2000], [27, "Dark Steel", 20, "hp", 2000],
    [21, "Great Dragon", 30, "exc", 5], [22, "Dark Soul", 30, "ignora", 1], [23, "Hurricane", 30, "reducao", 3],
    [24, "Red Spirit", 30, "hp", 2500], [28, "Dark Master", 30, "dano", 8], [29, "Dragon Knight", 30, "hp", 3000],
    [30, "Venom Mist", 30, "duplo", 1], [31, "Sylphid Ray", 30, "reflete", 4], [32, "Volcano", 30, "reducao", 4],
    [33, "Sunlight", 30, "sd", 8],
]

# pedidos sorteáveis (como o CollectionsRequirements deles, mas com a nossa distribuição): cada personagem tem um pedido
# por peça, sorteado pelo id dele no servidor (Colecoes.PedidoDe). [nível, máscara dos excelentes, luck, adicional].
# Excelentes de armadura: bit 0 vida, 1 mana, 2 redução de dano, 3 refletir, 4 taxa de defesa, 5 zen (o bit do
# ItemSerializer). Adicional vai até 4 (+16) no nosso servidor. Entregar a peça pedida não custa zen; o carrinho
# compra pelo preço dela (base x nível x excelentes x adicional, o luck não conta).
N_PEDIDOS = 64


def pedidos():
    r = random.Random(20261112)
    lista = []
    for _ in range(N_PEDIDOS):
        nivel = r.choices([0, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], [6, 4, 6, 8, 8, 9, 9, 7, 6, 3, 2])[0]
        n_exc = r.choices([0, 1, 2, 3], [25, 35, 25, 15])[0]
        exc = sum(1 << b for b in r.sample(range(6), n_exc))
        luck = 1 if r.random() < 0.4 else 0
        adicional = r.choices([0, 1, 2, 3, 4], [20, 30, 25, 15, 10])[0]
        lista.append([nivel, exc, luck, adicional])
    return lista


# sets sem elmo (Magic Gladiator)
SEM_ELMO = {15, 20, 23, 32}


def gerar():
    lista = []
    for i, (n, nome, mi, tipo, valor) in enumerate(SETS):
        grupos = [8, 9, 10, 11] if n in SEM_ELMO else [7, 8, 9, 10, 11]
        lista.append({
            "id": i + 1, "nome": nome + " Set",
            "pecas": [[g, n] for g in grupos],
            "zen": mi * 1_000_000,
            "requisito": {"nivel": NIVEL[mi], "excelente": False, "luck": False, "skill": False, "adicional": 0},
            "bonus": {"tipo": tipo, "valor": valor},
        })
    dados = {"fator": FATOR, "tipos": TIPOS, "colecoes": lista, "pedidos": pedidos()}
    srv = os.path.join(AQUI, "openmu", "src", "Startup", "bin", "Release", "colecoes.json")
    for c in [srv, os.path.join(AQUI, "godot", "dados", "colecoes.json")]:
        json.dump(dados, open(c, "w"), ensure_ascii=False, indent=1)
        print(c, len(lista), "colecoes")


if __name__ == "__main__":
    gerar()
