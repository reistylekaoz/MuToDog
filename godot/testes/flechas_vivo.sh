#!/bin/bash
# Flechas ilimitadas ao vivo (14/11, o Murilo: "as flechas tanto pro arco quanto pro crossbow nao consomem mais
# flechas, elas sao ilimitadas, e a quiver tambem"). Contra o OpenMU daqui (../servidor.sh ligar-teste, patch
# ferramentas/openmu-flechas-master.patch e ferramentas/aljava/aljava_openmu.py gravado): a testgmElf caca em Devias
# por SEG segundos com a municao na mao (Arrows 4,15; com ALJAVA=1 a mesma peca vira a Quiver T5 4,30 e volta no fim),
# conta os golpes que o servidor mandou e confere no banco que a durabilidade continua 255.
# BESTA=1 (com ALJAVA=1): o arco vira Great Reign Crossbow (4,19) no slot 0, a aljava vai pra mochila e o cliente a veste
# com o botao direito (tem que ir pro slot 1, do lado da crossbow); no fim volta tudo como era.
# Uso: testes/flechas_vivo.sh [SEG]      ALJAVA=1 testes/flechas_vivo.sh      ALJAVA=1 BESTA=1 testes/flechas_vivo.sh
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd)
GODOT=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
[ -S "$RAIZ/sockmu/44405" ] || { echo "ligue antes: $RAIZ/servidor.sh ligar-teste"; exit 2; }
SEG=${1:-30}; NOME=testgmElf
P=$HOME/.local/opt/pgsql17/usr/pgsql-17
q() { LD_LIBRARY_PATH=$P/lib $P/bin/psql -h $RAIZ/sock -U postgres -d openmu -Atc "$1"; }
MUNICAO="select i.\"Id\" from data.\"Item\" i join data.\"Character\" c on c.\"InventoryId\" = i.\"ItemStorageId\"
  join config.\"ItemDefinition\" d on d.\"Id\" = i.\"DefinitionId\" where c.\"Name\" = '$NOME' and i.\"ItemSlot\" in (0, 1) and d.\"IsAmmunition\""
ID=$(q "$MUNICAO" | head -1)
[ -n "$ID" ] || { echo "FALHA: $NOME sem municao na mao"; exit 1; }
DEF0=$(q "select \"DefinitionId\" from data.\"Item\" where \"Id\" = '$ID'")
[ "${ALJAVA:-0}" = 1 ] && q "update data.\"Item\" set \"DefinitionId\" = '00000080-0004-001e-0000-000000000000', \"Level\" = 0 where \"Id\" = '$ID'" >/dev/null
q "update data.\"Item\" set \"Durability\" = 255 where \"Id\" = '$ID'" >/dev/null
SLOT0=$(q "select \"ItemSlot\" from data.\"Item\" where \"Id\" = '$ID'")
if [ "${BESTA:-0}" = 1 ]; then
  INV=$(q "select \"InventoryId\" from data.\"Character\" where \"Name\" = '$NOME'")
  ARCO=$(q "select \"Id\" from data.\"Item\" where \"ItemStorageId\" = '$INV' and \"ItemSlot\" in (0, 1) and \"Id\" <> '$ID'")
  ARCO_DEF=$(q "select \"DefinitionId\" || ' ' || \"ItemSlot\" from data.\"Item\" where \"Id\" = '$ARCO'")
  LIVRE=$(q "select s from generate_series(12, 75) s where s not in (select \"ItemSlot\" from data.\"Item\" where \"ItemStorageId\" = '$INV') limit 1")
  q "update data.\"Item\" set \"ItemSlot\" = $LIVRE where \"Id\" = '$ID'; update data.\"Item\" set \"ItemSlot\" = 0, \"DefinitionId\" = '00000080-0004-0013-0000-000000000000' where \"Id\" = '$ARCO'" >/dev/null
  MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu timeout 60 "$GODOT" --headless --path . -- \
    --auto testgm,testgm,$NOME --roteiro "e:3;u:4,30;e:3" --sair 12 >/dev/null 2>&1
  sleep 3
  echo "crossbow no slot 0, aljava vestida pelo cliente no slot $(q "select \"ItemSlot\" from data.\"Item\" where \"Id\" = '$ID'")"
fi
q "update data.\"Character\" set \"CurrentMapId\" = '00000300-0002-0000-0000-000000000000', \"PositionX\" = 225, \"PositionY\" = 213 where \"Name\" = '$NOME'" >/dev/null
echo "municao: $(q "select d.\"Group\" || ',' || d.\"Number\" || ' ' || split_part(d.\"Name\", '||', 1) from data.\"Item\" i join config.\"ItemDefinition\" d on d.\"Id\" = i.\"DefinitionId\" where i.\"Id\" = '$ID'") dur 255"
GOLPES=$(MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu \
  timeout $((SEG + 40)) "$GODOT" --headless --path . -- --auto testgm,testgm,$NOME --cacar 999 --sair "$SEG" 2>&1 \
  | grep -c "^TESTE golpe ")
sleep 4
DUR=$(q "select \"Durability\" from data.\"Item\" where \"Id\" = '$ID'")
SLOTF=$(q "select \"ItemSlot\" from data.\"Item\" where \"Id\" = '$ID'")
if [ "${BESTA:-0}" = 1 ]; then
  q "update data.\"Item\" set \"ItemSlot\" = 76 where \"Id\" = '$ID'; update data.\"Item\" set \"DefinitionId\" = '${ARCO_DEF% *}', \"ItemSlot\" = ${ARCO_DEF#* } where \"Id\" = '$ARCO'; update data.\"Item\" set \"ItemSlot\" = $SLOT0 where \"Id\" = '$ID'" >/dev/null
fi
[ "${ALJAVA:-0}" = 1 ] && q "update data.\"Item\" set \"DefinitionId\" = '$DEF0' where \"Id\" = '$ID'" >/dev/null
echo "golpes: $GOLPES  durabilidade depois: $DUR"
[ "${BESTA:-0}" = 1 ] && [ "$SLOTF" != 1 ] && { echo "FALHA: a aljava nao ficou no slot 1 ($SLOTF)"; exit 1; }
if [ "$GOLPES" -ge 100 ] && [ "${DUR%%.*}" = 255 ]; then echo "flechas ilimitadas: ok"; else echo "FALHA"; exit 1; fi
