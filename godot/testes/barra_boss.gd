extends SceneTree
# Confere sem tela as barras de vida do boss (BarraBoss.camada): 10 barras na Sephora, marcador 10X..2X, a ultima sem.
# Uso: $G --headless --path . --script res://testes/barra_boss.gd   (termina com "falhas: 0")

var falhas := 0


func confere(nome: String, ok: bool) -> void:
	print(("  ok    " if ok else "  FALHA ") + nome)
	if not ok:
		falhas += 1


func _init() -> void:
	confere("Sephora com 10 barras", BarraBoss.BARRAS[900] == 10)
	confere("vida cheia: barra 10 inteira", BarraBoss.camada(1.0, 10) == [10, 1.0])
	var c: Array = BarraBoss.camada(0.95, 10)
	confere("95%%: barra 10 pela metade (%s)" % [c], c[0] == 10 and is_equal_approx(c[1], 0.5))
	c = BarraBoss.camada(0.9, 10)
	confere("90%%: barra 9 inteira (%s)" % [c], c[0] == 9 and is_equal_approx(c[1], 1.0))
	c = BarraBoss.camada(0.05, 10)
	confere("5%%: ultima barra pela metade (%s)" % [c], c[0] == 1 and is_equal_approx(c[1], 0.5))
	confere("morto: barra 0", BarraBoss.camada(0.0, 10)[0] == 0)
	confere("boss sem BARRAS: uma barra so", BarraBoss.camada(0.42, 1)[0] == 1 and is_equal_approx(BarraBoss.camada(0.42, 1)[1], 0.42))
	confere("a ultima barra e a vermelha de antes", BarraBoss.cor(1) == Color8(150, 16, 24))
	confere("barras vizinhas com cores diferentes", range(1, 10).all(func(i): return BarraBoss.cor(i) != BarraBoss.cor(i + 1)))
	print("falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)
