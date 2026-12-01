# Rodadas até o cliente S6 completo

Medido em 22/10/2026 com `python3 ferramentas/medir.py`: 94 de 273 pacotes do servidor tratados,
23 de 46 cenários do cliente. Cada rodada termina no ar (navegador e launcher do PC) e testada
contra o OpenMU daqui. Marque `[x]` com a data e o commit ao fechar.

## Evolução do personagem
1. [x] 22/10/2026 · 64dd67e · Quests de troca de classe (sistema antigo, A0 a A4): Sevina, Marlon e Apóstolo Devin; janela da quest no NPC, aceitar, entregar, recompensa, contagem de monstros e troca de classe. Testado no OpenMU daqui: quest1Dk vira Blade Knight, quest1Elf vira Muse Elf (+10 pontos em cada quest). Sem teste: Marlon (fica fora de Devias) e a contagem de monstros (A4, quest 5 em Balgass, pede 400 e as quests 2 a 4 feitas).
2. [x] 22/10/2026 · e98b27f · Quests novas do S6 (F6): lista de quests na Elf Soldier, janela do passo (falas, respostas, pedidos e prêmios, OK), janela T (tecla T ou botão de quest da janela C) com as abas Quest, Change Class e Castle/Temple, desistir com confirmação. Testado no OpenMU daqui com test1Dk: Spider Hunt aceita, desistida, aceita de novo, 2 aranhas contadas pelo MU Helper e concluída (+2000 de exp; as 8 que faltavam entraram pelo banco local, o helper demorava). Sem teste: quest que não vem de NPC (botão abrir da janela T; o OpenMU não manda nenhuma) e a contagem do Blood Castle e do Illusion Temple (o OpenMU não responde o C1 9F: a aba diz que o servidor não informa).
3. [x] 22/10/2026 · f2f33b0 · Master level 1: nível, pontos e máximos do master (F3 50), subida (F3 51) com mensagem, vida e mana cheias e o brilho verde do original (BITMAP_FLARE), barra de exp master (Exbar_Master) com a dica "Master Exp", orbes com os máximos do master, exp do próximo nível pela fórmula do servidor (confere: 35.507.050, 71.473.220). Testado no OpenMU daqui com test400Dk (Blade Master 400) no Swamp of Calmness: +1050 de exp master por Sapi-Unus, subiu pro master 1 e pro master 2 (pontos 101 e 102). Sem teste: o brilho visto pelos outros jogadores (ShowEffect, rodada 5) e o som da subida. Anotado: só monstro de nível 95 ou mais dá exp master, e morrer tira exp master.
4. [x] 23/10/2026 · 7c9c90d · Master level 2: janela A (tecla A ou botão master da janela C) com a árvore do MasterSkillTreeData por classe, 3 grupos, setas, ícones acesos e apagados, dica do original (próximo nível, requisitos em vermelho), regras do cliente (skill pedida no 10, rank anterior no 10, skill base na lista), confirmação, aprender e subir (F3 52) e a lista ao entrar (F3 53). Skill master na barra com o ícone master, animação e efeito da skill base. Testado no OpenMU daqui com test400Dk: 300 de 0 a 10 (pontos 102 a 92, SD máximo 8086 a 8598), 302 e 304 no 1, 325 no 10 e 326 Cyclone Strengthener aprendida (o servidor troca o Cyclone por ela na barra), 936 de dano num Sapi-Unus com a 326, níveis voltam ao entrar de novo. Sem teste: o clique no botão master da janela C (só a tecla A) e a arma pedida por algumas skills (o cliente não confere). Anotado: na 300 o OpenMU manda 0,12 onde o cliente mostra 12,04 (unidade do servidor).

## Acabamento do que já existe
5. [x] 23/10/2026 · 4ba915d · Efeitos e consumo: janela de buffs no topo (CNewUIBuffWindow: ícones e textos do BuffEffect_eng.bmd, ordem do cliente, dica com nome, descrição e tempo restante, anda pra esquerda com janela aberta), buff liga e desliga pelo C1 07, pelo fim da skill (C1 1B) e pelo C1 2D (buff de item com tempo), buffs de quem entra no mapa (lista do C2 12); no corpo: cor do veneno, gelo, atordoado e invisível, gelo anda e mexe na metade, rastros da Soul Barrier e do ataque e defesa, luzes do Swell Life, caveira do Stun, bloco do Ice Arrow, orbe de vida verde envenenado; Ale e Remedy of Love (C3 29) com a cor pelo tempo; fruta (caixa Create, Decrease e Cancel, resposta C1 2C com as mensagens do cliente); veneno em mim (F3 07); ShowEffect (C1 48: subiu de nível dos outros, poção de SD, SD acabou); fogos, fogos de natal, fanfarra e redemoinho (F3 40); sons do original (dados/sons). Testado no OpenMU daqui com testgmDk: Ale (80 s), Jack O'Lantern Blessings (1920 s, trocado pelo Cherry Blossom Wine, 1800 s), Potion of Soul (C1 2D e C3 29 77), efeito GM ao entrar, /fireworks e /xmasfireworks, fruta somando (STR +1) e tirando (STR -1, resultado 3) sem item vestido; com testgmDw a Poison liga e desliga o 55 nos Elite Yeti. Fotos no navegador de cada efeito (testes/tela_buffs.mjs) e testes/buffs.gd sem servidor. Sem teste no servidor: selos (o OpenMU S6 não tem), veneno em mim (F3 07, pede outro jogador ou monstro que envenena), ShowEffect dos outros (pede dois personagens no mesmo mapa; a poção de SD em mim não manda C1 48), redemoinho e fanfarra (caixa que cai), e o clique direito pra cancelar Infinity Arrow e Wiz Enhance (o OpenMU não tem o pedido). Anotado: o OpenMU recusa fruta com item vestido e, por um defeito dele (PreventedByEquippedItems fora do conversor), não responde; o cliente avisa antes de mandar. Na rede o uso da fruta é 0 somar e 1 tirar.
6. [x] 23/10/2026 · c6f8d46 · Grupo, baú e classes: joia no item da mochila (F3 14: o item volta como ficou, o cliente compara o nível, mensagem de certo ou falhou e o som eGem); grupo com a lista no canto da direita (CNewUIPartyListWindow: fundo, bandeira do líder, barra de vida em décimos, X pra sair ou o líder tirar, dica com mapa e posição; anda pra esquerda com janela aberta), C1 42 com índice e vida, C1 43 (saiu) e C1 44 (vida), barra de vida em cima dos membros (RenderPartyHP); estado de herói (C2 12, F3 03, F3 08) com a cor do nome do SetPlayerColor e o corpo vermelho no PK de 2o nível, mensagens 487 a 491; transformação (C2 45, anel 13,10 e /skin) troca o boneco pelo do monstro, também em mim e ao trocar de mapa, e volta ao tirar; senha do baú (C1 83): cadeado na janela do baú (newui_Bt_lock), teclado com os dígitos embaralhados, criar (duas vezes e a senha da conta), destrancar e tirar a senha, com os textos do cliente; Rage Fighter: C3 4A antes do golpe (animação pros outros), Dark Side pelo C1 4B (o servidor escolhe até 5 alvos e já bate), Dragon Roar e Phoenix Shot em volta; foco: nome, nível e barra do monstro do mouse ou do alvo no alto da tela; F3 20 (vida da invocação) só lido. Testado no OpenMU daqui: Bless +0 a +2, Soul falhou (+2 a +1) e acertou, Life pôs a opção (testgmDk); grupo test1Dk e test0Dk (convite, lista com 35/125, vida C1 44, sair e o líder tirar); /pk 3 3, /pk 1 1 e /pkclear chegando pros dois (estado 6, 4 e 3); /skin 14 visto pelo outro jogador e anel +1 virando o monstro 7, voltando ao tirar e ao entrar transformado; senha do baú com test0Dk em duas sessões (estado 0, cria e fica 12, ao entrar de novo 1, o servidor recusa tirar item trancado, senha errada dá 10, destranca, tira a senha); testgm2Rf: Chain Drive (C3 4A de volta, 3265 de dano e mata), Dark Side (4 alvos, mata vários) e Dragon Roar em área. testes/rodada6.gd (falhas 0) e fotos no navegador (lista do grupo, cor de herói, anel, teclado, baú trancado). Sem teste: a barra em cima dos membros vista com dois clientes na tela (só a lista e a foto com um), a cor do PK 6 vista no corpo de outro (só no log), Beast Uppercut e Killing Blow (o testgm2Rf não tem), a janela da vida da invocação (o OpenMU não manda o F3 20), a animação própria de cada golpe do Rage Fighter (usa a de magia) e os modelos de monstro de evento como transformação no navegador (vêm em pacote a parte). Anotado: o OpenMU deixa todo personagem no estado 0 (New), que o cliente pinta de verde-água como NPC; a vida do monstro não vem pro 1.04d, então a barra do foco é a vida máxima do banco (ferramentas/monstros_vida.py) menos o dano visto; o baú só tranca de novo depois de sair do jogo.

## Social
7. [x] 23/10/2026 · f03d1c1 · Guilda 1: criar no Guild Master de Devias (C1 54) com a janela do original (pergunta, nome de 4 a 8 letras sem símbolo, marca 8x8 pintada com as 16 cores, botão direito apaga, resumo; avisos 390, 391 e 426) e o C1 55; pedir pra entrar pelo botão Guild da janela D (C1 50; 255 se já tenho guilda, 507 se o outro não é mestre), o mestre recebe a caixa do S6 com OK e Cancel (C1 51) e as respostas 0 a 7; janela G (tecla G, CNewUIGuildInfoWindow): sem guilda o texto 185 a 187, abas Guild (marca, pontos, membros/limite, rival, aviso, Leave ou Disband), Members (nome, cargo, servidor, on e off, rolagem; o mestre ganha Position, Dissolve e Release) e Alliance (o texto de como fazer, a aliança é a rodada 8); sair e desfazer com a caixa da senha (C1 53, respostas 0 a 5), expulsar, nomear e tirar cargo (C1 E1); C2 65 e C1 66 (nome, aliança e marca de cada guilda, pedidos uma vez); "[Lobos] Master" em cima do nome (verde pra mim e pra minha guilda, vermelho pro rival); a marca no braço direito (osso 26, como o RenderGuild); chat com @ em verde. Testado no OpenMU daqui com test400Dl (mestre) e test1Dk: criar Lobos, entrar, lista com os dois, nomear assistente e tirar, expulsar, entrar de novo, sair, entrar de novo e desfazer (os dois saem). testes/rodada7.gd (28 conferências, falhas 0) e fotos no navegador com a gravação guilda (criação, pedido, janela G nas duas abas, nomes e marca). Sem teste: o chat @ chegando de verdade (o cliente ainda não tem caixa de chat, rodada 10; só o pacote no rodada7.gd), guilda cheia (pede mestre de nível baixo), Battle Master e a cor de rival (rodada 8), e a data de criação (o OpenMU não manda). Anotado: o OpenMU guarda o código de segurança das contas como texto vazio, então a caixa da senha manda o que for digitado, vazio inclusive (o original barra vazio com o 401); o desfazer do OpenMU não tirava ninguém da guilda até relogar (apagava a lista antes de percorrer): conserto local em ferramentas/openmu-guilda-desfeita.patch.
8. [x] 24/10/2026 · 2bbe8d2 · Guilda 2: aliança e rival pelos botões da janela D (C1 E5, só o mestre, avisos 1320, 1385 e 507), o outro mestre recebe a caixa do S6 (1280 a 1286) e responde (C1 E6), resultado com os textos do cliente (1381 a 1384 e os erros); aba Alliance da janela G com a lista do C2 E9 (marca, nome, membros), tirar uma guilda (C1 EB 01, caixa 1423) e sair da aliança; nomes com "<Lobos> Alliance master" em cima do nome da guilda e as cores de aliança e rival (o OpenMU não manda a relação no C2 65: sai do nome da aliança do C1 66 e do rival da lista C2 52); guerra de guilda (/war Nome): pedido (C1 61) com a caixa 430 a 432, começo (C1 62) com o aviso no meio da tela, placar (C1 64) no canto de baixo (CNewUIBattleSoccerScore, laranja e azul pelo time), inimigo da guerra atacável com o clique e com o nome em fundo vermelho, fim (C1 63) com 527 a 532; Battle Soccer (/battlesoccer Nome): os dois vão pra Arena, a bola (Ball01, escala 1,8) aparece e anda com o chute, gol de 20 pontos, 100 encerra; placar de quem só assiste (F3 23). Testado no OpenMU daqui com test400Dl (Lobos) e quest1Dk (Ursos): aliança feita, lista com as duas, Ursos tirada, rival e fim do rival, guerra até 8 x 0 e fim, futebol com 5 gols (100 x 0) e fim nos dois lados. testes/rodada8.gd (falhas 0) e fotos no navegador (testes/tela_guilda2.mjs, gravações guilda2a, guilda2b e futebol). Sem teste: Battle Soccer visto de fora (F3 23: o OpenMU não manda), guerra com grupo de vários membros (só os dois mestres), hostilidade entre alianças inteiras (só entre duas guildas). Sem o fogo que a bola solta no original. Anotado: o portão de nascer do Arena (107, 114) não dá pra pisar no terreno do OpenMU e é o mesmo pra onde ele manda quem nasce em lugar bloqueado: o jogador ficava num laço de teleporte sem fim (milhares de C3 1C). Trocado no banco pra 101 a 103, 115 a 117 (cópia em backup/arena-portao-antes-20261024.json).
9. [x] 24/10/2026 · 807d69e · Gens: conversa do Gregory (543, Lorencia) e do Conrad (544, Noria) com os estados do original; entrar (F8 01, resposta F8 02 vira o estado 5, 8 a 12, 18 e 19), sair (F8 03 / F8 04, a contribuição zera), prêmio (F8 09 / F8 0A, estados 20 a 25); a caixa da contribuição embaixo do nome do steward do meu Gens (F9 01 com os 4 bytes, texto 2986); janela B (F8 0B / F8 07) com a marca do título, Gens, título (3104), posição, contribuição, quanto falta (3097) e os prêmios (3101, 3102), sem Gens só o aviso 3094; a marca do Gens (14 títulos, folha do Duprian e do Vanert) do lado do nome, de mim e dos outros (C2 F8 05), só ela no inimigo com contribuição; em Vulcanus (mapa 63) o jogador do outro Gens vira alvo no clique, da mesma guilda ou grupo só com Ctrl. Testado no OpenMU: entrar, janela, prêmio recusado (2, sem direito), sair, e um vendo o Gens do outro. Fotos de testes/tela_gens.mjs (gravação dados/gravacao_gens.txt). Não testado: o ataque em Vulcanus no servidor (só a regra no cliente) e um prêmio entregue (o OpenMU só entrega no período do ranking).
10. [x] 24/10/2026 · 826e4b2 · Cartas e chat: janela My Friend do S6 (abas de amigos, cartas e salas, Refuse Chat) no visual das janelas antigas; escrever carta (C4 C5, 1000 zen, avisos 1006 a 1009, foto do meu personagem com Prev./Next Action e giro no mouse), ler (C1 C7 / C4 C7, foto de quem mandou na pose e no giro gravados, Reply, Delete, Previous, Next), apagar (C1 C8, os índices maiores descem 1); sala de chat (C1 CA / C3 CA) com conexão própria no servidor de chat 45980 (Xor32 e XOR3, também pela ponte do site), quem entra e sai, convite com a lista dos amigos online (C1 CB / C3 CB); caixa do Enter (normal, grupo "~", guilda "@", Gens "$", cochicho C1 02 com o nome, histórico nas setas, bloquear cochicho), registro com a cor de cada tipo e o balão de fala de 2 linhas em cima da cabeça. Emotes do personagem num GLB a parte (index.pck 70,4 MB). Testado no OpenMU com test1Dk e test2Dk: carta enviada, lida e apagada, sala nos dois lados com falas, convite de volta, cochicho e fala perto. Achados: o OpenMU lê o C1 C4 pelo bit 1 (mandar 2 deixava invisível), e o índice do C1 C7/C8 vai no byte 4. Fotos de testes/tela_correio.mjs (gravação dados/gravacao_correio.txt). Não testado: caixa cheia (50 cartas), sem zen pra carta, sala com 3 pessoas (só há 2 contas amigas).
11. [x] 24/10/2026 · 5ae6952 · Pets do Dark Lord: o Dark Raven na mão esquerda vira um corvo voando em volta de cada Dark Lord na tela (CSPetDarkSpirit: voo, pouso no ombro na zona segura, mergulho no alvo e luz em área, faíscas e sons do original; não aparece no Chaos Castle); as 4 ordens (120 a 123) numa fileira em cima da lista de skills, no Shift+1 a 4 e nos atalhos, e o botão direito manda o C1 A7; marca da ordem com a vida do corvo no alto da direita (anda junto com o Sair); C1 A8 faz o corvo de quem for atacar; janela do pet (botão Pet da janela C, abas Dark Horse e Dark Raven: nível, vida, exp, dano com o Earthshake ou o % do cetro, velocidade, carisma pedido e as ordens); ficha do C1 A9 na caixa do item (mochila, baú, troca e loja) com os requisitos, e o efeito de subir ou descer de nível. Testado no OpenMU daqui com testgmDl em Devias: as 4 ordens voltam aceitas, o corvo ataca os Elite Yeti sozinho (um alvo e em área) e no alvo escolhido, a ordem volta pra normal quando o alvo morre, e as fichas do corvo e do cavalo chegam (corvo ganhou 121 de exp). testes/rodada11.gd (falhas 0) e fotos no navegador (testes/tela_pet.mjs, gravação pet). Sem teste: subir de nível do pet (precisa de 9600 de exp), a ficha de pet no baú e na troca contra o servidor (só sem servidor) e o corvo de outro jogador na tela. Anotado: o OpenMU só aceita a ordem com o corvo no slot 1; o dano do corvo chega como golpe normal; na zona segura o corvo não ataca.

