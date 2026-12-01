extends SceneTree
# Confere sem tela a camera do jogo (03/11): sem giro nas setas, a roda vai do longe (20 m, 50 graus) ate o
# perto (5 m, 12 graus) em 8 voltas e para nos limites, e a inclinacao cai em arco (com z*z), mais de frente
# so no fim. Visual dream (06/11): Lorencia e os mapas abertos comecam em 26 m e 49 graus (54 ate 09/11). Uso: $G --headless --script res://testes/camera.gd   (termina com "falhas: 0")

var falhas := 0


func igual(nome: String, tem, quer) -> void:
	if tem != quer:
		falhas += 1
		print("FALHA %s: %s (queria %s)" % [nome, tem, quer])
	else:
		print("ok %s: %s" % [nome, tem])


func roda(m: Node, cima: bool, vezes: int) -> void:
	for i in vezes:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_WHEEL_UP if cima else MOUSE_BUTTON_WHEEL_DOWN
		ev.pressed = true
		m._unhandled_input(ev)


func _init() -> void:
	VisualDream.ligado = false   # a curva de 03/11 (?visual=classico); a do visual dream vem no fim
	var m := Node3D.new()
	m.set_script(load("res://scripts/mundo.gd"))
	m.modo_jogo = true
	m.curva = true
	m.camera = Camera3D.new()
	m.add_child(m.camera)
	m.zoom_jogo = 0.0
	m._process(0.016)
	igual("comeca longe", snappedf(m.distancia, 0.01), 20.0)
	igual("inclinacao longe", snappedf(m.inclinacao, 0.01), 50.0)

	roda(m, false, 5)
	igual("nao passa do longe", m.zoom_jogo, 0.0)
	roda(m, true, 4)
	igual("meio caminho", m.zoom_jogo, 0.5)
	m.aplicar_zoom(0.5)
	igual("distancia no meio", snappedf(m.distancia, 0.01), 12.5)
	igual("inclinacao no meio ainda alta", snappedf(m.inclinacao, 0.01), 40.5)
	roda(m, true, 20)
	igual("nao passa do perto", m.zoom_jogo, 1.0)
	for i in 120:
		m._process(0.016)
	igual("chega perto", snappedf(m.distancia, 0.01), 5.0)
	igual("de frente perto", snappedf(m.inclinacao, 0.01), 12.0)
	# o arco: a cada volta a inclinacao cai mais que na volta anterior
	var quedas := []
	var antes := 50.0
	for k in range(1, 9):
		m.aplicar_zoom(k / 8.0)
		quedas.append(antes - m.inclinacao)
		antes = m.inclinacao
	var crescente := true
	for k in range(1, quedas.size()):
		crescente = crescente and quedas[k] > quedas[k - 1]
	igual("cai em arco", crescente, true)

	# setas nao giram
	var giro: float = m.giro
	var seta := InputEventKey.new()
	seta.keycode = KEY_LEFT
	seta.pressed = true
	Input.parse_input_event(seta)
	Input.flush_buffered_events()
	for i in 30:
		m._process(0.016)
	igual("seta apertada", Input.is_key_pressed(KEY_LEFT), true)
	igual("giro parado", m.giro, giro)

	# camera dos testes (?camera=...): sem curva, a roda segue o jeito antigo e nao mexe no zoom do jogo
	m.curva = false
	m.distancia = 30.0
	m.zoom_jogo = 0.0
	m._process(0.016)
	igual("sem curva fica", m.distancia, 30.0)

	# visual dream (06/11): em todo mapa a camera vai mais longe e mais alta
	VisualDream.ligado = true
	m.aplicar_zoom(0.0)
	igual("dream: Lorencia longe", [m.distancia, m.inclinacao], [VisualDream.LONGE, VisualDream.INCLINA_LONGE])
	m.aplicar_zoom(1.0)
	igual("dream: perto igual", [m.distancia, m.inclinacao], [5.0, 12.0])
	m.numero = 10   # Devil Square (evento): todo mapa tem a camera nova
	m.aplicar_zoom(0.0)
	igual("dream: evento com a camera nova", [m.distancia, m.inclinacao], [VisualDream.LONGE, VisualDream.INCLINA_LONGE])
	m.free()
	print("falhas: %d" % falhas)
	quit(1 if falhas else 0)
