#!/bin/bash
# Jewel of Shimmer (14,151) contra o OpenMU daqui (../servidor.sh ligar-teste, patch ferramentas/openmu-joia-shimmer.patch e
# ferramentas/joia_shimmer_openmu.py gravado). Antes, com a conta fora do jogo, os itens na mochila:
#   for a in "13 8 0 1" "13 12 0 1" "13 10 0 1" "0 1 0 1" "14 151 0 17"; do ferramentas/dar_item.sh test1 test1 test1Dk $a; done
#   (Ring of Ice, Pendant of Lighting, Transformation Ring, Short Sword e 17 joias)
# Usa 16 joias no anel (15 sobem de +0 a +15, a 16a e recusada), 1 no pendente, 1 no anel de transformacao e 1 na
# espada (recusadas). Confere no banco: anel +15, pendente +1, os outros +0 e 1 joia sobrando.
# Uso: testes/shimmer_vivo.sh [slot do anel] [slot do pendente] [slot da transformacao] [slot da espada]
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd)
GODOT=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
P=$HOME/.local/opt/pgsql17/usr/pgsql-17
[ -S "$RAIZ/sockmu/44405" ] || { echo "ligue antes: $RAIZ/servidor.sh ligar-teste"; exit 2; }
ANEL=${1:-39} PEND=${2:-48} TRANSF=${3:-49} ESPADA=${4:-50}
R="e:3"
for i in $(seq 16); do R="$R;j:14,151:$ANEL"; done
R="$R;j:14,151:$PEND;j:14,151:$TRANSF;j:14,151:$ESPADA;e:4"
MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu \
  timeout 150 "$GODOT" --headless --path . -- --auto test1,test1,test1Dk --roteiro "$R" --sair 60 2>&1 \
  | grep -E "TESTE roteiro joia|SCRIPT ERROR|REDE erro" | sort | uniq -c
sleep 4
q() { LD_LIBRARY_PATH=$P/lib $P/bin/psql -h $RAIZ/sock -U postgres -d openmu -Atc "$1"; }
q "select i.\"ItemSlot\", split_part(d.\"Name\", '||', 1), i.\"Level\" from data.\"Item\" i
   join config.\"ItemDefinition\" d on d.\"Id\" = i.\"DefinitionId\" join data.\"Character\" c on c.\"InventoryId\" = i.\"ItemStorageId\"
   where c.\"Name\" = 'test1Dk' and i.\"ItemSlot\" in ($ANEL, $PEND, $TRANSF, $ESPADA) order by 1"
echo "joias sobrando: $(q "select count(*) from data.\"Item\" i join data.\"Character\" c on c.\"InventoryId\" = i.\"ItemStorageId\"
   where c.\"Name\" = 'test1Dk' and i.\"DefinitionId\" = '00000080-000e-0097-0000-000000000151'")"