## Eventos
12. [x] 24/10/2026 · e33b278 · Devil Square: mapa do Square 7 (mapa 32, o único aberto no teste); janela do Charon (NPC janela 4, CNewUIEnterDevilSquare) com a fala do original, um botão por Square com a faixa de nível (DK, DL e RF na tabela própria), só o do meu nível aceso e master no 7; entrar manda C1 90 com o índice e o convite certo, as respostas do 90 viram as caixas do original (sem convite, nível, fechado, cheio); contagem de 30 s (C1 92) embaixo no meio; placar no fim (C1 93, CDevilSquareRankMsgBox: parabéns, Rank, point, EXP e Reward, o meu em laranja e My Info no pé). Monstros dos eventos (15 modelos) no pacote 0 do navegador, baixado quando o primeiro aparece. Testado no OpenMU daqui com testgmElf (nível 400 master, DS7): janela, entrada pelo Charon com o convite +7, contagem, os Berserk e Gigantis em volta, placar. testes/rodada12.gd (falhas 0), fotos de testes/tela_evento.mjs ds (gravação dados/gravacao_ds.txt). Sem teste: matar monstro dentro (o GM não derruba os do DS7, placar sai com 0 pontos), chuva e fumaça do mapa. Anotado: o OpenMU troca exp e zen no placar (chega zen +150000 com o placar dizendo exp 150000).
13. [x] 24/10/2026 · e33b278 · Blood Castle: mapa do castelo 8 (mapa 52, o único aberto no teste); janela do Mensageiro do Arcanjo (NPC janela 6, CNewUIEnterBloodCastle) com a fala e os 8 botões, entrar manda C1 9A com o castelo e a capa certa; contagem de 30 s com os textos 824 a 827; C1 9B liga o som do castelo e a janela do tempo (monstros mortos, Time Left, vermelho nos 5 min finais) e desliga no fim; C1 46 muda o terreno e a grade de caminho junto (portão e ponte abrem passagem); resultado no fim (C1 93, CBloodCastleResultMsgBox: frase de deu certo ou não, exp, zen só se deu certo, pontos com sinal). Testado no OpenMU daqui com testgmDk (DK master, BC8, capa +8): janela, entrada, contagem, terreno aberto (3 áreas), janela do tempo, Arcanjo e arqueiros, resultado com -300. testes/rodada13.gd (falhas 0), fotos de testes/tela_evento.mjs bc (gravação dados/gravacao_bc.txt). Sem teste: o portão e a estátua contra o servidor (o DK morre em 13 s pros monstros do BC8, não chega no portão), a animação da ponte (estado 3, objeto 36), a corrida do começo (RUSH), o item da quest pendurado e o pedido do horário de abertura (C1 91). Anotado: o OpenMU troca exp e zen aqui também; a entrada leva pro castelo sem a resposta 9A; os pontos podem ser negativos. No navegador o pacote 0 tem 21 MB: até chegar, monstro do evento aparece como cápsula e vira modelo quando baixa.
14. [x] 25/10/2026 · 90c1ce9 · Chaos Castle: os 7 castelos (mapas 18 a 23 e 53) na pasta World19, que vem com o cabeçalho da altura zerado (convertido com o do World12); entrada pela Armor of Guardsman (botão direito numa zona segura, senão o texto 2330): C1 91 tipo 4 diz se está aberto e quanta gente entrou, a caixa de OK manda o C1 AF 01 com o nível e a casa da armadura, as recusas viram os textos do original; contagem de 30 s (C1 92 10 a 13, com o 828 no lugar do 825); C1 9B 5 a 10 (o OpenMU usa o pacote do Blood Castle): som do castelo, janela Character (vivos/100) com Time Left, e os 3 estágios: buraco na grade nas 4 faixas da borda, o anel de pedra treme 10 quadros soltando fumaça e cai 30, o de dentro aparece; quem morre num tile sem chão cai gritando; resultado no fim (C1 93 no modo cc: frase, exp, monstros e jogadores que eu matei, contados no cliente); dentro do castelo ninguém tem asa nem pet e cada classe pega a arma do castelo; sem grama no Chaos Castle e no Valley of Loren, como o original. Testado no OpenMU daqui com testgmDk (castelo 7): armadura, caixa, entrada, contagem, guardas com espada e besta, janela do tempo, resultado. testes/rodada14.gd (falhas 0, com os 3 estágios e os buracos), testes/caos_vivo.sh grava dados/gravacao_cc.txt, fotos de testes/tela_evento.mjs cc. Sem teste ao vivo: os estágios (o OpenMU encolhe com 60, 70 e 80 mortes e o DK morre em 28 s pros guardas do castelo 7), o raio nas colunas, os espíritos e a corrida do começo. Anotado: no OpenMU o Horn of Fenrir equipado barra a entrada; a armadura some a cada entrada; um 2o /skipwait acaba o jogo; o OpenMU repete o estado do estágio a cada segundo. Os pacotes do navegador baixam com 4 MB por quadro (eram 64 KB: o dos monstros levava mais de um minuto no navegador lento); as fotos servem o index.pck em pedaços (testes/rota_web.mjs), porque o canal do Playwright para em 100 MB.
15. [x] 26/10/2026 · fb5d5a4 · Kalima, Santa Village e Arena de duelo: os 7 Kalimas (mapas 24 a 29 e 36) na pasta World25, sem terreno e com a água por cima (CSWaterTerrain: ondas, water1 tingida e water2 somada, nado com a água pela cintura), 189 cachoeiras com a névoa do pé, luzes azuis, fundo (30, 40, 40), música e som do mapa; o Lost Map largado no chão abre o portão pro Kalima do nível dele (roteiro L:), dica do Lost Map (os 7 Kalimas com o nível mínimo de cada classe, o do item em amarelo, aviso em vermelho se não chega) e do Symbol of Kundun (marcas de 5); Santa Village com neve, as luzes 26 a 28 pulsando, céu de estrelas e aurora somados e a música; Arena com a luz no chão, fumaça, fogo com brilho, lava somada e a música; os 3 mapas em pacote a parte no navegador. Duelo pelo protocolo do S6 (C3 AA 01 pedir, 02 responder, 03 parar; C1 AA 01 resultado, 02 pedido, 03 fim, 04 placar, 05 vida e SD, 0C vencedor): caixa do pedido (910, 911) com o som, os textos do cliente (912 a 915, 2687, 2689, 2692 a 2696, 2704), o placar do canto (CNewUIDuelWindow: meu nome em azul, o dele em vermelho), o som do começo, /duelstart (quem está colado, ou pelo nome) e /duelend no chat. Testado no OpenMU daqui com testgmDk: Lost Map +1 largado em Lorencia 180,130 abre o portão e leva pro Kalima 1 (16, 20) nadando, depois Santa Village e Arena; duelo testgmDk x socketDk: pedido, aceite, os dois na Arena, placar 1 x 0 nos dois lados, /duelend fecha. testes/rodada15.gd (falhas 0), testes/rodada15_vivo.sh mapas|duelo e fotos de testes/tela_r15.mjs (gravações r15 e duelo). Sem teste ao vivo: o fim com vencedor (C1 AA 0C, só sem servidor: o OpenMU encerra o duelo no primeiro ponto, ver abaixo), quem assiste o duelo (barras de vida da janela do espectador), monstros do Kalima com modelo (vêm no pacote 0) e o Kundun. Anotado: no OpenMU, quem morre no duelo renasce na Arena e logo recebe o fim (C1 AA 03) e vai pra Lorencia, mas o vencedor não é avisado e fica com o placar aberto até o /duelend; o /move do GM dentro da Arena faz o ataque do teste parar (o roteiro bate sem se mexer).
16. [x] 26/10/2026 · 45cce85 · Illusion Temple: os 6 templos (mapas 45 a 50) na pasta World47 em pacote a parte, com as duas músicas (espera e partida, pelo estado do C1 BF 09), o tile 4 trocado pelo AlphaTileGround03 (o vazio, como no MapManager), objetos 70 a 79 escondidos, nuvens coloridas, tochas vermelhas e azuis com luz, malhas 64/65/66/80 somadas e 64/65/80 pulsando; espíritos 386 a 403 e os bonecos das duas equipes (404 MU Alliance, 405 Illusion Sorcery). Mirage (NPC janela 0x14): caixa de entrada com as 6 faixas de nível, a do herói em azul, quantos estão no templo (BF 03) e Enter mandando C1 BF 00. HUD do templo (CNewUICursedTempleSystem): tempo, minimapa com as bases, o grupo e a relíquia, skill escolhida com a roda ou as setas, pontos de abate, transparência, placar grande com as asas, tutorial de 3 passos e a barra da estátua e dos bancos (10 s, cancela se andar). Skills por Shift + botão direito (C1 BF 02: 210 Proteção, 211 Restrição que prende, 212 Perseguição, 213 Queima), com eventshild, eventroofe e o fogo no chão; relíquia (eventsungmul) em cima de quem leva; caixa do resultado (BF 04) com a faixa Success/Failure e o Close pedindo o prêmio (BF 05). Testado no OpenMU daqui com testgmDk: fala com a Mirage em Devias, o OpenMU não abre janela ("not implemented yet") e o cliente abre a dele; Enter manda o BF 00; /move pro templo 1 (138, 48) com mapa, música e efeitos. O OpenMU não tem o evento (EventNotImplementedYet): os C1 BF que ele mandaria foram montados pelo roteiro (passo I:, gravados na fita) e a Proteção saiu de verdade (BF 02, o servidor ignora). testes/rodada16.gd (falhas 0), testes/rodada16_vivo.sh e fotos de testes/tela_r16.mjs (gravação r16). Sem teste com servidor de verdade: a partida inteira (entrar, estátua, relíquia passando de mão, bancos, resultado e prêmio), jogadores com a roupa das equipes e os NPCs 380 a 384, que o OpenMU não coloca nos mapas 45 a 50.
17. [x] 26/10/2026 · bc61cff · Doppelganger: os 4 mapas (65 a 68, pastas World66 a 69) em pacote a parte, com os objetos escondidos de cada um e o céu azul claro do primeiro; música, sons do fim e do baú e as texturas do Ice Walker e da Larva no pacote dos monstros dos eventos (a música só toca com a moldura ligada). Lugard (NPC janela 0x23, CNewUIDoppelGangerWindow): a fala quebrada como no CutStr, o Mirror of Dimensions desenhado, Entry Time e o Enter mandando C1 BF 0E FF (o BF 0E de volta trava ou destrava o botão, 2 e 3 dizem por quê). Contagem do C1 92 17 a 20, caixa das regras no BF 10 2 e a moldura (CNewUIDoppelGangerFrame): Monsters Passed na cor de quantos passaram, Time Left com centésimos, barra do caminho enchendo da direita, Ice Walker e as marcas do grupo (BF 0F, 11, 12, 14); resultado (BF 13) na caixa de vitória, derrota ou fim com o som e o relógio parado; baús 541/542 com som. Dicas do Sign of Dimensions (14,110), do Mirror (14,111, fundo azul) e do ingresso (13,125). Testado no OpenMU daqui com testgmDk: /item dá o Mirror (cai no chão, o roteiro pega), fala com o Lugard em Devias, a janela abre, Enter leva pro mapa 65 ou 67, /skipwait pula as esperas, a moldura liga, os clones chegam no círculo (BF 14 1/3, 2/3, 3/3), derrota (BF 13 2), estado 3 e o OpenMU devolve pra Elbeland. testes/rodada17.gd (falhas 0), testes/rodada17_vivo.sh e fotos de testes/tela_r17.mjs (gravação r17). Sem teste com servidor de verdade: a vitória (Ice Walker, BF 13 0 e o baú dourado); os monstros andam fora da vista do herói e o /killall do OpenMU não serve aqui (depois dele o servidor manda uns 11 mil C1 11 por segundo em 5 objetos e o cliente cai pra 2 fps). Junto: o roteiro ao vivo espera pelo relógio de verdade (o timer do Godot atrasava no headless), efeito_mu não devolve Nil quando o alvo já morreu e a caixa dos comandantes da rodada 16 com a assinatura certa.
18. [x] 26/10/2026 · f36478d · Imperial Fortress: os 4 mapas (69 a 72, pastas World70 a 73) em pacote a parte, com o tile 10 trocado pelo AlphaTile01 (transparente) e os objetos 79 a 86 e 129 a 132 escondidos; música e sons do clima (chuva, neblina, tempestade e o de dentro no 72), a chuva e a Map_Smoke1 no pacote dos eventos. Jerint (NPC janela 0x24, CNewUIEmpireGuardianNPC): a fala quebrada, o Gaion's Order desenhado, o aviso do domingo e do grupo, Enter mandando C1 F7 01. F7 02 (entrada: dia, zona, clima; as recusas viram as caixas do original), F7 04 (janela do tempo: Round e Zone, Standby Time em verde ou Time Left com os monstros em laranja, relógio laranja, laranja escuro nos 2 últimos minutos e vermelho no último), F7 06 (caixas de zona limpa, falha e vitória com a exp). Clima: chuva em volta do herói, neblina somada na tela inteira, tempestade com o clarão; no 72 sem chuva. Dicas do 14,101 ao 14,109. Testado no OpenMU daqui com testgmDk (segunda, mapa 69): /item dá o Gaion's Order, fala com o Jerint em Devias (229,218; o 229,224 é bloqueado e o servidor manda pro nascer), janela, Enter, mapa 69 com neblina, espera, /skipwait, corrida com 7 monstros. testes/rodada18.gd (falhas 0), testes/rodada18_vivo.sh (gravação r18) e fotos de testes/tela_r18.mjs (gravação r18b: a r18 com um F7 06 1 posto à mão aos 110 s, pra foto da zona limpa). Sem teste com servidor de verdade: zona limpa, vitória e falha (o /killall inunda de C1 11 aqui, como na rodada 17), as zonas seguintes, os outros dias (70 a 72) e os chefes. O OpenMU pede grupo pra entrar: no banco daqui o IsPartyRequired foi trocado pra false. Junto: o Doppelganger e o Imperial agora esperam de verdade o pacote dos eventos no navegador (antes o teste usava precisa(0), sempre falso, e o monstro nascia cápsula).
19. [x] 27/10/2026 · a3803b4 · Kanturu: Gateway Machine (C1 D1 00/01) com a janela do original (frases por estado, Enter aceso ou apagado, Refresh travado 3 s) e a conferência do Moonstone Pendant; Kanturu 3 (mapa 39) em pacote a parte; painel do canto (Character, Monster ou Boss, relógio do original), a Maya subindo e tremendo a tela, tempestade e chuva de pedras (C1 D1 06), Success/Failure, músicas da Maya e do Nightmare e a grade da torre aberta (EncTerrain401.att). Testado no OpenMU daqui: testgmDk entra pelo Gateway, fases da Maya, relógio de 900 s.
20. [x] 27/10/2026 · a3803b4 · Raklion (C1 D1 10 a 13: vento, gelo caindo, tela tremendo, fala e grito do Selupan, música do ninho), Balgass (mapas 41 e 42 em pacote, caixas do Werewolf e do Gatekeeper) e Crywolf (C1 BD: estado, altares, contrato pela elfa com a caixa do S6, painel do lobo com estátua, Dark Elves e Balgass, relógio, faixa e caixa do resultado, luz e grade pela ocupação, músicas). Testado no OpenMU daqui: ciclo inteiro do Crywolf com testgmElf; no ninho os estados 5 a 9 do Raklion (os ovos zerados no banco só pro teste, já voltou). Música de Devias e Noria foi pro pacote do mapa (index.pck 63,9 MB).

