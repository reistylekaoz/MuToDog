#!/bin/bash
# Dungeon das 3 etapas ao vivo (15/11, docs/DUNGEON_3_ETAPAS.md). Contra o OpenMU daqui (../servidor.sh ligar-teste).
# 1. testgmDk (GM, nivel 400) no meio do Deep Dungeon: /dungeon abre a instancia, /dungeon iniciar comeca antes dos 2 min,
#    (24/11) vai pro boss do andar 1 (/dungeon ir boss) e fica 45 s: o golpe tira 50% da vida sem matar ("DUNGEON golpe");
#    /dungeon matar derruba os chefes sorteados (caixas no chao), o portal abre onde caiu o ultimo, /dungeon ir leva pro
#    portal e pisar nele passa pro andar seguinte; nevoa revelada nos 3 andares (C2 FA 24) e a peca do set no fim.
# 2. test1Rf (nao GM): /dungeon sem o NPC e recusado; pelo Guardiao da Dungeon (NPC 913, dialogo, Abrir) entra uma vez e
#    na segunda o servidor recusa (1 vez por dia, estudo.dungeon_etapas).
# 3. testgmDk pula direto pra etapa 3 (/dungeon etapa 3) e mata o boss final: a peca do set na mochila.
# dif: uma rodada por dificuldade (Facil sem Necklace, Dificil com a caixa a mais, Infernal com o brinco, Hardcore
# sai na morte e o golpe mata); personal: o brinco Personal recusado no chao e na troca, aceito no bau.
# Uso: testes/dungeon_vivo.sh [1|2|3|dif|personal|tudo]   (1 leva ~11 min e pode acabar antes do boss final; o 3 cobre o fim)
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd)
GODOT=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
[ -S "$RAIZ/sockmu/44405" ] || { echo "ligue antes: $RAIZ/servidor.sh ligar-teste"; exit 2; }
P=$HOME/.local/opt/pgsql17/usr/pgsql-17
q() { LD_LIBRARY_PATH=$P/lib PGPASSWORD=local $P/bin/psql -h $RAIZ/sock -U postgres -d openmu -Atc "$1"; }
no_deep() { q "update data.\"Character\" set \"CurrentMapId\" = '00000300-0001-0000-0000-000000000000', \"PositionX\" = 125, \"PositionY\" = 122 where \"Name\" = '$1'" >/dev/null; }
rodar() { # conta,senha,personagem segundos roteiro
    MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu timeout $(($2 + 60)) "$GODOT" --headless --path . -- \
      --auto "$1" --dizer "$3" --sair "$2" $4 > "$CLI" 2>&1; grep -E "^TESTE (entrou|dizer)" "$CLI"
}
log_desde() { tail -n +$(($1 + 1)) "$RAIZ/openmu.log" | grep -E "DUNGEON|Dungeon" | sed 's/^.*\] //' | cut -c1-170; }
FALHA=0
CLI=$(mktemp)
confere() { if grep -q "$2" <<<"$LOG"; then echo "ok  $1"; else echo "FALHOU  $1 (sem \"$2\")"; FALHA=1; fi; }
QUAL=${1:-tudo}

