#!/bin/bash
# Master tree desligada (14/11, o Murilo: "desative a master tree por hora"), contra o OpenMU daqui
# (../servidor.sh ligar-teste, ferramentas/openmu-flechas-master.patch). O test400Dk (Blade Master, 302:1 e 370:2
# aprendidas, pontos master sobrando) entra: a janela A nao abre e o cliente manda o pedido da 370 e da 302 direto
# (como um cliente forjado). Passa se o banco guarda os mesmos niveis e os mesmos pontos (o servidor recusou) e as
# master aprendidas continuam la. Religar: ChavesEstudo.MasterTreeLigada (servidor) e JanelaMaster.LIGADA (cliente).
# Uso: testes/master_desligada_vivo.sh
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd)
GODOT=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
P=$HOME/.local/opt/pgsql17/usr/pgsql-17
[ -S "$RAIZ/sockmu/44405" ] || { echo "ligue antes: $RAIZ/servidor.sh ligar-teste"; exit 2; }
q() { LD_LIBRARY_PATH=$P/lib $P/bin/psql -h $RAIZ/sock -U postgres -d openmu -Atc "$1"; }
ESTADO="select c.\"MasterLevelUpPoints\" || ' ' || string_agg(s.\"Number\" || ':' || e.\"Level\", ' ' order by s.\"Number\")
  from data.\"SkillEntry\" e join config.\"Skill\" s on s.\"Id\" = e.\"SkillId\" join data.\"Character\" c on c.\"Id\" = e.\"CharacterId\"
  where c.\"Name\" = 'test400Dk' and s.\"MasterDefinitionId\" is not null group by c.\"MasterLevelUpPoints\""
antes=$(q "$ESTADO")
MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu \
  timeout 90 "$GODOT" --headless --path . -- --auto test400,test400,test400Dk --master_skills 370,302 --sair 20 2>&1 \
  | grep --line-buffered -E "TESTE master (desligada|depois)|SCRIPT ERROR|REDE erro"
sleep 3
depois=$(q "$ESTADO")
echo "banco (pontos e master aprendidas): antes $antes"
echo "                                    depois $depois"
[ -n "$antes" ] && [ "$antes" = "$depois" ] && echo "falhas: 0" || { echo "falhas: 1"; exit 1; }