## Castle Siege
21. [x] 27/10/2026 · 81a82ad · Castle Siege 1 (CNewUIGuardWindow e CNewUISeniorWindow, artes em dados/hud/castelo por ferramentas/dados_castelo.py). Guardsman (NPC janela 0x0D): pede o C1 B2 00 e abre a janela com o selo do rei, a guilda dona, as abas Status (período, datas, cerco esperado e o tempo que falta), Announce/Register e List; Announce manda B2 01 (só o mestre, trava pra quem já é dono), Register entrega o Sign of Lord (B2 04 com o slot menos os 12 do equipamento, como no original) e reconta a mochila quando a marca sai, List pede C1 B4 nas inscrições e C1 B5 no aviso e na preparação, Abandon com a caixa manda B2 02. Senior (0x0C): abas Castle Gate, Guardian Statue e Tax, mapa do castelo com portões e estátuas pela lista C1 B3 (vida e nível), comprar, consertar e melhorar (B2 05, 06, 07 com o preço em zen e joias), impostos do caos e da loja com as setas e o Apply (B2 09), saque do tesouro (B2 10), avisos do B2 1A no mapa e a loja mostra o preço com imposto. Alavanca (B2 11, 12, 13): caixa Open/Close e o portão abre e fecha. Testado no OpenMU daqui com test400Dl, mestre da Lobos (gravações r21a, r21b e r21c): inscrever, entregar a marca (Lobos:1), lista, desistir, castelo da Lobos com lista do aviso, janela do Senior com portões, estátuas, impostos (caos 1, loja 2, tesouro 1.234.567) e no Ready a alavanca abrindo e fechando o portão 525. testes/rodada21.gd (falhas 0), testes/rodada21_vivo.sh e fotos de testes/tela_r21.mjs. OpenMU: o Guardsman do S6 não abria janela nenhuma e não havia resposta pro B2 00; o patch está em ferramentas/openmu-castelo.patch (janela 0x0D, B2 00, /csestado N pra pular estado, só GM). Sem teste com servidor de verdade: comprar, consertar e melhorar no Senior, Apply e Withdraw (gastam zen e joias do teste), o nome do mestre dono (o OpenMU manda vazio) e o Land of Trials pelo Guardsman (o patch trocou a fala dele pela janela). O portão abre e fecha no pacote; a animação dele fica pra rodada 22, junto com os textos que ainda cortam com letra 7 (Processing na lista, Abandon Castle Siege, Guardian Statue na aba).
22. [x] 27/10/2026 · 17ede32 · Castle Siege 2: a batalha (CNewUISiegeWarBase e filhos, CNewUICatapultWindow, npcGateSwitch; artes do minimapa, da catapulta e o World31/map1 por ferramentas/dados_castelo.py). Minimapa da guerra no mapa 30 no canto de baixo à direita: o pedaço de 128 tiles em volta do herói (o + troca pro mapa inteiro), ponto amarelo do herói, pontos de quem está em volta (meu lado, o outro, NPC), botão da transparência (100 a 50 e volta) e o relógio do B2 1E com os dois pontos piscando só com a batalha rodando (B2 17). Lado pelo B2 19: observador, soldado ou comandante (mestre da guilda); o comandante vê a gente da guilda (C2 B6) e portões e estátuas (C2 BB), escolhe grupo (1 a 7) e comando (ataque, defesa, espera) e clica no minimapa, que manda o C1 B2 1D; os comandos que chegam piscam 100 quadros. Catapulta (NPC 221 ataque, 222 defesa; B7 00 abre): título, áreas do original (3 portões e o pátio; ou 2 pátios e a ponte), Shoot travado até escolher, B7 01 com a área; no B7 01 a pedra (flybigstone1 ou 2) faz o arco até o alvo com o som, explode no chão e quem atirou manda o B7 04; B7 02 traz a pedra de um ponto fixo. Portão (B2 13): ação 1 aberto, 0 fechado, som cs_oCDoorMove e a linha de 4 tiles na frente vira chão ou parede. Coroa e interruptores: caixas que fecham sozinhas em 3 s, sem botão (B2 14, 15, 16), aviso do selo (B2 18) e "Crown switch N / guilda / nome" embaixo quando o herói está perto da coroa (B2 20). Textos que cortavam com letra 7 (Processing, Abandon Castle Siege, Guardian Statue) agora apertam na horizontal. Testado no OpenMU daqui com test400Dl, mestre da Lobos dona do castelo, e Ursos inscrita (gravação r22): /csestado 5, 6, 7 e 8; lado 1 (comandante) vindo do servidor; alavanca abre e fecha o portão 525 (chão livre e parede); catapulta de defesa 541 aberta, Front yard1, tiro em 65,108 e B7 04; B2 16 (escudo da coroa), B2 20 dos interruptores 515 e 516 e B2 18 da Lobos no fim vieram do servidor. testes/rodada22.gd (falhas 0), testes/rodada22_vivo.sh e 11 fotos de testes/tela_r22.mjs. O que o OpenMU não manda entrou pelo passo P: do roteiro (fica na fita como recebido): B2 17, 1E, 1D, 14, 15, C2 B6 e BB, B7 02 e o B2 20 ocupado. Sem teste com servidor de verdade: tomar a coroa (precisa de 3 atacantes ao mesmo tempo: 2 nos interruptores e 1 na coroa), a catapulta de ataque (221, só pra quem ataca) e o impacto da pedra visto de perto (o tiro de defesa cai longe, fora do quadro). Fora: as skills da batalha e as bandeiras 3D dos times sobre os outros jogadores. Anotado: o OpenMU manda B2 16 e B2 20 a cada entrada no mapa (a caixa do escudo aparece de novo), e as paredes perto da coroa saem pretas (o "material is null" que já aparecia nas rodadas 19 e 21).

