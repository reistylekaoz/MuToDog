#!/usr/bin/env python3
"""Joias da casa no OpenMU daqui, nenhuma cai de monstro (05/11, o Murilo: "As joias de luck, skill e cintilante nao
dropam de monstros, depois iremos organizar onde o jogador ira conseguir elas").

- Jewel of Luck (14,152, azul): chance de por Luck no item (LuckJewelConsumeHandlerPlugIn).
- Jewel of Skill (14,153, amarela): chance de por a skill numa arma sem ela (SkillJewelConsumeHandlerPlugIn).
- Jewel of Excellent (14,156, verde, 14/11): mais um adicional excelente no item excelente, ate 4
  (ExcellentJewelConsumeHandlerPlugIn).
- Jewel of Corruption (14,157, roxo escuro, 14/11): sorteia de novo todos os adicionais excelentes do item, os tiers e
  os 2 Excellent Bonus Options; a quantidade de adicionais fica (CorruptedJewelConsumeHandlerPlugIn).
- Jewel of Shimmer (14,151): grava por joia_shimmer_openmu.py; aqui sai o grupo de drop dela.
Item: copia da Jewel of Bless (1x1, durabilidade 1, DropsFromMonsters falso), como a Shimmer.
Plug-ins: ferramentas/openmu-joias-sorte-habilidade.patch e openmu-joias-excelente-corrompida.patch. Pra testar: ferramentas/dar_item.sh ... 14 152 0 1.

Uso: python3 ferramentas/joias_casa_openmu.py            grava
     python3 ferramentas/joias_casa_openmu.py --voltar   tira Luck, Skill, Excellent e Corruption (itens e joias que existirem)
Depois: reinicie o OpenMU (a configuracao so e lida na partida).
"""
import os
import subprocess
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOCK = os.path.join(RAIZ, "sock")
P = os.path.expanduser("~/.local/opt/pgsql17/usr/pgsql-17")
BLESS = "00000080-000e-000d-0000-000000000000"
SHIMMER_DROP = "00000200-0004-0097-0000-000000000151"
JOIAS = [(152, "Jewel of Luck", "00000080-000e-0098-0000-000000000152"),
         (153, "Jewel of Skill", "00000080-000e-0099-0000-000000000153"),
         (156, "Jewel of Excellent", "00000080-000e-009c-0000-000000000156"),
         (157, "Jewel of Corruption", "00000080-000e-009d-0000-000000000157")]
COLS = ('"ItemSlotId", "ConsumeEffectId", "SkillId", "GameConfigurationId", "Width", "Height", "DropsFromMonsters", '
        '"IsAmmunition", "IsBoundToCharacter", "DropLevel", "MaximumItemLevel", "Durability", "Group", "Value", '
        '"MaximumSockets", "PetExperienceFormula", "StorageLimitPerCharacter", "MaximumDropLevel", "IsQuestItem", '
        '"IsDroppable", "IsPersonalStoreSellable", "IsRepairable", "IsSellableToNpc", "IsStorable", "IsTradable"')


def psql(sql):
    r = subprocess.run([os.path.join(P, "bin", "psql"), "-h", SOCK, "-U", "postgres", "-d", "openmu", "-At",
                        "-v", "ON_ERROR_STOP=1", "-c", sql],
                       capture_output=True, text=True, env={**os.environ, "LD_LIBRARY_PATH": os.path.join(P, "lib")})
    if r.returncode:
        sys.exit(r.stderr)
    return r.stdout.strip()


def sem_drop_shimmer():
    psql(f"""begin;
delete from config."GameMapDefinitionDropItemGroup" where "DropItemGroupId" = '{SHIMMER_DROP}';
delete from config."DropItemGroupItemDefinition" where "DropItemGroupId" = '{SHIMMER_DROP}';
delete from config."DropItemGroup" where "Id" = '{SHIMMER_DROP}';
update config."ItemDefinition" set "DropsFromMonsters" = false where "Group" = 14 and "Number" in (151, 152, 153, 156, 157);
commit;""")


def gravar():
    for numero, nome, item in JOIAS:
        if psql(f'select 1 from config."ItemDefinition" where "Group" = 14 and "Number" = {numero}'):
            print(f"ja existe 14,{numero}")
            continue
        psql(f"""insert into config."ItemDefinition" ("Id", "Number", "Name", {COLS})
  select '{item}', {numero}, '{nome}', {COLS} from config."ItemDefinition" where "Id" = '{BLESS}';""")
        print(f"gravado: {nome} 14,{numero}")
    sem_drop_shimmer()
    print("drop das joias da casa:", psql(f'''select count(*) from config."DropItemGroupItemDefinition" g
  join config."ItemDefinition" d on d."Id" = g."ItemDefinitionId" where d."Group" = 14 and d."Number" in (151, 152, 153, 156, 157)'''),
          "grupos ·", psql('select count(*) from config."ItemDefinition" where "Group" = 14 and "Number" in (151, 152, 153, 156, 157) '
                           'and "DropsFromMonsters"'), "caem de monstro")


def voltar():
    for numero, nome, item in JOIAS:
        psql(f"""begin;
delete from data."Item" where "DefinitionId" = '{item}';
delete from config."ItemDefinition" where "Id" = '{item}';
commit;""")
        print(f"voltou: {nome} fora do banco")


if __name__ == "__main__":
    voltar() if "--voltar" in sys.argv else gravar()
