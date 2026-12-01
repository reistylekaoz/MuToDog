#!/bin/bash
# Botao Agrupar do inventario (11/11) contra o OpenMU daqui (../servidor.sh ligar-teste).
# Com a conta fora do jogo, soma joias as que o test1Dw (conta test0) ja tem soltas: Bless 1 + 100 + 200,
# Soul 3 + 4 e Life 250 (passa de 255 em Bless e Life). 1a entrada: lista, Agrupar, lista. 2a entrada: o servidor
# guardou? Confere que cada joia soma o mesmo antes e depois, nenhuma pilha passa de 255 e so sobra 1 pilha
# incompleta por joia. No fim o test1Dw volta como estava (foto das joias da mochila tirada antes).
# Uso: godot/testes/agrupar_vivo.sh
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd)
GODOT=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
P=$HOME/.local/opt/pgsql17/usr/pgsql-17
[ -S "$RAIZ/sockmu/44405" ] || { echo "ligue antes: $RAIZ/servidor.sh ligar-teste"; exit 2; }
PERS=test1Dw
q() { LD_LIBRARY_PATH=$P/lib $P/bin/psql -h $RAIZ/sock -U postgres -d openmu -Atc "$1"; }
rodar() {
  MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu \
    timeout 90 "$GODOT" --headless --path . -- --auto "test0,test0,$PERS" --roteiro "$1" --sair "$2" 2>&1 \
    | grep --line-buffered -E "TESTE (roteiro joias|agrupar)|SCRIPT ERROR|REDE erro|azul|Joias agrupadas|Nada pra"
}
LIVRES=$(q "select s from generate_series(12,75) s where s not in (select i.\"ItemSlot\" from data.\"Item\" i
  join data.\"Character\" c on c.\"InventoryId\"=i.\"ItemStorageId\" where c.\"Name\"='$PERS') order by s desc limit 6" | tr '\n' ' ')
set -- $LIVRES
[ $# -eq 6 ] || { echo "mochila sem 6 casas livres"; exit 1; }
SLOTS="$*"
poe() {  # slot grupo numero quantidade
  q "insert into data.\"Item\" (\"Id\",\"ItemStorageId\",\"DefinitionId\",\"ItemSlot\",\"Durability\",\"Level\",\"HasSkill\",\"SocketCount\",\"StorePrice\",\"PetExperience\")
     select gen_random_uuid(), c.\"InventoryId\", d.\"Id\", $1, $4, 0, false, 0, 0, 0 from data.\"Character\" c, config.\"ItemDefinition\" d
     where c.\"Name\"='$PERS' and d.\"Group\"=$2 and d.\"Number\"=$3" >/dev/null
}
JOIAS="d.\"Group\"=14 and d.\"Number\" in (13,14,16)"
DOPERS="from data.\"Item\" i join data.\"Character\" c on c.\"InventoryId\"=i.\"ItemStorageId\" join config.\"ItemDefinition\" d on d.\"Id\"=i.\"DefinitionId\"
  where c.\"Name\"='$PERS' and i.\"ItemSlot\" between 12 and 75 and $JOIAS"
FOTO=$(q "select i.\"ItemSlot\"||' '||d.\"Number\"||' '||i.\"Durability\" $DOPERS")
poe $1 14 13 1; poe $2 14 13 100; poe $3 14 13 200; poe $4 14 14 4; poe $5 14 14 3; poe $6 14 16 250
ANTES=$(q "select '14,'||d.\"Number\"||'='||sum(i.\"Durability\") $DOPERS group by d.\"Number\" order by 1" | tr '\n' ' ')
echo "== joias do teste nos slots $SLOTS"
echo "== no banco antes: $ANTES"
echo "== 1a entrada: lista, agrupar, lista"
rodar "e:3;E:lista;E:agrupar;e:3;E:lista" 20 | tee /tmp/agrupar_$$.txt
sleep 4
echo "== 2a entrada: o servidor guardou?"
rodar "e:3;E:lista" 12 | tee -a /tmp/agrupar_$$.txt
sleep 4
python3 - "$ANTES" /tmp/agrupar_$$.txt <<'PY'
import sys, re, ast
antes = dict(x.split('=') for x in sys.argv[1].split())
listas = [ast.literal_eval(l.split('mochila ', 1)[1]) for l in open(sys.argv[2]) if 'roteiro joias na mochila' in l]
falhas = 0
for nome, l in zip(['antes', 'depois', '2a entrada'], listas):
    soma, pilhas = {}, {}
    for x in l:
        k, resto = x.split('@'); q = int(resto.split('=')[1])
        if k not in antes: continue
        soma[k] = soma.get(k, 0) + q; pilhas.setdefault(k, []).append(q)
    for k in antes:
        ok = soma.get(k) == int(float(antes[k]))
        if nome != 'antes':
            ok = ok and max(pilhas[k]) <= 255 and sum(1 for q in pilhas[k] if q < 255) <= 1
        falhas += not ok
        print(f"{nome}: {k} soma {soma.get(k)} (banco {antes[k]}) em {len(pilhas.get(k, []))} pilhas {sorted(pilhas.get(k, []), reverse=True)[:4]}{'' if ok else '  <- FALHA'}")
falhas += len(listas) != 3
print("falhas:", falhas)
PY
rm -f /tmp/agrupar_$$.txt
# volta o personagem como estava
q "delete from data.\"Item\" i using data.\"Character\" c, config.\"ItemDefinition\" d where c.\"InventoryId\"=i.\"ItemStorageId\" and d.\"Id\"=i.\"DefinitionId\"
   and c.\"Name\"='$PERS' and i.\"ItemSlot\" between 12 and 75 and $JOIAS" >/dev/null
echo "$FOTO" | while read s n d; do [ -n "$s" ] && poe $s 14 $n $d; done
echo "== $PERS de volta: $(q "select count(*) $DOPERS") joias soltas"
