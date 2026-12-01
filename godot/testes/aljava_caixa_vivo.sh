#!/bin/bash
# Aljava T5 na Box of Weapon +5 (14/11, o Murilo: "cai na Box of Weapon 5"), contra o OpenMU daqui
# (../servidor.sh ligar-teste, ferramentas/aljava/aljava_openmu.py gravado). Poe N caixas +5 (14,154 nivel 12) na
# mochila da testgmElf (fora do jogo), larga uma por uma no chao (o servidor abre) e conta o que caiu. A aljava sai
# sorteada por igual com as 8 armas da +5 (1/9 por caixa): com 27 caixas a chance de nao sair nenhuma e 4 %.
# Passa se caiu pelo menos 1 aljava (4,30). Caixas que sobrarem saem da mochila no fim.
# Uso: testes/aljava_caixa_vivo.sh [N, padrao 27] (cabem quantas houver espaco na mochila)
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd)
GODOT=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
[ -S "$RAIZ/sockmu/44405" ] || { echo "ligue antes: $RAIZ/servidor.sh ligar-teste"; exit 2; }
N=${1:-27}; NOME=testgmElf
P=$HOME/.local/opt/pgsql17/usr/pgsql-17
q() { LD_LIBRARY_PATH=$P/lib $P/bin/psql -h $RAIZ/sock -U postgres -d openmu -Atc "$1"; }
BOX=00000080-000e-009a-0000-000000000154
INV=$(q "select \"InventoryId\" from data.\"Character\" where \"Name\" = '$NOME'")
q "update data.\"Character\" set \"CurrentMapId\" = '00000300-0002-0000-0000-000000000000', \"PositionX\" = 225, \"PositionY\" = 213 where \"Name\" = '$NOME'" >/dev/null
# dar_item.sh confere o espaco de cada item na grade 8 x 8 (inserir direto no slot quebra o login se um item maior ocupa a casa)
"$RAIZ/ferramentas/dar_item.sh" testgm testgm $NOME 14 154 12 "$N" 5 | tail -1
TEM=$(q "select count(*) from data.\"Item\" where \"ItemStorageId\" = '$INV' and \"DefinitionId\" = '$BOX'")
sleep 8   # a sessao anterior da conta ainda fecha no servidor ("conta ja conectada")
ROT="e:3"; for i in $(seq "$TEM"); do ROT="$ROT;L:14,154"; done
SAIDA=$(MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu timeout $((TEM * 3 + 60)) "$GODOT" --headless --path . -- \
  --auto testgm,testgm,$NOME --roteiro "$ROT" --sair $((TEM * 2 + 20)) 2>&1 | tee /tmp/caixa_raw.log | grep "^TESTE item no chao")
sleep 3
q "delete from data.\"Item\" where \"ItemStorageId\" = '$INV' and \"DefinitionId\" = '$BOX'" >/dev/null
ALJ=$(echo "$SAIDA" | python3 -c '
import re, sys, collections
c = collections.Counter(re.search(r"\"numero\": (\d+), \"grupo\": (\d+)", l).expand(r"\2,\1") for l in sys.stdin if "numero" in l)
print(" ".join(f"{k}x{v}" for k, v in sorted(c.items())), file=sys.stderr)
print(c.get("4,30", 0))')
echo "caixas: $TEM  itens que cairam: $(echo "$SAIDA" | grep -c .)  aljavas: $ALJ"
[ "$ALJ" -ge 1 ] && echo "falhas: 0" || { echo "falhas: 1"; exit 1; }
