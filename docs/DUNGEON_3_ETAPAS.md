# Dungeon das 3 etapas (pedido do Murilo, 15/11/2026)

Instanciada no molde do Devil Square / Blood Castle (MiniGameContext do OpenMU).

## Palavras dele
"Pensei em uma dungeon de 3 etapas, usando os mapas de dungeon, 1, 2 e 3, teremos hordas de monstros no mapa,
com até 100 mobs de uma vez. A primeira etapa tem 20 mobs, quando eles morrem nascem 30 mais a diante no mapa,
depois 40 na metade do mapa e essa honda nasce dois subchefes que precisam ser mortos e dropam uma box kundun +1
e uma box weapon +1, vai avançando subindo as hordas de 10 em 10 até o final do primeiro mapa, onde tem um boss
da fase, esse boss dropa uma box necklace. Repete o mesmo no segundo mapa, mas agora com box +2 no meio do mapa e
box necklace e uma box +3 de cada no boss final do segundo mapa. Em dungeon 3 é o final, primeiro aparecem 3 sub
bosses, um dropa weapon 4 outro kundun 4 e outro necklace. E o boss final, vai dropar 2 box de cada +5 e uma parte
do ultimo set no mesmo formato de um drop de box+5 no inventário de char de acordo com sua classe. O boss me manda
um painel pra aprovar as artes deles, temática dos mesmos mobs que tem na dungeon, também teremos time events mas
na dungeon não irá ser hitkill, e sim o jogador perde 50% da vida."

## Regras (como entendi)
- Etapa 1 = Dungeon 1, etapa 2 = Dungeon 2, etapa 3 = Dungeon 3 (instâncias próprias, ninguém de fora entra).
- Hordas que avançam pelo mapa: 20, 30, 40 (+2 subchefes), 50, 60, ... subindo de 10 em 10 até o fim do mapa.
  Máximo de 100 monstros vivos ao mesmo tempo. A horda seguinte nasce mais à frente quando a anterior morre.
- Etapa 1: subchefes da horda do meio (2) dropam Box of Kundun +1 e Box of Weapon +1; boss da etapa dropa Box of Necklace.
- Etapa 2: igual, com Box +2 no meio; boss dropa Box of Necklace + Box of Kundun +3 + Box of Weapon +3.
- Etapa 3: 3 subchefes primeiro (Box of Weapon +4, Box of Kundun +4, Box of Necklace); boss final dropa
  2x Box of Kundun +5, 2x Box of Weapon +5, 2x Box of Necklace e 1 peça do último set da classe de quem pegou,
  no formato do drop da Box +5 (direto no inventário).
- Bosses com golpe por tempo (time events, como a marca no chão da Séphora), mas na dungeon tira 50% da vida, não mata.
- Artes dos bosses e subchefes: painel de aprovação (Meshy), tema dos monstros que já estão na dungeon.

## Decisões do dono (15/11, trocam as padrão)
- Entrada: NPC dentro do Deep Dungeon. O líder da party fala com ele e o NPC autoriza todos da party na mesma instância.
- Horário livre, a qualquer hora, 1 vez por dia por personagem (guardado no banco, zera no dia seguinte).
- Só o líder cria a instância; se outro membro da party tentar iniciar, o sistema recusa com aviso.
- Quando o líder entra, os outros têm até 2 minutos para entrar. Painel no canto inferior direito com o tempo e um
  botão "Iniciar" para o líder começar antes dos 2 min. Depois de iniciar, o mesmo painel mostra quantos monstros
  estão vivos no mapa. Os monstros aparecem no minimapa.
- Nível mínimo 300.
- Duração máxima 1 hora; termina quando o último boss morre.
- Quem morre volta pro início do mapa da etapa e continua na dungeon (não sai).
- Bosses escolhidos (15/11): opção B nos 3. Etapa 1 Rainha Larva, etapa 2 Lorde Arqueiro de Osso, boss final Rainha
  Górgona do Abismo. Subchefes como estão no painel. Palavras dele: "Todas as opções B, lembre-se de seguir o padrão de
  poligonos e texturas do jogo original pra não ficar pesado." 3D: medir antes triângulos e textura dos monstros
  originais já no jogo (Gorgon, Lich, os do Deep Dungeon) e ficar nessa faixa (target_polycount/remesh do Meshy,
  textura pequena), rig do Meshy se couber, senão esqueleto/ações de um monstro parecido; modelos em pacote à parte
  (jeito do mapas/mundo99x.pck, só na dungeon) se não couber no index.pck (< 79.500.000; 79.393.644 em 15/11).

