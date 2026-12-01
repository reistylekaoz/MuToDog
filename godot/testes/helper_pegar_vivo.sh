#!/bin/bash
# MU Helper recolhe tudo do chao que esta na configuracao (12/11, Murilo: "estou vendo casos onde ele ta ignorando
# itens no chao"): testgmDk larga 6 joias espalhadas ate 5 tiles, volta pro meio, liga o helper (so joias, pegar 6) e
# as 6 tem que entrar na mochila. Tira as joias da mochila no fim (joia empilha: conta a pilha). Precisa de ./servidor.sh ligar-teste.
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd); P=$HOME/.local/opt/pgsql17/usr/pgsql-17; export LD_LIBRARY_PATH=$P/lib PGPASSWORD=local
G=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
Q="$P/bin/psql -h $RAIZ/sock -U postgres -d openmu -At"; falhas=0
INV="(select \"InventoryId\" from data.\"Character\" where \"Name\"='testgmDk')"
ANTES=$($Q -c "select coalesce(string_agg(\"Id\"::text, ','), '') from data.\"Item\" where \"ItemStorageId\"=$INV")
SOMA="select coalesce(sum(greatest(i.\"Durability\",1)),0)::int from data.\"Item\" i join config.\"ItemDefinition\" d on d.\"Id\"=i.\"DefinitionId\" where i.\"ItemStorageId\"=$INV and d.\"Group\"=14 and d.\"Number\"=13"
B0=$($Q -c "$SOMA")
confere() { if [ "$1" = "$2" ]; then echo "ok    $3"; else echo "FALHA $3 ($1)"; falhas=$((falhas+1)); fi; }
# 6 joias (Bless 14,13 e Soul 14,14) em volta, cada uma a 3-5 tiles do meio
R="w:o"
for d in ${SPOTS:-"4,0" "-4,0" "0,4" "-3,-3" "3,3" "-5,0"}; do R="$R;w:@$d;d:/item_14_13"; done
R="$R;w:@0,0;s:helper;e:40;s:helperfim"
MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu timeout 220 $G --headless --path . -- --auto testgm,testgm,testgmDk \
  --roteiro "$R" --sair 170 2>&1 | grep -E "TESTE (helper|roteiro andou|roteiro diz)" | cut -c1-120
B1=$($Q -c "$SOMA")
confere "$((B1 - B0))" "6" "as 6 joias do chao entraram na mochila ($B0 -> $B1)"
[ "$B1" -gt "$B0" ] && $Q -c "update data.\"Item\" i set \"Durability\"=greatest(i.\"Durability\"-($B1-$B0),1) from config.\"ItemDefinition\" d where d.\"Id\"=i.\"DefinitionId\" and i.\"ItemStorageId\"=$INV and d.\"Group\"=14 and d.\"Number\"=13 and i.\"Durability\">$B1-$B0" | sed "s/^/pilha: /"
[ -n "$ANTES" ] && $Q -c "delete from data.\"Item\" where \"ItemStorageId\"=$INV and \"Id\" not in (select unnest(string_to_array('$ANTES', ','))::uuid)" | sed 's/^/limpou: /'
echo "falhas: $falhas"