if [ "$QUAL" = 1 ] || [ "$QUAL" = tudo ]; then
    echo "== 1: testgmDk faz as 3 etapas"
    no_deep testgmDk
    # GM abre em modo teste (monstros com 1/10). 24/11: chefes sorteados no andar e portal onde cai o ultimo: o GM vai pro
    # boss do andar 1 e fica 45 s (golpe), o matar derruba todos (chefes inclusive), o ir leva pro portal e pisar nele
    # passa pro andar seguinte
    K="/dungeon matar|esperar 10"
    P="/dungeon ir|esperar 8"
    # 24/11: o portal pergunta (C1 FA 25) e o --aceitar responde Sim; no fim, 2 min e vai pra Lorencia
    R="/dungeon|/dungeon iniciar|esperar 8|/dungeon ir boss|esperar 45|$K|$P|$K|$P|$K|esperar 135"
    S=420
    antes=$(wc -l < "$RAIZ/openmu.log")
    rodar testgm,testgm,testgmDk $S "$R" "--aceitar 1" | tail -3
    LOG=$(log_desde $antes)
    echo "$LOG" | grep -E "comecou|explore| em \(|portal|caiu|ganhou|morto|golpe" | head -40
    confere "instancia comecou" "comecou com 1 jogadores"
    confere "andar 1 com chefes sorteados" "Etapa 1 de 3: explore o andar e encontre os 3 chefes"
    confere "portal abriu no andar 1" "portal pra etapa 2 em"
    confere "passou pelo portal pro andar 2" "passou pelo portal pra etapa 2"
    confere "andar 2" "Etapa 2 de 3: explore"
    confere "passou pelo portal pro andar 3" "passou pelo portal pra etapa 3"
    confere "andar 3 com 4 chefes" "Etapa 3 de 3: explore o andar e encontre os 4 chefes"
    confere "boss final morto" "Rainha Gorgona do Abismo.\? morto"
    confere "peca do set na mochila" "testgmDk\" ganhou"
    confere "golpe do boss tira metade da vida" "DUNGEON golpe"
    confere "aviso dos 2 minutos no fim" "Se voce nao sair em ate 2 minutos"
    confere "levado pra Lorencia depois de 2 min" "testgmDk.\? levado pra Lorencia"
    if grep -q "^TESTE dungeon portal etapa 2" "$CLI" && grep -q "^TESTE dungeon portal etapa 3" "$CLI"; then
        echo "ok  caixa do portal nos andares 1 e 2"; else echo "FALHOU  caixa do portal"; FALHA=1; fi
    NV=$(grep -E "^TESTE dungeon nevoa" "$CLI" | tail -3)
    echo "$NV"
    for a in 1 2 3; do
        if grep -q "^TESTE dungeon nevoa andar $a: [1-9]" "$CLI"; then echo "ok  nevoa revelada no andar $a"; else echo "FALHOU  nevoa no andar $a"; FALHA=1; fi
    done
    touch /tmp/dungeon_vivo_1.marca
    CX=$(grep -E 'TESTE item no chao \{ "numero": (11|154|155), "grupo": 14' "$CLI" | grep -oE '"numero": [0-9]+, "grupo": 14, "nivel": [0-9]+' | sort | uniq -c)
    echo "$CX"
    if [ -n "$CX" ]; then echo "ok  caixas no chao"; else echo "FALHOU  caixas no chao"; FALHA=1; fi
fi

if [ "$QUAL" = 3 ] || [ "$QUAL" = tudo ]; then
    echo "== 3: testgmDk, etapa 3 e boss final"
    # a parte 1 deixa a instancia aberta uns 3 min (caixas); o testgmDk entraria nela de novo
    M1=/tmp/dungeon_vivo_1.marca
    [ -f $M1 ] && falta=$((160 - $(date +%s) + $(stat -c %Y $M1))) && [ $falta -gt 0 ] && { echo "(esperando $falta s a instancia da parte 1 fechar)"; sleep $falta; }
    no_deep testgmDk
    K="/dungeon matar|esperar 10"
    R="/dungeon|/dungeon iniciar|esperar 8|/dungeon etapa ${ETAPA:-3}|esperar 5|/dungeon ir|esperar 3|$K|$K|esperar 30"
    antes=$(wc -l < "$RAIZ/openmu.log")
    rodar testgm,testgm,testgmDk 150 "$R" | tail -2
    LOG=$(log_desde $antes)
    echo "$LOG" | grep -E "Etapa 3|explore|caiu|ganhou|morto" | head
    confere "etapa 3" "Etapa 3 de 3"
    confere "boss final morto" "Rainha Gorgona do Abismo.\? morto"
    confere "peca do set na mochila" "testgmDk\" ganhou"
    CX=$(grep -E 'TESTE item no chao \{ "numero": (11|154|155), "grupo": 14' "$CLI" | grep -oE '"numero": [0-9]+, "grupo": 14, "nivel": [0-9]+' | sort | uniq -c)
    echo "$CX"
fi

