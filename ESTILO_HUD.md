# Padrão visual das janelas: Tema 3 "Obsidiana e prata"

Aprovado pelo Murilo em 14/11/2026 (painel /jogo/baixar/tema/index.html, commit 26f4a08), inteiro: fundo e
moldura, botão, caixa de texto e fonte. Substitui o azul MuDream, que era o padrão desde 09/11 e continua só
por parâmetro: `?tema=azul` (web) ou `--tema azul`. A regra de 09/11 segue: "deixe como padrão [...] para
quando eu pedir pra ajustar alguma delas, já replicar em todas."

## O Tema 3

- **Materiais** (Meshy, `ferramentas/hud/meshy/t3_*_c.png`): obsidiana polida no fundo e na face dos botões,
  prata no filete e na moldura, cobalto do servidor como acento (foco, mouse em cima, aba ativa). Luz só pelo
  bisel do alfa, sem brilho de plástico; campo com sombra de recesso.
- **Cores** (`TemaJoia.paleta_tema(3)`, iguais às do gerador):
  ```
  acento cobalto   #78bfff  (TemaJoia.OURO)      claro #bfe0ff (OURO3)
  prata / ferro    #788291  (OURO2)              borda #3e4652
  texto            #e9edf3  (TEXTO)              apagado #7d8796 (APAGADO)
  título           #dae0ea  (TITULO)
  fundo            #080a0e  (VIDRO)              campo #04060a (FUNDO_CAMPO)   trilho #1e2228
  ```
- **Fontes** (OFL, licença em `godot/fontes/OFL-*.txt`, só latin, MSDF como o resto do projeto):
  Spectral SC SemiBold no título e destaque (`HudMu.fonte_forte()`, negrito da `JanelaMU.texto`, que encolhe
  até caber na largura), Source Sans 3 SemiBold no texto (`fontes/padrao.tres`, fonte do projeto;
  `negrito.tres` é a mesma com embolden). Estáticas e recortadas com fonttools (`varLib.instancer wght=600` e
  `pyftsubset` latin + pontuação + setas + formas).

## Como gerar

- Peças das janelas (mesmos nomes e tamanhos do S6, em 4x): `node ferramentas/hud/tema_hud.mjs 3 [peca ...]`
  grava em `godot/dados/hud/tema3/` (gitignorado). Inclui `jm_moldura`, `jm_placa`, `jm_x` e as do tema em
  código: `tm_botao` (4 quadros de 64 x 24: normal, mouse, apertado, desligado), `tm_campo` (2 de 64 x 18:
  normal, foco), `tm_rolar`.
- Arte própria de evento, castelo, loja de cash e Kanturu/Crywolf/Doppel/Templo: `python3 ferramentas/hud/azul_eventos.py 3`
  pinta na escala obsidiana até prata e grava em `dados/hud/tema3/<pasta>/`.
- No jogo: `HudMu.tema` (3 por padrão) faz `HudMu.peca`, `peca_nova` e `textura` lerem `tema3/` primeiro e,
  se a peça não existir, `janela/` (o azul). `TemaJoia.paleta(true)` aplica as cores do tema e troca os
  StyleBoxFlat por StyleBoxTexture das peças `tm_*`. Export: `tema3/` entra (as peças acima de 60 KB em WebP
  com perda 0,9, pelo `testes/exportar_web.sh`); o azul (`janela/`) sai do index.pck e vai no `mapas/mundo991.pck`
  (`PacoteMapa.AZUL`, baixado só com `?tema=azul`); `tema1/`, `tema2/` e
  `fontes/tema/` (a proposta) ficam fora e só abrem no editor com `--tema 1|2`.

Vale pra HUD dream (o padrão do cliente). `?hud=remaster` segue no dourado "Joia" e `?hud=classico` no S6.

## Regras

