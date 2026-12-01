#!/usr/bin/env python3
"""Poe a Box of Weapon (14,154, bau vermelho) e a Box of Necklace (14,155, bau violeta) nos dados do cliente.
Modelo, icone e brilho sao os dos baus do proprio S6 (14,141 requitalbox_red e 14,142 requitalbox_violet); o nome
"Box of Weapon +N" sai do ItensMU.nome (nivel 8 a 12, como a Box of Kundun). godot/dados e fora do git: rode de novo
depois do conversor, do exportar_dados.py ou do testes/icones.sh. Servidor: ferramentas/caixas_openmu.py.
Uso: python3 ferramentas/caixas/instalar_cliente.py
"""
import json
import os

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "godot", "dados")
CAIXAS = [("14,154", "Box of Weapon", "14,141"), ("14,155", "Box of Necklace", "14,142")]


def mexe(arq, f, **dump):
    d = json.load(open(os.path.join(D, arq)))
    f(d)
    json.dump(d, open(os.path.join(D, arq), "w"), **dump)


for chave, nome, bau in CAIXAS:
    mexe("itens.json", lambda d: d.__setitem__(chave, nome), ensure_ascii=False, separators=(",", ":"), sort_keys=True)
    mexe("itens_info.json", lambda d: d.__setitem__(chave, d["14,11"]), separators=(",", ":"), sort_keys=True)
    mexe("itens/modelos.json", lambda d: d.__setitem__(chave, d[bau]), separators=(",", ":"))
    mexe("modelos/modelos.json", lambda d: d.__setitem__(chave, d[bau]), separators=(", ", ": "))
    mexe("brilho/cores.json", lambda d: d.__setitem__(chave, d[bau]), separators=(",", ":"))
    mexe("icones.json", lambda d: d.__setitem__(chave, d[bau]), separators=(",", ":"))
    print("caixa", chave, nome)