## Fim
23. [x] 28/10/2026 · 740e10c · Loja de cash (In-Game Shop, CNewUIInGameShop): tecla X, saldo (D2 01 em double), zonas W Coin (C), W Coin (P) e Goblin Point com as categorias e pacotes do script 512.2012.084 (ferramentas/dados_loja.py -> dados/loja.json e hud/loja), comprar com um ou mais preços (D2 03), presentear com nome e mensagem (D2 04, recusas do original), depósito e Gift Inventory (D2 06, 0D, 0E) e Use (D2 0B). Selos, scrolls, elixires e VIP de verdade no OpenMU daqui: ferramentas/openmu-selos.patch (TimedEffectStore: o efeito dura os dias comprados, guardado em efeitos_tempo.json ao lado do servidor e religado ao entrar; Stats.ItemDropRate soma no drop; a loja entrega item com tempo, a durabilidade guarda os dias; o tempo vai pro cliente no C1 2D) e ferramentas/selos_openmu.py (21 itens com o buff do cliente, 90 produtos ligados, 40 pacotes à venda; volta com --voltar). VIP = Gold Channel Ticket (13,124): +50% de XP (normal e master) e +20% de drop, buff 180 com o ícone do Seal of Wealth e "VIP" escrito. Testado no OpenMU daqui: testes/rodada23.gd (falhas: 0), rodada23_vivo.sh (comprar, presentear pro test400Dk, usar do depósito) e rodada23_selos_vivo.sh com test0Dk em aranhas de Lorencia: sem selo +19 a +25 de XP, com Seal of Wealth +39 a +52 (o dobro), com Wealth e VIP +52 a +60 (2,5 vezes); a fase volta (servidor reiniciado, entrou de novo) mostrou os três buffs com 23 h 41 a 23 h 44 restantes. Sem teste: Talismãs (morrer sem perder, item sem desgaste: pedem regra nova no servidor, ficaram fora), Seal of Mobility e Seal of Strength (fora da lista), VIP por nível (Bronze a Platinum) e taxa de noite, e cada selo um por um (testados Wealth, Quickness e VIP; os outros usam o mesmo caminho com outro atributo).
24. [x] 28/10/2026 · 5f382db · Tela de login do S6 (LoginScene, CLoginWin): o mapa World74 (WD_73NEW_LOGIN_SCENE) em pacote a parte, com o tile 10 trocado pelo AlphaTile01 e os objetos do Imperial 4 escondidos, a música login_theme; a câmera passeia pelos 10 pontos do CWScript74.cws (ferramentas/caminho_login.py -> dados/mundo74/caminho.json) no jeito do CCameraMove::UpdateTourWayPoint (aceleração do ponto por quadro de 25/s, curva nos 300 finais, giro de no máximo 1 grau por quadro, distância do nível do ponto), com o desvio do MuMain (-300, 650, 950), 72,5 graus abaixo do horizonte e hFov 90; logo do MU acendendo com o brilho somado por baixo; janela login_back no meio a 2/3 da altura com Account e Password nas caixas login_me, OK desligado enquanto conecta e Cancel que limpa; nome do servidor ([OpenMU-1 Server]) quando a lista chega; rodapé com a versão e o copyright partido no 335 de 640; servidor e porta num canto pro estudo. Do medir.py: o BF 00 a 09 e 0E a 14 já eram tratados (rodadas 16 e 17) e passaram a contar; C1 55 (abre a parte do nome e da marca da guilda), C1 82 (o servidor fechou o baú) e C1 DE 00 (classes liberadas). Pacotes: 259 de 273 (94%); cenários: 43 de 43 (World41 é a área do GM, World78 e 79 são das temporadas seguintes, fora da conta). Testado: testes/rodada24.gd (falhas 0), rodada19, 20 e 23 seguem com 0, login automático no OpenMU daqui (test0Dk entrou), fotos no navegador (testes/tela_r24.mjs: a câmera anda entre 3, 12 e 30 s). Não testado: o C1 55 e o C1 82 vindos do OpenMU (só sem servidor), a lista com mais de um servidor no visual novo (os botões ficam embaixo da janela). Anotado: a conta da câmera do MuMain (IRotate do (0, -D, 0)) muda a altura com o giro; aqui a câmera recua na direção em que olha. Sobram 14 pacotes (ApplyKeyConfiguration, AvailableChatCommand, 4 do B9 do castelo, ChainLightningHitInfo, CharacterFocused, EventChipRegistrationResult, GuildSoccerTimeUpdate, MapEventState, MonsterSkillAnimation, QuestEventResponse, SkillStageUpdate).
25. [x] 28/10/2026 · c918b16 · Os 14 pacotes que faltavam (273 de 273, 100%). Comandos de chat (tecla J, C2 F5 01 pedido com o F5 00 ao entrar): lista com favoritos em cima, parâmetros com o campo, valores do servidor e a linha no jeito do BuildCommandLine (curto=valor), modelos guardados; os textos da janela ficaram em inglês (o I18N do fork não está na referência). Teclas (C1 F3 30, ReceiveOption): os atalhos de skill e as poções Q W E R vão pro servidor a cada mudança e voltam no login. Foco na seleção (C1 F3 15): o clique manda e o servidor confirma; o --auto manda antes de entrar. Gatekeeper do Valley of Loren (NPC 220, CNewUIGatemanWindow + CUIGateKeeper, C1 B9 03): visitante paga e entra (B9 05), membro só entra, mestre abre pra quem não é da guilda (C1 B2 1F, SendCastleSiegeHuntingZoneEntranceSetting), escolhe o preço no passo do servidor (B2 09 tipo 3) e entra; o 220 virou NPC de clicar como no DetermineMonsterObjectKind (201 a 259 são KIND_NPC). Golden Archer (NPC 236, CNewUIGoldBowmanLena, C1 94): Renas na mochila e registradas, Registering Rena (C1 95), fechar (C1 97). Marca da guilda dona na bandeira do castelo (C1 B9 02, CreateCastleMark: 64x64, borda e cinza do original, 13 bandeiras). Life Stone (B9 01: malhas por estágio, barra de obra, luz no 5), Nova (BA), Chain Lightning (BF 0A: fitas jointthunder01 de alvo em alvo e o clarão, som), skill de monstro (69: a posição no MonsterSkill.bmd escolhe ATTACK1 a 5, ferramentas/dados_monstro_skill.py -> dados/monstro_skills.json; Selupan e outros reconvertidos com ATTACK3 e 4), invasão do dragão (0B: dragões voando, meteoros, chão escuro e grama ventando), relógio do Battle Soccer (F3 22, textos 1390/1391), quests de evento (F6 03). As janelas novas fecham na troca de mapa (o HideAll do ReceiveTeleport). OpenMU daqui: ferramentas/openmu-rodada25.patch (comandos de chat pro cliente 6.0, B9 02 com a marca, conversa do Gatekeeper, preço e entrada pelo Gatekeeper). Testado: testes/rodada25.gd (falhas 0; rodadas 6 a 24 seguem com 0), testes/rodada25_vivo.sh no OpenMU daqui com test400Dl (mestre de Lobos, dona só no teste): foco confirmado, 48 comandos, /help pelo Execute, Rena criada e registrada (+5.000.000 Zen), marca de Lobos em 13 bandeiras, Gatekeeper tipo 3, entrada aberta (B2 1F 01 01, gravada no banco), preço 40000 -> 50000 -> 60000, Enter leva pra Land of Trials (B9 05 resultado 1); as teclas guardadas voltaram no login seguinte (F3 30). Fotos de testes/tela_r25.mjs (gravação r25). Injetado pelo P: (o OpenMU não manda): F3 22, 0B, B9 01, 69, BF 0A, BA e F6 03. Não testado: a Chain Lightning vista no navegador (a injeção usou eu mesmo como quem lança e como alvo, a fita fica dentro do corpo; sem servidor o efeito nasce, testes/rodada25.gd), a bandeira de perto na foto (a câmera não chega nela no roteiro), a Life Stone e a Nova com o modelo de verdade, o visitante sem zen e o membro contra o servidor, o tipo 3 do F3 22. Anotado: o OpenMU devolve 0 Renas registradas mesmo depois de registrar (lê um atributo que não sobe); o OpenMU só responde o F3 15 ainda na seleção; o F3 22 do OpenMU tem os segundos no 4, sem o byte de tipo do original.
26. [x] 31/10/2026 · 7debc3b · Castle Siege 3: o que faltava da batalha. Placa do lado em cima de cada jogador (CSParts2D com a FormationMark, artes por ferramentas/dados_castelo.py): espada, arco e cajado pros ataques 1 a 3, escudo pra defesa, com coroa no mestre da guilda; vem dos buffs 14 a 17 (e do B2 19 pro herói), só com a batalha rodando, some na morte e na invisibilidade; desenhada em 2D por cima do 3D, acima da pilha do nome (o Sprite3D não aparecia no navegador). Skill da batalha (InitBattleSkill, UseBattleMasterSkill): moldura em cima do minimapa pro mestre (Invisibility, Cancel Invisibility e, Dark Lord, Abolish Magic), assistente (as duas de invisibilidade) e battle master (Stun, Cancel Stun, Swell Mana), mortes pedidas (KillCount) e as da guilda (C1 B8 01), ícone vermelho até chegar, setas e roda do mouse trocam, Shift + botão direito solta; efeitos e sons das skills 67 a 71 (Stun em volta de quem solta). Interruptor fora da vista agora sai com o número certo (o oposto do que está à vista). Caixa da coroa que já tinha fechado não dá mais erro no relógio de 3 s. Testado no OpenMU daqui com 4 clientes juntos (testes/rodada26_vivo.sh; Lobos dona, Ursos atacante, só no teste): quest3Dk (battle master) no interruptor 1, ancientDk (assistente) no 2, quest1Dk (mestre de Ursos) na coroa; o servidor contou 1 a 30 s e deu "Official seal registration is successful", trocou os lados (B2 19: Ursos defesa, Lobos ataque) e o aviso B2 18 da Ursos; placas certas nos 4 antes e depois da troca (7 e 3 no mestre de Lobos, 3 e 7 no de Ursos, 0 e 6 nos outros); catapulta de ataque (221 em 63,19) aberta pelo test400Dl depois da troca, Front yard, tiro (B7 01) e a pedra caindo. Stun e Cancel Stun saíram com Shift (mortes pelo P:). testes/rodada26.gd (falhas 0; rodadas 6 a 25 seguem com 0) e fotos de testes/tela_r26.mjs (fitas r26a, b e c). Injetado pelo P: (o OpenMU não manda): B2 17 (início e fim da batalha) e B8 01 (mortes da guilda). Não testado: a resposta do servidor às skills 67 a 72 (o OpenMU tem as skills, mas o personagem não as aprende, e ele ignora o pedido sem resposta), o impacto da pedra de perto (cai fora do quadro) e as skills de invisibilidade com outro jogador olhando. Anotado: o OpenMU daqui roda 3 servidores de jogo, cada um com o seu castelo; no fim da batalha os outros 2 gravam a dona antiga por cima da nova (o banco ficou com a Lobos); perto do interruptor 1 a parede preta (o "material is null" das rodadas 19 e 21) cobre o herói na foto. Banco voltou igual ao backup (backup/openmu-antes-r26-20261031-1832.dump).

## Sistemas do MuDream (plano de 12/11/2026)
Base: o Local.dpk aberto do MuDream (mu-ref/dpk, resumo em mu-ref/ANALISE_DPK.md). Deles vem o desenho do
sistema e a ordem de grandeza dos números; arquivo, arte e texto são nossos. Pacote novo é C1 FB com subcódigo
livre (hoje usados 00 a 04, 10 a 14, 20, 30 a 33): coleções 40 a 4F, alma 50 a 5F, spirit 60 a 6F, skin 70 a 7F.
Janela nova nasce no azul (ESTILO_HUD.md). Cada rodada fecha como as outras: OpenMU daqui, testes/rodadaN.gd com
falhas 0, fotos, publicada no navegador e no launcher do PC.

27. [x] Coleções (Collections.xml + CollectionsRequirements.xml deles). Servidor: tabela estudo.colecao (id, set,
    peças, preço em zen, bônus, requisito mínimo da peça: nível, excelente, luck, skill, adicional) começando pelos
    sets de armadura (Bronze a Sunlight, 5 peças: elmo, armadura, calça, luva e bota); entregar a peça consome o item e
    cobra o zen (preço x 1 + nível 0,20 + excelente 0,35 + ancient 0,5 + life 0,20); set completo liga o bônus pra
    sempre, no personagem, somado no Stats (vel. de ataque, HP, dano %, defesa %, SD %, exc. dmg, ignore def,
    reflect, redução, dano duplo). FB 40 lista, 41 entrega, 42 resultado. Cliente: janela das coleções (tecla ou
    botão no menu) com a grade de sets, peça entregue acesa e faltando apagada, requisito na dica, bônus somado no
    rodapé e na janela C. Teste: entregar Bronze 7:0 a 11:0, bônus +15 de vel. de ataque aparece no C e sobrevive
    ao relogar; peça fora do requisito recusada; zen faltando recusado.
28. [x] Soul System (SoulSystem.xml deles). Servidor: pontos de alma por reset e por grand reset (decidido 12/11:
    reset ligado, ver o ajuste de 12/11 no fim; 10 por reset como o deles dá 500 até o grand reset 1 e 2.500 nos 5); 3 árvores, Ataque, Defesa e Suporte, com os
    16 elementos (dano, exc. dmg, crítico, PvM; HP, defesa, SD, redução, resist exc. e crítico, reflect; exp normal,
    exp master, zen, recuperação de HP, todos os status) e o valor por ponto; sub-bônus em 40, 70 e 100 pontos no
    elemento; refazer a árvore custa zen ou item. FB 50 estado, 51 pôr ponto, 52 refazer. Cliente: janela da alma
    com as 3 abas, cada elemento com os 3 marcos, ponto livre em cima, confirmação ao refazer. Teste: 40 pontos em
    Dano liga o sub-bônus e o dano sobe no C; refazer devolve tudo; relogar mantém.
    Feita 12/11/2026 (servidor e cliente; commit no fim): 4 abas (Ataque, Defesa, Suporte, Diversos), 4 elementos
    cada, como o xml deles; números nossos em ferramentas/alma.py (gera o alma.json do servidor e do cliente).
    Pontos = 10 x (resets + grand resets x ResetsForGrandReset); até 100 por elemento; vale o maior marco (40, 70,
    100). Refazer: 100 mi de zen ou 10 Jewel of Bless da mochila (pilha somada). GameLogic/Alma.cs (estudo.alma,
    AlmaEntradaPlugIn, FB 50/51/52; dano excelente, crítico, PvM e absorção no AttackableExtensions pelo
    Alma.AjustarDano), ferramentas/openmu-alma.patch. Cliente: janela_alma.gd (F10 > Alma), linha Alma na janela C
    (dano, defesa e status somados), ícones em ferramentas/icones/icones_alma.py. Testes: testes/rodada28.gd e
    rodada28_vivo.sh (falhas 0): 40 no Dano dá dano base +580 (480 + marco 100), 10 no Vigor vida x1,02, sexto +10
    sem ponto recusado, relogar mantém 100, refazer com zen tira 100 mi, com joias só com 10 na mochila. Sem teste
    ao vivo: o dano excelente, crítico e PvM a mais e a absorção (só a conta, o golpe é sorteado).
    12/11 (pedido do Murilo: ícone sempre no Meshy, janela no nível da MuDream): janela refeita no layout da Soul
    System deles (4 cartas altas por aba, ícone no aro, barra vertical com os marcos e cadeado), arte do Meshy (fundo,
    cartas por árvore, aro, cadeado) e todos os ícones de hoje refeitos no Meshy (alma, menu Alma, NPCs, GS, coleção,
    agenda, reset, grand reset): ferramentas/icones/meshy_lote.py pede, meshy_aplicar.py recorta e grava; os
    desenhos em PIL (icones_hud, icones_npc, icones_alma) só rodam com --pil.
