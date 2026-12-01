#!/usr/bin/env python3
"""Dungeon das 3 etapas (15/11, docs/DUNGEON_3_ETAPAS.md): a definicao do mini game no banco do OpenMU.
Tipo 8 (MiniGameType.DungeonEtapas), uma instancia por party (OnePerParty), entrada no meio do Deep Dungeon
(o mesmo portao de chegada do warp 8), 2 min pra party entrar, 1 h de jogo, 3 min pra pegar as caixas, nivel 300.
O resto (hordas, subchefes, bosses, caixas) mora no codigo: openmu/src/GameLogic/MiniGames/DungeonEtapasContext.cs.
  python3 ferramentas/dungeon_etapas_openmu.py          grava (idempotente)
  python3 ferramentas/dungeon_etapas_openmu.py --voltar tira
NPC da entrada (15/11): Guardiao da Dungeon, NPC 913, em 129,121 do Deep Dungeon (zona segura, ao lado da chegada),
olhando pra chegada; falar com ele abre o dialogo (DungeonEtapasGuardiaoTalkPlugIn) e o botao Entrar manda /dungeon.
Depois: reinicie o OpenMU (o servidor so le a configuracao ao ligar)."""
import os, subprocess, sys
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ID = "00000500-0008-0001-0000-000000000000"
CONFIG = "00000001-0001-0000-0000-000000000000"
NPC_DEF = "00000913-0000-0000-0000-000000000913"
NPC_SPAWN = "00000913-0001-0000-0000-000000000913"
NPC = (913, 129, 121, 8)   # numero, x, y, direcao (8 = x-1)
MAPA_DEEP = "00000300-0001-0000-0000-000000000000"
ENTRADA = "2b32a101-0000-7a2b-d34c-1825dcb108e0"   # Deep Dungeon 124..126,120 (chegada do warp 8)


def psql(sql):
    r = subprocess.run(["psql", "-h", os.path.join(RAIZ, "sock"), "-U", "postgres", "-d", "openmu", "-At", "-v",
                        "ON_ERROR_STOP=1", "-c", sql], env={**os.environ, "PGPASSWORD": "local"}, capture_output=True, text=True)
    if r.returncode:
        sys.exit(r.stderr)
    return r.stdout


if "--voltar" in sys.argv:
    print(psql(f'delete from config."MiniGameDefinition" where "Id" = \'{ID}\'; delete from config."MonsterAttribute" where "MonsterDefinitionId" in (select "Id" from config."MonsterDefinition" where "Number" between 914 and 923); delete from config."MonsterDefinition" where "Number" between 914 and 923; delete from config."MonsterSpawnArea" where "Id" = \'{NPC_SPAWN}\'; delete from config."MonsterDefinition" where "Id" = \'{NPC_DEF}\''))
    sys.exit()
psql(f'''insert into config."MiniGameDefinition" ("Id", "EntranceId", "TicketItemId", "GameConfigurationId", "Type", "Name",
  "Description", "GameLevel", "MapCreationPolicy", "EnterDuration", "GameDuration", "ExitDuration", "MaximumPlayerCount",
  "SaveRankingStatistics", "RequiresMasterClass", "MinimumCharacterLevel", "MaximumCharacterLevel",
  "MinimumSpecialCharacterLevel", "MaximumSpecialCharacterLevel", "TicketItemLevel", "AllowParty",
  "ArePlayerKillersAllowedToEnter", "EntranceFee")
values ('{ID}', '{ENTRADA}', null, '{CONFIG}', 8, 'Dungeon das 3 etapas', 'Hordas, subchefes e bosses no Deep Dungeon',
  1, 0, '00:02:00', '01:00:00', '00:03:00', 5, false, false, 300, 400, 300, 400, 0, true, true, 0)
on conflict ("Id") do update set "EntranceId" = excluded."EntranceId", "EnterDuration" = excluded."EnterDuration",
  "GameDuration" = excluded."GameDuration", "ExitDuration" = excluded."ExitDuration",
  "MinimumCharacterLevel" = excluded."MinimumCharacterLevel"''')