1. **Janela nova nunca inventa cor, botão ou fonte.** Ela usa a peça (`HudMu.peca`) ou o tema em código
   (`TemaJoia`, `JanelaMU`). Se precisa de uma peça que não existe, a peça entra no `tema_hud.mjs`.
2. **Ajuste pedido numa janela é ajuste do padrão.** "Deixa o botão mais claro", "a borda mais fina", "a aba
   maior": muda na fonte (`tema_hud.mjs` e `TemaJoia.paleta_tema`) e todas as janelas mudam juntas. Só fica
   numa janela só quando o pedido é de layout dela (posição, tamanho, o que aparece).
3. **Mudou uma cor?** Mude nos dois (`tema_hud.mjs`, tabela `TEMAS[3]`, e `TemaJoia.paleta_tema`), gere com
   `node ferramentas/hud/tema_hud.mjs 3`, rode `testes/hud_dream.gd` e tire as fotos com
   `testes/foto_tema.gd -- <pasta> 3` (Xvfb :77).

## Como usar em código

- janela: herdar de `JanelaMU` (fundo, título, friso, X) ou `JanelaMU.painel_mu(container)`
- botão: `JanelaMU.botao_mu(b)` (Button) ou `botao(nome, rect, legenda)` dentro da JanelaMU
- campo de texto: `JanelaMU.campo_preto(line_edit)`
- marcar e rolar: `caixa_marcar()` e `rolagem()` da JanelaMU
- cores soltas: `TemaJoia.OURO`, `OURO2`, `OURO3`, `TEXTO`, `APAGADO`, `TITULO`, `VIDRO`, `FUNDO_CAMPO`,
  `TRILHO`. Nunca `Color8(...)` fixo.

## Telas que ainda não seguem (arte própria)

- Alma (F10 > Alma): os cartões vermelhos com os medalhões são arte da janela (Meshy), de propósito.
- Login e seleção de personagem: a cena do S6 (mundo 3D, logo, rodapé); só os campos e botões seguem o tema.
- Ícones de item, de skill e do menu (Meshy) não mudam com o tema.
- Pets e o sistema de quests do MuDream (T): ainda com a peça do S6 onde não há peça no tema.

---

# Histórico: o azul do MuDream (padrão de 09/11 a 14/11, hoje `?tema=azul`)

### Regras

1. **Janela nova nunca inventa cor, botão ou fonte.** Ela usa uma das duas fontes do padrão, abaixo. Se a
   janela precisa de uma peça que ainda não existe, a peça nova entra no padrão (passo 3) e não na janela.
2. **Ajuste pedido numa janela é ajuste do padrão.** "Deixa o botão mais claro", "a borda mais fina", "a aba
   maior": muda na fonte (`janela_dream.mjs` ou `tema_joia.gd`) e todas as janelas mudam juntas. Só fica
   numa janela só quando o pedido é de layout dela (posição, tamanho, o que aparece).
3. **Peça nova**: desenhar em `ferramentas/hud/janela_dream.mjs` (mesmas cores e defs), gerar com
   `node ferramentas/hud/janela_dream.mjs <peca>` e carregar com `HudMu.peca()` / `HudMu.textura()`.

### As duas fontes

**Peças desenhadas** (janelas montadas com textura do S6: inventário, personagem, baú, loja, troca, caixas,
quests, guilda, Option...): `ferramentas/hud/janela_dream.mjs` gera `godot/dados/hud/janela/<peca>.png` em
4x; `HudMu.peca(caminho)` troca a peça do S6 pela azul com o mesmo tamanho, então nenhuma conta de layout
muda. Material do Meshy em `ferramentas/hud/meshy` (ferro, pedra, ouro).

