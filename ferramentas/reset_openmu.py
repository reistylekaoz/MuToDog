#!/usr/bin/env python3
"""Reset, grand reset e experiencia do servidor (12/11/2026, pedido do Murilo: "Liga o reset, vamos fazer um
servidor com experiencia x5, teremos 50 resets e 5 grand resets").

- Experiencia x5 (normal e master: GameConfiguration).
- Reset ligado (ResetFeaturePlugIn): nivel 400, volta pro 10, zen 1.000.000 x numero do reset (o 50o custa 50 mi),
  500 pontos x numero do reset no lugar dos pontos (o 50o deixa 25.000), status voltam pra base, /reset ou o Leo.
- Grand reset (GrandResetAction.cs, /grandreset): pede 50 resets e o nivel 400, zen 100 mi x numero do grand reset,
  resets voltam pra 0 e cada grand reset guarda 3.000 pontos pra sempre (somados a todo reset depois). Ate 5.
- Atributo Grand Resets em toda classe e em todo personagem que ja existe.
Os numeros cabem no cliente S6: pontos e status vao em 2 bytes (65.535); no maximo da ~25.000 + 15.000 + niveis.
Pode rodar de novo. Com o servidor desligado (../servidor.sh desligar; rodar; ligar).
Uso: python3 ferramentas/reset_openmu.py
"""
import json
import os
import subprocess
import uuid

EXP = 5
CONFIG = '00000001-0001-0000-0000-000000000000'
RESETS = '89a891a7-f9f9-4ab5-af36-12056e53a5f7'
GRAND = '6b1e4c2a-8f3d-4e5b-9a7c-2d4f6e8a0b13'      # Stats.GrandResets
PLUGIN = '6a9d585d-79d7-4674-b6ea-7e87392fa501'     # ResetFeaturePlugIn
RESET = {
    'ResetLimit': 50, 'RequiredLevel': 400, 'LevelAfterReset': 10,
    'RequiredMoney': 1000000, 'MultiplyRequiredMoneyByResetCount': True,
    'ResetStats': True, 'PointsPerReset': 500, 'MultiplyPointsByResetCount': True, 'ReplacePointsPerReset': True,
    'MoveHome': True, 'LogOut': True,
    'GrandResetLimit': 5, 'ResetsForGrandReset': 50, 'GrandResetMoney': 100000000, 'PointsPerGrandReset': 3000,
}

PG = os.path.expanduser('~/.local/opt/pgsql17/usr/pgsql-17')
SOCK = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'sock')


def sql(comando):
    r = subprocess.run([os.path.join(PG, 'bin', 'psql'), '-h', SOCK, '-U', 'postgres', '-d', 'openmu', '-At',
                        '-v', 'ON_ERROR_STOP=1', '-c', comando], capture_output=True, text=True,
                       env={**os.environ, 'PGPASSWORD': 'local', 'LD_LIBRARY_PATH': os.path.join(PG, 'lib')})
    if r.returncode:
        raise SystemExit(r.stderr)
    return r.stdout.strip()


def main():
    sql(f'update config."GameConfiguration" set "ExperienceRate" = {EXP}, "MasterExperienceRate" = {EXP}')

    atual = json.loads(sql(f'''select "CustomConfiguration" from config."PlugInConfiguration" where "TypeId" = '{PLUGIN}' '''))
    atual.update(RESET)
    texto = json.dumps(atual, indent=2).replace("'", "''")
    sql(f'''update config."PlugInConfiguration" set "IsActive" = true, "CustomConfiguration" = '{texto}' where "TypeId" = '{PLUGIN}' ''')

    sql(f'''insert into config."AttributeDefinition" ("Id", "GameConfigurationId", "Designation", "Description")
            values ('{GRAND}', '{CONFIG}', 'Grand Resets', 'Grand reset quantity of current character')
            on conflict ("Id") do nothing''')
    for classe in sql(f'''select "CharacterClassId" from config."StatAttributeDefinition" where "AttributeId" = '{RESETS}'
                          and "CharacterClassId" not in (select "CharacterClassId" from config."StatAttributeDefinition"
                          where "AttributeId" = '{GRAND}')''').split():
        sql(f'''insert into config."StatAttributeDefinition" ("Id", "AttributeId", "CharacterClassId", "BaseValue", "IncreasableByPlayer")
                values ('{uuid.uuid4()}', '{GRAND}', '{classe}', 0, false)''')
    for personagem in sql(f'''select "Id" from data."Character" where "Id" not in
                              (select "CharacterId" from data."StatAttribute" where "DefinitionId" = '{GRAND}')''').split():
        sql(f'''insert into data."StatAttribute" ("Id", "DefinitionId", "CharacterId", "Value")
                values ('{uuid.uuid4()}', '{GRAND}', '{personagem}', 0)''')

    print('exp:', sql('select "ExperienceRate", "MasterExperienceRate" from config."GameConfiguration"'))
    print('reset ligado:', sql(f'''select "IsActive" from config."PlugInConfiguration" where "TypeId" = '{PLUGIN}' '''))
    print('classes com Grand Resets:', sql(f'''select count(*) from config."StatAttributeDefinition" where "AttributeId" = '{GRAND}' '''))
    print('personagens com Grand Resets:', sql(f'''select count(*) from data."StatAttribute" where "DefinitionId" = '{GRAND}' '''))


if __name__ == '__main__':
    main()