Palavras dele: "Entrada, NPC em deep Dungeon, que pega todos que estão na pt e autoriza na mesma instancia. Horario
livre, pode ser iniciado a qualquer hora com limitaçao de uma vez ao dia, quem cria a instancia é o lider do PT então o
sistema deve travar se outro player da pt tentar dar inicio na dg, quando lider entrar na instancia, os outros jogadores
tem até 2 minutos pra entrar, tem um painel no cato direito inferior avisando isso e um botão pra iniciar a DG quando o
lider quiser, esse painel serve pra mostrar quantos monstros estão ativos no mapa, e os mostros são mostrados no
minimapa. Nivel minimo 300. Duração de 1 hora no total, mas é finalizado quando o ultimo boss morre. Jogador que morre
volta pro inicio do mapa, podendo continuar na dungeon."

## Decisões do dono (16/11): portal, dificuldades e item Personal
Palavras dele: "Pedra B pra fazer, dificuldade facil, n dropa box necklace, apenas box weapon e kundun. Normal é o que
temos hoje, dificil dropa uma box a mais em cada boss de fase. Infernal dropa um brinco no boss final. E vai ter uma
ultima dungeon que é a hardcorde, nela se morrer já era e os ataques de timing dos boss é hitkill. Nela o ultimo boss
dropa o par de brincos. Depois vou melhorar esses drops, crie também um sistema de item personal, que não pode ser
transferido de conta, ele terá um cadeado no canto esquerdo dele no inventário."

- Portal (NPC 913): opção B, anel de pedra com ossos (Meshy latest, 3.019 tri, textura 1024 PBR, dg_pb.glb no
  mundo2.pck). Vórtice verde girando e fogo verde nos 2 braseiros são efeito leve (quad com blend add, sem luz),
  ferramentas/dungeon_portal/vortice.py gera as 2 texturas.
- Dificuldades, nesta ordem na janela (o limite de 1 vez por dia vale por dungeon, qualquer dificuldade):
  - Fácil: monstros 0,5x; sem Box of Necklace (só Weapon e Kundun), sem caixa no lugar.
  - Normal: a dungeon de hoje.
  - Difícil: monstros 2x; 1 caixa a mais em cada boss de etapa (Box of Kundun +2, +3 e +5 nos bosses 1, 2 e final).
  - Infernal: o Difícil (4x) e 1 brinco no boss final (Rage Earring direito, 12/457, slot 237).
  - Hardcore: 4x; morreu, saiu da dungeon; o golpe com tempo dos bosses mata (hitkill); o boss final dá o par
    (12/449 esquerdo e 12/457 direito).
  - "4x/2x/0,5x" = vida, dano e defesa dos monstros. Os brincos vão direto pra mochila de quem matou o boss final,
    como Personal; mochila cheia: o brinco Personal some com aviso (nunca cai no chão).
- Item Personal (preso à conta): marca no servidor (tabela estudo.item_personal, id do item), sobrevive a reinício e a
  troca de slot e baú. Recusa: trade, jogar no chão, loja pessoal, mercado jogador pra jogador (jogo e site). Deixa:
  baú da conta, personagens da mesma conta, vender pro NPC e destruir. No cliente: cadeado pequeno no canto superior
  esquerdo do item (mochila e baú) e a dica "Personal: não pode ser transferido para outra conta". Hoje saem Personal
  os brincos e a peça de set da dungeon; pra marcar outro item ou drop: ItemPersonal.MarcarAsync(item) no servidor
  (DarItemAsync(p, item, personal: true) no script de drop da dungeon).

## Arte (painel de aprovação, 15/11)
https://mu-estudo.integraction.com.br/jogo/baixar/dungeon-bosses/index.html (ferramentas/dungeon_bosses/conceito.py,
13 artes, 39 créditos). Tema por etapa = os 12 monstros do Deep Dungeon por nível, 4 por etapa (os do Dungeon 1/2/3 antigo):
etapa 1 Skeleton Warrior, Larva, Cyclops, Ghost; etapa 2 Skeleton Archer, Hell Hound, Hell Spider, Elite Skeleton;
etapa 3 Thunder Lich, Poison Bull, Dark Knight, Gorgon.

## Plano técnico (15/11)

### Servidor (OpenMU), o que já está feito
- **Tipo novo** `MiniGameType.DungeonEtapas` (8) com contexto próprio `DungeonEtapasContext` (herda de
  `MiniGameContext`: entrada, contagem, fim, saída e instância por party vêm prontos). Definição no banco por
  `ferramentas/dungeon_etapas_openmu.py`: `OnePerParty`, entrada no meio do Deep Dungeon (portão de chegada do warp 8),
  2 min pra party entrar, 1 h de jogo, 3 min pra pegar as caixas no fim, nível 300.
- **Instância limpa**: o `MiniGameManager` pula o `InitializeStateAsync` deste tipo, então o mapa da instância nasce sem
  os spots e NPCs normais do Deep Dungeon; só as hordas da dungeon existem lá.
- **Etapas = braços do mapa**: o Deep Dungeon é um mapa só (o Dungeon 1/2/3 virou ele em 11/11), com a entrada no meio.
  No início, uma BFS andando a partir da entrada escolhe 3 braços: o caminho mais longo, depois o mais longo que não
  encosta no primeiro, e assim por diante (207, 194 e 187 passos hoje). Etapa N = braço N. Entre etapas todos são
  teleportados pro meio (teleporte dentro do mapa: o warp tiraria o jogador da instância e encerraria o jogo).
