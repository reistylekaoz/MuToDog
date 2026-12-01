#!/bin/bash
# Jewel of Luck (14,152) e Jewel of Skill (14,153) contra o OpenMU daqui (../servidor.sh ligar-teste, plug-ins de
# ferramentas/openmu-joias-sorte-habilidade.patch e ferramentas/joias_casa_openmu.py gravado). Antes, com a conta fora:
#   ferramentas/dar_item.sh test1 test1 test1Dk 14 152 0 8; ... 14 153 0 8   (e uma Katache sem Luck e sem skill no 50)
# Rodada 1 (recusas, nao gastam joia): Luck no Ring of Ice (39, nao tem Luck) e Skill no Pendant (48, nao e arma).
# Rodada 2: 8 Luck e 8 Skill na Katache (50 % cada; depois que pega, as outras sao recusadas e nao gastam).
# Confere no banco: a Katache com Luck e skill, as joias gastas so na Katache.
# Uso: testes/joias_sorte_habilidade_vivo.sh [slot da arma] [slot do anel] [slot do pendente]
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd)
GODOT=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
P=$HOME/.local/opt/pgsql17/usr/pgsql-17
[ -S "$RAIZ/sockmu/44405" ] || { echo "ligue antes: $RAIZ/servidor.sh ligar-teste"; exit 2; }
ARMA=${1:-50} ANEL=${2:-39} PEND=${3:-48}
q() { LD_LIBRARY_PATH=$P/lib $P/bin/psql -h $RAIZ/sock -U postgres -d openmu -Atc "$1"; }
INV="from data.\"Item\" i join data.\"Character\" c on c.\"InventoryId\" = i.\"ItemStorageId\" where c.\"Name\" = 'test1Dk'"
joias() { q "select count(*) $INV and i.\"DefinitionId\" = '00000080-000e-0098-0000-000000000152'"; q "select count(*) $INV and i.\"DefinitionId\" = '00000080-000e-0099-0000-000000000153'"; }
item() { q "select i.\"HasSkill\", (select count(*) from data.\"ItemOptionLink\" l join config.\"IncreasableItemOption\" o on o.\"Id\" = l.\"ItemOptionId\"
  where l.\"ItemId\" = i.\"Id\" and o.\"OptionTypeId\" = '3e3e9be8-4e16-4f27-a7cf-986d48454d76') $INV and i.\"ItemSlot\" = $1"; }
rodar() {
  MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu \
    timeout 150 "$GODOT" --headless --path . -- --auto test1,test1,test1Dk --roteiro "$1" --sair 40 2>&1 \
    | grep -E "TESTE roteiro joia|SCRIPT ERROR|REDE erro" | sort | uniq -c
  sleep 4
}
falhas=0
antes=$(joias | tr '\n' ' ')
echo "joias antes (luck skill): $antes · arma (skill|luck): $(item $ARMA)"
rodar "e:3;j:14,152:$ANEL;j:14,153:$PEND;e:4"
r1=$(joias | tr '\n' ' ')
echo "rodada 1 (recusas): $r1 · anel (skill|luck): $(item $ANEL) · pendente: $(item $PEND)"
[ "$r1" = "$antes" ] || { echo "FALHA: recusa gastou joia"; falhas=$((falhas + 1)); }
[ "$(item $ANEL)" = "f|0" ] || { echo "FALHA: anel ganhou Luck"; falhas=$((falhas + 1)); }
R="e:3"
for i in $(seq 8); do R="$R;j:14,152:$ARMA"; done
for i in $(seq 8); do R="$R;j:14,153:$ARMA"; done
rodar "$R;e:4"
r2=$(joias | tr '\n' ' ')
echo "rodada 2: joias $r2 · arma (skill|luck): $(item $ARMA)"
[ "$(item $ARMA)" = "t|1" ] || { echo "FALHA: a arma nao ficou com skill e Luck"; falhas=$((falhas + 1)); }
echo "falhas: $falhas"
exit $falhas
