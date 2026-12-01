#!/usr/bin/env python3
"""Jewel of Shimmer (Joia Cintilante, 14,151) no OpenMU daqui: a joia da casa que sobe brinco, anel e pendente de +0 a +15.

Precisa do plug-in ShimmerJewelConsumeHandlerPlugIn (ferramentas/openmu-joia-shimmer.patch).
Item: copia da Jewel of Bless (1x1, DropLevel 25, durabilidade 1, valor 150), nome Jewel of Shimmer.
Drop: nenhum desde 05/11 (o Murilo: as joias da casa nao caem de monstro; joias_casa_openmu.py tira o grupo antigo).
Pra testar sem drop: ferramentas/dar_item.sh ... 14 151 0 1 (ou /item 14 151 do GM).

Uso: python3 ferramentas/joia_shimmer_openmu.py            grava
     python3 ferramentas/joia_shimmer_openmu.py --voltar   tira item, grupo de drop e as joias que existirem
Depois: reinicie o OpenMU (a configuracao so e lida na partida).
"""
import os
import subprocess
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOCK = os.path.join(RAIZ, "sock")
BLESS = "00000080-000e-000d-0000-000000000000"
JOIAS = "00000200-0004-0000-0000-000000000000"   # The jewels drop item group (0.1 %)
ITEM = "00000080-000e-0097-0000-000000000151"
GRUPO = "00000200-0004-0097-0000-000000000151"
CHANCE = 0.0001


def psql(sql):
    r = subprocess.run(["psql", "-h", SOCK, "-U", "postgres", "-d", "openmu", "-At", "-v", "ON_ERROR_STOP=1", "-c", sql],
                       capture_output=True, text=True)
    if r.returncode:
        sys.exit(r.stderr)
    return r.stdout.strip()


def gravar():
    if psql('select 1 from config."ItemDefinition" where "Group" = 14 and "Number" = 151'):
        print("ja existe 14,151: nada a gravar")
        return
    cols = ('"ItemSlotId", "ConsumeEffectId", "SkillId", "GameConfigurationId", "Width", "Height", "DropsFromMonsters", '
            '"IsAmmunition", "IsBoundToCharacter", "DropLevel", "MaximumItemLevel", "Durability", "Group", "Value", '
            '"MaximumSockets", "PetExperienceFormula", "StorageLimitPerCharacter", "MaximumDropLevel", "IsQuestItem", '
            '"IsDroppable", "IsPersonalStoreSellable", "IsRepairable", "IsSellableToNpc", "IsStorable", "IsTradable"')
    psql(f"""begin;
insert into config."ItemDefinition" ("Id", "Number", "Name", {cols})
  select '{ITEM}', 151, 'Jewel of Shimmer', {cols} from config."ItemDefinition" where "Id" = '{BLESS}';
commit;""")
    print("gravado: Jewel of Shimmer 14,151 (sem drop)")


def voltar():
    psql(f"""begin;
delete from config."GameMapDefinitionDropItemGroup" where "DropItemGroupId" = '{GRUPO}';
delete from config."DropItemGroupItemDefinition" where "DropItemGroupId" = '{GRUPO}';
delete from config."DropItemGroup" where "Id" = '{GRUPO}';
delete from data."Item" where "DefinitionId" = '{ITEM}';
delete from config."ItemDefinition" where "Id" = '{ITEM}';
commit;""")
    print("voltou: Jewel of Shimmer fora do banco")


if __name__ == "__main__":
    voltar() if "--voltar" in sys.argv else gravar()