**Tema em código** (janelas da base `JanelaMU`, botões `Button`, `LineEdit`/`TextEdit`, `PanelContainer`,
chat, registro do chat, atalhos, barra de rolar, caixa de marcar): `scripts/tema_joia.gd`.
`TemaJoia.paleta(true)` (chamado no `jogo.gd`) troca a paleta pro azul das peças, e `JanelaMU.paleta(true)` troca
o `COR` e o `TEXTO` das janelas antigas (linhas de lista, cabeçalho, abas desenhadas à mão). Use sempre:
- janela: herdar de `JanelaMU` (fundo, título creme centrado, friso, X) ou `JanelaMU.painel_mu(container)`
- botão: `JanelaMU.botao_mu(b)` (Button) ou `botao(nome, rect, legenda)` dentro da JanelaMU
- campo de texto: `JanelaMU.campo_preto(line_edit)`
- marcar e rolar: `caixa_marcar()` e `rolagem()` da JanelaMU
- aba: peças `quest_aba`, `quest_aba_grande`, `quest_aba_fundo` (azuis em `dados/hud/janela`)
- cores soltas, se precisar: `TemaJoia.OURO` (acento azul), `OURO2` (ferro), `OURO3` (claro), `TEXTO`,
  `APAGADO`, `TITULO` (creme), `VIDRO` (fundo), `FUNDO_CAMPO`, `TRILHO`. Nunca `Color8(...)` fixo.

### Peças prontas (09/11)

- moldura das janelas em código (base `JanelaMU`): `jm_moldura` (9 partes, margem 8), `jm_placa` (placa do
  título, margem 16 dos lados) e `jm_x` (X quadrado, quadro 0 solto e 1 com o mouse), por `HudMu.peca_nova(n)`
- casas do equipamento `inv_*` (silhueta da original em azul), borda de caixa `tab_*`
- botões com ícone (36 x 29 por quadro): `cha_quest`, `cha_pet`, `cha_master`, `bt_zen`, `bt_aceitar`; ícone do
  Meshy em `godot/icones/menu` (função `botaoIcone`)
- pequenos: `cha_mais` (+), `helper_menos` (-), `opc_check` (marcar), `helper_opcao` (opção redonda)
- Helper: `helper_bt`, `helper_ajuste`, `helper_numero`, `helper_texto`, `skillbox`, `skillbox_uso`, `skillbox2`;
  abas pequenas `pet_aba` (pet e amigos); casa do brinco `inv_brinco` (por `peca_nova`); volume `opc_vol_fundo` e `opc_vol_cor`

### Cores (as mesmas nos dois lados)

```
fundo do painel   #152031 -> #0b111b   (FUNDO1, FUNDO2 / TemaJoia.VIDRO)
botão             #1a4f93 normal, #2f7fd6 mouse em cima, #0f3263 apertado, borda #78bfff
borda / acento    #78bfff              (AZUL_BORDA / TemaJoia.OURO)
ferro da moldura  #3a5478              (TemaJoia.OURO2)
título            creme #f4e2aa        (TemaJoia.TITULO)
texto             #e8ecf4              (TemaJoia.TEXTO)
campo             #06090f com borda de ferro
cantos            quase retos (até 3 px na tela de 640)
```

Mudou uma cor? Mude nos dois (`janela_dream.mjs` e `TemaJoia.paleta`) e rode `testes/hud_dream.gd`.

### Fonte

(até 14/11; as duas saíram do projeto) Open Sans SemiBold no texto, Cinzel Bold nos números e títulos de destaque (`HudMu.fonte_forte`), a mesma da
placa MU HELPER e do F10.

### Telas que ainda não seguem (arte própria)

Desde 10/11 os placares e entradas de evento, castelo, loja de cash, duelo, gatekeeper, golden archer e
comandos (J) já usam as peças azuis (`ferramentas/hud/azul_eventos.py` pinta a arte própria; `HudMu.peca` troca).
Janela lateral (`PainelLateral`): título sempre por `titulo(t)`, em creme. Falta: pets e o sistema de quests
do MuDream (T). Botão da `JanelaMU` encolhe a fonte até o nome caber.
