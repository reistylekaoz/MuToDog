"""Gear Score de cada personagem do banco local (14/11), pela mesma conta do GearScore.cs / dica_item.gd:
base (dados/gear_score_base.json) + nivel + linhas de excelente (tier pelo Level do link, 1 se nao tiver)
+ sorte 15 + skill 10 + opcao 5 por degrau + ancient 25, nos slots 0..11 e 237..239.
python3 gs_distribuicao.py  -> uma linha por personagem, do maior pro menor"""
import json, os, subprocess

os.environ['LD_LIBRARY_PATH'] = os.path.expanduser('~/.local/opt/pgsql17/usr/pgsql-17/lib')
raiz = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
BASE = json.load(open(os.path.join(raiz, 'godot', 'dados', 'gear_score_base.json')))
NIVEL = [0, 3, 6, 9, 12, 15, 18, 21, 24, 27, 35, 43, 52, 65, 80, 100]
TIER = [0, 6, 12, 20, 30, 45]
ASA1 = {'12,0', '12,1', '12,2', '12,41'}
SQL = '''select c."Name", d."Group", d."Number", i."Level", i."HasSkill", i."ItemSlot",
 coalesce(string_agg(t."Name" || '~' || coalesce(l."Level", 0), '#'), '')
from data."Character" c join data."Item" i on i."ItemStorageId" = c."InventoryId"
join config."ItemDefinition" d on d."Id" = i."DefinitionId"
left join data."ItemOptionLink" l on l."ItemId" = i."Id"
left join config."IncreasableItemOption" o on o."Id" = l."ItemOptionId"
left join config."ItemOptionType" t on t."Id" = o."OptionTypeId"
where (i."ItemSlot" between 0 and 11 or i."ItemSlot" between 237 and 239) and i."Durability" > 0
group by c."Name", d."Group", d."Number", i."Level", i."HasSkill", i."ItemSlot", i."Id"'''
sock = os.path.join(raiz, 'sock')
saida = subprocess.run(['psql', '-h', sock, '-U', 'postgres', '-d', 'openmu', '-At', '-F', '\t', '-c', SQL],
                       capture_output=True, text=True, check=True).stdout
gs = {}
for linha in saida.strip().splitlines():
    nome, g, n, lv, sk, slot, ops = linha.split('\t')
    k = '%s,%s' % (g, n)
    if k not in BASE:
        continue
    s = BASE[k] + NIVEL[min(int(lv), 15)]
    for op in filter(None, ops.split('#')):
        tipo, nv = op.split('~')[0].split('||')[0], int(op.rsplit('~', 1)[1])
        if tipo.startswith('Excellent') and k not in ASA1:
            s += TIER[min(max(nv, 1), 5)]
        elif tipo.startswith('Luck'):
            s += 15
        elif tipo == 'Option':
            s += 5 * min(nv, 7)
        elif tipo == 'Ancient Option':
            s += 25
    if sk == 't':
        s += 10
    gs[nome] = gs.get(nome, 0) + s
for nome, v in sorted(gs.items(), key=lambda x: -x[1]):
    print('%6d  %s' % (v, nome))