- **Hordas por posição** (sem tempo, sem `MiniGameSpawnWaveRunner`): a horda i nasce num quadrado 9x9 no ponto
  (i+1)/(hordas+1) do braço; quando todos os monstros da horda morrem, nasce a seguinte mais à frente. Tamanhos
  20, 30, 40, 50, 60, 70 e o boss no fim do braço. Teto de 100 vivos: horda maior nasce em partes conforme morrem.
  Os monstros são criados em código (`MonsterSpawnArea` em memória, `OnceAtWaveStart`, sem respawn, vida por
  `MaximumHealthOverride`).
- **Subchefes**: nascem junto da 3a horda (etapas 1 e 2) ou da 1a (etapa 3). Drop próprio (`CaixasDrop`): só as caixas,
  no chão, do matador e da party dele. Etapa 1: Box of Kundun +1 e Box of Weapon +1; etapa 2: as +2; etapa 3: Weapon +4,
  Kundun +4 e Necklace (Box of Kundun +N = 14,11 nível 7+N; Box of Weapon +N = 14,154 nível 7+N; Box of Necklace = 14,155).
- **Bosses**: etapa 1 Box of Necklace; etapa 2 Necklace + Kundun +3 + Weapon +3; final 2x Kundun +5, 2x Weapon +5,
  2x Necklace e, pra cada jogador dentro, 1 peça do último set da classe direto na mochila (mochila cheia: cai no chão
  só pra ele). "Último set" = em cada grupo de armadura (7 a 11) a peça de maior nível de drop que a classe veste; sai
  excelente no formato da Box +5 (nível 0, tier 5 no PetExperience, como o `ItemBoxDroppedPlugIn`).
- **Golpe por tempo**: `GolpeDungeon` usa as áreas e os pacotes do `GolpeBoss` da Séphora (C1 FA 03 aviso, 04 impacto,
  mesmo desenho no cliente), 8 s depois de alguém chegar perto e a cada 15 s, revezando os 3 golpes. Quem fica na área
  perde 50% da vida máxima e nunca morre do golpe.
- **Morte**: quem morre volta pro meio do mapa na mesma instância e continua (o contexto não solta o jogador morto
  quando o respawn tira ele do mapa).
- **Entrada provisória** `/dungeon` (o NPC vai chamar a mesma `EntrarAsync`): só dentro do Deep Dungeon, nível 300,
  1 vez por dia por personagem (`estudo.dungeon_etapas`, dia de Brasília), só o líder abre; membro que tenta abrir
  recebe "Só o líder da party (X) pode abrir a Dungeon."; com a instância aberta os membros entram nela em até 2 min.
  `/dungeon iniciar` (só o líder) pula a espera. GM: sem limite do dia, hordas com 1/10 (teste), `/dungeon matar` e
  `/dungeon ir`.
- **Painel**: C1 FA 20 a cada segundo pra quem está dentro: estado (0 esperando, 1 jogando, 2 fim), segundos da
  espera (2 bytes), monstros vivos (2 bytes), etapa, horda, hordas.
- Base dos monstros 914 a 923 (antes placeholders): subchefes e bosses com monstros existentes mais fortes (Gorgon, Bloody Wolf, Poison Golem,
  Beam Knight, Tantallos, Berserker, Death Beam Knight, Zaikan) e vida trocada (subchefes 2/4/8 mi, bosses 10/20/50 mi,
  hordas 50/100/200 mil). Dano dos monstros segue o original (fraco pra nível 300+): ver "Falta".

### Falta (próximas rodadas)
1. ~~NPC de entrada~~ feito em 15/11 (rodada 2): **Guardiao da Dungeon**, NPC 913 em 129,121 do Deep Dungeon (zona
   segura, ao lado da chegada; `ferramentas/dungeon_etapas_openmu.py` grava), vestido de Black Dragon no cliente
   (`boneco.gd` VESTIDOS). Falar com ele manda C1 FA 21 (1 = lider ou sozinho, 0 = membro) e o cliente abre o dialogo
   913,1 ou 913,0 (`ferramentas/dados_dialogo.py`); o botao "Abrir a Dungeon"/"Entrar na Dungeon da party" (resposta 920)
   manda `/dungeon`, que agora so vale perto do Guardiao (falou nos ultimos 5 min, ate 8 passos dele); GM segue entrando
   de qualquer lugar. Recusas e textos sao os mesmos do comando.
