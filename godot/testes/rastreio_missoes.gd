extends SceneTree
# Rastreio de missoes (12/11): na tela larga fica colado na borda direita, clicar e segurar arrasta, o lugar fica em
# user://hud.cfg e o botao direito volta pro canto. Clique sem arrastar ainda abre a janela T.
# Uso: Godot --headless --path . -s testes/rastreio_missoes.gd   (falhas: 0)

var falhas := 0

func ok(c: bool, t: String) -> void:
	print(("ok    " if c else "FALHA ") + t)
	if not c:
		falhas += 1

func botao(r: RastreioQuests, p: Vector2, apertado: bool, b := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b
	e.pressed = apertado
	e.position = p - r.position
	e.global_position = p
	r._gui_input(e)

func mover(r: RastreioQuests, p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p - r.position
	e.global_position = p
	r._gui_input(e)

# a largura da tela que o rastreio enxerga
func largura(r: Control) -> float:
	return r.get_viewport_rect().size.x

func _init() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RastreioQuests.ARQ))
	# uma tela de 1920x960 so do teste (no headless a janela nao muda de tamanho)
	var tela := SubViewport.new()
	tela.size = Vector2i(1920, 960)
	root.add_child(tela)
	await process_frame
	var j := JanelaQuestsMain.new()
	j.definir([{"cadeia": 1, "ativa": 1, "feitas": 0, "mortes": 7}, {"cadeia": 4, "ativa": 1, "feitas": 0, "mortes": 13}])
	var r := RastreioQuests.new()
	r.janela = j
	var abriu := [0]
	r.abrir.connect(func(): abriu[0] += 1)
	tela.add_child(r)
	r.atualizar()
	await process_frame
	print("tela %s, escala %s" % [r.get_viewport_rect().size, r.scale])
	var dir := r.position.x + r.size.x * r.scale.x
	ok(r.visible and r.A == 14 + 2 * 28, "2 missoes visiveis")
	ok(absf(dir - (largura(r) - 4 * r.scale.x)) < 1, "colado na direita em 1920x960 (borda em %d de %d; antes ficava em %d)" % [dir, largura(r), (640 - 4) * r.scale.x])
	# clique sem arrastar abre a janela
	var c := r.position + Vector2(40, 30)
	botao(r, c, true); botao(r, c, false)
	ok(abriu[0] == 1 and r.desloc == Vector2.ZERO, "clique sem arrastar abre a janela T e nao move")
	# arrasta 600 px pra esquerda e 200 pra baixo
	var antes := r.position
	botao(r, c, true)
	for i in range(1, 11):
		mover(r, c + Vector2(-60, 20) * i)
	botao(r, c + Vector2(-600, 200), false)
	ok(abriu[0] == 1, "arrastar nao abre a janela")
	ok((r.position - antes - Vector2(-600, 200)).length() < 2, "foi junto com o mouse (%s -> %s)" % [antes, r.position])
	var c2 := ConfigFile.new()
	ok(c2.load(RastreioQuests.ARQ) == OK and (c2.get_value("missoes", "desloc") as Vector2).is_equal_approx(r.desloc), "lugar salvo em user://hud.cfg")
	# reabre (outro jogo) no mesmo lugar
	var r2 := RastreioQuests.new()
	r2.janela = j
	tela.add_child(r2)
	r2.atualizar()
	ok((r2.position - r.position).length() < 1, "reaberto no mesmo lugar")
	# nao sai da tela
	botao(r2, r2.position + Vector2(10, 10), true)
	mover(r2, Vector2(-3000, 5000))
	botao(r2, Vector2(-3000, 5000), false)
	ok(r2.position.x >= 0 and r2.position.y + r2.A * r2.scale.y <= r2.get_viewport_rect().size.y + 1, "preso dentro da tela (%s)" % r2.position)
	# janela muda de tamanho: segue colado na direita
	r2.desloc = Vector2.ZERO
	tela.size = Vector2i(1280, 960)
	r2._ajustar()
	ok(absf(r2.position.x + r2.size.x * r2.scale.x - (largura(r2) - 4 * r2.scale.x)) < 1, "1280 de largura: segue colado na direita")
	tela.size = Vector2i(1920, 960)
	r2.desloc = Vector2(-300, 50); r2._ajustar()
	# botao direito volta pro canto
	botao(r2, r2.position + Vector2(10, 10), true, MOUSE_BUTTON_RIGHT)
	ok(r2.desloc == Vector2.ZERO and absf(r2.position.x + r2.size.x * r2.scale.x - (largura(r2) - 4 * r2.scale.x)) < 1, "botao direito volta pro canto")
	c2.load(RastreioQuests.ARQ)
	ok(c2.get_value("missoes", "desloc") == Vector2.ZERO, "canto salvo")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RastreioQuests.ARQ))
	print("falhas: %d" % falhas)
	quit(1 if falhas else 0)
