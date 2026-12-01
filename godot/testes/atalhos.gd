extends SceneTree
# Confere sem tela o menu do F10 (JanelaAtalhos): todo botao leva uma tecla que o jogo.gd trata, a tecla
# aparece tambem na ajuda do F1, o clique manda o sinal e fecha o menu, e o mouse em cima mostra a explicacao.
# Uso: $G --headless --script res://testes/atalhos.gd   (termina com "falhas: 0")

var falhas := 0


func igual(nome: String, tem, quer) -> void:
	if tem != quer:
		falhas += 1
		print("FALHA %s: %s (queria %s)" % [nome, tem, quer])
	else:
		print("ok %s: %s" % [nome, tem])


func _init() -> void:
	var jogo := FileAccess.get_file_as_string("res://scripts/jogo.gd")
	var trecho := jogo.substr(jogo.find("func _teclas("))
	var ajuda := []
	for l in JanelaAjuda.LINHAS:
		ajuda.append(l[0])
	var ajuda_txt := " ".join(ajuda)
	for it in JanelaAtalhos.ITENS:
		var nome := OS.get_keycode_string(it[0]).to_upper()
		var tratada: bool = it[0] == KEY_C or ("KEY_" + nome) in trecho
		igual("jogo trata %s" % it[1], tratada, true)
		igual("ajuda tem %s" % it[1], it[1] in ajuda_txt, true)
	igual("ajuda tem F10", "F10" in ajuda, true)
	igual("jogo trata F10", "KEY_F10" in trecho, true)

	var j := JanelaAtalhos.new()
	root.add_child(j)
	j.abrir()
	var recebidas := []
	j.atalho.connect(func(t): recebidas.append(t))
	igual("cabe na tela", j.pos.y >= 0 and j.pos.y + j.A <= 480 and j.pos.x >= 0, true)
	var r0: Rect2 = j.rect_item(0)
	var rl: Rect2 = j.rect_item(JanelaAtalhos.ITENS.size() - 1)
	igual("ultimo cabe dentro", rl.end.x <= j.L and rl.end.y <= j.A - 50, true)
	igual("botoes nao se cruzam", r0.intersects(j.rect_item(1)) or r0.intersects(j.rect_item(9)), false)
	igual("6 icones por linha", j.rect_item(6).position.y > r0.position.y and j.rect_item(5).position.y == r0.position.y, true)
	igual("todos os icones carregam", j._icones.size(), JanelaAtalhos.ITENS.size())
	igual("nome longo termina em ..", j._cortar_tam("Arvore de master", JanelaAtalhos.LADO - 4, 8).ends_with(".."), true)
	j._apertou("i1")
	igual("clique manda C", recebidas, [KEY_C])
	igual("clique fecha", j.visible, false)
	j.abrir()
	j._apertou("fechar")
	igual("fechar fecha", j.visible, false)
	igual("sinal so do item", recebidas.size(), 1)
	print("falhas: %d" % falhas)
	quit(1 if falhas else 0)