29. [-] CANCELADA 13/11 (Murilo não gostou; o começo ficou no git stash "rodada29 wip", não aplicar). Dragon Spirit (SpiritItem.xml deles, itens 13:450 a 454 Red, Blue, Gold, Green e Violet). Servidor: item
    novo no slot do pet, níveis 0 a 27, bônus por nível (HP 500 no 0 subindo, defesa, dano, todos os status, SD %,
    dano PvM %), durabilidade 255 corta o bônus em faixas de 10 % até 0, conserto por zen; subir de nível no Chaos
    Machine (receita nossa com as joias da casa). Cliente: modelo de dragãozinho voando do lado (Meshy, 5 cores pelo
    recolorir.py), dica com nível, bônus e durabilidade, ícone na mochila. Teste: vestir dá o bônus do nível 0, subir
    pro 1 troca os números, durabilidade 128 dá metade, conserto volta a 255.
29. [x] Slot de pet separado da montaria. Feita 13/11/2026: casa 239 só pro pet (Guardian Angel 13,0, Imp 13,1 e os
    pets de cash) e a casa 8 só pra montaria (Uniria, Dinorant, Dark Horse, Fenrir), os dois vestidos juntos.
    Servidor (d57fde2): ferramentas/openmu-pet-slot.patch (239 veste e soma o bônus, durabilidade do pet cai com o
    dano, aparência leva pet e montaria juntos, Uniria com pet no bit 1 do byte 17) e ferramentas/pet_slot_openmu.py
    (tipo de slot Companion Pet 239 pros 8 pets, migra o que estava no 8 pro 239, backup pg_dump antes); montaria no
    239 e pet no 8 são recusados (C1 24 FF). Cliente (b1bca84): casa 28x28 entre a montaria e o elmo
    (inventario.gd), C1 25 com slot 15 = 239 (rede/cliente.gd), boneco com anjo/imp do 239 e a montaria do 8 ao
    mesmo tempo (boneco.gd); roteiro V:abre abre o inventário pra foto e o V lista as casas em ordem numérica.
    Testes: testes/rodada29.gd (falhas 0) e testes/rodada29_vivo.sh (falhas 0, test400Dw e test300Dk em Lorencia):
    Imp na 8 e Fenrir na 239 recusados pelo servidor, Fenrir no 8 e anjo no 239 juntos no banco e no cliente,
    relogar mantém, o outro vê o anjo sair e voltar com o Fenrir parado, mochila volta como antes; fotos do
    inventário e do boneco em entregas/mu-slot-pet. Anotado 13/11: a primeira rodada do vivo deu 5 falhas porque
    uma rodada interrompida deixou um anjo no 239 do test400Dw (o anjo novo era recusado e ficava no 49) e o teste
    contava "movido para 255", mas a recusa chega como C1 24 FF ("nao moveu"); o vivo agora limpa anjo e imp
    sobrando antes de começar.
30. [x] Brilho e barra. Feita 13/11/2026. Cliente: a cor do brilho do +7 ao +15 agora vem do EnchantEffect S21
    (dados/brilho/enchant.json, gerado por ferramentas/enchant_cores.py), uma cor por item ou uma por malha quando
    o item tem mais de uma (null na tabela = malha sem brilho); fora da tabela cai no cores.json como antes. A
    Lightning Sword (0,14) é o azul 0 127 255 do S21. De onde saiu a tabela: o EnchantEffect.txt do RealMU_S21 mora
    dentro do Lang.mpr, que é XOR por fora e ZipCrypto (com senha) por dentro, não abre daqui sem quebrar senha, e
    não se quebra; a mesma tabela Webzen S21 está transcrita 1:1 em mu-ref .../Renewal/EnchantEffect.xml (o cabeçalho
    declara ser o txt S21, e os valores batem com o azul da espada), então a tabela sai dela (não é o arquivo
    customizado do MuDream: são os valores originais da Webzen). brilho_mu.gd aplica a cor por malha; o realce do
    +11+ (cor2) puxa a cor pro branco. Barra de boss no topo pra todo boss grande, em BarraBoss.BARRAS com 10 barras:
    Séphora, os 7 reflexos do Kundun (Illusion of Kundun 1 a 7, mostrados como "Kundun"), Selupan, Balgass, Erohim,
    Red Dragon e White Wizard (Medusa e Death King ainda não têm monstro no servidor, ficam anotados); os dourados
    das invasões seguem pelo bosses.json. Servidor (DisputaDano.cs): esses bosses entram na disputa de dano e mandam
    a barra (C1 FA 01), como a Séphora. Testes: testes/rodada30.gd (falhas 0: espada azul +7 ao +15, cor por malha,
    null sem brilho, item fora da tabela no fallback, BARRAS e nomes dos bosses) e testes/rodada30_vivo.sh (falhas 0:
    o GM cria Red Dragon, Selupan e Illusion of Kundun em Lorencia e a barra aparece pra cada um). Fotos em
    entregas/mu-rodada30: lightning-sword.png (+7 a +15 azul), item-varias-malhas.png (4 malhas, 4 cores) e
    barra-reddragon/selupan/kundun.png. Não deu pra fotografar um item nosso de várias malhas: todos os 306 modelos
    que temos são de 1 malha só (as entradas por malha do S21 são de armaduras de índice alto que ainda não temos
    modelo), então a foto da cor por malha é uma montagem de 4 espadas num só objeto com a entrada 0,94 do S21.
Standby (Murilo, 13/11): da 31 em diante e a aura por força ficam anotadas e paradas; ele avisa quando fazer.
31. [ ] Socket completo (MixExtension.xml deles: Seed Extraction, Seed Sphere, aplicar, tirar, melhorar). O
    OpenMU já tem as receitas (SeedSphereCrafting, MountSeedSphereCrafting, RemoveSeedSphereCrafting). Cliente:
    janela do NPC de socket com as 5 abas e as taxas (80, 80, 80, 90, 90 %), dica do item com as esferas e o bônus
    de cada elemento; conferir o que o cliente já mostra antes. Teste: extrair semente, montar esfera, pôr num
    item socket, tirar e ver a dica mudar a cada passo.
32. [ ] Combo por classe (ComboSkill.xml deles). Servidor: o OpenMU só cadastra o combo do Blade Knight
    (SkillsInitializer), mas o motor já aceita um por classe (ComboDefinition): falta o dado das outras classes, com
    duas listas (primeira e segunda skill), liberado pela quest da classe. Cliente: o texto e o efeito de combo pra todas. Teste: combo do DW e do Elf no OpenMU daqui, dano extra
    no número.
33. [ ] Comandos de chat que faltam (ChatCommandHint.xml deles): /str /agi /vit /ene /cmd autoadd (põe os pontos
    sozinho a cada nível), /re on, off e auto (pedidos de troca, grupo e guilda), /post com preço em zen,
    /treereset (refaz a árvore master), /limit, /ignore, /unignore, /dcfriend. Cliente: a janela J mostra o preço de
    cada comando ao lado. Teste: autoadd 5 em força sobe 5 por nível; /re off recusa a troca sozinho.
34. [ ] Opções de item no jeito deles (GuardianItem*.xml, ExcellentItemBonusOption.xml e EnchantItemOption.xml).
    Comparar com o que já está no ar (ExcellentBonus.cs, ItemLevelBonus.cs) e alinhar: opção Guardian por tipo e
    tier com 10 níveis (dano extra, dano PvP, taxa de acerto), faixa do Excellent Bonus por tier 1 a 8, opção que
    só liga no +13, +14 e +15. Mostrar a tabela de antes e depois pro Murilo aprovar antes de mudar o banco (mexe em
    item que já existe). Teste: gear score e dica batendo com o servidor nos 3 casos.
35. [ ] Asas e capas custom (CustomWingData.xml deles: um arquivo lido pelo cliente e pelo servidor, dano e
    absorção por nível, índice do modelo mandado pros outros). Servidor: tabela de asa custom (dano +X + nível x Y %,
    absorção, velocidade); cliente: a mesma tabela, modelo e dica. Arte nossa (Meshy), 3 asas pra começar. Teste:
    vestir a asa nova, o outro cliente vê o modelo, dica e dano conferem.
36. [ ] Skins, transmog (seções 25 a 28 e ItemCloth.xml deles). Item de skin de arma, armadura, asa e pet que troca
    só o visual, sem status; janela Skin System pra aplicar e tirar. Servidor guarda o visual no item; pacote que
    descreve o boneco pros outros leva o visual. Arte nossa. Teste: aplicar skin, o outro cliente vê, tirar volta o
    original.

Fora do plano por enquanto: os grupos de servidor deles (Rampage, Guild War, Classic, Legend, cada um com o seu
ServerFeatures) só fazem sentido com mais de um servidor público; os efeitos do MU Legend (LegendFx, cripta da
Deep Dungeon, monstros 860 a 925) pedem as malhas do MU2, que não vieram. Os ids 910 a 912 deles batem com os
nossos goblins.

## Ajuste 28/10: escolha do servidor no jeito do CServerSelWin

Pedido do Murilo (print do PC): a escolha era uma lista de botões do Godot embaixo do login. Agora vem antes do
login, como no MU: o cliente liga sozinho no connect server, mostra os grupos do ServerList.bmd (Valhalla,
Helheim, Midgard; grupo = índice / 20) nos botões cha_bt, e o grupo clicado pede a lista de novo e abre os
servidores (server_b2_all, "Valhalla-1(Gold) Connect", com a barra de ocupação de 160 x 4), com os enfeites, a
seta e a caixa da descrição. Servidor com vaga conecta e abre o login com "[Valhalla-1 Server]"; cheio avisa "The
server is full"; o Cancel do login volta pra escolha (CancelLogin). Fora: o CLoginMainWin (botões Menu e Credit
no rodapé). Teste: testes/servidor_selecao.gd; fotos: testes/tela_servidor.mjs (fita dados/gravacao_servidor.txt).

## Ajustes 28/10 (tarde)

- Inventário (beb4f43): equipamento arrastado pro slot era recusado (ItensMU.slots em float: 11 in [10.0, 11.0] dá
  falso), por isso o segundo anel não entrava. Área dos slots do CNewUIMyInventory (x + 1, largura - 4, altura - 4,
  do 0 ao 11) e anéis no lugar do original (10 em x 54, 11 em x 114). Teste: testes/inventario_aneis.gd.
- Twisting Slash (debf3e6): a cópia da arma ficava em pé; agora deitada (Angle[1] = 90) girando no cabo no eixo de
  cima, 30 graus por tick a mais que a volta, saindo da frente do dono, lança a 1,8. Testes: testes/giro_espada.gd
  (mede a lâmina de 5 armas), fotos testes/tela_giro.mjs.
- Pontos em massa: o + da janela C abre a caixa do MU (CaixaMU.campo_numero) com "quantos pontos", que já vem com 1
  selecionado (Enter direto segue sendo 1 ponto, no C1 F3 06 do original). Mais de 1 vai no /add str|agi|vit|ene|cmd N
  do OpenMU (AddStatChatCommandPlugIn, até 65535 por vez): pro cliente S6 o servidor manda a ficha de novo (F3 03) e
  recarrega o mapa no mesmo lugar, e a janela fica aberta com os números novos. Testes: testes/pontos_massa.gd,
  testes/rodada_pontos_vivo.sh (socketDl: 250 em força, 1 em agilidade, 40 em vitalidade) e as fotos de
  testes/tela_pontos.mjs (dados/gravacao_pontos.txt). Fora disto: testes/buffs.gd já falhava antes (buffs.json com
  mais de 158 depois dos selos da rodada 23).
- Banco do OpenMU daqui (28/10): MG, DL e RF liberados na criação em todas as 20 contas (data.AccountCharacterClass,
  57 linhas; o F3 00 da conta socket passou a mandar 14). Conta nova criada depois não ganha sozinha.
  ferramentas/dar_item.sh põe item direto na mochila quando a conta sai do jogo (Box of Kundun +1 = 14,11 nível 8).
- Box of Kundun +1 a +5 (28/10): 14,11 nível 8 a 12 usa o MagicBox08.bmd do original (baú dourado, textura
  Eldobox.jpg; ZzzObject.cpp e ItemDisplay.cpp), com brilho (nível - 8) * 2 + 1 e o nome "Box of Kundun +N" no
  chão. O conversor gera as variantes por nível (conversor/Variantes.cs, chave "14,11+8" a "+12" nos dois
  modelos.json e no atlas de ícones; `conversor variantes <Data> dados/itens dados/modelos`). testes/icones.mjs
  passou a servir o pck em pedaços (rota_web.mjs): o pck do Icones tem 191 MB e derrubava o Playwright.
- Tier e só excelente na Box of Kundun (ferramentas/openmu-kundun.patch): o excelente que sai da caixa +N guarda N
  no PetExperience (sem uso em item que não é pet; sobrevive ao pegar e ao sair) e o ItemSerializer manda 0xE0 | N
  no byte 11 de item sem socket. O cliente lê ("tier" no item_de) e põe "(Tier N) " na frente do nome (dica e
  chão). No banco: grupo excelente (ItemType 2) da 14,11 nível 8 a 12 com Chance 1, e o grupo de zen (ItemType 5)
  movido pro SourceItemLevel 108 a 112 (pra voltar: - 100). Testes: testes/caixa_kundun.gd; ao vivo test2Dl largou
  as 5 caixas e pegou Tier 1 a 5, todos excelentes, sem zen; fotos testes/tela_kundun.mjs
  (dados/gravacao_kundun.txt). Os 31 itens 1x1 da mochila do test2Dl foram pro baú da conta test2 (slots 80 a 110).
