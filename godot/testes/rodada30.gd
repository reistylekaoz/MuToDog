extends SceneTree
# Rodada 30 (brilho e barra). Cliente: a cor do brilho do +7 ao +15 vem do EnchantEffect S21 (dados/brilho/enchant.json),
# uma cor por malha quando o item tem mais de uma; a barra de boss no topo pra todo boss grande, em BarraBoss.BARRAS.
# Uso: $G --headless --path . -s testes/rodada30.gd   (falhas: 0)

var falhas := 0


func ok(c: bool, t: String) -> void:
	print(("ok    " if c else "FALHA ") + t)
	if not c:
		falhas += 1


func perto(a: Color, b: Color) -> bool:
	return a.is_equal_approx(b)


func _initialize() -> void:
	# --- a tabela de cores carregou e e a do S21 (Lightning Sword azul) ---
	BrilhoMU._carregar()
	ok(not BrilhoMU._enchant.is_empty(), "enchant.json carregou (%d itens)" % BrilhoMU._enchant.size())
	var azul := Color(0.0, 0.498, 1.0)
	var c0: Variant = BrilhoMU._enchant_cor("0,14", 0)
	ok(c0 is Color and perto(c0, azul), "Lightning Sword (0,14) = azul 0 127 255 (%s)" % c0)

	# o material do +7 ao +15 leva essa cor pro shader; o +11+ tem o realce (cor2) puxando pro branco
	for nv in [7, 9, 11, 13, 15]:
		var m := BrilhoMU.material("0,14", nv, azul) as ShaderMaterial
		ok(m != null and perto(m.get_shader_parameter("cor"), azul), "Lightning Sword +%d: cor do shader = azul" % nv)
		ok(m.get_shader_parameter("nivel") == nv, "Lightning Sword +%d: nivel %d no shader" % [nv, nv])
	var m2 := BrilhoMU.material("0,14", 13, azul) as ShaderMaterial
	var realce: Color = m2.get_shader_parameter("cor2")
	ok(realce.r > azul.r and realce.g > azul.g, "o realce (cor2) do +13 e mais claro que a cor")

	# fora da tabela: cai no cores.json (comportamento antigo)
	ok(BrilhoMU._enchant_cor("99,99", 0) == "F", "item fora da tabela = fallback cores.json")

	# --- uma cor por malha quando o item tem mais de uma ---
	# 0,89: [azulado, claro, bege, null] (4 malhas; a 4a sem brilho)
	var alvo: Array = BrilhoMU._enchant.get("0,89", [])
	ok(alvo.size() == 4 and alvo[3] == null, "0,89 tem 4 malhas, a 4a sem brilho (%s)" % [alvo])
	var pai := Node3D.new()
	var malhas: Array[MeshInstance3D] = []
	for i in 5:   # uma malha a mais que a tabela (a extra herda a cor do item)
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		pai.add_child(mi)
		malhas.append(mi)
	BrilhoMU.aplicar(pai, "0,89", 15)
	var c_itens := []
	for mi in malhas:
		var ov := mi.material_overlay as ShaderMaterial
		c_itens.append(ov.get_shader_parameter("cor") if ov else null)
	ok(perto(c_itens[0], Color(alvo[0][0], alvo[0][1], alvo[0][2])), "malha 0 na 1a cor (%s)" % c_itens[0])
	ok(perto(c_itens[1], Color(alvo[1][0], alvo[1][1], alvo[1][2])), "malha 1 na 2a cor (%s)" % c_itens[1])
	ok(perto(c_itens[2], Color(alvo[2][0], alvo[2][1], alvo[2][2])), "malha 2 na 3a cor (%s)" % c_itens[2])
	ok(c_itens[3] == null, "malha 3 (null na tabela) sem brilho")
	ok(perto(c_itens[4], Color(alvo[0][0], alvo[0][1], alvo[0][2])), "malha extra herda a cor do item")
	# cores de verdade diferentes entre malhas
	ok(not perto(c_itens[0], c_itens[1]) and not perto(c_itens[1], c_itens[2]), "as malhas tem cores diferentes")
	pai.free()

	# nivel < 7: a tinta vale pro item inteiro (nao usa o EnchantEffect)
	var pai2 := Node3D.new()
	var mi2 := MeshInstance3D.new()
	mi2.mesh = BoxMesh.new()
	pai2.add_child(mi2)
	BrilhoMU.aplicar(pai2, "0,14", 5)
	var ov2 := mi2.material_overlay as ShaderMaterial
	ok(ov2 != null and ov2.shader.resource_path.ends_with("tinta_item.gdshader"), "+5 usa a tinta, nao o brilho")
	pai2.free()

	# --- a barra de boss no topo: todo boss grande em BarraBoss.BARRAS, 10 barras nos de evento ---
	for n in [900, 161, 275, 459, 349, 295, 44, 135]:
		ok(BarraBoss.BARRAS.get(n, 0) == 10, "boss %d com 10 barras em BARRAS" % n)
	ok(BarraBoss.NOMES.get(275, "") == "Kundun", "Illusion of Kundun 7 (275) aparece como Kundun")
	var b := BarraBoss.new()
	b.nomes_monstros = {"459": ["Selupan", 0], "44": ["Red Dragon", 0]}
	b.dados = {"numero": 275}
	ok(b.nome_boss() == "Kundun" and b.barras() == 10, "barra do Kundun: nome Kundun, 10 barras")
	b.dados = {"numero": 459}
	ok(b.nome_boss() == "Selupan" and b.barras() == 10, "barra do Selupan: nome dos monstros, 10 barras")
	b.dados = {"numero": 44}
	ok(b.nome_boss() == "Red Dragon" and b.barras() == 10, "barra do Red Dragon: nome dos monstros, 10 barras")
	# a camada da vida (10 barras): cheia e na barra 10, metade de uma barra na 5
	ok(BarraBoss.camada(1.0, 10) == [10, 1.0], "vida cheia = barra 10X")
	ok(BarraBoss.camada(0.45, 10)[0] == 5, "45%% da vida = barra 5X")
	b.free()

	print("falhas: %d" % falhas)
	quit(1 if falhas else 0)
