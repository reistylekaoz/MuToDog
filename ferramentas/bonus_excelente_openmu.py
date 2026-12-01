#!/usr/bin/env python3
"""Excellent Bonus Options (ExcellentBonus.cs) nos itens excelentes que ja existiam no banco: cada arma, escudo e
elmo a bota excelente sem semente ganha uma semente sorteada (0..2047) nos bits 4 em diante do PetExperience; os bits
0..3 (tier da Box of Kundun) ficam. Os itens novos ja nascem com ela (drop, caixa, Chaos Machine, comando do GM).
Rode com o servidor desligado (quem esta no jogo gravaria o PetExperience antigo por cima) e depois de
ferramentas/gear_score_tabela.py (le godot/dados/itens_bonus.json, a mesma regra do ExcellentBonus.CanHave).
Uso: python3 ferramentas/bonus_excelente_openmu.py [--ver]   (--ver so conta, sem gravar)
"""
import json
import os
import random
import subprocess
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
P = os.path.expanduser("~/.local/opt/pgsql17/usr/pgsql-17")
EXCELENTE = "6487c498-58e0-48e5-b409-35d7598313fc"   # ItemOptionTypes.Excellent


def psql(sql):
    r = subprocess.run([os.path.join(P, "bin", "psql"), "-h", os.path.join(RAIZ, "sock"), "-U", "postgres", "-d", "openmu",
                        "-At", "-F", "\t", "-v", "ON_ERROR_STOP=1", "-c", sql], capture_output=True, text=True, check=True,
                       env={**os.environ, "LD_LIBRARY_PATH": os.path.join(P, "lib")})
    return [l.split("\t") for l in r.stdout.splitlines()]


pode = json.load(open(os.path.join(RAIZ, "godot", "dados", "itens_bonus.json")))
linhas = psql(f'''select i."Id", d."Group", d."Number", i."PetExperience" from data."Item" i
    join config."ItemDefinition" d on d."Id" = i."DefinitionId"
    where (i."PetExperience" >> 4) = 0 and exists (select 1 from data."ItemOptionLink" l
        join config."IncreasableItemOption" o on o."Id" = l."ItemOptionId"
        where l."ItemId" = i."Id" and o."OptionTypeId" = '{EXCELENTE}')''')
alvo = [(i, int(pe)) for i, g, n, pe in linhas if f"{g},{n}" in pode]
print(f"{len(linhas)} excelentes sem semente, {len(alvo)} podem ter os adicionais")
if "--ver" in sys.argv or not alvo:
    sys.exit(0)
valores = ",".join(f"('{i}'::uuid, {(pe & 0xF) | ((random.randrange(2048) + 1) << 4)})" for i, pe in alvo)
psql(f'update data."Item" i set "PetExperience" = v.pe from (values {valores}) as v(id, pe) where i."Id" = v.id')
print(f"gravado: {len(alvo)} itens")