if [ "$QUAL" = 2 ] || [ "$QUAL" = tudo ]; then
    echo "== 2: test1Rf, entrada pelo Guardiao (NPC 913) e 1 vez por dia"
    # a instancia que o test1Rf abriu na rodada anterior espera os 2 min da party e quem loga de novo volta pra ela
    # (sem o Guardiao por perto): se a ultima rodada foi ha menos de 160 s, espera ela fechar
    MARCA=/tmp/dungeon_vivo_2.marca
    [ -f $MARCA ] && falta=$((160 - $(date +%s) + $(stat -c %Y $MARCA))) && [ $falta -gt 0 ] && { echo "(esperando $falta s a instancia anterior fechar)"; sleep $falta; }
    q "delete from estudo.dungeon_etapas where personagem = 'test1Rf'" >/dev/null 2>&1
    no_deep test1Rf
    rodar test1,test1,test1Rf 20 "/dungeon" | tail -1
    n=$(q "select count(*) from estudo.dungeon_etapas where personagem = 'test1Rf'")
    if [ "$n" = 0 ]; then echo "ok  /dungeon sem falar com o Guardiao nao abre"; else echo "FALHOU  /dungeon sem o NPC abriu"; FALHA=1; fi
    sleep 3
    no_deep test1Rf
    antes=$(wc -l < "$RAIZ/openmu.log")
    guardiao() { MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu timeout 120 "$GODOT" --headless --path . -- \
      --auto test1,test1,test1Rf --falar Guardiao --dificuldade normal --sair 45 > "$CLI" 2>&1; }
    guardiao
    grep -E "^TESTE (dungeon guardiao|dungeon confirmar|mensagem)" "$CLI"
    n=$(q "select count(*) from estudo.dungeon_etapas where personagem = 'test1Rf'")
    if [ "$n" = 1 ] && grep -q "TESTE dungeon confirmar normal" "$CLI"; then echo "ok  Guardiao abre a janela e o Confirmar abre a Dungeon"; else echo "FALHOU  Guardiao (n=$n)"; FALHA=1; fi
    # a instancia aberta acima espera os 2 min da party (quem cai volta pra ela ao logar): espera ela fechar
    sleep 150
    no_deep test1Rf
    antes=$(wc -l < "$RAIZ/openmu.log")
    MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu timeout 120 "$GODOT" --headless --path . -- \
      --auto test1,test1,test1Rf --falar Guardiao --dificuldade normal --sair 45 > "$CLI" 2>&1
    grep -E "^TESTE (dungeon confirmar|mensagem)" "$CLI"
    n=$(q "select count(*) from estudo.dungeon_etapas where personagem = 'test1Rf'")
    if [ "$n" = 1 ] && grep -qE "ja fez a Dungeon hoje|entrada fechou" "$CLI" && ! grep -q "test1Rf" <<<"$(tail -n +$((antes + 1)) "$RAIZ/openmu.log" | grep 'comecou\|entered')"; then echo "ok  segunda vez no dia nao abre outra"; else echo "FALHOU  segunda vez"; FALHA=1; fi
fi
espera_m1() { M1=/tmp/dungeon_vivo_1.marca; [ -f $M1 ] && falta=$((160 - $(date +%s) + $(stat -c %Y $M1))) && [ $falta -gt 0 ] && { echo "(esperando $falta s a instancia anterior fechar)"; sleep $falta; }; true; }
caixas() { grep -E 'TESTE item no chao \{ "numero": (11|154|155), "grupo": 14' "$CLI" | grep -oE '"numero": [0-9]+, "grupo": 14, "nivel": [0-9]+' | sort | uniq -c; }

