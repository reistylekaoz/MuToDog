extends SceneTree
# Reset System (12/11): o C1 FB 34 vira o estado, o icone do lado da agenda pisca quando o reset ou o grand reset
# libera (grand na frente) e a janela so deixa Fazer quando tem nivel, resets e zen. Ao vivo: testes/reset_vivo.sh.
# Uso: Godot --headless --path . -s testes/reset_janela.gd   (falhas: 0)

var falhas := 0

func ok(c: bool, t: String) -> void:
	print(("ok    " if c else "FALHA ") + t)
	if not c:
		falhas += 1

func u16(p: PackedByteArray, o: int, v: int) -> void:
	p[o] = v & 0xFF
	p[o + 1] = (v >> 8) & 0xFF

func u32(p: PackedByteArray, o: int, v: int) -> void:
	for i in 4:
		p[o + i] = (v >> (8 * i)) & 0xFF

func pacote(resets: int, grand: int) -> PackedByteArray:
	var p := PackedByteArray()
	p.resize(31)
	p[0] = 0xC1; p[1] = 31; p[2] = 0xFB; p[3] = 0x34; p[4] = 1
	u16(p, 5, resets); u16(p, 7, 50); u16(p, 9, 400)
	u32(p, 11, (resets + 1) * 1000000); u32(p, 15, (resets + 1) * 500 + grand * 3000)
	p[19] = grand; p[20] = 5
	u16(p, 21, 50); u32(p, 23, (grand + 1) * 100000000); u32(p, 27, (grand + 1) * 3000)
	return p

func _initialize() -> void:
	var cli = load("res://scripts/rede/cliente.gd").new()
	var visto := {}
	cli.reset_estado.connect(func(e): visto.merge(e, true))
	cli._tratar(pacote(50, 2))
	ok(visto.get("ligado") == true and visto.resets == 50 and visto.limite == 50 and visto.nivel == 400, "FB 34: ligado, resets, limite, nivel")
	ok(visto.zen == 51000000 and visto.pontos == 31500, "FB 34: zen e pontos do proximo reset (zen %s, pontos %s)" % [visto.get("zen"), visto.get("pontos")])
	ok(visto.grand == 2 and visto.grand_limite == 5 and visto.grand_resets == 50, "FB 34: grand, limite e resets pro grand")
	ok(visto.grand_zen == 300000000 and visto.grand_pontos == 9000, "FB 34: zen e pontos do grand")

	var e: Dictionary = visto.duplicate()
	e.resets = 10
	ok(JanelaReset.pode_reset(e, 400, 51000000), "reset: nivel 400 e zen bastante, pode")
	ok(not JanelaReset.pode_reset(e, 399, 51000000), "reset: nivel 399, nao pode")
	ok(not JanelaReset.pode_reset(e, 400, 50999999), "reset: zen pouco, nao pode")
	ok(JanelaReset.pode_reset(e, 400), "reset sem olhar o zen (icone da barra), pode")
	ok(not JanelaReset.pode_grand(e, 400, 999999999), "grand: so 10 resets, nao pode")
	e.resets = 50
	ok(not JanelaReset.pode_reset(e, 400, 999999999), "reset: no limite de 50, nao pode")
	ok(JanelaReset.pode_grand(e, 400, 300000000), "grand: 50 resets, nivel 400 e zen, pode")
	ok(not JanelaReset.pode_grand(e, 400, 299999999), "grand: zen pouco, nao pode")
	e.grand = 5
	ok(not JanelaReset.pode_grand(e, 400, 999999999), "grand: no limite de 5, nao pode")
	e.ligado = false
	e.grand = 0
	ok(not JanelaReset.pode_reset(e, 400) and not JanelaReset.pode_grand(e, 400), "desligado: nada pode")

	e = visto.duplicate()
	e.resets = 3
	ok(JanelaReset.pronto(e, 200) == 0, "icone da barra apagado no nivel 200")
	ok(JanelaReset.pronto(e, 400) == 1, "icone pisca pro reset no nivel 400")
	e.resets = 50
	ok(JanelaReset.pronto(e, 400) == 2, "icone vira GRAND RESET com 50 resets")

	var j := JanelaReset.new()
	root.add_child(j)
	var feito := []
	j.fazer.connect(func(g): feito.append(g))
	j.definir(e)
	j.abrir(1)
	ok(j.visible and j.aba == 1, "janela abre na aba grand")
	j._apertou("fazer")
	ok(feito == [true] and not j.visible, "Fazer grand reset pede o grand e fecha")
	j.abrir(0)
	j._apertou("aba1")
	ok(j.aba == 1, "aba troca no clique")
	j._apertou("fechar")
	ok(not j.visible, "Fechar fecha")

	print("falhas: %d" % falhas)
	quit(1 if falhas else 0)
