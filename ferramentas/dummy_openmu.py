"""Boneco de treino em Lorencia (16/11, o dono: "Faz um dummy na saída de baixo de lorencia, onde o jogador pode bater e
testar o dano do personagem"). Monstro 924 "Boneco de Treino" (clone do Bull Fighter) em 140,84, do lado direito da estrada
logo depois da saida de baixo a esquerda (131..136, 89; escolhida por ele). Nao anda, nao ve e nao revida (alcances 0),
defesa e taxa de defesa 0 (o dano que aparece e o dano cru do personagem), vida de 2 bilhoes que volta cheia abaixo da
metade (AttackableNpcBase.TryHit, openmu-dummy.patch): nunca morre, entao nao da exp, zen nem drop.
  python3 ferramentas/dummy_openmu.py           grava (pode rodar de novo)
  python3 ferramentas/dummy_openmu.py --voltar  tira
Depois: reinicie o OpenMU. Modelo no cliente: ferramentas/dummy (dados/boss/dg_dummy.glb, Boneco.DG 924)."""
import os, subprocess, sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PG = os.path.expanduser("~/.local/opt/pgsql17/usr/pgsql-17")
DEF = "00000924-0000-0000-0000-000000000924"
SPAWN = "00000924-0001-0000-0000-000000000924"
LORENCIA = "00000300-0000-0000-0000-000000000000"
X, Y, DIRECAO = 140, 84, 1
VIDA = 2_000_000_000


def psql(sql):
    r = subprocess.run([f"{PG}/bin/psql", "-h", os.path.join(RAIZ, "sock"), "-U", "postgres", "-d", "openmu", "-At", "-v",
                        "ON_ERROR_STOP=1"], input=sql, env={**os.environ, "PGPASSWORD": "local", "LD_LIBRARY_PATH": f"{PG}/lib"},
                       capture_output=True, text=True)
    if r.returncode:
        sys.exit(r.stderr)
    return r.stdout


TIRA = f'''delete from config."MonsterSpawnArea" where "Id" = '{SPAWN}';
delete from config."MonsterAttribute" where "MonsterDefinitionId" = '{DEF}';
delete from config."MonsterDefinition" where "Id" = '{DEF}';'''
if "--voltar" in sys.argv:
    print(psql(f"begin; {TIRA} commit;"))
    sys.exit()

cols = [c for c in psql('''select column_name from information_schema.columns where table_schema = 'config'
  and table_name = 'MonsterDefinition' order by ordinal_position''').split()
        if c not in ("Id", "Number", "Designation", "MoveRange", "AttackRange", "ViewRange", "NumberOfMaximumItemDrops", "ObjectKind")]
lista = ", ".join(f'"{c}"' for c in cols)
ATR = {"Maximum Health": VIDA, "Base Defense": 0, "Defense Rate (PvM)": 0, "Minimum Physical Base Damage": 0,
       "Maximum Physical Base Damage": 0, "Attack Rate (PvM)": 0, "Level": 1}
valores = " ".join(f'''update config."MonsterAttribute" set "Value" = {v} where "MonsterDefinitionId" = '{DEF}' and
  "AttributeDefinitionId" = (select "Id" from config."AttributeDefinition" where "Designation" = '{k}');''' for k, v in ATR.items())
print(psql(f'''begin; {TIRA}
insert into config."MonsterDefinition" ("Id", "Number", "Designation", "MoveRange", "AttackRange", "ViewRange",
  "NumberOfMaximumItemDrops", "ObjectKind", {lista})
  select '{DEF}', 924, 'Boneco de Treino', 0, 0, 0, 0, 0, {lista} from config."MonsterDefinition" where "Number" = 0;
insert into config."MonsterAttribute" ("Id", "AttributeDefinitionId", "MonsterDefinitionId", "Value")
  select gen_random_uuid(), a."AttributeDefinitionId", '{DEF}', a."Value" from config."MonsterAttribute" a
  join config."MonsterDefinition" d on d."Id" = a."MonsterDefinitionId" where d."Number" = 0;
{valores}
insert into config."MonsterSpawnArea" ("Id", "MonsterDefinitionId", "GameMapId", "X1", "Y1", "X2", "Y2", "Direction", "Quantity",
  "SpawnTrigger", "WaveNumber") values ('{SPAWN}', '{DEF}', '{LORENCIA}', {X}, {Y}, {X}, {Y}, {DIRECAO}, 1, 0, 0);
commit;
select d."Number", d."Designation", a."Designation", m."Value" from config."MonsterAttribute" m
  join config."AttributeDefinition" a on a."Id" = m."AttributeDefinitionId" join config."MonsterDefinition" d on d."Id" = m."MonsterDefinitionId"
  where d."Id" = '{DEF}';
select "X1", "Y1", "GameMapId" from config."MonsterSpawnArea" where "Id" = '{SPAWN}';'''))
