#!/bin/bash
# Rodada 27 ao vivo (colecoes, 12/11): cada personagem tem o seu pedido por peca (nivel, excelentes, luck, adicional;
# Colecoes.PedidoDe). O testgmDk pega o Bronze Set (7..11, 0) igual ao pedido dele (ferramentas/colecoes_pedido.py faz
# a mesma conta) e entrega as 5 pecas pela janela, sem zen; o bonus (+15 de velocidade) liga e volta ao relogar.
# Recusas: peca +0 onde o pedido e +2 e compra sem zen. O carrinho cobra o preco do item pedido.
# Volta o zen, tira a colecao do banco e o que sobrou do teste na mochila. Precisa de ./servidor.sh ligar-teste.
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd); P=$HOME/.local/opt/pgsql17/usr/pgsql-17; export LD_LIBRARY_PATH=$P/lib PGPASSWORD=local
G=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
Q="$P/bin/psql -h $RAIZ/sock -U postgres -d openmu -At"; falhas=0
INV="(select \"InventoryId\" from data.\"Character\" where \"Name\"='testgmDk')"
ZEN=$($Q -c "select \"Money\" from data.\"ItemStorage\" where \"Id\"=$INV")
ANTES=$($Q -c "select coalesce(string_agg(\"Id\"::text, ','), '') from data.\"Item\" where \"ItemStorageId\"=$INV")
PID=$($Q -c "select \"Id\" from data.\"Character\" where \"Name\"='testgmDk'")
$Q -c "delete from estudo.colecao where personagem='$PID'" >/dev/null 2>&1
$Q -c "update data.\"ItemStorage\" set \"Money\"=100000000 where \"Id\"=$INV" >/dev/null
L0=$(( $(wc -l < $RAIZ/openmu.log) + 1 ))
roda() { MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu timeout $(($2 + 40)) $G --headless --path . -- --auto testgm,testgm,testgmDk \
  --roteiro "$1" --sair $2 2>&1 | grep -E "TESTE (colecoes|roteiro pega)" | cut -c1-110; }
confere() { if [ "$1" = "$2" ]; then echo "ok    $3"; else echo "FALHA $3 ($1)"; falhas=$((falhas+1)); fi; }
pede() { python3 ../ferramentas/colecoes_pedido.py "$PID" "$1" "$2"; }
item() { read g n nv ex lu ad pr <<< "$(pede $1 $2)"; echo "d:/item_${g}_${n}_${nv}_${ex}_0_${lu}_${ad};e:4;p;e:3"; }
R="e:3"
for i in 0 1 2 3 4; do R="$R;$(item 1 $i)"; done
read g n nv ex lu ad pr <<< "$(pede 14 2)"; echo "pedido da peca 2 do set 14: +$nv exc $ex luck $lu adicional $ad"
R="$R;d:/item_${g}_${n};e:3;p;e:4;s:col;e:2;s:colitem,$g,$n;e:2"   # +0 sem nada: o pedido e +$nv
for i in 0 1 2 3; do R="$R;s:colpeca,1,$i;e:2"; done
R="$R;s:coldireito,11,0;e:1;s:colentregar;e:2"   # a bota pelo clique direito do inventario + Entregar
PRECO=$(pede 2 1 | cut -d' ' -f7)
R="$R;s:colcompra,2,1;e:3"   # carrinho: compra a armadura do Pad Set com zen, sem o item
roda "$R;e:4" 260
confere "$($Q -c "select pecas from estudo.colecao where personagem='$PID' and colecao=1")" "31" "Bronze Set com as 5 pecas iguais ao pedido no banco"
confere "$($Q -c "select count(*) from estudo.colecao where personagem='$PID' and colecao=14")" "0" "peca +0 recusada (o pedido e +$nv)"
tail -n +$L0 $RAIZ/openmu.log | grep -o "Essa peca nao serve[^\"]*" | head -1
confere "$($Q -c "select pecas from estudo.colecao where personagem='$PID' and colecao=2")" "2" "armadura do Pad comprada no carrinho"
confere "$(tail -n +$L0 $RAIZ/openmu.log | grep 'Colecao: "testgmDk" entregou' | grep -vc '(0 zen)')" "0" "entrega nao cobra zen"
confere "$($Q -c "select \"Money\" from data.\"ItemStorage\" where \"Id\"=$INV")" "$((100000000 - PRECO))" "zen: so a compra, $PRECO (o preco do item pedido)"
confere "$(tail -n +$L0 $RAIZ/openmu.log | grep -c 'Colecao: "testgmDk" ligou "Bronze Set": "Attack Speed Any"')" "1" "bonus de velocidade ligou na hora"
# 1.000 de zen: o Pad Helm igual ao pedido entra (entrega nao cobra) e a compra da bota do Pad e recusada
$Q -c "update data.\"ItemStorage\" set \"Money\"=1000 where \"Id\"=$INV" >/dev/null
L1=$(( $(wc -l < $RAIZ/openmu.log) + 1 ))
roda "e:3;$(item 2 0);s:colitem,7,2;e:4;s:colcompra,2,3;e:3" 60
confere "$($Q -c "select pecas from estudo.colecao where personagem='$PID' and colecao=2")" "3" "Pad Helm entregue com 1.000 de zen e compra sem zen recusada"
confere "$($Q -c "select \"Money\" from data.\"ItemStorage\" where \"Id\"=$INV")" "1000" "zen intacto"
confere "$(tail -n +$L1 $RAIZ/openmu.log | grep -c 'Colecao: "testgmDk" ligou "Bronze Set": "Attack Speed Any"')" "1" "bonus volta ao relogar"
$Q -c "update data.\"ItemStorage\" set \"Money\"=$ZEN where \"Id\"=$INV" >/dev/null
$Q -c "delete from estudo.colecao where personagem='$PID'" >/dev/null
[ -n "$ANTES" ] && $Q -c "delete from data.\"Item\" where \"ItemStorageId\"=$INV and \"Id\" not in (select unnest(string_to_array('$ANTES', ','))::uuid)" | sed 's/^/limpou: /'
echo "falhas: $falhas"
