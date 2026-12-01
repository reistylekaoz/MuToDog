#!/bin/bash
# Dano por classe ao vivo (14/11, pedido do Murilo: "o dano do RF estava muito alto em comparacao com os outros").
# Contra o OpenMU daqui (../servidor.sh ligar-teste): cada personagem caca sozinho por SEG segundos com a skill
# (ou golpe basico, skill 0) e o roteiro soma os golpes que o servidor mandou (o dano acima de 65.535 chega
# picado e o monstro morre no 1o golpe, entao o dano vem do log do servidor: ligue com MU_DANO_LOG=1
# ../servidor.sh ligar-teste, que escreve "DANO <nome> skill=N ... dano=X" por golpe). Mostra: dano medio por golpe,
# golpes por uso (NumberOfHitsPerAttack da skill: Killing Blow 4, Death Stab 1), dano por uso, usos/s (mediana dos
# intervalos entre usos no cliente, sem o tempo andando; piso de 80 ms = 12,5 usos/s) e DPS de 1 alvo = dano/uso x usos/s.
# Uso: testes/dano_classes.sh [SEG] [lista conta,senha,personagem:skill ...]
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd)
GODOT=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
[ -S "$RAIZ/sockmu/44405" ] || { echo "ligue antes: MU_DANO_LOG=1 $RAIZ/servidor.sh ligar-teste"; exit 2; }
grep -qa "MU_DANO_LOG=1" /proc/$(pgrep -u "$USER" -f "dotnet [M]Unique.OpenMU.Startup.dll" | head -1)/environ 2>/dev/null \
  || { echo "o servidor precisa do MU_DANO_LOG=1: ../servidor.sh desligar; MU_DANO_LOG=1 ../servidor.sh ligar-teste"; exit 2; }
SEG=${1:-25}; shift
LISTA=${*:-"test1,test1,test1Rf:0 test1,test1,test1Rf:260 test1,test1,test1Rf:264 test1,test1,test1Rf:262 test1,test1,test1Sum:214
 testgm,testgm,testgmDk:0 testgm,testgm,testgmDk:41 testgm,testgm,testgmDk:43 testgm,testgm,testgmMg:55 testgm,testgm,testgmElf:24 testgm,testgm,testgmDl:61"}
P=$HOME/.local/opt/pgsql17/usr/pgsql-17
q() { LD_LIBRARY_PATH=$P/lib $P/bin/psql -h $RAIZ/sock -U postgres -d openmu -Atc "$1"; }
SAIDA=$(mktemp -d)
for item in $LISTA; do
    auto=${item%%:*}; sk=${item##*:}; nome=${auto##*,}
    extra=""; [ "$sk" != 0 ] && extra="--skill $sk"
    antes=$(wc -l < "$RAIZ/openmu.log")
    # todos cacam no mesmo lugar (Devias 225,213, monstros de Devias), senao a caca anterior deixa o personagem na cidade
    q "update data.\"Character\" set \"CurrentMapId\" = '00000300-0002-0000-0000-000000000000', \"PositionX\" = 225, \"PositionY\" = 213 where \"Name\" = '$nome'" >/dev/null
    MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu \
      timeout $((SEG + 40)) "$GODOT" --headless --path . -- --auto "$auto" --cacar 999 $extra --sair "$SEG" 2>&1 \
      | while IFS= read -r l; do case "$l" in "TESTE golpe "*|"TESTE skill "*|"TESTE entrou"*) echo "$(date +%s.%N) $l";; esac; done \
      > "$SAIDA/$nome-$sk.log"
    sleep 2
    tail -n +$((antes + 1)) "$RAIZ/openmu.log" | grep "^DANO $nome skill=$sk " > "$SAIDA/$nome-$sk.servidor"
    q "select \"NumberOfHitsPerAttack\" from config.\"Skill\" where \"Number\" = $sk" > "$SAIDA/$nome-$sk.golpes"
done
python3 - "$SAIDA" $LISTA <<'PY'
import re, sys, os
d = sys.argv[1]
print(f"{'personagem':12} {'skill':>5} {'golpes':>6} {'dano/golpe':>12} {'golpes/uso':>10} {'dano/uso':>12} {'usos/s':>7} {'DPS':>12}  forca/agi/vit/ene")
for item in sys.argv[2:]:
    nome = item.split(":")[0].split(",")[-1]; sk = item.split(":")[1]
    inicios, ultimo, stat = [], None, ""
    # um "uso": skill = pedido do cliente que voltou com golpe; golpe basico = golpes ate 0,05 s um do outro (o dano
    # acima de 65.535 chega picado no mesmo instante). 14/11: com 0,15 s a Elf (7 flechas por segundo) virava um uso
    # so. O ritmo e o do cliente: a animacao acaba e sai o proximo, com piso de 80 ms (jogo._espera_golpe)
    for l in open(os.path.join(d, f"{nome}-{sk}.log")):
        t, _, resto = l.partition(" ")
        t = float(t)
        if "entrou" in resto:
            m = re.search(r'"forca": (\d+), "agilidade": (\d+), "vitalidade": (\d+), "energia": (\d+)', resto)
            stat = "/".join(m.groups()) if m else ""
            continue
        if sk != "0" and resto.startswith("TESTE skill "):
            ultimo = t
            continue
        if not resto.startswith("TESTE golpe "):
            continue
        if sk != "0":
            # skill: o pedido que o servidor respondeu com golpe (o Killing Blow manda uns 40 pedacos colados, 2 ms
            # um do outro, e o proximo pedido sai 80 ms depois: agrupar por tempo junta tudo)
            if ultimo is not None:
                inicios.append(ultimo)
                ultimo = None
        elif ultimo is None or t - ultimo > 0.05:
            inicios.append(t)
        if sk == "0":
            ultimo = t
    # ritmo: mediana do intervalo entre usos seguidos (abaixo de 2 s: sem o tempo andando ate o proximo monstro)
    iv = sorted(b - a for a, b in zip(inicios, inicios[1:]) if b - a < 2)
    ritmo = 1 / iv[len(iv) // 2] if iv else 0
    # dano: o que o servidor calculou por golpe (MU_DANO_LOG=1), sem o corte da vida do monstro que morre no 1o golpe
    danos = [int(l.rsplit("dano=", 1)[1]) for l in open(os.path.join(d, f"{nome}-{sk}.servidor")) if "dano=" in l]
    g = open(os.path.join(d, f"{nome}-{sk}.golpes")).read().strip()
    gpu = max(int(g or 1), 1)
    media = sum(danos) // max(len(danos), 1)
    print(f"{nome:12} {sk:>5} {len(danos):>6} {media:>12,} {gpu:>10} {media * gpu:>12,} {ritmo:>7.2f} {int(media * gpu * ritmo):>12,}  {stat}")
PY
[ -n "$MU_GUARDA" ] && echo "logs em $SAIDA" || rm -rf "$SAIDA"