print(psql(f'select "Name", "Type", "MapCreationPolicy", "EnterDuration", "GameDuration" from config."MiniGameDefinition" where "Id" = \'{ID}\''))
num, x, y, dire = NPC
psql(f'''insert into config."MonsterDefinition" ("Id","GameConfigurationId","Number","Designation","MoveRange","AttackRange",
  "ViewRange","MoveDelay","AttackDelay","RespawnDelay","Attribute","NumberOfMaximumItemDrops","NpcWindow","ObjectKind",
  "IntelligenceTypeName") select '{NPC_DEF}', "GameConfigurationId", {num}, 'Guardiao da Dungeon', 0, "AttackRange", "ViewRange",
  "MoveDelay", "AttackDelay", "RespawnDelay", "Attribute", 0, 0, 1, "IntelligenceTypeName" from config."MonsterDefinition"
  where "Number" = 240 on conflict ("Id") do nothing;
insert into config."MonsterSpawnArea" ("Id","MonsterDefinitionId","GameMapId","X1","Y1","X2","Y2","Direction","Quantity","SpawnTrigger","WaveNumber")
  values ('{NPC_SPAWN}', '{NPC_DEF}', '{MAPA_DEEP}', {x}, {y}, {x}, {y}, {dire}, 1, 0, 0)
  on conflict ("Id") do update set "X1" = excluded."X1", "Y1" = excluded."Y1", "X2" = excluded."X2", "Y2" = excluded."Y2", "Direction" = excluded."Direction"''')
print(psql(f'select "Number", "Designation" from config."MonsterDefinition" where "Id" = \'{NPC_DEF}\''))

# Subchefes e bosses com 3D proprio (15/11, ferramentas/dungeon_bosses): monstros 914 a 923, clones do monstro que era o
# placeholder (atributos, skill, AI); vida trocada no DungeonEtapasContext. Nome = o do painel aprovado.
CHEFES = [(914, 18, "Ciclope Carniceiro"), (915, 18, "Senhor dos Fantasmas"), (916, 63, "Rainha Larva"),
          (917, 60, "Matriarca Aranha Infernal"), (918, 293, "Cao Infernal Alfa"), (919, 59, "Lorde Arqueiro de Osso"),
          (920, 61, "Arconte Lich do Trovao"), (921, 58, "Behemoth Touro Venenoso"), (922, 350, "Comandante Cavaleiro Sombrio"),
          (923, 350, "Rainha Gorgona do Abismo")]
cols = [c for c in psql('''select column_name from information_schema.columns where table_schema = 'config'
  and table_name = 'MonsterDefinition' order by ordinal_position''').split() if c not in ("Id", "Number", "Designation")]
lista = ", ".join(f'"{c}"' for c in cols)
for num, base, nome in CHEFES:
    mid = f"00000{num}-0000-0000-0000-000000000{num}"
    psql(f'''begin;
delete from config."MonsterAttribute" where "MonsterDefinitionId" = '{mid}';
delete from config."MonsterDefinition" where "Id" = '{mid}';
insert into config."MonsterDefinition" ("Id", "Number", "Designation", {lista})
  select '{mid}', {num}, '{nome}', {lista} from config."MonsterDefinition" where "Number" = {base};
insert into config."MonsterAttribute" ("Id", "AttributeDefinitionId", "MonsterDefinitionId", "Value")
  select gen_random_uuid(), a."AttributeDefinitionId", '{mid}', a."Value" from config."MonsterAttribute" a
  join config."MonsterDefinition" d on d."Id" = a."MonsterDefinitionId" where d."Number" = {base};
commit;''')
print(psql('select "Number", "Designation" from config."MonsterDefinition" where "Number" between 914 and 923 order by 1'))