if [[ "$QUAL" = dif* ]] || [ "$QUAL" = tudo ]; then
    # 16/11: uma rodada por dificuldade nova (GM, etapa 3 e boss final); DIFS="facil dificil" escolhe
    for D in ${DIFS:-facil dificil infernal hardcore}; do
        echo "== dificuldade $D: testgmDk, etapa 3 e boss final"
        espera_m1
        no_deep testgmDk
        K="/dungeon matar|esperar 10"
        FIM="/dungeon ir boss|esperar 5|$K|esperar 30"
        # Hardcore: fica 70 s parado do lado do boss final: o golpe mata e ele sai
        [ "$D" = hardcore ] && FIM="/dungeon ir boss|esperar 70|/dungeon matar|esperar 10"
        R="/dungeon $D|/dungeon iniciar|esperar 8|/dungeon etapa 3|esperar 5|$FIM"
        antes=$(wc -l < "$RAIZ/openmu.log")
        rodar testgm,testgm,testgmDk 200 "$R" | tail -1
        touch /tmp/dungeon_vivo_1.marca
        LOG=$(log_desde $antes)
        echo "$LOG" | grep -E "aberta|apareceu|ganhou|morto|Hardcore|golpe" | head -12
        CX=$(caixas); echo "$CX"
        case $D in
          facil) confere "aberta no Facil" "na dificuldade .Facil"; confere "boss final morto" "Rainha Gorgona do Abismo.\? morto"
                 if [ -n "$CX" ] && ! grep -q '"numero": 155' <<<"$CX"; then echo "ok  Facil sem Box of Necklace"; else echo "FALHOU  Facil (caixas: $CX)"; FALHA=1; fi ;;
          dificil) confere "aberta no Dificil" "na dificuldade .Dificil"; confere "boss final morto" "Rainha Gorgona do Abismo.\? morto"
                 if grep -q '"numero": 11, "grupo": 14, "nivel": 12' <<<"$CX"; then echo "ok  Dificil com a Box of Kundun +5 a mais"; else echo "FALHOU  Dificil sem a caixa a mais"; FALHA=1; fi ;;
          infernal) confere "aberta no Infernal" "na dificuldade .Infernal"; confere "brinco Personal no boss final" "ganhou um Rage Earring .Personal" ;;
          hardcore) confere "aberta no Hardcore" "na dificuldade .Hardcore"; confere "par de brincos Personal" "ganhou o par de Rage Earring"; confere "golpe do boss mata" "Hardcore, morreu"
                 confere "morreu e saiu" "morreu no Hardcore e saiu" ;;
        esac
    done
fi

if [ "$QUAL" = personal ] || [ "$QUAL" = tudo ]; then
    echo "== personal: o brinco do Infernal (testgmDk) nao sai da conta"
    espera_m1
    slot() { q "select i.\"ItemSlot\" from data.\"Item\" i join estudo.item_personal p on p.item = i.\"Id\" join data.\"Character\" c on c.\"InventoryId\" = i.\"ItemStorageId\" where c.\"Name\" = 'testgmDk' and i.\"ItemSlot\" >= 12 order by 1 limit 1"; }
    S=$(slot); echo "slot Personal na mochila: ${S:-nenhum}"
    if [ -z "$S" ]; then echo "FALHOU  sem item Personal na mochila (rode antes: DIFS=infernal $0 dif)"; FALHA=1; else
        no_deep testgmDk
        rodar testgm,testgm,testgmDk 25 "largar $S" | tail -1
        grep -E "^TESTE (personal|mensagem)" "$CLI" | head -4
        if [ "$(slot)" = "$S" ] && grep -q "Personal: nao pode" "$CLI"; then echo "ok  chao recusa"; else echo "FALHOU  chao"; FALHA=1; fi
        no_deep testgmDk; no_deep test1Rf; sleep 2
        bash testes/dois.sh "testgm,testgm,testgmDk" "--troca test1Rf --slot $S" "test1,test1,test1Rf" "--aceitar 1" 40 > "$CLI" 2>&1
        grep -E "troca|Personal" "$CLI" | head -6
        if [ "$(slot)" = "$S" ] && grep -q "Personal: nao pode" "$CLI"; then echo "ok  troca recusa"; else echo "FALHOU  troca"; FALHA=1; fi
        q "update data.\"Character\" set \"CurrentMapId\" = '00000300-0000-0000-0000-000000000000', \"PositionX\" = 145, \"PositionY\" = 112 where \"Name\" = 'testgmDk'" >/dev/null
        MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu timeout 100 "$GODOT" --headless --path . -- \
          --auto testgm,testgm,testgmDk --guarda Baz --slot $S --sair 40 > "$CLI" 2>&1
        grep -E "^TESTE (guarda|personal|mensagem)" "$CLI" | head -8
        if grep -qE "TESTE personal mochila .* bau \[[0-9]" "$CLI"; then echo "ok  bau aceita (cadeado no bau)"; else echo "FALHOU  bau"; FALHA=1; fi
        no_deep testgmDk
    fi
fi
[ "$QUAL" = 2 ] || [ "$QUAL" = tudo ] && touch /tmp/dungeon_vivo_2.marca
echo "falhas: $FALHA"
exit $FALHA