2. ~~Cliente~~ feito em 15/11 (rodada 2): `scripts/painel_dungeon.gd` (JanelaMU, Tema 3) no canto inferior direito
   lendo C1 FA 20 (byte 12 novo: 1 se quem recebe e o lider): esperando com a contagem e "Iniciar agora" so pro lider
   (manda `/dungeon iniciar`; membro le "O lider da party inicia"), jogando com etapa, horda e monstros vivos, fim com
   "Dungeon concluida". Some 3 s depois do ultimo pacote. Minimapa (Tab): C2 FA 22 a cada 2 s com x, y e tipo de cada
   monstro vivo (vermelho horda, laranja subchefe, roxo boss; os spots normais somem na instancia). Barra do boss: a
   da Sephora (C1 FA 01 a cada meio segundo pra quem esta a 20 tiles, FA 02 quando morre), sem as linhas da disputa.
   Foto: `testes/foto_painel_dungeon.gd` (Xvfb :77).
3. ~~Arte em 3D~~ feito em 15/11 (rodada 2): monstros novos 914 a 923 no servidor (`dungeon_etapas_openmu.py` clona
   a definição e os atributos de cada placeholder, mesma vida): etapa 1 subchefes 914 Ciclope Carniceiro e 915 Senhor
   dos Fantasmas, boss 916 Rainha Larva; etapa 2 subchefes 917 Matriarca Aranha Infernal e 918 Cão Infernal Alfa, boss
   919 Lorde Arqueiro de Osso; etapa 3 subchefes 920 Arconte Lich do Trovão, 921 Behemoth Touro Venenoso e 922
   Comandante Cavaleiro Sombrio, boss 923 Rainha Górgona do Abismo. Originais medidos (GLB do cliente): 238 a 1072
   triângulos, texturas de 64 a 256 px. Meshy `meshy-6-lite` com `target_polycount` 1000 (subchefes) e 1500 (bosses),
   `ferramentas/dungeon_bosses/meshy_3d.py`; `juntar.py` junta as animações e deixa a textura em 256 px (JPEG, mais
   clara). Resultado: 941 a 1020 triângulos nos subchefes, 1451 a 1520 nos bosses, textura 256 px, 110 a 750 KB.
   Com esqueleto do Meshy (parado, anda, ataque, morre): 914, 915, 919, 920 e 922. Sem esqueleto (aranha, cão, larva,
   touro e górgona; o rig do Meshy recusa bicho que não fica em pé como gente): 916, 917, 918, 921 e 923 animados por
   código (`boneco.gd` `_anim_por_codigo`). Gasto: cerca de 220 créditos. Modelos prontos em
   `ferramentas/dungeon_bosses/modelos/dg_*.glb` (copie pra `godot/dados/boss/`); os brutos do Meshy ficam fora do git.
   Vão no pacote do Deep Dungeon (`exportar_web.sh` EXTRA['2'], mundo2.pck), o index.pck não cresce. Fotos:
   `testes/foto_dungeon_modelos.gd` (original à esquerda, novo à direita) e seção "Modelos no jogo" do painel
   (`ferramentas/dungeon_bosses/painel_modelos.py`). O nome do golpe do boss agora sai do monstro (antes "Séphora").
   **Rodada 2 (15/11)**, o dono: "Os modelos da imagens ficaram muito ruins, dobre a quantidade de poligonos e melhore
   a textura". Todos refeitos do zero da arte aprovada (saída em `3d2/`, a rodada 1 fica em `3d/`): bosses no
   `latest` do Meshy (meshy-7.1, 30 créditos, `remove_lighting`), subchefes no `meshy-6-lite` (15) com 2000
   triângulos; textura 512 px com nitidez (`juntar.py`). Medido: subchefes 1932 a 2086 triângulos, bosses 2884 a
   3064, textura 512, 330 KB a 1,1 MB. A Rainha Larva saiu fiel (larva verde com caveiras e esqueletos, não mais o
   cristal). Rig agora pegou também no Behemoth (921) e na Górgona (923): 7 com esqueleto do Meshy; aranha, cão e
   larva (916, 917, 918) seguem animados por código (o rig só arma bípede). Na Górgona o pedestal da arte inclina
   junto no ataque e na morte. Gasto da rodada 2: 293 créditos. Pacotes (export em `build/web_novo`, não publicado):
   index.pck 79.403.576 (teto 79.500.000), mundo2.pck 27.636.748 (era 18.507.560); os modelos só no mundo2.pck.
   Aviso do golpe sem a entidade na tela usa o nome da barra do boss (`jogo.gd`, 74c4b1b).
   **Rodada 3 (15/11)**, o dono: "Achei ruim ainda, dobre novamente poligonos e qualidade". Todos no `latest` do
   Meshy com textura 4k e PBR (`remove_lighting`), alvo 4000 (subchefes) e 6000 (bosses), saída em `3d3/`; o
   `juntar.py` reduz a 1024 px e só mexe no brilho da cor de base (relevo e metal só reduzem). Medido: subchefes 3651
   a 4142 triângulos, bosses 6104 a 6205, textura 1024 com PBR. O Ciclope (914) da rodada 3 veio com a textura
   esticada no tronco (já na malha do Meshy): fica o da rodada 2 (1980 triângulos) com textura 1024; refazer custa 44
   créditos. Rig de novo nos 7. Gasto da rodada 3: 398 créditos. No export as texturas `dg_*` vão em WebP com perda
   0,85 (`exportar_web.sh`; sem isso o mundo2.pck ia a 83,5 MB): index.pck 79.403.576 (igual), mundo2.pck 32.184.608.
   Fotos maiores (1200x900) com o novo de perto (`<id>_close.png`).
   `dungeon_vivo.sh` depois da troca: parte 1 ok, agora com as caixas +2 dos subchefes da etapa 2 vistas (nível 9),
   parte 2 ok, parte 3 ok depois da espera nova entre a parte 1 e a 3 (a instância da parte 1 fica aberta uns 3 min).
   **16/11**, o dono: "refaça apenas o ciclope no padrão máximo" e "consegue replicar padrão de movimentos das larvas,
   aranhas e lobos?". Ciclope (914) refeito no latest sem A-pose (com A-pose a textura esticava no tronco): 3806
   triângulos, 1024 com PBR, rig do Meshy, 44 créditos. Rainha Larva (916), Matriarca Aranha (917) e Cão Infernal Alfa
   (918) agora usam o esqueleto e os movimentos dos originais do MU: Larva (monster07), Hell Spider (monster09) e,
   no cão, o Bloody Wolf (monster44, de quatro patas; o Hell Hound do MU anda em pé). `transferir_anim.py` (só numpy):
   a malha nova vai pro espaço do original (MU é Z pra cima e olha pro -Y; o Meshy é Y pra cima e olha pro +Z),
   escala uniforme pela caixa, pesos dos 6 vértices mais perto do original (caixa normalizada, 1/d²) suavizados 12
   vezes pela malha, 4 ossos; grava dg_<id>.glb com parado, anda, ataque e morre do original (quadros do MU em
   segundos, 8 a 10 por segundo). Rodar `juntar.py b1b s2a s2b` antes (ele grava a malha sem esqueleto). Quadros:
   `testes/foto_dungeon_anims.gd` (original em cima, novo embaixo). Export: index.pck 79.497.260 (as mudanças de
   outra janela; nada da dungeon nele), mundo2.pck 33.174.720. `dungeon_vivo.sh 3`: falhas 0.
