#!/bin/bash
# Dano duplo do IGCN (skill master 370, rank 6 da 3a caixa) contra o OpenMU daqui (../servidor.sh ligar-teste,
# ferramentas/openmu-dano-duplo.patch compilado e ferramentas/openmu-dano-duplo.sql gravado no banco).
# O test400Dk (Blade Master) precisa de uma skill do rank 5 da 3a caixa no nivel 10 (a 362) e pontos master.
# Entra, abre a janela A, clica 2x na 370 e confere no banco o nivel que o servidor gravou.
# Uso: testes/dano_duplo_vivo.sh
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd)
GODOT=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
P=$HOME/.local/opt/pgsql17/usr/pgsql-17
[ -S "$RAIZ/sockmu/44405" ] || { echo "ligue antes: $RAIZ/servidor.sh ligar-teste"; exit 2; }
q() { LD_LIBRARY_PATH=$P/lib $P/bin/psql -h $RAIZ/sock -U postgres -d openmu -Atc "$1"; }
NIVEL="select coalesce(max(e.\"Level\"), 0) from data.\"SkillEntry\" e join config.\"Skill\" s on s.\"Id\" = e.\"SkillId\"
  join data.\"Character\" c on c.\"Id\" = e.\"CharacterId\" where c.\"Name\" = 'test400Dk' and s.\"Number\" = 370"
antes=$(q "$NIVEL")
MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu \
  timeout 90 "$GODOT" --headless --path . -- --auto test400,test400,test400Dk --master_skills 370,370 --sair 20 2>&1 \
  | grep --line-buffered -E "TESTE master|SCRIPT ERROR|REDE erro"
sleep 3
depois=$(q "$NIVEL")
echo "370 no banco: $antes -> $depois"
[ "$depois" -eq $((antes + 2)) ] && echo "falhas: 0" || { echo "falhas: 1"; exit 1; }
