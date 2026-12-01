extends SceneTree
# Confere o HUD dream (06/11, o jeito do MuDream) sem servidor: barra no pe, gemas e barras com dica, 5 skills por
# pagina (a aba troca 1-5 / 6-0 e as teclas seguem valendo), pocoes Q W E R, placas, engrenagem, + dos pontos,
# buffs saindo da gema de vida e a placa de cima (menu, canal, mapa e hora). E que ?hud=remaster segue igual.
# Uso: $G --headless --path . --script res://testes/hud_dream.gd   (termina com "falhas: 0")

var falhas := 0


func confere(nome: String, ok: bool) -> void:
	print(("  ok    " if ok else "  FALHA ") + nome)
	if not ok:
		falhas += 1


func local(h: HudMu, x: float, y: float) -> Vector2:
	return Vector2(x, y - h._topo())


func clique(h: Control, p: Vector2, solta := true) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = p
	h._gui_input(ev)
	if solta:
		var s := ev.duplicate()
		s.pressed = false
		h._gui_input(s)


func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	confere("o padrao e o dream", HudMu.estilo == "dream" and HudMu.dream() and HudMu.remaster())
	confere("barra de 62 (de 418 a 480)", HudMu.altura() == 62.0)
	var h := HudMu.new()
	root.add_child(h)
	await process_frame
	var v := h.get_viewport_rect().size
	confere("barra no pe da tela", is_equal_approx(h.position.y, v.y - 62 * v.x / 640.0))
	h.vida = 622; h.vida_max = 1000; h.mana = 1211; h.mana_max = 1500
	h.sd = 2432; h.sd_max = 3000; h.ag = 166; h.ag_max = 400
	h.exp_atual = 30; h.exp_antes = 0; h.exp_prox = 100
	h.skills = [41, 42, 43]
	h.atalhos = [41, 42, -1, -1, -1, 43, -1, -1, -1, -1]
	h.skill_atual = 41
	# gemas e barras
	h._mouse = local(h, HudMu.GEMA_V.x, HudMu.GEMA_V.y)
	confere("dica da gema de vida", h.dica() == "Vida 622 / 1000")
	h._mouse = local(h, HudMu.GEMA_M.x, HudMu.GEMA_M.y + 20)
	confere("dica da gema de mana", h.dica() == "Mana 1211 / 1500")
	h._mouse = local(h, HudMu.GEMA_V.x + HudMu.GRX - 2, HudMu.GEMA_V.y - HudMu.GRY + 2)
	confere("canto fora do losango nao e a gema", h.dica() != "Vida 622 / 1000")
	h._mouse = h._rr(HudMu.BARRA_SD).get_center()
	confere("dica do SD", h.dica() == "SD 2432 / 3000")
	h._mouse = h._rr(HudMu.BARRA_AG).get_center()
	confere("dica do AG", h.dica() == "AG 166 / 400")
	h._mouse = h.rect_exp().get_center()
	confere("dica da exp com %", h.dica().begins_with("Exp 30") and h.dica().ends_with("(30.0%)"))
	confere("exp de ponta a ponta", h.rect_exp().position.x == 0.0 and h.rect_exp().size.x == 640.0)
	confere("milhar com virgula", HudMu._milhar(2432) == "2,432" and HudMu._milhar(166) == "166" and HudMu._milhar(1234567) == "1,234,567")
	# 5 skills por pagina, entre as gemas
	var meio := HudMu.GEMA_V.x + HudMu.GRX
	confere("pagina 1: 1 a 5 aparecem, 6 a 0 nao", range(5).all(func(i): return h.rect_atalho(i).size.x > 0) and range(5, 10).all(func(i): return h.rect_atalho(i).size.x == 0))
	confere("as 5 casas, a atual e as pocoes ficam entre as gemas",
		h.rect_atalho(0).position.x > meio and h.rect_pocao(3).end.x < HudMu.GEMA_M.x - HudMu.GRX and h.rect_atual().position.x > h.rect_atalho(4).end.x and h.rect_pocao(0).position.x > h.rect_atual().end.x)
	var escolhida := [-1]
	h.escolheu_skill.connect(func(n): escolhida[0] = n)
	clique(h, h.rect_atalho(1).get_center(), false)
	confere("clique na casa 2 escolhe a skill 42", escolhida[0] == 42)
	clique(h, h.rect_pagina().get_center(), false)
	confere("a aba troca pra pagina 6-0", h.pagina == 1 and h.rect_atalho(5).size.x > 0 and h.rect_atalho(0).size.x == 0)
	confere("na pagina 2 a casa 6 fica onde estava a 1", h.rect_atalho(5) == Rect2(h.rect_atalho(0)) or h.rect_atalho(5).position.x == 212.5)
	clique(h, h.rect_atalho(5).get_center(), false)
	confere("clique na casa 6 escolhe a skill 43", escolhida[0] == 43)
	h._mouse = h.rect_pagina().get_center()
	confere("dica da aba", h.dica().begins_with("Trocar as skills"))
	clique(h, h.rect_pagina().get_center(), false)
	confere("a aba volta pra 1-5", h.pagina == 0)
	# placas, engrenagem, + e agenda
	var qual := [""]
	h.botao.connect(func(b): qual[0] = b)
	clique(h, h.rect_botao(0).get_center())
	confere("MU HELPER liga o helper", qual[0] == "helper")
	clique(h, h.rect_botao(1).get_center())
	confere("LOJA abre a loja", qual[0] == "loja")
	clique(h, h.rect_botao(2).get_center())
	confere("engrenagem configura o helper", qual[0] == "helper_config")
	qual[0] = ""
	h.pontos = 0
	clique(h, h.rect_botao(3).get_center())
	confere("sem pontos o + nao existe", qual[0] == "" and not h._has_point(h.rect_botao(3).get_center()))
	h.pontos = 5
	clique(h, h.rect_botao(3).get_center())
	h._mouse = h.rect_botao(3).get_center()
	confere("com pontos o + abre o personagem", qual[0] == "pontos" and h.dica() == "5 pontos pra distribuir (C)")
	h._mouse = h.rect_botao(4).get_center()
	confere("agenda: horario dos eventos (H)", h.dica() == "Horario dos eventos (H)")
	# pocao com o direito
	var usou := [-1]
	h.usar_atalho.connect(func(i): usou[0] = i)
	var dir := InputEventMouseButton.new()
	dir.button_index = MOUSE_BUTTON_RIGHT
	dir.pressed = true
	dir.position = h.rect_pocao(2).get_center()
	h._gui_input(dir)
	confere("direito na casa E usa a pocao 3", usou[0] == 2)
	confere("o mouse passa no vao entre a gema e a placa de cima", not h._has_point(local(h, 140, 425)))
	# buffs: saem da gema de vida, acima das barras, e param antes do +
	var b := JanelaBuffs.new()
	root.add_child(b)
	await process_frame
	for e in [1, 4, 28, 55]:
		b.buffs[e] = 0
	var r0: Rect2 = b._rect(0)
	var y_barra := HudMu.BARRA_SD.position.y - HudMu.RT + JanelaBuffs.BARRA_SOBRA
	confere("buff 1 logo depois da gema de vida", r0.position.x > HudMu.GEMA_V.x + HudMu.GRX - 5 and r0.position.x < HudMu.GEMA_V.x + HudMu.GRX + 2)
	confere("buffs acima das barras", r0.end.y <= y_barra)
	confere("a linha de buffs para antes do +", b._rect(JanelaBuffs.DREAM_LINHA - 1).end.x < h.rect_botao(3).position.x)
	# placa de cima
	var p := PlacaPosicao.new()
	root.add_child(p)
	await process_frame
	confere("placa de cima na largura toda", p.size.x == 640.0)
	confere("so a faixa do menu pega o clique", p._has_point(PlacaPosicao.MENU_D.get_center()) and not p._has_point(Vector2(320, 10)))
	var abriu := [false]
	p.menu.connect(func(): abriu[0] = true)
	clique(p, PlacaPosicao.MENU_D.get_center(), false)
	confere("faixa do menu abre o F10", abriu[0])
	confere("hora do servidor hh:mm:ss", PlacaPosicao.hora_servidor().length() == 8 and PlacaPosicao.hora_servidor()[2] == ":")
	# remaster segue igual
	HudMu.estilo = "remaster"
	confere("?hud=remaster: 10 atalhos no trilho", h.n_atalhos() == 10 and h.rect_atalho(9).size.x > 0 and not HudMu.dream())
	HudMu.estilo = "dream"
	# 08/11: ?hud=dream1 e a arte de 06/11 guardada de backup, com os mesmos formatos
	HudMu.arte_dream = "dream1"
	var h1 := HudMu.new()
	root.add_child(h1)
	await process_frame
	var t0: Texture2D = h._tex.dream_frente
	var t1: Texture2D = h1._tex.dream_frente
	confere("?hud=dream1: arte de backup no mesmo tamanho", t1 != null and t0 != null and t1 != t0 and t1.get_size() == t0.get_size())
	# a caixa "New HUD art" do Option troca a arte na hora
	var menu := MenuSistema.new()
	root.add_child(menu)
	menu._hud = true
	var trocou := [null]
	menu.hud_nova.connect(func(v): trocou[0] = v)
	confere("caixa da arte da HUD fica entre o anti-serrilhado e o HD", menu._rect_hud().position.y > menu._rect_msaa().position.y and menu._rect_hd().position.y > menu._rect_hud().position.y and menu._rect_hd().end.y + 16 < menu._rect_fechar().position.y)
	menu.pagina = "opcao"
	confere("o clique na caixa e a arte da HUD", menu._sob_mouse(menu._rect_hud().get_center()) == "hud")
	menu._clicou("hud")
	HudMu.arte_dream = "dream1"
	h.carregar_arte()
	confere("desmarcar volta a arte de 06/11", trocou[0] == false and h._tex.dream_frente == t1)
	HudMu.arte_dream = "dream"
	h.carregar_arte()
	confere("marcar de novo volta a nova", h._tex.dream_frente == t0)
	# 14/11: o padrao da dream e o Tema 3 Obsidiana e prata (pecas tm_* e jm_* de dados/hud/tema3)
	HudMu.tema = 3
	TemaJoia.paleta(true)
	var bt3 := TemaJoia.estilo_botao(TemaJoia.NORMAL, "", 11.0)
	confere("tema 3: botao de obsidiana (tm_botao)", bt3 is StyleBoxTexture and (bt3 as StyleBoxTexture).texture != null)
	confere("tema 3: painel na moldura jm_moldura", TemaJoia.painel(10.0) is StyleBoxTexture)
	confere("tema 3: campo tm_campo", TemaJoia.campo(false) is StyleBoxTexture)
	confere("tema 3: prata e branco frio, acento cobalto", TemaJoia.TEXTO.b >= TemaJoia.TEXTO.r and TemaJoia.OURO.b > TemaJoia.OURO.r
		and absf(TemaJoia.OURO2.r - TemaJoia.OURO2.b) < 0.15)
	var b3 := Button.new()
	JanelaMU.botao_mu(b3)
	confere("tema 3: botao do tema (Button) sai na peca", b3.get_theme_stylebox("normal") is StyleBoxTexture)
	b3.free()
	confere("tema 3: fonte de titulo Spectral SC e texto Source Sans 3", (HudMu.fonte_forte() as FontVariation).base_font.resource_path.ends_with("SpectralSC-SemiBold.ttf")
		and (load("res://fontes/padrao.tres") as FontVariation).base_font.resource_path.ends_with("SourceSans3-SemiBold.ttf"))
	confere("tema 3: moldura do tema", HudMu._janela("jm_moldura.png").contains("tema3/"))
	# ?tema=azul: o azul de 09/11 continua
	HudMu.tema = 0
	TemaJoia.paleta(true)
	var bt := TemaJoia.estilo_botao(TemaJoia.NORMAL, "", 11.0) as StyleBoxFlat
	confere("azul: botao azul (btn_vazio)", bt != null and bt.bg_color.b > bt.bg_color.r * 2 and bt.corner_radius_top_left <= 3)
	var pn := TemaJoia.painel(10.0) as StyleBoxFlat
	confere("azul: painel azul ardosia", pn != null and pn.bg_color.b > pn.bg_color.r and pn.corner_radius_top_left <= 3)
	confere("azul: titulo creme, acento azul", TemaJoia.TITULO.r > 0.9 and TemaJoia.OURO.b > TemaJoia.OURO.r)
	var b0 := Button.new()
	JanelaMU.botao_mu(b0)
	var sb := b0.get_theme_stylebox("normal") as StyleBoxFlat
	confere("azul: botao do tema (Button) sai azul", sb != null and sb.bg_color.b > sb.bg_color.r * 2)
	b0.free()
	HudMu.tema = 3
	TemaJoia.paleta(true)
	confere("dream: moldura, placa e X quadrado da JanelaMU", HudMu.peca_nova("jm_moldura").get_size() == Vector2(64, 64)
		and HudMu.peca_nova("jm_placa").get_size() == Vector2(140, 19) and HudMu.peca_nova("jm_x").get_size() == Vector2(12, 24))
	var pecas_ok := true
	for n in ["inv_elmo", "inv_anel", "cha_quest", "cha_mais", "bt_zen", "bt_aceitar", "helper_bt", "skillbox", "pet_aba", "tab_ce", "opc_check"]:
		var orig: Texture2D = load(HudMu.PASTA + n + ".png")
		if not ResourceLoader.exists(HudMu.PASTA + "tema3/" + n + ".png") or HudMu.peca(HudMu.PASTA + n + ".png").get_size() != orig.get_size():
			pecas_ok = false
			print("  peca: ", n)
	confere("dream: casas do equipamento, botoes com icone e pecas do Helper no tema 3 no tamanho do S6", pecas_ok)
	# arte de evento nas subpastas (templo/, castelo/, loja/...): azul_eventos.py, mesma medida, outra cor
	var ev_ok := true
	for n in ["templo/ctgametimeframe", "doppel/double_back", "kanturu/msg_fundo", "crywolf/rank_tabela", "castelo/mm_moldura",
			"loja/fundo", "bc_tempo"]:
		var orig: Texture2D = load(HudMu.PASTA + n + ".png")
		var az := HudMu.peca(HudMu.PASTA + n + ".png")
		if az == orig or az.get_size() != orig.get_size() or not ResourceLoader.exists(HudMu.PASTA + "tema3/" + n + ".png"):
			ev_ok = false
			print("  evento: ", n)
	confere("dream: arte de evento, castelo e loja de cash no tema 3", ev_ok)
	TemaJoia.paleta(false)
	confere("remaster segue dourado", TemaJoia.OURO.r > TemaJoia.OURO.b and TemaJoia.estilo_botao(TemaJoia.NORMAL).corner_radius_top_left == 8)
	TemaJoia.paleta(true)
	print("falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)