4. **Força dos monstros**: hoje só a vida sobe. Clonar a definição em memória (`MonsterDefinition` é Cloneable) com
   dano e defesa por etapa, medido com `testes/dano_classes.sh` num personagem nível 300 e num de reset.
5. ~~Morte de monstro lenta~~ resolvido em 15/11 (rodada 2): era do roteiro de teste. O `/dungeon matar` dava
   `uint.MaxValue` de dano e o `ShowHitPlugIn` manda um pacote por 65535 de dano: 65.537 pacotes por morte. Medido com
   Stopwatch no `HitAsync`: antes 1,8 s a 7,9 s por morte (todo no ShowHit), depois 1 a 38 ms (o matar da so a vida que
   falta). Com jogador normal golpeando (test1Rf, `--cacar`, horda de 20 com 50 mil de vida): 20 mortes, servidor com
   media 0,25 ms e maximo 3 ms por morte, nenhum golpe acima de 50 ms; a horda 1 caiu em 26 s contando a caminhada.
6. `godot/dados/monstros.json` tem 913 a 923 com acento posto à mão: se `exportar_dados.py` gerar de novo, os
   nomes vêm do banco (sem acento). Quem cai e volta entra de novo na instância (o Guardião fica longe).
7. Ranking/tempo da dungeon (opcional) e texto das mensagens em português no cliente (hoje aviso dourado do servidor).

### Teste ao vivo
`godot/testes/dungeon_vivo.sh` (servidor `../servidor.sh ligar-teste`): parte 1, testgmDk faz as 3 etapas com
`/dungeon matar`, vai pra perto do boss 1 e aguenta os golpes; parte 2, test1Rf entra e na segunda vez no dia é recusado.
Parte 3, testgmDk pula pra etapa 3 (`/dungeon etapa 3`) e mata o boss final.
Resultado em 15/11: parte 1 com etapas 1, 2 e 3, subchefes, Box of Kundun +1 e Weapon +1 (nível 8), Necklace, golpe
do boss (vida 4104 pra 1 de 21163, nunca mata) e morte com volta ao início; parte 3 com Kundun +4/+5, Weapon +4/+5
(nível 11 e 12), 3 Necklace, boss final morto e "Dragon Knight Boots" na mochila; parte 2 recusou a segunda entrada
(falhas: 0). Ainda sem teste: party com 2 clientes (só o líder abre, membro entra na mesma instância).
Rodada 2 (15/11, com os monstros 914 a 923 e o Guardião): parte 1 com tudo ok (Kundun e Weapon +1 no nível 8 e
Necklace), parte 2 recusando `/dungeon` longe do Guardião, abrindo pelo Guardião e recusando a segunda vez, parte 3
com Kundun e Weapon +4 (nível 11) e 2x +5 (nível 12), 3 Necklace e a peça do set (falhas: 0). Caixas do boss da
etapa 2: `ETAPA=2 testes/dungeon_vivo.sh 3` (o roteiro agora vai até o boss antes de matar) viu Kundun +3 e
Weapon +3 (nível 10) e o Necklace (as conferências da etapa 3 falham nesse modo, é esperado). As +2 dos subchefes
da etapa 2 não aparecem pro cliente (morrem longe no `/dungeon matar`); o código é o mesmo das +1 da etapa 1.
Antes de rodar, o personagem de teste não pode estar numa instância aberta: quem volta ao jogo entra nela de novo
(espere uns 3 min depois da última).

