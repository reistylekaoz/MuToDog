"""Dungeon das 3 etapas no Dungeon original (16/11, dono: "Está errado o mapa, você fez a dungeon em Deep Dungeon, o certo
seria nos mapas que deixamos parados, Dungeon, Dungeon 2 e Dungeon 3, o player é transportado para esses mapas em
instância própria").
Cria no OpenMU o mapa 90 "Dungeon" com o terreno de antes do Deep Dungeon (ferramentas/deep_dungeon/antes.json), sem
spots, sem portais e sem warp (ninguem de fora entra: so a instancia do mini game). SafezoneMap = Deep Dungeon (mapa 1):
fim da dungeon, Hardcore e quem loga la dentro sem instancia voltam pro Deep Dungeon. A entrada do mini game passa a ser
a chegada do antigo Dungeon 1 (107..110, 247); as etapas 2 e 3 comecam nas chegadas do Dungeon 2 (232, 126) e 3 (3, 84)
(DungeonEtapasContext.Andares). O cliente le godot/dados/mundo91 (copia de s6/mundo2_godot, pacote mapas/mundo91.pck).
  python3 ferramentas/dungeon_mapa_original.py           -> cria (ou refaz) e aponta o mini game
  python3 ferramentas/dungeon_mapa_original.py --voltar  -> o mini game volta pro Deep Dungeon e o mapa 90 sai
Reinicie o OpenMU depois."""
import json, os, subprocess, sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PG = os.path.expanduser("~/.local/opt/pgsql17/usr/pgsql-17")
MAPA1 = "00000300-0001-0000-0000-000000000000"
MAPA90 = "00000300-005a-0000-0000-000000000000"
PORTAO = "00000300-005a-0001-0000-000000000000"
PORTAO_DEEP = "2b32a101-0000-7a2b-d34c-1825dcb108e0"   # a entrada de antes (chegada do warp 8 no Deep Dungeon)
MINIGAME = "00000500-0008-0001-0000-000000000000"
# 16/11: o Deep Dungeon nao tinha portao de nascimento (quem morre nele vai pra Lorencia), e o mapa 90 manda pra ele:
# fim da dungeon, Hardcore e logout la dentro davam "Deep Dungeon has no spawn gate". Este nasce na chegada (124..126, 120).
NASCE_DEEP = "00000300-0001-005a-0000-000000000000"


def psql(sql):
    r = subprocess.run([f"{PG}/bin/psql", "-h", os.path.join(RAIZ, "sock"), "-U", "postgres", "-d", "openmu", "-At", "-v",
                        "ON_ERROR_STOP=1"], input=sql, env={**os.environ, "PGPASSWORD": "local",
                        "LD_LIBRARY_PATH": f"{PG}/lib"}, capture_output=True, text=True)
    if r.returncode:
        sys.exit(r.stderr)
    return r.stdout


if "--voltar" in sys.argv:
    print(psql(f'''begin;
update config."MiniGameDefinition" set "EntranceId" = '{PORTAO_DEEP}' where "Id" = '{MINIGAME}';
delete from config."ExitGate" where "Id" in ('{PORTAO}', '{NASCE_DEEP}');
delete from config."GameMapDefinitionDropItemGroup" where "GameMapDefinitionId" = '{MAPA90}';
delete from config."GameServerConfigurationGameMapDefinition" where "GameMapDefinitionId" = '{MAPA90}';
delete from config."GameMapDefinition" where "Id" = '{MAPA90}';
commit;'''))
    sys.exit()

terreno = json.load(open(os.path.join(RAIZ, "ferramentas", "deep_dungeon", "antes.json")))["terreno"]
assert len(terreno) == 2 * (3 + 256 * 256), len(terreno)
print(psql(f'''begin;
insert into config."GameMapDefinition" ("Id", "SafezoneMapId", "BattleZoneId", "GameConfigurationId", "Number", "Name",
  "TerrainData", "ExpMultiplier", "Discriminator")
select '{MAPA90}', '{MAPA1}', null, "GameConfigurationId", 90, 'Dungeon', decode('{terreno}', 'hex'), "ExpMultiplier",
  "Discriminator" from config."GameMapDefinition" where "Id" = '{MAPA1}'
on conflict ("Id") do update set "TerrainData" = excluded."TerrainData", "SafezoneMapId" = excluded."SafezoneMapId";
insert into config."GameServerConfigurationGameMapDefinition" ("GameServerConfigurationId", "GameMapDefinitionId")
select "GameServerConfigurationId", '{MAPA90}' from config."GameServerConfigurationGameMapDefinition"
where "GameMapDefinitionId" = '{MAPA1}' on conflict do nothing;
insert into config."GameMapDefinitionDropItemGroup" ("GameMapDefinitionId", "DropItemGroupId")
select '{MAPA90}', "DropItemGroupId" from config."GameMapDefinitionDropItemGroup"
where "GameMapDefinitionId" = '{MAPA1}' on conflict do nothing;
insert into config."ExitGate" ("Id", "MapId", "X1", "Y1", "X2", "Y2", "Direction", "IsSpawnGate")
values ('{PORTAO}', '{MAPA90}', 107, 247, 110, 247, 1, false) on conflict ("Id") do nothing;
insert into config."ExitGate" ("Id", "MapId", "X1", "Y1", "X2", "Y2", "Direction", "IsSpawnGate")
values ('{NASCE_DEEP}', '{MAPA1}', 124, 120, 126, 120, 1, true) on conflict ("Id") do nothing;
update config."MiniGameDefinition" set "EntranceId" = '{PORTAO}' where "Id" = '{MINIGAME}';
commit;
select "Number", length("TerrainData") from config."GameMapDefinition" where "Id" = '{MAPA90}';
select "EntranceId" from config."MiniGameDefinition" where "Id" = '{MINIGAME}';'''))
