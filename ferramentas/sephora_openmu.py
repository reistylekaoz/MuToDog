#!/usr/bin/env python3
"""Sephora, Rainha das Cinzas, no banco do OpenMU (06/11/2026, pedido do Murilo: "coloque ela em Devias 3 pra testarmos").

Monstro 900 (DisputaDano.Bosses no servidor, Boneco.SEPHORA no cliente), um so, em Devias 3 perto do portao
(222,216, no meio dos Elite Yeti). Drop: joias e ancient do Chaos Castle 6, ate 5 itens, e o dono e quem tiver mais
dano acumulado (DisputaDano.cs). Pode rodar de novo: apaga o 900 e grava outra vez. Depois reinicie o OpenMU
(../servidor.sh desligar; ligar).
Uso: python3 ferramentas/sephora_openmu.py
"""
import os
import subprocess

NUMERO = 900
ID = '00000600-0384-0000-0000-000000000000'      # 0x384 = 900, no padrao dos outros monstros
SPAWN = '00000602-0002-0384-0000-000000000000'
X, Y = 222, 216
RESPAWN = '00:02:00'   # teste: volta em 2 minutos
CONFIG = '00000001-0001-0000-0000-000000000000'
DEVIAS = '00000300-0002-0000-0000-000000000000'
DROPS = [
    '00000200-0017-0001-0600-000000000000',   # Rewarded jewels for Chaos Castle 6 (90 %)
    '00000200-0017-0002-0600-000000000000',   # Rewarded ancient items for Chaos Castle 6 (60 %)
]
ATRIBUTOS = {
    'Level': 100,
    'Maximum Health': 150000000,   # 10 barras de 15 milhoes (BarraBoss.BARRAS)
    'Base Defense': 150,
    'Defense Rate (PvM)': 200,
    'Attack Rate (PvM)': 600,
    'Minimum Physical Base Damage': 250,
    'Maximum Physical Base Damage': 320,
    'Ice Resistance': 0.1, 'Poison Resistance': 0.1, 'Fire Resistance': 0.1, 'Water Resistance': 0.1,
    'Lightning Resistance': 0.1, 'Earth Resistance': 0.1, 'Wind Resistance': 0.1,
}

PG = os.path.expanduser('~/.local/opt/pgsql17/usr/pgsql-17')
SOCK = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'sock')


def sql(comando):
    r = subprocess.run([f'{PG}/bin/psql', '-h', SOCK, '-U', 'postgres', '-d', 'openmu', '-v', 'ON_ERROR_STOP=1', '-Atc', comando],
                       env={**os.environ, 'LD_LIBRARY_PATH': f'{PG}/lib', 'PGPASSWORD': 'local'}, capture_output=True, text=True)
    if r.returncode:
        raise SystemExit(r.stderr)
    return r.stdout.strip()


atributos = []
for nome, valor in ATRIBUTOS.items():
    atributos.append(f"""insert into config."MonsterAttribute" ("Id", "AttributeDefinitionId", "MonsterDefinitionId", "Value")
        select gen_random_uuid(), "Id", '{ID}', {valor} from config."AttributeDefinition" where "Designation" = '{nome}';""")
drops = [f"""insert into config."MonsterDefinitionDropItemGroup" ("MonsterDefinitionId", "DropItemGroupId") values ('{ID}', '{d}');""" for d in DROPS]
sql(f"""begin;
delete from config."MonsterSpawnArea" where "MonsterDefinitionId" = '{ID}';
delete from config."MonsterAttribute" where "MonsterDefinitionId" = '{ID}';
delete from config."MonsterDefinitionDropItemGroup" where "MonsterDefinitionId" = '{ID}';
delete from config."MonsterDefinition" where "Id" = '{ID}';
insert into config."MonsterDefinition" ("Id", "GameConfigurationId", "Number", "Designation", "MoveRange", "AttackRange", "ViewRange",
    "MoveDelay", "AttackDelay", "RespawnDelay", "Attribute", "NumberOfMaximumItemDrops", "NpcWindow", "ObjectKind", "IntelligenceTypeName")
    values ('{ID}', '{CONFIG}', {NUMERO}, 'Séphora', 3, 3, 7, '00:00:00.6', '00:00:01.6', '{RESPAWN}', 2, 5, 0, 0, '');
{' '.join(atributos)}
{' '.join(drops)}
insert into config."MonsterSpawnArea" ("Id", "MonsterDefinitionId", "GameMapId", "X1", "Y1", "X2", "Y2", "Direction", "Quantity", "SpawnTrigger", "WaveNumber")
    values ('{SPAWN}', '{ID}', '{DEVIAS}', {X}, {Y}, {X}, {Y}, 0, 1, 0, 0);
commit;""")
print(sql(f"""select d."Number", d."Designation", count(a.*) from config."MonsterDefinition" d
    left join config."MonsterAttribute" a on a."MonsterDefinitionId" = d."Id" where d."Id" = '{ID}' group by 1, 2"""))
print(sql(f"""select "X1", "Y1", "Quantity" from config."MonsterSpawnArea" where "MonsterDefinitionId" = '{ID}'"""))
