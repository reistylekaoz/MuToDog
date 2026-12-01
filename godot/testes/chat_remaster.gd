extends SceneTree
# Confere o chat remaster (03/11) sem servidor: categorias, abas, o que aparece na Geral, linhas que somem depois
# do tempo, puxador (tamanho com limite), engrenagem (marcar, letra, fundo, tempo, padrao, limpar) e o user://chat.cfg;
# a caixa do Enter no tema Joia (canais, cochicho) e as janelas JanelaMU no tema.
# Uso: $G --headless --path . --script res://testes/chat_remaster.gd   (termina com "falhas: 0")

var falhas := 0


func confere(nome: String, ok: bool) -> void:
	print(("  ok    " if ok else "  FALHA ") + nome)
	if not ok:
		falhas += 1


func clique(c: Control, p: Vector2, solta := true) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = p
	c._gui_input(e)
	if solta:
		var s := e.duplicate()
		s.pressed = false
		c._gui_input(s)


func _initialize() -> void:
	HudMu.estilo = "remaster"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RegistroChat.ARQ))
	var r := RegistroChat.new()
	root.add_child(r)
	await process_frame
	# o pe do chat na tela, em unidades de 640 (a tela do teste nao e 4:3)
	var pe := r.get_viewport_rect().size.y / r.scale.y - (480.0 - HudMu.topo_chat())
	print("  pe do chat %s (tela %s)" % [pe, r.get_viewport_rect().size])
	confere("parado em cima da caixa do Enter e das 2 linhas de buff", is_equal_approx((r.position.y + r.size.y * r.scale.y) / r.scale.y, pe))
	confere("de saida: 30 s, fundo no mouse, letra M", r.tempo == 1 and r.fundo == 0 and r.letra == 1)
	confere("de saida exp e zen fora da Geral", not r.geral.ganho and r.geral.conversa and r.geral.sistema)
	r.adicionar("oi", "conversa")
	r.adicionar("+100 de experiencia", "ganho")
	r.adicionar("Entrou em Noria", "sistema")
	r.adicionar("Falta mana", "aviso")
	r.adicionar("bora BC", "guilda")
	confere("Geral: 4 (sem a exp)", r.visiveis().size() == 4)
	r.aba = 1
	confere("Conversa: oi e bora BC", r.visiveis().map(func(l): return l.t) == ["oi", "bora BC"])
	r.aba = 2
	confere("Sistema: exp, mapa e aviso", r.visiveis().size() == 3)
	r.aba = 0
	# linha velha some quando parado, volta com o mouse (ativo)
	r.linhas[0].ms -= 31000
	confere("parado: a linha de 31 s some", r.visiveis().size() == 3)
	r._ativo = true
	confere("ativo: mostra tudo", r.visiveis().size() == 4)
	r._ativo = false
	r.tempo = 3
	confere("tempo Nunca: nada some", r.visiveis().size() == 4)
	r.tempo = 1
	# parado so a faixa de baixo pega o mouse; o resto (e o alto, onde o mouse passa sem querer) clica no mundo
	confere("parado: corpo nao pega o mouse", not r._has_point(Vector2(50, 5)))
	confere("parado: faixa de baixo pega", r._has_point(Vector2(50, r.size.y - 5)))
	confere("faixa embaixo do texto", r.rect_faixa().position.y >= r.rect_texto().end.y and r.rect_aba(0).end.y <= r.size.y)
	# aba pelo clique
	clique(r, r.rect_aba(1).get_center())
	confere("clique na aba Conversa", r.aba == 1)
	clique(r, r.rect_aba(0).get_center())
	# ativo: engrenagem e puxador
	r._ativo = true
	clique(r, r.rect_engrenagem().get_center())
	confere("engrenagem abre", r.config_aberta)
	var it := {}
	for x in r.itens_config():
		it[x[0]] = x[1]
	var c0 := r.rect_config().position
	clique(r, c0 + it["cat:ganho"].get_center())
	confere("marcar exp e zen na Geral", r.geral.ganho and r.visiveis().size() == 5)
	clique(r, c0 + it["letra:2"].get_center())
	confere("letra G", r.letra == 2 and r.texto.get_theme_font_size("normal_font_size") == 8)
	clique(r, c0 + it["fundo:1"].get_center())
	clique(r, c0 + it["tempo:0"].get_center())
	confere("fundo sempre, some em 10 s", r.fundo == 1 and r.tempo == 0)
	confere("config fica na tela", r.rect_config().position.y * r.scale.y + r.position.y >= 0)
	# puxador: aperta e arrasta pra cima e pra direita
	clique(r, r.rect_puxador().get_center(), false)
	confere("puxando", r._puxando)
	var m := InputEventMouseMotion.new()
	m.position = Vector2(340, -60)
	r._gui_input(m)
	var s := InputEventMouseButton.new()
	s.button_index = MOUSE_BUTTON_LEFT
	s.pressed = false
	s.position = m.position
	r._gui_input(s)
	print("  tamanho depois de puxar: %s" % r.tam)
	confere("ficou maior", r.tam.x > RegistroChat.PADRAO.x and r.tam.y > RegistroChat.PADRAO.y)
	m.position = Vector2(2000, -2000)
	clique(r, r.rect_puxador().get_center(), false)
	r._gui_input(m)
	r._gui_input(s)
	confere("limite de tamanho", r.tam.x == RegistroChat.MAX.x and r.tam.y <= RegistroChat.MAX.y)
	confere("embaixo continua no mesmo lugar", is_equal_approx((r.position.y + r.size.y * r.scale.y) / r.scale.y, pe))
	# salvo e lido de novo
	var r2 := RegistroChat.new()
	root.add_child(r2)
	await process_frame
	confere("user://chat.cfg guarda tudo", r2.tam == r.tam and r2.letra == 2 and r2.fundo == 1 and r2.tempo == 0 and r2.geral.ganho)
	it = {}
	for x in r.itens_config():
		it[x[0]] = x[1]
	# segurar na faixa e arrastar move o chat; soltar sem mexer e so clique
	var y0 := r.position.y
	var f0 := r.rect_faixa().position + Vector2(140, 6)
	clique(r, f0, false)
	var mv := InputEventMouseMotion.new()
	mv.position = f0 + Vector2(60, -40)
	r._gui_input(mv)
	var so := InputEventMouseButton.new()
	so.button_index = MOUSE_BUTTON_LEFT
	so.pressed = false
	so.position = f0
	r._gui_input(so)
	print("  arrastou: desloc %s" % r.desloc)
	confere("arrastar pela faixa move o chat", r.desloc.is_equal_approx(Vector2(60, -40)) and r.position.y < y0)
	var r3 := RegistroChat.new()
	root.add_child(r3)
	await process_frame
	confere("lugar fica salvo", r3.desloc.is_equal_approx(r.desloc))
	r3.queue_free()
	mv.position = f0 + Vector2(-5000, 5000)
	clique(r, f0, false)
	r._gui_input(mv)
	r._gui_input(so)
	confere("arrastar nao sai da tela", r.position.x >= -0.01 and r.position.y + r.size.y * r.scale.y <= r.get_viewport_rect().size.y + 0.01)
	clique(r, r.rect_config().position + it["padrao"].get_center())
	confere("tamanho padrao", r.tam == RegistroChat.PADRAO)
	confere("tamanho padrao volta o lugar", r.desloc == Vector2.ZERO)
	clique(r, r.rect_config().position + it["limpar"].get_center())
	confere("limpar", r.linhas.is_empty())
	r.abrir_caixa(true)
	confere("caixa do Enter aberta: o registro sobe", is_equal_approx((r.position.y + r.size.y * r.scale.y) / r.scale.y, pe - CaixaChat.A - 3))
	r.queue_redraw()
	await process_frame
	await process_frame
	confere("desenha sem erro", true)

	# caixa do Enter
	var cx := CaixaChat.new()
	root.add_child(cx)
	await process_frame
	cx.visible = true
	clique(cx, cx._botao(1).get_center())
	confere("canal Grupo", cx.tipo == 1)
	clique(cx, cx._botao(4).get_center())
	confere("bloquear cochicho", cx.bloquear_cochicho)
	var falou := [""]
	cx.falar.connect(func(t, _p): falou[0] = t)
	cx.texto.text = "bora"
	cx.enviar()
	confere("grupo vai com ~", falou[0] == "~bora")
	cx.queue_redraw()
	await process_frame

	# janela da base no tema
	var j := JanelaAtalhos.new()
	root.add_child(j)
	j.abrir()
	await process_frame
	await process_frame
	confere("janela no tema Joia desenha", true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RegistroChat.ARQ))
	print("falhas: %d" % falhas)
	quit(falhas)
