#!/bin/bash
# Jewel of Excellent (14,156, verde) e Jewel of Corruption (14,157, roxo escuro) contra o OpenMU daqui
# (../servidor.sh ligar-teste, plug-ins de ferramentas/openmu-joias-excelente-corrompida.patch e
# ferramentas/joias_casa_openmu.py gravado). Antes, com a conta fora: test2Dl com uma pilha de 6 de cada joia
#   ferramentas/dar_item.sh test2 test2 test2Dl 14 156 0 1; ... 14 157 0 1; e Durability = 6 nas duas pelo banco
# Rodada 1 (recusas, nao gastam joia): as duas na Leather Pants (49, sem excelente).
# Rodada 2: 4 Excellent na Vine Armor excelente (17, 1 adicional): ganha 3 e para em 4; a 4a e recusada (3 gastas).
# Rodada 3: 1 Corruption na Vine Armor: continua com 4 adicionais, sem repetir, e o sorteio muda (linhas, tiers ou
# semente do Excellent Bonus).
# Uso: testes/joias_excelente_corrompida_vivo.sh [slot do excelente] [slot sem excelente]
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd)
GODOT=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
P=$HOME/.local/opt/pgsql17/usr/pgsql-17
[ -S "$RAIZ/sockmu/44405" ] || { echo "ligue antes: $RAIZ/servidor.sh ligar-teste"; exit 2; }
EXC=${1:-17} LIMPO=${2:-49}
q() { LD_LIBRARY_PATH=$P/lib $P/bin/psql -h $RAIZ/sock -U postgres -d openmu -Atc "$1"; }
INV="from data.\"Item\" i join data.\"Character\" c on c.\"InventoryId\" = i.\"ItemStorageId\" where c.\"Name\" = 'test2Dl'"
joias() { q "select coalesce(sum(i.\"Durability\"), 0) $INV and i.\"DefinitionId\" = '00000080-000e-009c-0000-000000000156'"
          q "select coalesce(sum(i.\"Durability\"), 0) $INV and i.\"DefinitionId\" = '00000080-000e-009d-0000-000000000157'"; }
# adicionais excelentes do item: "numero:tier ..." e a semente (PetExperience)
linhas() { q "select coalesce((select string_agg(o.\"Number\" || ':' || l.\"Level\", ' ' order by o.\"Number\")
  from data.\"ItemOptionLink\" l join config.\"IncreasableItemOption\" o on o.\"Id\" = l.\"ItemOptionId\"
  where l.\"ItemId\" = i.\"Id\" and o.\"OptionTypeId\" = '6487c498-58e0-48e5-b409-35d7598313fc'), '-') || ' | ' || i.\"PetExperience\"
  $INV and i.\"ItemSlot\" = $1"; }
conta() { echo "$1" | cut -d'|' -f1 | wc -w; }
rodar() {
  MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu \
    timeout 150 "$GODOT" --headless --path . -- --auto test2,test2,test2Dl --roteiro "$1" --sair 40 2>&1 \
    | grep -E "TESTE roteiro joia|SCRIPT ERROR|REDE erro" | sort | uniq -c
  sleep 4
}
falhas=0
antes=$(joias | tr '\n' ' ')
echo "joias antes (excellent corruption): $antes · excelente: $(linhas $EXC) · sem excelente: $(linhas $LIMPO)"
rodar "e:3;j:14,156:$LIMPO;j:14,157:$LIMPO;e:4"
r1=$(joias | tr '\n' ' ')
echo "rodada 1 (recusas): $r1 · sem excelente: $(linhas $LIMPO)"
[ "$r1" = "$antes" ] || { echo "FALHA: recusa gastou joia"; falhas=$((falhas + 1)); }
[ "$(linhas $LIMPO | cut -d'|' -f1)" = "- " ] || { echo "FALHA: item sem excelente ganhou adicional"; falhas=$((falhas + 1)); }
l0=$(linhas $EXC)
rodar "e:3;j:14,156:$EXC;j:14,156:$EXC;j:14,156:$EXC;j:14,156:$EXC;e:4"
r2=$(joias | tr '\n' ' ')
l2=$(linhas $EXC)
echo "rodada 2: joias $r2 · excelente: $l0 -> $l2"
[ "$(conta "$l2")" = 4 ] || { echo "FALHA: o item nao ficou com 4 adicionais"; falhas=$((falhas + 1)); }
gastas=$(( $(echo $r1 | cut -d' ' -f1) - $(echo $r2 | cut -d' ' -f1) ))
[ "$gastas" = $((4 - $(conta "$l0"))) ] || { echo "FALHA: gastou $gastas Jewel of Excellent"; falhas=$((falhas + 1)); }
rodar "e:3;j:14,157:$EXC;e:4"
r3=$(joias | tr '\n' ' ')
l3=$(linhas $EXC)
echo "rodada 3: joias $r3 · excelente: $l2 -> $l3"
[ "$(conta "$l3")" = 4 ] || { echo "FALHA: a Corruption mudou a quantidade de adicionais"; falhas=$((falhas + 1)); }
[ "$l3" != "$l2" ] || { echo "FALHA: a Corruption nao mudou nada"; falhas=$((falhas + 1)); }
[ $(( $(echo $r2 | cut -d' ' -f2) - $(echo $r3 | cut -d' ' -f2) )) = 1 ] || { echo "FALHA: a Corruption nao gastou 1 joia"; falhas=$((falhas + 1)); }
echo "falhas: $falhas"
exit $falhas
