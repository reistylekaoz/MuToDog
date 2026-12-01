#!/usr/bin/env python3
# O pedido de uma peca de colecao pra um personagem, na mesma conta do Colecoes.PedidoDe do servidor (FNV-1a nos bytes
# do Guid, colecao, peca e 0x5A). Uso: colecoes_pedido.py <guid> <colecao> <peca>
# Saida: grupo numero nivel excelentes luck adicional preco_compra   (pros testes ao vivo montarem o /item certo)
import json, sys, uuid, os
d = json.load(open(os.path.join(os.path.dirname(__file__), "..", "godot", "dados", "colecoes.json")))
guid, col, peca = uuid.UUID(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3])
h = 2166136261
for x in guid.bytes_le + bytes([col, peca, 0x5A]):
    h = ((h ^ x) * 16777619) & 0xFFFFFFFF
p = d["pedidos"][h % len(d["pedidos"])]
c = [c for c in d["colecoes"] if c["id"] == col][0]
f = d["fator"]
preco = round(c["zen"] * (1 + f["nivel"] * p[0]) * (1 + f["excelente"] * bin(p[1]).count("1")) * (1 + f["adicional"] * p[3]))
g, n = c["pecas"][peca][:2]
print(g, n, p[0], p[1], p[2], p[3], preco)