- Troca pelo D: quando a troca abre, a janela do D (comandos) fecha, porque ela fica no mesmo canto do inventário e
  ficava por cima dele. Teste: testes/dois.sh test300Dl pede com o D aberto ("inventario aberto, janela do D
  fechada"); foto testes/tela_troca_d.mjs (dados/gravacao_troca_d.txt).
- Item 3D no inventário (29/10, pedido do Murilo: "ao colocar o mouse em cima de um item, alguns rodam no seu
  próprio eixo [...] sem falar nos efeitos dos itens no inventário"). scripts/vitrine_3d.gd (Vitrine3D), chamada
  pelo ItensMU.desenhar: vai em 3D o item embaixo do mouse e o da mão (gira 0,45 grau por ms no Angle[1], o
  SelectedItemTurnSpeed do ZzzInventory.cpp RenderObjectScreen), o que gira sozinho (renderStyle gambleItem,
  13,71 a 13,75, 0,2 grau por ms) e o que tem brilho de nível (BrilhoMU, joia conta +8). O resto segue no ícone do
  atlas. Rotação do inventário: dados/modelos/inventario.json (ferramentas/inventario_giro.py, do
  ref/Items/Models). Um SubViewport do tamanho da janela pros parados e outro 1,8x a casa pro foco (sai da casa
  ao girar, como no original). Vale pra toda janela que usa ItensMU.desenhar (baú, loja, troca, barra).
  Foto: testes/tela_inv3d.mjs (?inv_teste=1 enche a mochila de mentira). Falta: os renderStyle do MuMain
  (luckyItem, socketSeed, chromeMesh...) e os itemEffect, que nem o chão nem o boneco têm ainda.
- Baú da conta test0 (29/10): 10 Box of Kundun +1 (14,11 nível 8) nos slots 40 a 49, direto no banco; ids em
  backup/kundun-test0-*.txt.
- Telhado some ao entrar (29/10, pedido do Murilo: "no original o telhado fica invisivel ao entrar nos locais").
  Como o MoveObject do MuMain: Lorencia tipos 125 e 126 somem com o herói no tile de atributo 4; Devias tipos 81,
  82, 96, 98 e 99 com tile 3 ou 10 em diante. Mundo.TELHADOS, dentro_de_casa e atualizar_telhados (chamado no
  _process do jogo), alfa vai a 0,05 por quadro (1,25 por segundo), material com alfa feito do objeto.gdshader.
  Teste ao vivo: "TESTE telhado some em 128,131 (12 pecas)" e "volta em 129,132"; foto testes/tela_telhado.mjs
  (dados/gravacao_telhado.txt).
- Botão e campo no jeito do MU (29/10, pedido do Murilo: "alguns imputs e botões estão seguindo o modelo padrão
  do Godot, como o menu dentro do jogo e o imput de distribuir pontos"). menu_sistema.gd refeito com as texturas
  do cliente: caixa do Esc (CSystemMenuMsgBox, 5 botões vazios: Exit Game, Select Server, Switch Character,
  Option, Cancel) e janela Option (CNewUIOptionWindow: volume, música e brilho em barras de 10 passos, Close).
  JanelaMU.campo_preto (campo preto de letra creme, como o da caixa de mensagem), botao_mu (botão de 3 estados),
  painel_mu (fundo de pedra) e tema_mu (tema global do jogo, no lugar do roxo). Caixa de pontos, senha, Mover,
  loja pessoal, botão Sair e perguntas passaram a usar isso. Foto: testes/tela_ui.mjs (?ui_teste=1).
- MU Helper no jeito do cliente (29/10, pedido do Murilo: "o visual do helper, deixe mais proximo do client
  original"). janela_helper.gd refeita pelo CNewUIMuHelper (NewUIMuHelper.cpp), com as posições dele: abas
  Hunting, Obtaining e Other Settings (newui_guild_tab04), caixas com a moldura de tabela, Range com o número do
  icon_Rank e + e -, quadros de skill (newui_skillbox) com o ícone da barra (HudMu.icone_skill), caixas brancas
  de digitar com letra preta, botões Setting (newui_Bt_clearness_illusion, hud/helper_ajuste) e Save Setting e
  Initialization (Ingame_Bt03, hud/helper_bt), textos 3500 a 3593 do Text.bmd. O Setting abre a janela de lado
  (CNewUIMuHelperExt: Pre-con e Sub-con da skill, Auto Recovery em barra de 10, Party), o quadro de skill abre a
  coluna de skills à esquerda (CNewUIMuHelperSkillList) e o botão direito esvazia. O que aparece muda com a
  classe como no RegisterBtnCharacter (Combo no DK, Party no DW e Elf, corvo no DL, Auto Heal no Elf, Drain
  Life no Summoner, sem skill 2 no DL). Fora da janela responde pelo _has_point. Foto: testes/tela_helper.mjs
  (?helper_teste=1, só DK). "Basic Attack Fallback" não tem texto no Text.bmd (veio do MuMain).
- Avisos no meio, janela Move, placa do canto e ajuda (29/10, pedido do Murilo: "Avisos globais precisam
  aparecer no centro da tela, a tela de move do M também está com layout do godot, no topo do lado esquedo
  também com letras do Godot e tem instruções no topo, crie um botão de ajuda"). avisos_mu.gd faz o UI::Notices
  (HUD/Notices.cpp): até 6 linhas centradas a partir de y 300, faixa preta pela metade, global (C1 0D tipo 0) em
  dourado piscando, guilda (tipo 2) em verde água com o texto 483; a cada 12 s sobe uma linha. cliente.gd tem o
  sinal aviso(tipo, texto). movimento.gd virou o CNewUIMoveCommandWindow desenhado (Warp Command Window, Map,
  Min. Level e Cost, vermelho no que falta, rolagem do chat, faixa Close). placa_posicao.gd é o
  CNewUIHeroPositionInfo (Minimap_positionA, B esticada em 96 e C do MacroUI; "Mapa (x , y)"; Setup e Start do
  MU Helper em 137 e 155). A linha de instruções saiu: botão "?" depois da placa e F1 abrem janela_ajuda.gd
  (JanelaMU com todos os atalhos). Foto: testes/tela_avisos.mjs (?avisos_teste=1).
- Efeito do set completo e do ancient (03/11, pergunta do Murilo: "tem um efeito que fica em volta do personagem,
  quando ele tá com set ancient ou sets acima do +11, o por que não está aparecendo?"). Nunca tinha sido feito.
  aura_set.gd (AuraSet, filho do Boneco) copia o RenderCharacter depois do CheckFullSet: Boneco.nivel_do_set
  (5 peças do mesmo número, todas +9; DL e MG sem elmo, RF sem luva; vale o menor nível), luz Flare01 nas mãos
  (+9), faísca Flare girando dos pés e fitas Flare 0/18 e Flare+1 7 (+10 a +15), "água" cra_04 na cor do set
  (Dragon Knight, Venom Mist, Sylphid Ray, Volcano, Sunlight, Aura), luzes azuis no osso 20 (+15) e o Ancient
  blur (fita roxa que fecha girando, parado, a cada 4 s) do set ancient inteiro. Brilho por peça: excelente
  (brilho_exc.gdshader, cópia da malha com a textura somada, roxo e azul) e ancient (brilho_ancient.gdshader,
  Chrome02 em CHROME3 na cor ancient, next_pass do brilho do nível); cores.json ganhou a cor ancient e a marca
  do excelente (ferramentas/brilho_itens.py). Outros jogadores: bytes 10 (excelente) e 11 (ancient, bit 0 = set
  inteiro) da aparência e o C1 25. Vitrine: ?vestir=classe_dk:6=11,29+13e;anc=1. Teste: testes/aura_set.gd.
- Brinco do S21 (03/11, pedido do Murilo: "As seasons mais altas tem brincos no jogo [...] tem como fazermos?",
  depois "apenas um brinco, que se chama Earring of Wrath ou Rage, que é o primeiro brinco da Season 21", sem
  aparecer no personagem e sem drop por enquanto). Rage Earring (Left) 12,449 e (Right) 12,457, números do
  item.bmd e do itemtooltiptext.bmd do RealMU: Attack/Wizardry/Curse 17~20 e 37~40, defesa elemental 15 e 25 (no
  S6 vira defesa base), durabilidade 130. Slots 237 (direito) e 238 (esquerdo), os mesmos do S21, depois da loja
  pessoal: a mochila do S6 não muda. OpenMU (ferramentas/openmu-brinco.patch): InventoryConstants.IsEquippedSlot,
  InventoryStorage com um anexo de 2 casas sem grade (Storage 2, 2, 237), EquippedItems e o power up contam os
  brincos, MoveItemAction veste no 237/238, os outros jogadores não recebem troca de aparência; testes
  EarringSlotTests (o dotnet test não roda na caixa, testhost por 127.0.0.1: executor no mesmo processo, 35 de
  35 com MoveItemActionTests e PowerUpFactoryTest). Banco: ferramentas/brincos_openmu.py (ItemSlotType,
  ItemDefinition, 18 classes do anel, 7 bônus; --voltar). Cliente: inventario.gd com os 2 quadros embaixo do colar
  (54,119 e 114,119; fundo desenhado, o S6 não tem arte de brinco) e Inventario.vestido(); a dica (DicaItem.BRINCOS)
  e a janela C somam o par. Ícone: conversor item <bmd> <glb> (so_neck e so_neck02 do RealMU, textura em
  Item/texture), ligado à mão em dados/itens/modelos.json ("12,449": so_neck, "12,457": so_neck02; o conversor
  itens apaga, ligue de novo) e testes/icones.sh. Testes: testes/brinco.gd (28, falhas 0), testes/brinco_vivo.sh
  no OpenMU daqui com test1Dk (veste o par, sai, entra e os dois seguem no 237/238, tira o esquerdo; banco
  conferido) e fotos de testes/tela_brinco.mjs (gravação brinco). Pra dar o brinco: ferramentas/dar_item.sh ...
  12 449 0 1 (ou /item 12 449 do GM). Anotado: a mochila do testgmDk está cheia (o /item cai no chão e não entra).
- Jewel of Shimmer, a Joia Cintilante (05/11, pedido do Murilo: "Vamos inventar uma joia propria agora [...] Essa Joia
  Cintilante será utilizada para upar os brincos, aneis e pendants, de +1 até +15, os bonus de upgrade iremos tratar
  depois", forma, cor rosa e nome aprovados com "Pode fazer"). 14,151, modelo do Meshy (ferramentas/joias/meshy_texto.py,
  30 créditos; 3d/cintilante-256.glb no git), pedra rosa em garras de prata: joia nova no mesmo formato só troca a cor.
  Servidor (ferramentas/openmu-joia-shimmer.patch): ShimmerJewelConsumeHandlerPlugIn sobe 1 nível por joia em brinco,
  anel e pendente até +15 (100 %, falha não gasta nível; configurável no plug-in), fora anéis de transformação, Wizard's
  Ring e Moonstone; ignora o MaximumItemLevel 4 do S6. Banco (ferramentas/joia_shimmer_openmu.py, --voltar): item copiado
  da Bless e grupo de drop próprio de 0,01 % nos 73 mapas do grupo das joias. Cliente: caixa amarela com "Upgrades
  earrings, rings and pendants from +0 to +15", arrasta em cima do item (JOIAS_ALVO); dados/ é gerado, a joia volta por
  ferramentas/joias/instalar_cliente.py e testes/icones.sh. Testes: testes/shimmer_vivo.sh (anel +0 a +15 e a 16a
  recusada, pendente +1, transformação e espada recusadas, 1 joia sobrando, conferido no banco) e testes/tela_joia.mjs.
- Bônus de +13, +14 e +15 (05/11, pedido do Murilo: "Vamos criar adicionais de +13, +14 e +15 [...] Esses adds terão a
  cor vermelha e na frente do add terá a descrição de +13+14+15 respectivamente"). Cada nível soma 1 bônus, acumulando
  (+15 tem os 3). Servidor (ferramentas/openmu-nivel-bonus.patch): ItemLevelBonus.cs com a tabela por tipo (luva, bota,
  calça, armadura, elmo, escudo, arma/livro/aljava, brinco, anel, pendente, asa), chamado no ItemPowerUpFactory, então
  vale por item vestido (arma de 1 mão nas 2 mãos dá 2x). Stats novos CriticalDamageResistanceChance e
  ExcellentDamageResistanceChance (escudo +13/+14: chance do golpe crítico ou excelente recebido virar normal, em
  AttackableExtensions). Leituras: "increase def skill +300" do brinco = Defesa +300; dano % vale pra físico, magia e
  maldição; "all status" inclui Comando; SD +8 % multiplica o SD máximo. Cliente: dica_item.gd (BONUS_NIVEL) põe as
  linhas em vermelho no fim da caixa, também nos brincos. Testes: ferramentas/nivel_bonus_teste (39 casos, falhas 0,
  dotnet run -c Release), testes/dica.gd (falhas 0), testes/nivel_bonus_vivo.sh (vida máxima do test1Dk 132 -> 1032 com
  anel +15 e luva +13, os 900 da tabela) e fotos em testes/tela_joia.mjs (anel +15, espada +15, asa +13). Janela C:
  a defesa soma os +13/+14 das peças vestidas (DicaItem.defesa_nivel, testes/brinco.gd e dica.gd).
- Jewel of Luck e Jewel of Skill (05/11, pedido do Murilo: "Faça agora a Jewel of Luck, que tem chance de adicionar
  Luck no Item, ela será azul, e também a Jewel of Skill que é amarela e terá chance de adicionar skill em uma arma que
  não tem a mesma. As joias de luck, skill e cintilante não dropam de monstros"). 14,152 (azul) e 14,153 (amarela), a
  forma da Cintilante com a pedra recolorida (ferramentas/joias/recolorir.py, sem crédito do Meshy). Servidor
  (ferramentas/openmu-joias-sorte-habilidade.patch): LuckJewelConsumeHandlerPlugIn põe Luck em item que pode ter e não
  tem; SkillJewelConsumeHandlerPlugIn põe a skill em arma (grupos 0 a 5) que tem skill na definição e não tem no item;
  50 % cada (ChanceJewelConfiguration, no plug-in), falha gasta a joia, item que não serve recusa sem gastar. Banco
  (ferramentas/joias_casa_openmu.py, --voltar): as 2 joias copiadas da Bless e nenhuma das 3 joias da casa cai de
  monstro (sai o grupo de drop da Shimmer; joia_shimmer_openmu.py não cria mais). Cliente: nome amarelo, linha do que
  faz, JOIAS_ALVO, mochila de teste nas casas 41 e 42. Testes: testes/dica.gd (falhas 0) e
  testes/joias_sorte_habilidade_vivo.sh (anel e pendente recusam sem gastar; Katache ganhou Luck na 4a joia e skill na
  1a, as outras recusadas; banco conferido, falhas 0). A Short Sword do slot 50 do test1Dk virou Katache (mesmo tamanho).
- Gear score nos itens (05/11, pedido do Murilo com print de outro servidor: "um sistema de gear score, que levará em
  consideração, o status do item como defesa, attack, level +0 até o +15, adicional e seus tiers [...] além de luck ou
  add de life"). Só no cliente (dica_item.gd, gear_score e linhas_score), embaixo do nome, como no print: "Base Score"
  (laranja) e "Grade Score" (roxo). Base = o item +0 sem opção: arma dano médio (cajado: o maior entre dano médio e
  magia), elmo a bota defesa x 2,5, escudo defesa x 6, asa defesa x 2 + 60 por geração, anel e pendente nível x 2,
  brinco dano médio + defesa x 2. Grade = Base + nível (SCORE_NIVEL, +9 = 27, +15 = 100) + cada adicional pelo tier
  (Comum 6, Incomum 12, Raro 20, Épico 30, Lendário 45; sem tier vindo do servidor conta Raro) + Luck 15 + skill 10 +
  opção 5 por degrau (+4 a +28, ou vida 1 % a 7 % no anel e pendente) + ancient 25. Joia, poção e pet não têm score.
  Testes: testes/dica.gd (9 casos com a conta feita à mão, falhas 0) e os 16 testes que leem a caixa (falhas 0); fotos
  em testes/tela_joia.mjs (pendente excelente com 6 tiers: 42 e 175).
- Buff do gear score (05/11, pedido do Murilo com print: "No final, o gear score total do char gera um buff que fica
  em tempo integral no char"). Servidor (ferramentas/openmu-gear-score.patch, aplicar depois do openmu-nivel-bonus):
  GearScore.cs soma o Grade Score de cada item vestido (casas 0 a 11 e brincos, item quebrado não conta) em
  Stats.GearScore e dá, com o coeficiente c = 0,10 (GearScore.Coefficient): defesa e dano (físico, mágico e maldição)
  x (1 + GS x c / 1000), dano excelente + GS x c x 15 e vida + GS x c x 40. Leitura do print: 1760 de GS deu +17,60 %,
  +2640 e +7040. O servidor é quem manda: a base de cada item sai do banco dele (ferramentas/gear_score_tabela.py ->
  godot/dados/gear_score_base.json, 472 itens; rodar de novo depois do conversor) e o cliente usa a tabela (sem ela,
  volta pra conta antiga). Cliente: ícone "GS" fixo na frente da fila de buffs (JanelaBuffs.GS) com a caixa no jeito
  do print (DicaItem.linhas_bonus_gs, GS_COEF). Testes: ferramentas/gear_score_teste (10 itens + bônus de 1760,
  falhas 0), testes/dica.gd e buffs.gd (falhas 0), testes/gear_score_vivo.sh (test1Dk: GS 410 -> 329 com elmo,
  armadura e calça de +9 pra +0, vida 1772 -> 1448, os 324 = 4 x 81; devolvido pra +9) e foto em
  testes/tela_gear_score.mjs.
- Excellent Bonus Options (05/11, pedido do Murilo com print: "todo item excelent terá uma linha com dois adicionais
  de status [...] os status funcionará por tier e só funcionará em armadura, arma e escudo"). Servidor
  (ferramentas/openmu-bonus-excelente.patch, ExcellentBonus.cs): arma, escudo e elmo a bota excelentes ganham 2 status
  diferentes entre Força, Agilidade, Vitalidade, Energia, Comando (só item que o Dark Lord equipa) e Todos os status
  (os 5, igual ao "All stats" da bota +14). Cada linha sorteia o seu tier com as chances dos excelentes
  (50/28/15/6/1 %) e o valor na faixa do tier: T1 25-50 (todos 5-15), T2 50-100 (15-30), T3 75-150 (25-50),
  T4 125-250 (35-75), T5 150-300 (50-100); arma e escudo com a faixa x2. O item guarda só uma semente (0..2047) no
  PetExperience (bits 4 em diante; bits 0..3 seguem o tier da Box of Kundun) e as 2 linhas saem dela por um hash igual
  no C# e no GDScript; ela vai pro cliente nos 6 bits livres dos bytes 8..10 + último byte do item. Nasce no drop,
  na Box of Kundun, na Chaos Machine e no /item do GM; os 124 excelentes que já existiam ganharam semente
  (ferramentas/bonus_excelente_openmu.py, com o servidor desligado). Cliente: "Excellent Bonus Options" em verde e as
  2 linhas na cor do tier (dica_item.gd, tabela dados/itens_bonus.json tirada do banco pelo gear_score_tabela.py) e a
  janela C soma os status dos itens vestidos em azul (também o +200 da bota +14, que não aparecia). Testes:
  ferramentas/bonus_excelente_teste (regras nas 4 x 2048 sementes, status no personagem, pacote; falhas 0),
  testes/bonus_excelente.gd (256 sementes iguais ao servidor, bytes, caixa, janela C; falhas 0), os outros testes do
  cliente (falhas 0) e testes/bonus_excelente_vivo.sh (test1Dk: luva e bota da migração deram vitalidade 151, vida
  1772 -> 2249 = 3 x 151 + 4 x 6 do gear score; armadura com semente 4 = +138 e 6 = +159, os 3 x vitalidade;
  armadura devolvida). Fotos em testes/tela_joia.mjs (bonus-armadura, bonus-escudo, bonus-janela-c).
- HUD no jeito do MuDream (06/11, pedido do Murilo: "o que quero deixar igual é a hud, o mais próxima"; base nas 7
  prints dele, sem abrir arquivo protegido do MuDream; medidas em ~/casa/trabalho/mu-ref/HUD_MUDREAM.md). Virou o
  padrão (HudMu.estilo "dream"); ?hud=remaster e ?hud=classico seguem. Pé da tela: gemas em losango (vida e mana com
  número no meio e dica), barras de SD e AG em 4 segmentos com número, exp de ponta a ponta, 5 skills por página (aba
  1-5 / 6-0 no meio troca, as teclas 1 a 0 seguem valendo), casa da skill atual com moldura dourada, poções Q W E R,
  placas MU HELPER e LOJA, engrenagem (configura o helper), + que só aparece com ponto pra distribuir (abre o C) e
  agenda (em breve). Buffs saem da gema de vida, acima das barras (13 por linha). Topo: faixa "Menu (F10)", canal,
  e no canto direito o mapa com coordenadas e a hora do servidor (UTC-3). Números em sans negrito. Arte nossa:
  ferramentas/hud/moldura_dream.mjs -> dados/hud/dream/fundo.png e frente.png. Testes: testes/hud_dream.gd (35
  conferências, falhas 0), hud_remaster, buffs, chat_remaster e atalhos (falhas 0). Fotos em testes/tela_dream.mjs.
- Visual dos mapas no jeito do MuDream, rodada 1 (06/11, pedido do Murilo: "o mapa e gráficos deles estão bem melhores
  que os nossos"). Sem trocar textura nem modelo (VisualDream, scripts/visual_dream.gd), nos mapas a céu aberto
  (Polido.ABERTOS), no navegador e no PC: o preto da luz pintada do MU (TerrainLight) sobe pra um piso azulado
  (uniform piso nos shaders terreno, objeto, os 2 polidos e grama; Lorencia 0,46/0,50/0,60, Devias 0,30/0,34/0,46),
  a face de objeto de costas pra luz não passa do piso (telhado e parede sem breu), neblina clara e mais rala, e a
  câmera do jogo começa em 26 m e 54 graus (era 20 e 50; o perto segue 5 m e 12 graus). ?visual=classico volta o de
  antes. Todo efeito somado ignora a neblina (fog_disabled / disable_fog): com a neblina clara ele virava quadrado no
  chão (flores de Noria). Lorencia S21 tem as mesmas texturas de chão do S6; o chão branco do MuDream é mapa próprio
  deles. Testes: testes/visual_dream.gd (falhas 0), camera.gd (falhas 0, com a câmera nova) e os outros sem tela
  (falhas 0; rede_teste precisa do servidor local). Fotos: testes/foto_polido_jogo.sh (INCL e DIST).
- Chão claro da Lorencia (06/11, pedido do Murilo: "faz a troca de textura do chão"). ferramentas/chao_dream.py
  gera godot/dados/mundo1/dream/tiles/{2,3,4}.png (512, sem emenda): a laje da praça (tile 3) desenhada do zero em
  mármore creme, uma laje por 2x2 tiles, rejunte e veios; trilha (2) e entalhe (4) recoloridos do MU em pedra clara.
  Albedo médio 0,44 a 0,48 porque o chão multiplica pela luz pintada x 2. mundo.gd pega a textura pelo
  VisualDream.tile() e deixa toda a pilha no tamanho da maior (512; no navegador as do MU são 256). ?visual=classico
  volta o chão original. Rodar o chao_dream.py antes do export (dados/ não vai pro git). Testes: visual_dream.gd e
  camera.gd (falhas 0), carregar_tudo (scripts ruins: 0), fotos nativas da praça, Devias e Atlans.
- Mapas fechados de caça até o level 100 no visual dream (06/11, pedido do Murilo: "faça nos mapas até o level 100").
  Nível dos monstros tirado do banco do OpenMU: Dungeon (mundo 2, 19 a 55), Lost Tower (5, 47 a 66) e Atlans (8, 43 a
  74). VisualDream.FECHADOS dá um piso escuro por mapa (sombra sem breu, segue cara de masmorra), neblina mais rala e
  na cor escura de antes, e a câmera mais longe. Kalima e eventos ficam como eram (mapa dividido entre versões e nível
  acima de 100). Testes visual_dream.gd e camera.gd (falhas 0) com o Devil Square como mapa "como antes".
- Visual dream em todos os outros mapas (06/11, pedido do Murilo: "fazer todos os outros mapas"). VisualDream.vale
  agora pega todo mundo > 0: aberto com PISO e neblina clara, fechado com piso escuro (PISO_FECHADO 0,26/0,27/0,34) e
  a neblina escura de antes, só mais rala. Os que nasciam quase pretos ganharam piso próprio em FECHADOS: Devil Square,
  Land of Trials e Refinery (0,50) e Balgass Refuge e Duel Arena (0,38). Câmera 26 m em todo mapa. Testes visual_dream.gd
  e camera.gd (falhas 0); fotos nativas antes e depois de 13 mapas (Devil Square, Blood Castle, Chaos Castle, Kalima,
  Land of Trials, Refinery, Barracks, Refuge, Illusion Temple, La Cleon Boss, Duel Arena, Doppelganger, Imperial).
- Velocidade da montaria (06/11, Murilo: "com uma montaria eu não ganho velocidade de movimento, o fenrir não deveria
  dar 10% a mais?"). O servidor já andava mais rápido (MovementSpeed do banco: Fenrir e Dark Horse 17, Uniria e
  Dinorant 15, Fenrir com opção 19 por bônus), mas o cliente desenhava todo passo em 0,28 s. Boneco.ritmo_andar() segue
  o CharacterMoveSpeed do MuMain: fora da zona segura Fenrir 17/15 (13% mais rápido), com opção (black, blue, gold)
  19/15 (27%), Dark Horse 17/15; Entidade._duracao_passo() divide o passo por ele (vale pra mim e pros outros
  jogadores). Teste velocidade_montaria.gd (falhas 0).
- Séphora em Devias 3 com a disputa de dano (06/11, Murilo: "coloque ela em Devias 3 pra testarmos, precisa ter uma
  barra no topo da tela [...] logo abaixo da barra, esteja o nick de quem está vencendo a disputa de dano"). Servidor:
  ferramentas/sephora_openmu.py grava o monstro 900 no banco (level 100, 3.000.000 de vida, volta em 2 min, um só em
  222,216 perto do portão de Devias 3, até 5 drops das joias e ancient do Chaos Castle 6) e ferramentas/
  openmu-sephora.patch traz o DisputaDano.cs: soma o dano de cada um, quem tem mais leva o drop (só ele, sem party);
  morreu ou ficou mais de 5 s a mais de 15 tiles (ou fora do mapa), perde o dano e o segundo assume; quem saiu do jogo
  sai na hora. Manda C1 FA 01 (barra, a cada 0,5 s, pra quem está a até 20 tiles) e C1 FA 02 (fim). Cliente:
  BarraBoss (barra_boss.gd) no topo com nome, vida com rastro, a coroa com "Direito ao drop: <nick>" (verde quando sou
  eu, pisca quando troca) e "Seu dano: X · Nº de M"; a placa do alvo some enquanto a barra está na tela. Modelo da
  Tripo em dados/boss/sephora.glb (4,5 m). Roteiro: X:900 bate só no 900, q mostra a barra e onde está o boss,
  q:/caminho.png tira foto. Teste ao vivo testes/sephora_vivo.sh (3 contas; FOTOS=<pasta> põe o C na tela) e foto do
  modelo em testes/foto_sephora.gd. O vídeo do MuDream não chegou aqui: a barra saiu da descrição.
- Séphora volta pro portão (06/11, Murilo: "faz ela voltar pro portão"). No servidor (openmu-sephora.patch,
  BasicMonsterIntelligence e Monster): sem alvo ela volta andando pro ponto dela (o meio da área de spawn,
  DisputaDano.Casa) em vez de passear; puxada pra mais de 12 tiles do ponto (DisputaDano.Coleira) larga o alvo e volta
  até ficar a 2 tiles; sem ninguém olhando e longe do ponto, aparece direto nele (parado o monstro não anda). Teste ao
  vivo testes/sephora_volta.sh: puxada até 219,202 (14 tiles), sumiu da vista de quem puxou, e depois do GM levar o
  jogador pra cidade e trazer de volta ela estava em 222,215.
- Séphora maior e com 10 barras de vida (06/11, Murilo: "queria ver o dobro do tamanho", "aumente a vida dela em 50
  vezes", "essa em questão seria 10 barras, e tivesse um marcador na barra, 10X, 9X [...] até a ultima barra onde fica
  igual"). Boneco.SEPHORA_ALTURA 9 m; banco com 150.000.000 de vida (sephora_openmu.py). BarraBoss.BARRAS {900: 10}:
  cada barra é 15 milhões, a de baixo aparece na cor da seguinte, o marcador 10X..2X fica à esquerda e a última é a
  vermelha de antes, sem marcador; o rastro anda no ritmo de uma barra. Com a barra na tela o nome sobre a cabeça do
  boss some (a cabeça de 9 m batia na barra). Testes testes/barra_boss.gd (falhas 0), foto testes/foto_barra_boss.gd
  e ao vivo sephora_vivo.sh com FOTOS.
- Reset e grand reset (12/11, Murilo: "Liga o reset, vamos fazer um servidor com experiência x5, teremos 50 resets e 5
  grand resets"). ferramentas/reset_openmu.py (banco, servidor desligado): experiência x5 normal e master, reset
  ligado no nível 400, volta pro 10, zen 1.000.000 x número do reset, 500 pontos x número do reset no lugar dos pontos,
  status pra base, /reset ou o Leo, até 50. Grand reset (ferramentas/openmu-grandreset.patch, GrandResetAction.cs,
  /grandreset): pede 50 resets e o nível 400, zen 100 mi x número do grand reset, resets voltam pra 0, cada grand reset
  guarda 3.000 pontos pra sempre (somados a todo reset depois), até 5; atributo Grand Resets em toda classe e em todo
  personagem; /resetinfo mostra os dois. Teto: pontos e status vão em 2 bytes no S6, no máximo dá uns 42.000. Testado ao
  vivo com test400Dw (depois voltou como estava): /grandreset com 49 recusado; /reset 50 (25.000 pontos, nível 10,
  -50 mi); /reset 51 recusado; /grandreset (GR 1, resets 0, 3.000 pontos, -100 mi); /reset depois (3.500 pontos, -1 mi).
- Reset System no cliente (12/11, Murilo: "verifique a hud do f10 deles, la tem o menu de reset e grand reset, e quando
  chega no momento de dar um reset ou grand reset, aparece em baixo no canto direito um botao"). Item Reset no F10 e
  janela Reset System (janela_reset.gd, abas Reset e Grand Reset, no jeito do CNewUIResetSystem da MuDream: o que falta
  em verde ou vermelho, premio, Fazer reset). Botao do canto (botao_reset.gd) acima da barra, a direita: RESET no nivel
  400, GRAND RESET (com estrela) com 50 resets; clicar abre a janela na aba certa. Servidor: C1 FB 34 estado, 35 faz o
  reset, 36 o grand reset (GrandResetAction.EnviarEstadoAsync, no patch). Testes: godot/testes/reset_janela.gd (24 ok,
  falhas 0) e testes/reset_vivo.sh (reset e grand reset pela janela, confere no banco e volta o test400Dw; falhas 0).
  Roteiro: s:botao, s:f10, s:menu, s:fazer. No ar 12/11 12:18 (web e launcher do PC).
  12/11 tarde (Murilo: "Esse botao de reset na tela ficou ruim, queria ele proximo a barra da hud do lado do
  calendario, e tambem ja faca um icone pra ele e pro calendario"): o botao flutuante saiu (botao_reset.gd apagado);
  o reset virou icone da barra entre o + e o calendario (hud_mu.gd, BOTOES_D "reset"), apagado quando nao da e
  piscando quando libera (grand reset com estrela roxa). Icones novos em godot/icones/hud (agenda, reset,
  grand_reset), feitos por ferramentas/icones/icones_hud.py no jeito dos icones do menu. A agenda agora abre o
  horario dos eventos (H), antes nao fazia nada.
- Rodada 27, coleções (12/11). ferramentas/colecoes.py gera colecoes.json (servidor em bin/Release e godot/dados):
  34 sets de armadura do S6 (Bronze a Sunlight, os do MG com 4 peças), bônus dos deles, zen deles dividido por 50
  (5, 10, 15, 20 e 30 mi por peça) e requisito de nível nosso (+0, +4, +7, +9, +11). Servidor (openmu-colecoes.patch,
  GameLogic/Colecoes.cs): estudo.colecao (personagem, colecao, pecas = máscara), FB 40 lista (C2 FB 40), 41 [slot]
  entrega a peça da mochila (recusa fora do requisito, sem zen, repetida), C1 FB 42 resultado; preço x (1 + nível 0,20
  + excelente 0,35 + ancient 0,5 + adicional 0,20); set completo soma nos atributos na hora e a cada entrada no mundo
  (ColecoesEntradaPlugIn; o estado é relido do banco ao entrar). Bônus: vel (AttackSpeedAny), hp (MaximumHealth),
  def % (DefenseFinal), dano % (os 3 AttackDamageIncrease), sd % (MaximumShield), redução % (DamageReceiveDecrement),
  exc, ignora, reflete, duplo (chances). Cliente: item Colecoes no F10, janela_colecoes.gd (8 sets por vez, roda,
  peça entregue acesa com visto, faltando apagada, na mochila com borda piscando; clique + Entregar com o preço;
  dica com requisito e bônus; rodapé com a soma) e a linha Colecoes na janela C (velocidade somada). Testes:
  testes/rodada27.gd (23 ok, falhas 0) e testes/rodada27_vivo.sh (Bronze 5 peças pela janela, 25 mi, +15 de
  velocidade 89,5 pra 104,5 no log na hora e ao relogar; Sphinx +0 e Pad sem zen recusados; falhas 0).
  Roteiro: s:col, s:colpeca,<colecao>,<peca>, s:colitem,<g>,<n>, s:colmouse,<linha>,<peca>, s:c.
  Site: ficha com experiência, resets e grand resets (mu-estudo, dados_site.py). Backup do banco antes em
  backup/openmu-antes-grandreset-20261112.dump. Falta no cliente: resets e grand resets na janela C.
- Coleções no jeito da MuDream (12/11 15:10, prints do Murilo das Collections deles). janela_colecoes.gd refeita:
  abas Todos os itens (peça escolhida com setas, grade de 5 com o nome em cima de cada peça), Sets (lista dos sets
  na esquerda; 5 peças com rótulo, "Se completar o set inteiro, voce ganha pra sempre: ◆ bônus" e o personagem
  vestindo o set num SubViewport, girando) e + Adicionar item (caixinha "Adicionar item a colecao" com 1 casa: item
  na mão, clique direito no inventário com a janela aberta ou clique na peça; preço e motivo da recusa; Entregar e
  Fechar); filtro Todas as classes (DicaItem classes da armadura; vitrine na classe do filtro). Roteiro novo:
  s:colaba,<aba>[,<parte ou set>[,<classe>]], s:coldireito,<g>,<n>, s:colentregar. rodada27.gd 32 ok e
  rodada27_vivo.sh (a bota entra pelo clique direito) com falhas 0.
- MU Helper insiste no item (12/11 15:10, Murilo: "pegar item no helper é prioridade... ele tá ignorando itens no
  chão"). Antes mandava pegar uma vez e, se o item ficava no chão (o servidor anda o personagem com atraso e recusa
  a mais de 3 tiles; item de outro dono tem prioridade alguns segundos), desistia dele pra sempre. Agora espera
  0,6 s o item sumir, pede de novo até 6 vezes e só então deixa de lado por 20 s (depois volta a tentar); o aviso
  "Nao deu pra pegar" não repete enquanto o helper tenta; item num tile sem caminho: para do lado. Testes:
  testes/helper_pegar.gd (recusa simulada, falhas 0) e testes/helper_pegar_vivo.sh (6 Bless espalhadas, helper
  pegou as 6, pilha 4 pra 10; com SPOTS="7,0 ..." a 7-8 tiles também 6 de 6). Roteiro: w:o / w:@x,y anda,
  s:helper, s:helperfim.
- Coleções: carrinho e preço da MuDream (12/11, prints do Murilo do Leather/Vine Set deles). Os textos deles (Text_Eng
  9386-9389: "Purchasing %s Price", "Do you want to purchase the selected item", "You have successfully purchased the
  collection item") mostram que o carrinho compra a peça com zen, sem o item. Servidor: C1 FB 43 [set, peça]
  (Colecoes.ComprarAsync, PrecoCompra = peça mínima x fator compra 5), entrega e compra marcam pelo mesmo MarcarAsync.
  Preço de entregar agora é o deles, multiplicado: base x (1 + 0,2 por nível) x (1 + 0,35 por opção excelente) x
  (1 + 0,2 por nível do adicional) x 1,5 ancient (Leather Helm +9, 1 exc, adicional 3 = base x 6,048, igual à print).
  Cliente: carrinho vermelho no canto de cada peça que falta, confirmação "Comprar peca da colecao" (Comprar apagado
  sem zen), dica da peça pela DicaItem com "Preco de compra" em ouro, "Zen insuficiente" em vermelho e quem veste;
  personagem de frente, parado, peças +15 com brilho, arrastar gira. Testes: rodada27.gd (falhas 0) e rodada27_vivo.sh
  (armadura do Pad comprada por 25 mi, compra sem zen recusada; falhas 0). Roteiro: s:colcompra,<set>,<peça>,
  s:colcarrinho,<set>,<peça>.
- 12/11 (Murilo: "tem adds e particularidades em cada item, e isso varia de personagem para personagem"): pedido por
  personagem, no jeito do CollectionsRequirements deles. colecoes.py sorteia 64 pedidos [nível, excelentes, luck,
  adicional] (semente fixa, de +0 sem nada a +11 com 3 opções, luck e adicional) no "pedidos" do colecoes.json;
  Colecoes.PedidoDe escolhe um por peça pelo id do personagem (FNV-1a, sempre o mesmo pra ele;
  ferramentas/colecoes_pedido.py faz a mesma conta). A entrega só aceita peça com tudo do pedido (nível igual ou
  maior, as excelentes pedidas, luck, adicional) e não cobra zen; o carrinho cobra o preço do item pedido (a conta
  deles, luck não conta). C2 FB 40 virou [n] + n x [set, máscara, pedido das 5 peças]. A dica mostra o item pedido
  ("Excellent Bronze Armor +10" com luck e adicional). Testes: rodada27.gd e rodada27_vivo.sh (Bronze igual ao pedido
  entregue com 0 zen, peça +0 recusada onde o pedido é +2, Pad comprado por 30.240.000, Pad Helm entregue com 1.000
  de zen; falhas 0).
- 12/11 (Murilo: "do lado do gear score tem um icone com o buff de collection"): ícones novos do GS e da coleção
  (ferramentas/icones/icones_hud.py, buff_gs.png e buff_colecao.png). O buff da coleção (JanelaBuffs.COL) entra do
  lado do GS quando há 1 set completo; a dica mostra sets completos, a soma dos bônus e o bônus de cada set. Roteiro:
  s:buffmouse,<posição>. Teste no rodada27.gd (falhas 0). No ar 16:38 (df6a1e0).
- 12/11 (Murilo, 3 prints da MuDream: "em cima de cada NPC tem o nome dele e um icone sempre aparecendo"): NPC com
  nome em azul claro sem caixa e ícone do que faz em cima, sempre à mostra (IconesNpc: tipo pelo nome; objetos do
  mapa de fora). Zoak: "!" com missão pra pegar, V apagado em andamento, V aceso pra entregar
  (JanelaQuestsMain.marca_mapa). Minimapa com os mesmos ícones (24 px), mais os NPCs nossos que o bmd não tem.
  Ícones: ferramentas/icones/icones_npc.py (15 tipos). Teste: testes/npc_icones.gd (falhas 0). Roteiro: s:mm.
  No ar 17:28 (bfdc161).
- 14/11 (Murilo: "mais duas joias, com o mesmo modelo da shimmer só que verde, joia excelent que adiciona um novo add
  no item até no maximo 4 adds, uma joia corrompida, que randomiza todos os adds do item novamente, essa será roxo
  escuro"): Jewel of Excellent 14,156 (verde) põe mais um adicional excelente, sem repetir e com tier sorteado, até 4
  (100 %, ChanceJewelConfiguration). Jewel of Corruption 14,157 (roxo escuro) sorteia de novo todos os adicionais,
  os tiers e os 2 Excellent Bonus Options; a quantidade fica. As duas só em item que já é excelente (recusa não gasta
  joia), não caem de monstro, empilham até 255 e entram no baú de joias. Servidor:
  ferramentas/openmu-joias-excelente-corrompida.patch (ExcellentTiers.MaximumLines = 4); banco por
  joias_casa_openmu.py; cor por recolorir.py (brilho x novo pro roxo escuro). Ícones: as joias da casa e os Dragon
  Spirit saíam pretos no atlas (PBR metálico sem luz); icones.gd ganhou luz e tira parte do metal
  (testes/icones_casa.gd fotografa só eles). Teste: testes/joias_excelente_corrompida_vivo.sh (falhas 0).
