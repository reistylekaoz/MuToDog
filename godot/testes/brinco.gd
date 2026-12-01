extends SceneTree
# Confere sem tela o brinco do S21 (Rage Earring 12,449 esquerdo e 12,457 direito): slots 238 e 237 na janela
# de inventario, item com numero acima de 255 no pacote, caixa do item, clique pra vestir e o bonus na janela C.
# Uso: $G --headless --script res://testes/brinco.gd   (termina com "falhas: 0")

var falhas := 0


func igual(nome: String, tem, quer) -> void:
	if tem != quer:
		falhas += 1
		print("FALHA %s: %s (queria %s)" % [nome, tem, quer])
	else:
		print("ok %s: %s" % [nome, tem])


func brinco(n: int) -> Dictionary:
	return {"grupo": 12, "numero": n, "nivel": 0, "exc": 0, "anc": 0, "opcao": 0, "durabilidade": 130}


func _init() -> void:
	ItensMU._carregar()
	igual("vestido 238", Inventario.vestido(238), true)
	igual("vestido 237", Inventario.vestido(237), true)
	igual("vestido 11", Inventario.vestido(11), true)
	igual("mochila 12", Inventario.vestido(12), false)
	igual("loja 236", Inventario.vestido(236), false)
	igual("slot do esquerdo", ItensMU.slots(brinco(449)).map(func(x): return int(x)), [238])
	igual("slot do direito", ItensMU.slots(brinco(457)).map(func(x): return int(x)), [237])
	igual("nome", ItensMU.nome(brinco(449)), "Rage Earring (Left)")
	igual("tem icone", ItensMU._icones.has("12,449") and ItensMU._icones.has("12,457"), true)

	# pacote: 449 = 0xC1 no byte 0 e o bit 0x80 do byte 3; grupo 12 no byte 5
	var p := PackedByteArray([0xC1, 0, 130, 0x80, 0, 12 << 4, 0, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF])
	var it: Dictionary = ClienteMU.item_de(p, 0)
	igual("pacote numero", it.numero, 449)
	igual("pacote grupo", it.grupo, 12)

	# caixa do item
	var texto := DicaItem.linhas(brinco(449)).map(func(x): return x.t)
	igual("dica dano", "Attack/Wizardry/Curse : 17~20" in texto, true)
	igual("dica defesa", "Defense: 15" in texto, true)
	igual("dica durabilidade", "Durability: [130/130]" in texto, true)
	texto = DicaItem.linhas(brinco(457)).map(func(x): return x.t)
	igual("dica direito", "Attack/Wizardry/Curse : 37~40" in texto and "Defense: 25" in texto, true)

	# janela: clique no slot certo manda mover, no errado avisa
	var inv := Inventario.new()
	root.add_child(inv)
	inv.itens = {12: brinco(449), 13: brinco(457)}
	var movidos := []
	var avisos := []
	inv.mover.connect(func(de, para): movidos.append([de, para]))
	inv.aviso.connect(func(t): avisos.append(t))
	var meio_esq: Vector2 = inv._rect_slot(238).get_center()
	var meio_dir: Vector2 = inv._rect_slot(237).get_center()
	igual("clique acha 238", inv._equip_em(meio_esq), 238)
	igual("clique acha 237", inv._equip_em(meio_dir), 237)
	igual("anel segue no 10", inv._equip_em(inv._rect_slot(10).get_center()), 10)
	igual("colar segue no 9", inv._equip_em(inv._rect_slot(9).get_center()), 9)
	inv.na_mao = 13
	inv._clique(meio_esq)
	igual("direito no esquerdo avisa", avisos.size(), 1)
	inv._clique(meio_dir)
	igual("direito vai pro 237", movidos, [[13, 237]])
	inv.esperando = -1
	inv.usar_ou_equipar(12)
	igual("botao direito veste o esquerdo", movidos[-1], [12, 238])
	inv.esperando = -1
	inv.itens = {237: brinco(457), 238: brinco(449)}
	inv.usar_ou_equipar(237)
	igual("botao direito tira pra mochila", movidos[-1], [237, 12])
	igual("dica conta como vestido", inv._equipados().size(), 2)

	# janela C: DK com 60 de forca soma o par (17+37 ~ 20+40) e a defesa (15+25)
	var c := JanelaPersonagem.new()
	c.eu = {"classe": 16, "forca": 60, "agilidade": 30, "energia": 90}
	c.equip = {}
	var sem := c.dano()
	var def_sem := c.defesa()
	c.equip = {237: brinco(457), 238: brinco(449)}
	igual("bonus do par", c.brincos(), Vector3i(54, 60, 40))
	igual("dano com o par", c.dano() - sem, Vector2i(54, 60))
	igual("defesa com o par", c.defesa() - def_sem, 40)
	var gasto := brinco(449)
	gasto.durabilidade = 0
	c.equip = {238: gasto}
	igual("quebrado nao soma", c.brincos(), Vector3i.ZERO)
	# bonus de +13 e +14: brinco +15 soma 300 de defesa; anel +14 na mochila (casa 12) nao conta, vestido (10) soma 300
	var b15 := brinco(449)
	b15.nivel = 15
	var anel := {"grupo": 13, "numero": 8, "nivel": 14, "durabilidade": 50, "exc": 0}
	c.equip = {238: b15, 12: anel}
	var d15 := c.defesa()
	igual("brinco +15 soma 300", d15 - def_sem, 15 + 300)
	c.equip = {238: b15, 10: anel}
	igual("anel +14 vestido soma 300", c.defesa() - d15, 300)
	c.free()

	print("falhas: %d" % falhas)
	quit(1 if falhas else 0)
