#!/usr/bin/env python3
"""Ranking ao vivo no site (27/11, o Murilo: "o ranking tem de ser por level/reset e gearscore").
Cria no banco do OpenMU, schema estudo:
- estudo.gs_base: a base de gear score de cada item (godot/dados/gear_score_base.json, a mesma do GearScore.cs) e a
  geração da asa;
- estudo.ranking: por personagem (sem as contas de GM), nível, master, resets, grand resets e o gear score dos itens
  equipados, na conta do GearScore.cs (base + nível + linhas excelentes/asa pelo tier + sorte + skill + opção + ancient;
  item com durabilidade 0 não conta). O que o banco tem é o último salvamento do servidor;
- estudo.ranking_guildas: guildas por pontos.
As visões são do postgres e o mu_site (o site) só lê elas: ele não enxerga as tabelas do jogo.
Rodar de novo refaz tudo (a base muda quando o gear_score_base.json mudar).
Uso: python3 ferramentas/ranking_site.py"""
import json
import os
import subprocess

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
P = os.path.expanduser("~/.local/opt/pgsql17/usr/pgsql-17")
LEVEL, MASTER = "560931ad-0901-4342-b7f4-fd2e2fcc0563", "70cd8c10-391a-4c51-9aa4-a854600e3a9f"
RESETS, GRAND = "89a891a7-f9f9-4ab5-af36-12056e53a5f7", "6b1e4c2a-8f3d-4e5b-9a7c-2d4f6e8a0b13"
EXC, ASA, SORTE, OPCAO = ("6487c498-58e0-48e5-b409-35d7598313fc", "55cb57a7-4fc6-47bb-9fee-84e6c4ebce95",
                          "3e3e9be8-4e16-4f27-a7cf-986d48454d76", "f193f91e-86d7-4456-add8-a3667e731303")
# as asas do GearScore.cs: a de 1a geração não soma linhas; as outras somam até 4 (item comum até 6)
ASA1 = {(12, 0), (12, 1), (12, 2), (12, 41)}
ASA2 = {(12, 3), (12, 4), (12, 5), (12, 6), (12, 42), (12, 49), (13, 30)}
ASA3 = {(12, 36), (12, 37), (12, 38), (12, 39), (12, 40), (12, 43), (12, 50)}


def psql(sql):
    r = subprocess.run([os.path.join(P, "bin", "psql"), "-h", os.path.join(RAIZ, "sock"), "-U", "postgres", "-d", "openmu",
                        "-v", "ON_ERROR_STOP=1", "-At", "-F", "\t"], input=sql, capture_output=True, text=True,
                       env={**os.environ, "LD_LIBRARY_PATH": os.path.join(P, "lib")})
    if r.returncode:
        raise SystemExit(r.stderr)
    return r.stdout


base = json.load(open(os.path.join(RAIZ, "godot/dados/gear_score_base.json")))
linhas = []
for k, v in sorted(base.items()):
    g, n = (int(x) for x in k.split(","))
    ger = 1 if (g, n) in ASA1 else 2 if (g, n) in ASA2 else 3 if (g, n) in ASA3 else 0
    linhas.append(f"({g},{n},{int(v)},{ger})")

print(psql(f"""
begin;
create table if not exists estudo.gs_base (grupo smallint not null, numero smallint not null, base int not null,
    asa smallint not null default 0, primary key (grupo, numero));
truncate estudo.gs_base;
insert into estudo.gs_base values {",".join(linhas)};

create or replace view estudo.ranking as
with item as (
    select c."Id" personagem,
        b.base + (array[0,3,6,9,12,15,18,21,24,27,35,43,52,65,80,100])[least(greatest(i."Level", 0), 15) + 1]
        + case when b.asa = 1 then 0 else coalesce((
            select sum((array[0,6,12,20,30,45])[(case when l."Level" between 1 and 5 then l."Level" else 3 end) + 1])
            from data."ItemOptionLink" l join config."IncreasableItemOption" o on o."Id" = l."ItemOptionId"
            where l."ItemId" = i."Id" and o."OptionTypeId" in ('{EXC}', '{ASA}')
              and o."Number" between 1 and case when b.asa > 0 then 4 else 6 end), 0) end
        + case when exists (select 1 from data."ItemOptionLink" l join config."IncreasableItemOption" o on o."Id" = l."ItemOptionId"
            where l."ItemId" = i."Id" and o."OptionTypeId" = '{SORTE}') then 15 else 0 end
        + case when i."HasSkill" then 10 else 0 end
        + 5 * least(greatest(coalesce((select max(l."Level") from data."ItemOptionLink" l
            join config."IncreasableItemOption" o on o."Id" = l."ItemOptionId"
            where l."ItemId" = i."Id" and o."OptionTypeId" = '{OPCAO}'), 0), 0), 7)
        + case when exists (select 1 from data."ItemItemOfItemSet" s join config."ItemOfItemSet" os on os."Id" = s."ItemOfItemSetId"
            where s."ItemId" = i."Id" and os."AncientSetDiscriminator" <> 0) then 25 else 0 end pontos
    from data."Character" c
    join data."Item" i on i."ItemStorageId" = c."InventoryId" and (i."ItemSlot" between 0 and 11 or i."ItemSlot" in (237, 238))
        and i."Durability" > 0
    join config."ItemDefinition" d on d."Id" = i."DefinitionId"
    join estudo.gs_base b on b.grupo = d."Group" and b.numero = d."Number"
)
select c."Name"::text nome, split_part(cc."Name", '||', 1) classe,
    coalesce(lv."Value", 1)::int nivel, coalesce(ms."Value", 0)::int master,
    coalesce(rs."Value", 0)::int resets, coalesce(gr."Value", 0)::int grand_resets,
    coalesce((select sum(pontos) from item where item.personagem = c."Id"), 0)::int gear_score,
    split_part(coalesce(m."Name", ''), '||', 1) mapa, coalesce(gu."Name", '')::text guilda, c."Experience" experiencia
from data."Character" c
join data."Account" a on a."Id" = c."AccountId" and a."State" <> 2
join config."CharacterClass" cc on cc."Id" = c."CharacterClassId"
left join data."StatAttribute" lv on lv."CharacterId" = c."Id" and lv."DefinitionId" = '{LEVEL}'
left join data."StatAttribute" ms on ms."CharacterId" = c."Id" and ms."DefinitionId" = '{MASTER}'
left join data."StatAttribute" rs on rs."CharacterId" = c."Id" and rs."DefinitionId" = '{RESETS}'
left join data."StatAttribute" gr on gr."CharacterId" = c."Id" and gr."DefinitionId" = '{GRAND}'
left join config."GameMapDefinition" m on m."Id" = c."CurrentMapId"
left join guild."GuildMember" gm on gm."Id" = c."Id" left join guild."Guild" gu on gu."Id" = gm."GuildId";

create or replace view estudo.ranking_guildas as
select g."Name"::text nome, count(gm."Id")::int membros, coalesce(max(case when gm."Status" = 2 then c."Name" end), '')::text mestre,
    coalesce(g."Score", 0)::int pontos
from guild."Guild" g left join guild."GuildMember" gm on gm."GuildId" = g."Id" left join data."Character" c on c."Id" = gm."Id"
group by g."Id";

grant usage on schema estudo to mu_site;
grant select on estudo.ranking, estudo.ranking_guildas to mu_site;
commit;
select count(*) || ' itens com base' from estudo.gs_base;
"""))
