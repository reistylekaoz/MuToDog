extends SceneTree
# Confere o HUD remaster (03/11) sem servidor: altura da barra, onde fica cada coisa, buffs na fila de cima da exp
# (metade esquerda, entre os orbes), casas das funcoes futuras na direita, dicas e cliques; e que ?hud=classico
# continua com a barra do S6.
# Uso: $G --headless --path . --script res://testes/hud_remaster.gd   (termina com "falhas: 0")

var falhas := 0


func confere(nome: String, ok: bool) -> void:
	print(("  ok    " if ok else "  FALHA ") + nome)
	if not ok:
		falhas += 1


# ponto da tela de 640x480 -> ponto local da barra (sem lista aberta)
func local(h: HudMu, x: float, y: float) -> Vector2:
	return Vector2(x, y - h._topo())


func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	HudMu.estilo = "remaster"
	confere("remaster: barra de 62 (de 418 a 480)", HudMu.altura() == 62.0)
	var h := HudMu.new()
	root.add_child(h)
	await process_frame
	var v := h.get_viewport_rect().size
	print("  tela %s · barra em %s escala %s" % [v, h.position, h.scale])
	confere("barra no pe da tela", is_equal_approx(h.position.y, v.y - 62 * v.x / 640.0) and is_equal_approx(h.scale.x, v.x / 640.0))
	h.vida = 500; h.vida_max = 1000; h.mana = 50; h.mana_max = 100
	h.sd = 10; h.sd_max = 20; h.ag = 5; h.ag_max = 10
	h.exp_atual = 50; h.exp_antes = 0; h.exp_prox = 100
	h.skills = [41, 42]
	h.atalhos = [41, 42, -1, -1, -1, -1, -1, -1, -1, 42]
	h.skill_atual = 41
	confere("10 atalhos de skill (teclas 1 a 0)", h.n_atalhos() == 10)
	var meio := HudMu.TRILHO.position.x + HudMu.TRILHO.size.x / 2.0
	confere("os 10 atalhos e a skill atual cabem no trilho", h._rr(HudMu.TRILHO).encloses(h.rect_atalho(0)) and h._rr(HudMu.TRILHO).encloses(h.rect_atual()))
	var topo_trilho := HudMu.TRILHO.position.y - h._topo()
	confere("as casas futuras ficam soltas em cima do trilho, na direita (perto da mana)",
		range(HudMu.FUTURAS).all(func(i): return h.rect_futura(i).position.x > meio and h.rect_futura(i).end.x <= HudMu.TRILHO.end.x and h.rect_futura(i).end.y <= topo_trilho))
	confere("casa futura pega o mouse", h._has_point(h.rect_futura(5).get_center()))
	# skill no atalho 10 (tecla 0): mouse em cima mostra o nome, clique escolhe
	h._mouse = h.rect_atalho(9).get_center()
	confere("dica no atalho da tecla 0", h.dica().begins_with(h.nome_skill(42)))
	var escolhida := [-1]
	h.escolheu_skill.connect(func(n): escolhida[0] = n)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = h.rect_atalho(9).get_center()
	h._gui_input(ev)
	confere("clique no atalho 0 escolhe a skill 42", escolhida[0] == 42)
	# orbes, arcos, exp e futuras
	h._mouse = local(h, HudMu.ORBE_V.x, HudMu.ORBE_V.y)
	confere("dica do orbe de vida", h.dica() == "Vida 500 / 1000")
	h._mouse = local(h, HudMu.ORBE_M.x + HudMu.RAIO + 4, HudMu.ORBE_M.y)
	confere("dica do arco de AG", h.dica() == "AG 5 / 10")
	h._mouse = local(h, HudMu.ORBE_V.x - HudMu.RAIO - 4, HudMu.ORBE_V.y)
	confere("dica do arco de SD", h.dica() == "SD 10 / 20")
	h._mouse = h.rect_exp().get_center()
	confere("dica da exp", h.dica().begins_with("Exp 50"))
	h._mouse = h.rect_futura(0).get_center()
	confere("casa futura: Em breve", h.dica() == "Em breve")
	# botao do inventario: aperta e solta
	var qual := [""]
	h.botao.connect(func(b): qual[0] = b)
	var q := h.rect_botao(2)
	ev.position = q.get_center(); ev.pressed = true; h._gui_input(ev)
	var solta := ev.duplicate(); solta.pressed = false; h._gui_input(solta)
	confere("botao 3 abre o inventario", qual[0] == "inventario")
	# pocao com o direito
	var usou := [-1]
	h.usar_atalho.connect(func(i): usou[0] = i)
	var dir := InputEventMouseButton.new()
	dir.button_index = MOUSE_BUTTON_RIGHT
	dir.pressed = true
	dir.position = h.rect_pocao(3).get_center()
	h._gui_input(dir)
	confere("direito na pocao R", usou[0] == 3)
	# o mouse passa pelo buraco entre orbe e trilho (clica no mundo)
	confere("buraco entre orbe e trilho nao pega o mouse", not h._has_point(local(h, 133 - 1, 425)))
	confere("trilho pega o mouse", h._has_point(local(h, 300, 450)))
	# a skill atual abre a lista, que sobe junto
	ev.position = h.rect_atual().get_center(); ev.pressed = true; h._gui_input(ev)
	confere("lista abre", h.lista_aberta and h._extra > 0)
	confere("lista fica em cima da barra", h._caixa_lista(0).end.y <= 0.0)
	h.fechar_lista()
	h.queue_redraw()
	await process_frame
	confere("desenha sem erro", true)

	# buffs na fila de cima da exp, metade esquerda
	var j := JanelaBuffs.new()
	root.add_child(j)
	await process_frame
	confere("buffs presos na barra", is_equal_approx(j.position.y + JanelaBuffs.BARRA_SOBRA * j.scale.y, h.position.y))
	for b in [1, 2, 4, 8, 55]:
		j.por(b)
	# na tela de 480: o y da janela de buffs comeca em RT - SOBRA
	var em480 := func(r: Rect2): return Rect2(r.position + Vector2(0, HudMu.RT - JanelaBuffs.BARRA_SOBRA), r.size)
	var r0: Rect2 = em480.call(j._rect(0))
	var r15: Rect2 = em480.call(j._rect(15))
	var r16: Rect2 = em480.call(j._rect(16))
	var f0: Rect2 = Rect2(h.rect_futura(0).position + Vector2(0, h._topo()), h.rect_futura(0).size)
	print("  buff 0 %s · buff 15 %s · buff 16 %s · futura 0 %s" % [r0, r15, r16, f0])
	confere("primeiro buff colado no orbe de vida", r0.position.x > HudMu.ORBE_V.x + HudMu.RAIO and r0.position.x < HudMu.ORBE_V.x + HudMu.RAIO + 12)
	confere("buffs em cima das skills (acima do trilho)", r0.end.y <= HudMu.TRILHO.position.y and r0.end.y > HudMu.TRILHO.position.y - 6)
	confere("16o buff antes das casas futuras", r15.end.x < f0.position.x)
	confere("17o buff na linha de cima", r16.position.x == r0.position.x and r16.position.y < r0.position.y - r0.size.y)
	for b in range(30, 80):
		j.por(b)
	confere("no maximo 32", j.lista().size() == 32)
	j._mouse = j._rect(0).get_center()
	j.queue_redraw()
	await process_frame
	confere("dica do buff desenha", true)

	# classico
	HudMu.estilo = "classico"
	confere("classico: barra de 51", HudMu.altura() == 51.0)
	var c := HudMu.new()
	root.add_child(c)
	await process_frame
	confere("classico: 5 atalhos, botao do inventario em 549", c.n_atalhos() == 5 and c.rect_botao(2).position.x == 549)
	j._ajustar()
	confere("classico: buffs voltam pro topo", j.position.y == 0.0 and j._rect(0).position == Vector2(220, 12))
	HudMu.estilo = "remaster"
	print("falhas: %d" % falhas)
	quit(falhas)
