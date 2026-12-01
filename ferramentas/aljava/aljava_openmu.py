#!/usr/bin/env python3
"""Aljava T5 no OpenMU daqui (14/11, o Murilo: "as flechas tanto pro arco quanto pro crossbow nao consomem mais
flechas, elas sao ilimitadas, e a quiver tambem tem o mesmo efeito").

Item 4,30 "Quiver T5": copia das Arrows (4,15) com IsAmmunition, 1x1, durabilidade 255, mesmas classes
e os mesmos power-ups de municao (bonus 0 no nivel 0; nivel maximo 0, entao nao mexe em dano). Serve pro arco e pro
crossbow (o OpenMU nao confere o tipo da municao). Nao gasta: chave ChavesEstudo.FlechasIlimitadas no servidor
(ferramentas/openmu-flechas-master.patch). Slot: "Left or Right Hand" (0 ou 1): o 2o slot de arma de quem joga, do lado oposto da arma (arco fica no 1 e a
aljava no 0; crossbow no 0 e a aljava no 1; o patch deixa a municao do lado da crossbow).
Drop (o Murilo: "cai na Box of Weapon 5"): entra na lista da Box of Weapon +5 (14,154 nivel 12), sorteada por igual
com as armas dela (8 armas + aljava = 1/9 por caixa).
Modelo no cliente: o das Arrows de placeholder (ferramentas/aljava/instalar_cliente.py) ate a arte ser escolhida.

Uso: python3 ferramentas/aljava/aljava_openmu.py            grava
     python3 ferramentas/aljava/aljava_openmu.py --voltar   tira o item (e as aljavas que existirem)
Depois: reinicie o OpenMU (kill -9 no dotnet; o vigia religa com sockmu).
"""
import os
import subprocess
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SOCK = os.path.join(RAIZ, "sock")
P = os.path.expanduser("~/.local/opt/pgsql17/usr/pgsql-17")
ARROWS = "00000080-0004-000f-0000-000000000000"
ALJAVA = "00000080-0004-001e-0000-000000000000"
DUAS_MAOS = "00000086-0001-0000-0000-000000000000"   # ItemSlotType "Left or Right Hand" (0;1)
BOX_WEAPON_5 = "00000200-0e9a-000c-0000-000000000154"
COLS = ('"ItemSlotId", "ConsumeEffectId", "SkillId", "GameConfigurationId", "Width", "Height", "DropsFromMonsters", '
        '"IsAmmunition", "IsBoundToCharacter", "DropLevel", "Durability", "Group", "Value", '
        '"MaximumSockets", "PetExperienceFormula", "StorageLimitPerCharacter", "MaximumDropLevel", "IsQuestItem", '
        '"IsDroppable", "IsPersonalStoreSellable", "IsRepairable", "IsSellableToNpc", "IsStorable", "IsTradable"')


def psql(sql):
    r = subprocess.run([os.path.join(P, "bin", "psql"), "-h", SOCK, "-U", "postgres", "-d", "openmu", "-At",
                        "-v", "ON_ERROR_STOP=1", "-c", sql], capture_output=True, text=True,
                       env=dict(os.environ, LD_LIBRARY_PATH=os.path.join(P, "lib")))
    if r.returncode:
        sys.exit(r.stderr)
    return r.stdout.strip()


def gravar():
    if psql(f'''select 1 from config."ItemDefinition" where "Id" = '{ALJAVA}' '''):
        sys.exit("ja gravado (rode --voltar antes)")
    psql(f'''begin;
        insert into config."ItemDefinition" ("Id", "Number", "Name", "MaximumItemLevel", {COLS})
            select '{ALJAVA}', 30, 'Quiver T5', 0, {COLS} from config."ItemDefinition" where "Id" = '{ARROWS}';
        update config."ItemDefinition" set "DropsFromMonsters" = false, "Value" = 0, "ItemSlotId" = '{DUAS_MAOS}' where "Id" = '{ALJAVA}';
        insert into config."ItemDropItemGroupItemDefinition" values ('{BOX_WEAPON_5}', '{ALJAVA}');
        insert into config."ItemDefinitionCharacterClass"
            select '{ALJAVA}', "CharacterClassId" from config."ItemDefinitionCharacterClass" where "ItemDefinitionId" = '{ARROWS}';
        insert into config."ItemBasePowerUpDefinition" ("Id", "TargetAttributeId", "BonusPerLevelTableId", "ItemDefinitionId", "BaseValue", "AggregateType")
            select gen_random_uuid(), "TargetAttributeId", "BonusPerLevelTableId", '{ALJAVA}', "BaseValue", "AggregateType"
            from config."ItemBasePowerUpDefinition" where "ItemDefinitionId" = '{ARROWS}';
        commit;''')
    print("gravado: 4,30 Quiver T5")


def voltar():
    psql(f'''begin;
        delete from data."ItemOptionLink" where "ItemId" in (select "Id" from data."Item" where "DefinitionId" = '{ALJAVA}');
        delete from data."Item" where "DefinitionId" = '{ALJAVA}';
        delete from config."ItemDropItemGroupItemDefinition" where "ItemDefinitionId" = '{ALJAVA}';
        delete from config."ItemBasePowerUpDefinition" where "ItemDefinitionId" = '{ALJAVA}';
        delete from config."ItemDefinitionCharacterClass" where "ItemDefinitionId" = '{ALJAVA}';
        delete from config."ItemDefinition" where "Id" = '{ALJAVA}';
        commit;''')
    print("tirado: 4,30")


voltar() if "--voltar" in sys.argv else gravar()
