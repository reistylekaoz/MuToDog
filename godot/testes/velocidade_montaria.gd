extends SceneTree
# Velocidade de andar com montaria (06/11, pedido do Murilo: "com montaria eu nao ganho velocidade"). Como o
# CharacterMoveSpeed do cliente: a pe 15, Fenrir 17 (19 com opcao), Dark Horse 17, Uniria e Dinorant 15, e na
# zona segura ninguem corre montado. Confere o ritmo do Boneco e o tempo do passo da Entidade.
# Uso: $G --headless --path . -s testes/velocidade_montaria.gd   (termina com "falhas: 0")

var falhas := 0


func confere(nome: String, ok: bool) -> void:
	print(("  ok    " if ok else "  FALHA ") + nome)
	if not ok:
		falhas += 1


func _initialize() -> void:
	var raiz := Node3D.new()
	root.add_child(raiz)
	current_scene = raiz
	root.add_child(ModelosMU.new())
	var b := Boneco.novo("classe_dk")
	raiz.add_child(b)
	confere("a pe: ritmo 1", is_equal_approx(b.ritmo_andar(), 1.0))
	var m := Boneco.novo("montaria_fenrir_red", 0.9)
	b.add_child(m)
	b.montaria = m
	b._jeito_montaria = "fenrir"
	b._fenrir = "red"
	confere("Fenrir vermelho: 17/15 (13%% mais rapido) -> %.3f" % b.ritmo_andar(), is_equal_approx(b.ritmo_andar(), 17.0 / 15.0))
	b._fenrir = "blue"
	confere("Fenrir com opcao: 19/15 -> %.3f" % b.ritmo_andar(), is_equal_approx(b.ritmo_andar(), 19.0 / 15.0))
	b._jeito_montaria = "cavalo"
	confere("Dark Horse: 17/15", is_equal_approx(b.ritmo_andar(), 17.0 / 15.0))
	b._jeito_montaria = "monta"
	confere("Uniria/Dinorant: como a corrida", is_equal_approx(b.ritmo_andar(), 1.0))
	b._jeito_montaria = "fenrir"
	b._fenrir = "red"
	b._costas = true
	confere("zona segura: sem bonus", is_equal_approx(b.ritmo_andar(), 1.0))
	b._costas = false
	var e := Entidade.new()
	e.boneco = b
	e.tile = Vector2i(10, 10)
	e.fila = [Vector2i(11, 10)] as Array[Vector2i]
	var reto := e._duracao_passo()
	confere("passo reto montado no Fenrir: %.3f s (a pe %.2f)" % [reto, Entidade.PASSO], is_equal_approx(reto, Entidade.PASSO * 15.0 / 17.0))
	e.fila = [Vector2i(11, 11)] as Array[Vector2i]
	confere("diagonal 1,41 vezes", is_equal_approx(e._duracao_passo(), reto * 1.41))
	e.boneco = null
	e.fila = [Vector2i(11, 10)] as Array[Vector2i]
	confere("sem boneco: passo normal", is_equal_approx(e._duracao_passo(), Entidade.PASSO))
	e.free()
	print("falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)