### Teste ao vivo (16/11): dificuldades e item Personal
`testes/dungeon_vivo.sh dif` e `personal` (servidor de teste, build de 16/11 08:59):
- Fácil: caixas Weapon e Kundun, nenhuma Box of Necklace. Difícil: Box of Kundun +5 a mais no boss final.
- Infernal: "testgmDk ganhou um Rage Earring (Personal)". Hardcore: o par de brincos, o golpe matou ("Hardcore,
  morreu") e ele saiu da dungeon.
- Personal: jogar no chão e pôr na troca recusados ("Item Personal: nao pode ser transferido para outra conta."), o
  baú aceita (cadeado no baú). Foto: cadeado no canto da peça e do brinco na mochila, com a dica.
- Tamanho: index.pck 78.967.800 (meta 79.000.000; main_theme.mp3 em 96 kbps, original em backups/ambiente-128k),
  cadeado desenhado no código (0 bytes).

## Correção do dono (16/11): Dungeon original em instância própria
Palavras dele: "Está errado o mapa, você fez a dungeon em Deep Dungeon, o certo seria nos mapas que deixamos parados,
Dungeon, Dungeon 2 e Dungeon 3, o player é transportado para esses mapas em instância própria. Chefe e Subchefe tem
barra de vida destacada, porém não precisa mostrar quem está liderando o dano."
- O portal (NPC 913) segue no Deep Dungeon. Confirmar leva a party pra uma instância do mapa 90 "Dungeon", o terreno de
  antes de 11/11 (ferramentas/dungeon_mapa_original.py, de ferramentas/deep_dungeon/antes.json), sem spots, portais nem
  warp: ninguém de fora entra. SafezoneMap = Deep Dungeon: fim da dungeon, Hardcore e quem loga lá sem instância voltam
  pro Deep Dungeon (GameContext). Quem morre (fora do Hardcore) volta pro início do andar
  (DungeonEtapasSpawnGatePlugIn).
- Etapa 1 começa na chegada do antigo Dungeon 1 (108, 247), a 2 na do Dungeon 2 (232, 126) e a 3 na do Dungeon 3
  (3, 84); o caminho de cada etapa é o mais longo andando a partir da chegada (821, 745 e 49 passos: o Dungeon 3 é o
  salão da Gorgon, aberto).
- Cliente: godot/dados/mundo91 (cópia de s6/mundo2_godot) no pacote mapas/mundo91.pck junto com os modelos dg_* dos
  bosses e subchefes; o portal (dg_pb, vórtice e fogo) fica no mundo2.pck. Medido: index.pck 78.967.864, mundo91.pck
  25.429.424, mundo2.pck 19.697.736.
- Barra destacada (a da Séphora) nos bosses e agora nos subchefes, sem a linha de quem lidera o dano.
- Teste ao vivo no mapa 90 (16/11 14h): `dungeon_vivo.sh 1` falhas 0 (3 andares, subchefes, bosses, golpe, caixas,
  peça de set) e `2` falhas 0 (Guardião abre a janela, Confirmar abre a dungeon, 1 vez por dia). O GM ia pra um tile
  de parede ao lado do boss (fim do caminho no Dungeon 1): agora procura um tile andável. Export de 16/11 14h:
  index.pck 78.967.704, mundo91.pck 25.429.424, mundo2.pck 19.697.736.

## Prêmio Personal sem espaço (16/11)
Palavras dele: "Se não tiver espaço no inventário, mande o brinco para o baú." Brinco, par e peça de set: mochila; cheia,
baú da conta, com aviso no chat ("foi pro seu bau"); baú também cheio, o prêmio entra na fila `estudo.entrega_personal`
(personagem, tipo brinco ou set, número) com aviso, e é entregue (mochila, senão baú) quando ele loga ou abre o baú
com espaço. A peça de set da fila é sorteada de novo na entrega, pra classe dele (o item não fica guardado, só o direito).
Teste ao vivo (16/11 19h, `DIFS=infernal testes/dungeon_vivo.sh dif`, falhas 0 nas duas): mochila do testgmDk cheia
(joias de enchimento) deu "ganhou Dragon Knight Boots (Personal) no bau" e o brinco no bau; mochila e bau cheios
puseram a peça e o brinco na fila (2 linhas); tirando o enchimento, o login entregou os 2 na mochila com o aviso
"Entrega da Dungeon: ... chegou na sua mochila" e a fila zerou. A entrega da fila também roda quem loga caído no mapa
90 (antes pulava) e, no baú, antes de mostrar a janela (o cliente já vê o item).

## Portão de nascimento do Deep Dungeon (16/11)
O mapa 90 tem SafezoneMap = Deep Dungeon, mas o Deep Dungeon não tinha portão de nascimento (quem morre nele vai pra
Lorencia). Fim da dungeon, Hardcore e logout dentro da instância davam "Game map 1 - Deep Dungeon has no spawn gate" e
deixavam a pessoa no mapa 90. `dungeon_mapa_original.py` agora cria o portão 00000300-0001-005a-... (124..126, 120,
IsSpawnGate) no Deep Dungeon (`--voltar` tira). Quem morre no próprio Deep Dungeon segue indo pra Lorencia.

## Névoa, chefes sorteados e portal (24/11)
Palavras dele: "Quero algumas mudanças, ao inves de um trecho pré-definido na dungeon, eu quero uma fog no mini-mapa, que
vai expandindo revelando conforme o player anda pelo mapa, os bosses e sub-bosses são espalhados aleatóriamente no mapa,
e o player precisa achar, somente quando ele mata todos é que ele pode ir pro proximo mapa, abre um portal onde o ultimo
boss ou miniboss foi morto." Escolhas dele na mesma conversa: monstros comuns espalhados pelo andar, névoa da party
inteira, Godot e MuMain.
- Sai o caminho fixo e as hordas por posição. Os andares são medidos por uma BFS andando a partir das 3 chegadas ao mesmo
  tempo (cada tile fica com a chegada mais perto): 14.392, 9.426 e 3.415 tiles.
- Chefes (subchefes e boss): pontos sorteados no terço mais longe da chegada (andando), com 40 tiles entre eles (cai 25%
  se não couber), cada um com uma guarda de 6 monstros. Andar 1 e 2: 3 chefes; andar 3: 4.
- Monstros comuns: o total das hordas antigas (270 por andar; GM em teste 1/10) em grupos de 8. A primeira leva espalha
  grupos pelo andar inteiro até 100 vivos; quando morrem, grupos novos nascem na parte ainda coberta pela névoa e longe
  dos jogadores.
- Névoa da party: casas de 4x4 tiles, raio de 13 tiles em volta de cada jogador que está no andar atual. Servidor manda
  C2 FA 24 (andar 1 a 3 + 512 bytes, bit = cy * 64 + cx) quando muda e a cada 4 s. O minimapa (C2 FA 22) só mostra o que
  está na parte revelada; tipo 3 = portal.
- Portal: quando o último chefe do andar cai, nasce o NPC 913 (o mesmo anel de pedra do Guardião) onde ele morreu. Quem
  pisa nele (até 2 tiles) ou clica nele (até 6) vai pra chegada do andar seguinte; o primeiro que passa começa a etapa
  (quem ficou pegando as caixas passa depois). No andar 3 o último chefe encerra a dungeon; os brincos (Infernal e
  Hardcore) vão pra quem matou o boss final, mesmo que ele não seja o último a cair.
- Painel (C1 FA 20): bytes 10 e 11 viraram chefes mortos e chefes do andar (eram horda e hordas).
- GM: `/dungeon ir` vai pro chefe vivo mais perto (sem chefe: pro portal), `/dungeon ir boss` pro boss do andar.
- Godot: névoa no Tab (minimapa.gd nevoa_dungeon), portal como anel verde, painel "N de M chefes derrotados" e "portal
  aberto: entre nele". O modelo do portal (dg_pb) agora vai também no mundo91.pck.
- Teste ao vivo (24/11, `testes/dungeon_vivo.sh 1`): 3 andares, portal no andar 1 e 2, passagem pelo portal, névoa
  revelada nos 3 andares, golpe do boss, caixas no chão e a peça do set; falhas 0 depois de corrigir o grep do teste.
  Fotos: docs/mumain/dungeon_2411/godot_nevoa_*.png.
- MuMain (24/11, MuToDog f8c11fe, release mumain-39 no launcher): mapa 90 (WD_90DUNGEON_ETAPAS) com World91 e
  Object91 tirados do Dungeon do S6 por `ferramentas/mumain_dream.py` (dungeon_etapas: no .map e no .att o byte 1 é
  o número do mundo e tem que ser 91, senão "file corrupted"; o .att leva BUX dentro da cifra), janela do Guardião
  (FA 21), painel do canto (FA 20), névoa no Tab (C2 FA 24 vira textura 64 x 64 "estudo:nevoa-dungeon") e marcas
  (C2 FA 22, portal tipo 3). Teste local com `mumain-dist/entrar_dungeon.sh` (MU_PERSONAGEM, MU_TAB=1). Fotos:
  docs/mumain/dungeon_2411/mumain_*.png. Sem teste no MuMain: passagem pelo portal pros andares 2 e 3 e party de 2.
- A barra do boss aparece na chegada se o boss nasce a até 20 tiles em linha reta, mesmo atrás de parede
  (DisputaDano.AlcanceBarra).

## 24/11 à tarde: portal com confirmação, saída pra Lorencia, armas e ataques dos bosses, brincos e Box of Necklace

Pedido do Murilo (24/11): "Ao matar o ultimo boss de cada mapa, ao inves de aparecer instantaneamente o portal, faça
ele aparecer uns 2 segundos depois, e ao clicar ou entrar no portal, aparecer uma box confirmando se o player quer ir
para a próxima etapa", "Alguns Bosses estão sem armas e com ataques genéricos, como o arqueiro, melhore essas animações
e coloque uma arma na mão deles, algo que já tenha no jogo", "Os brincos estão sem modelo proprio no jogo, e na minha
box necklace só dropou pendant, coloque a odd de 45 pendant, 45 ring e 10% de earring" e "Quando terminar a dungeon,
avise o player que se ele não sair em até 2 minutos ele será transportado pra lorencia".

- Portal: nasce 2 s depois do último chefe do andar cair. Pisar nele (até 2 tiles, uma vez até sair de perto) ou
  clicar (até 6) manda C1 FA 25 [etapa de destino]; o cliente pergunta ("Ir para a Etapa N de 3?") e o Sim manda
  `/dungeon portal` (vale até 8 tiles do portal). Godot: `cli.dungeon_portal` e a CaixaMU; MuMain: `#portal` no
  dungeon_etapas.rml (Ir agora, Ficar, Esc fecha).
- Fim (boss final ou tempo esgotado): aviso "Se voce nao sair em ate 2 minutos, sera levado para Lorencia", outro aos
  30 s, e aos 2 min quem ficou no mapa vai pra um portão de chegada de Lorencia. O painel do fim (FA 20 estado 2) traz
  nos segundos o que falta; Godot e MuMain mostram a contagem.
- Bosses: `ferramentas/dungeon_bosses/ataques.py` pediu ao Meshy o ataque de cada humanoide (Heavy_Hammer_Swing no
  Ciclope, mage_spell_cast no Senhor dos Fantasmas e na Gorgona, Archery_Shot no Arqueiro, Charged_Spell_Cast no Lich,
  Charged_Axe_Chop no Behemoth, Charged_Slash no Cavaleiro; 21 créditos) e `armas.py` troca a ação "ataque" no
  dg_<id>.glb e põe a arma do jogo presa no osso da mão (Arqueiro: bow07 na esquerda, em pé no tiro, e o corpo gira
  pro braço do arco apontar pro alvo; Lich: staff04; Behemoth: axe09; Cavaleiro: sword17; Gorgona: staff05; o Ciclope
  já tem a clava na malha). Original em 3d3/antes_armas (`armas.py --voltar`), fotos em 3d3/armas_<id>.png.
- Brincos: `ferramentas/joias/brincos.py` parte o par do Meshy (3d/brinco.glb, 30 créditos) em brinco_esq (12,449) e
  brinco_dir (12,457), no Godot (itens e modelos) e no MuMain (mumain_dream.py brincos(), BMD v10).
- Box of Necklace: 3 grupos no banco (`ferramentas/caixas_openmu.py --chances`): pendants 0,45, anéis 0,45 e os 2 Rage
  Earring 0,10 (`--chances-voltar` junta de novo).
- Conferido no MuMain mumain-40 (pasta mumain-dist/teste-40): a caixa "Portal da Dungeon" abre no portal, "Ir agora"
  passa pra etapa 2, Cavaleiro e Gorgona aparecem com a arma. Brinco na mochila: anchor [0.5, 0.95] e escala 0,0075
  (com 0,0045 ficava pequeno). Ao montar pasta de teste, a camada build/data vai por último (dados-dream tem telas velhas).
- Export Web: os .jpg que o import tira dos brincos em dados/modelos levaram o index.pck a 80,57 MB; o preset Web passou
  a deixar dados/modelos/*.jpg de fora (no navegador o modelo vem do .glb em modelos/, com a textura dentro): 78,4 MB.
- 24/11 (print do Murilo, 1600x900): janela C cortada na direita. Em 900 de altura o tema aperta a região do encaixe
  (g_regionFit ~0,88) e o slot encolhia, mas o #panel em dp (v1.0.2) não tem transform e fica no dp ratio (1,875):
  o painel saía ~40 px pra fora. MuToDog 93370cb (mumain-41): slot de painel em dp usa o dp ratio (SlotScale em
  WindowPlacement.cpp). Conferido em 1280x720, 1600x900 (mumain-dist/entrar_c900.sh, Xvfb :79) e 1920x1080.
