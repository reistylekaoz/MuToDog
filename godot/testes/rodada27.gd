extends SceneTree
# Rodada 27 (colecoes, 12/11): dados do colecoes.json, preco, pedido por personagem e falta iguais ao Colecoes.cs do servidor, pacotes
# C2 FB 40 e C1 FB 42, janela (escolhe a peca da mochila, Entregar manda o slot) e o bonus na janela C.
# Ao vivo: testes/rodada27_vivo.sh. Uso: Godot --headless --path . -s testes/rodada27.gd   (falhas: 0)

var falhas := 0

func ok(c: bool, t: String) -> void:
	print(("ok    " if c else "FALHA ") + t)
	if not c:
		falhas += 1

func peca(g: int, n: int, extra := {}) -> Dictionary:
	var it := {"grupo": g, "numero": n, "nivel": 0, "exc": 0, "anc": 0, "opcao": 0, "sorte": false, "skill": false}
	it.merge(extra, true)
	return it

func _initialize() -> void:
	var l := JanelaColecoes.lista()
	ok(l.size() == 34, "34 sets de armadura (%d)" % l.size())
	var bronze: Dictionary = l[0]
	var sphinx: Dictionary = l.filter(func(c): return c.nome == "Sphinx Set")[0]
	ok(bronze.nome == "Bronze Set" and bronze.pecas.size() == 5 and int(bronze.zen) == 5000000, "Bronze: 5 pecas, 5 mi")
	ok(bronze.bonus.tipo == "vel" and int(bronze.bonus.valor) == 15, "Bronze: +15 de velocidade")
	var sem_elmo := l.filter(func(c): return c.pecas.size() == 4).map(func(c): return c.nome)
	ok(sem_elmo == ["Storm Crow Set", "Thunder Hawk Set", "Hurricane Set", "Volcano Set"], "sets do MG sem elmo %s" % [sem_elmo])
	var ids := {}
	for c in l:
		ids[int(c.id)] = true
	ok(ids.size() == 34 and ids.has(1) and ids.has(34), "ids de 1 a 34 sem repetir")

	ok(JanelaColecoes.preco(bronze, peca(7, 0)) == 5000000, "preco sem nada a mais: 5 mi")
	ok(JanelaColecoes.preco(bronze, peca(7, 0, {"nivel": 9})) == 14000000, "+9: x2,8 (1 + 0,2 por nivel)")
	# a conta da MuDream nas prints deles: Leather Helm +9, 1 excelente, adicional 3 = base x 6,048
	ok(JanelaColecoes.preco(bronze, peca(7, 0, {"nivel": 9, "exc": 4, "opcao": 3})) == 30240000, "+9 exc 1 adicional 3: x6,048 (%d)" % JanelaColecoes.preco(bronze, peca(7, 0, {"nivel": 9, "exc": 4, "opcao": 3})))
	ok(JanelaColecoes.preco(bronze, peca(7, 0, {"nivel": 9, "exc": 7, "opcao": 4, "anc": 5})) == 77490000, "+9 exc 3 adicional 4 ancient: x15,498")
	# pedido por personagem (12/11): [nivel, excelentes, luck, adicional]; o carrinho cobra o preco do item pedido
	var ped: Array = JanelaColecoes.dados().get("pedidos", [])
	ok(ped.size() == 64 and ped.all(func(x): return x.size() == 4), "64 pedidos sorteaveis no json (%d)" % ped.size())
	ok(ped.any(func(x): return x[0] >= 9) and ped.any(func(x): return x[0] == 0), "tem pedido facil (+0) e dificil (+9 ou mais)")
	ok(JanelaColecoes.preco_compra(bronze, [0, 0, 0, 0]) == 5000000, "comprar Bronze sem nada pedido: 5 mi")
	ok(JanelaColecoes.preco_compra(bronze, [9, 4, 1, 3]) == 30240000, "comprar +9 exc 1 luck add 3: x6,048, luck nao conta")
	ok(JanelaColecoes.preco_compra(sphinx, [11, 1 | 4 | 16, 1, 1]) == 78720000, "Sphinx +11 3 exc add 1 (%d)" % JanelaColecoes.preco_compra(sphinx, [11, 21, 1, 1]))
	var dificil := [11, 1 | 4 | 16, 1, 1]
	ok(JanelaColecoes.falta(dificil, peca(8, 7, {"nivel": 9})) == "+11", "pedido +11: o +9 nao serve")
	ok(JanelaColecoes.falta(dificil, peca(8, 7, {"nivel": 11, "exc": 1 | 4})) != "", "faltando 1 excelente nao serve")
	ok(JanelaColecoes.falta(dificil, peca(8, 7, {"nivel": 11, "exc": 21})) == "luck", "sem luck nao serve")
	ok(JanelaColecoes.falta(dificil, peca(8, 7, {"nivel": 11, "exc": 21, "sorte": true})) == "adicional +4", "sem adicional nao serve")
	ok(JanelaColecoes.falta(dificil, peca(8, 7, {"nivel": 13, "exc": 63, "sorte": true, "opcao": 2})) == "", "item melhor que o pedido serve")
	ok(JanelaColecoes.falta([0, 0, 0, 0], peca(7, 0)) == "", "pedido vazio: qualquer peca serve")
	var ip := JanelaColecoes.item_pedido(sphinx, 1, dificil)
	ok(ip.nivel == 11 and ip.exc == 21 and ip.sorte and ip.opcao == 1, "o item da dica e o pedido (%s)" % ip)

	ok(JanelaColecoes.texto_bonus({"tipo": "vel", "valor": 15}) == "Velocidade de ataque +15", "texto do bonus")
	ok(JanelaColecoes.texto_bonus({"tipo": "def", "valor": 3}, true) == "Defesa +3%", "texto curto com %")
	var s := JanelaColecoes.soma({1: 31, 2: 15, 4: 31})
	ok(s == {"vel": 15.0, "hp": 1000.0}, "soma: so os completos, Bronze e Vine, o Pad pela metade nao (%s)" % s)

	var cli = load("res://scripts/rede/cliente.gd").new()
	var visto := []
	cli.colecoes.connect(func(d): visto.append(d))
	cli.colecao_resultado.connect(func(a, b, c): visto.append([a, b, c]))
	cli._tratar(PackedByteArray([0xC2, 0, 20, 0xFB, 0x40, 2, 1, 31, 5, 6, 7, 8, 9, 14, 3, 0, 1, 2, 3, 63]))
	cli._tratar(PackedByteArray([0xC1, 7, 0xFB, 0x42, 1, 1, 31]))
	ok(visto.size() == 2 and visto[0] == {1: 31, 14: 3}, "C2 FB 40 vira {colecao: mascara} (%s)" % [visto])
	ok(visto.size() == 2 and visto[1] == [true, 1, 31], "C1 FB 42 resultado")
	ok(cli.colecao_pedidos == {1: [5, 6, 7, 8, 9], 14: [0, 1, 2, 3, 63]}, "C2 FB 40 traz o pedido de cada peca (%s)" % [cli.colecao_pedidos])

	var j := JanelaColecoes.new()
	root.add_child(j)
	var mandou := []
	j.entregar.connect(func(slot): mandou.append(slot))
	j.mochila = {12: peca(7, 0, {"nivel": 3}), 20: peca(7, 0), 30: peca(8, 7), 2: peca(8, 0)}
	j.zen_meu = 50000000
	j.pedidos = {int(sphinx.id): [1, 1, 1, 1, 1]}
	j.definir({1: 0})
	j.abrir()
	ok(j.slot_da_peca(bronze, 7, 0) == 20, "escolhe a peca mais barata da mochila (slot 20)")
	ok(j.slot_da_peca(bronze, 8, 0) == -1, "peca vestida (slot 2) nao conta")
	ok(j.slot_da_peca(sphinx, 8, 7) == -1, "Sphinx +0 nao fica pronta se o pedido e %s" % [JanelaColecoes.pedido(1)])
	j.clicar_peca(1, 0)
	j._apertou("entregar")
	ok(mandou == [20], "Entregar manda o slot da peca (%s)" % [mandou])
	j.definir({1: 1})
	j.clicar_peca(1, 0)
	ok(j._sel.is_empty(), "peca ja entregue nao escolhe")
	j._apertou("fechar_add")
	j.aba = 1
	j._roda(Vector2.ZERO, 50)
	ok(j.primeiro_set == 34 - JanelaColecoes.LINHAS_SETS, "roda vai ate o ultimo set (%d)" % j.primeiro_set)
	# a caixinha Adicionar item: direito no inventario poe a peca na casa, Entregar manda o slot
	mandou.clear()
	j.definir({1: 0})
	j.colocar(12)
	ok(j.adicionar and j.add_slot == 12, "colocar abre a caixinha com o slot 12")
	j._apertou("entregar")
	ok(mandou == [12], "Entregar da caixinha manda o slot (%s)" % [mandou])
	j.colocar(2)
	ok(j.add_slot == -1, "peca vestida nao entra na casa")
	ok(j.peca_do_item(peca(10, 7)).size() == 2 and int(j.peca_do_item(peca(10, 7))[0].id) == 8, "calca Sphinx e do Sphinx Set")
	# filtro de classe: Storm Crow (sem elmo) so pro MG; Bronze e do DK, nao do DW
	var storm: Dictionary = j.colecao(17)
	ok(JanelaColecoes.veste(storm, 3) and not JanelaColecoes.veste(storm, 0), "Storm Crow: MG veste, DW nao")
	ok(JanelaColecoes.classe_da_vitrine(storm) == 3, "vitrine do Storm Crow e o MG")
	ok(JanelaColecoes.classe_da_vitrine(bronze) == 1, "vitrine do Bronze e o DK")
	j.classe = 0
	ok(not j.filtrados().any(func(c): return int(c.id) == 1), "Dark Wizard nao ve o Bronze")
	ok(j.filtrados().any(func(c): return c.nome == "Pad Set"), "Dark Wizard ve o Pad")
	j.classe = -1
	j.aba = 0
	j.parte = 0
	ok(j._itens_da_parte().size() == 30, "30 elmos (4 sets sem elmo)")

	var c := JanelaPersonagem.new()
	c.eu = {"classe": 1 << 1, "agilidade": 150}
	var antes := c.vel_ataque()
	c.colecoes = {"vel": 15.0}
	ok(c.vel_ataque() == antes + 15, "janela C soma a velocidade da colecao (%d -> %d)" % [antes, c.vel_ataque()])
	c.free()

	# carrinho: abre a confirmacao e Comprar manda [colecao, peca]; peca ja na colecao nao abre
	var comprou := []
	j.comprar.connect(func(a, b): comprou.append([a, b]))
	j.definir({1: 1})
	j.abrir_compra(1, 0)
	ok(j.compra.is_empty(), "peca ja na colecao nao abre o carrinho")
	j.abrir_compra(1, 2)
	j._apertou("sim_compra")
	ok(comprou == [[1, 2]] and j.compra.is_empty(), "Comprar manda colecao e peca (%s)" % [comprou])
	ok(DicaItem.linhas(ip).size() > 5, "dica do item pedido monta pela DicaItem (%d linhas)" % DicaItem.linhas(ip).size())
	# a mochila so oferece a peca que tem o pedido deste personagem
	j.pedidos = {2: [0, 0, 0, 0, 0]}
	var pp: Array = JanelaColecoes.pedido(0)
	var vine: Dictionary = j.colecao(2)
	j.mochila = {12: peca(int(vine.pecas[0][0]), int(vine.pecas[0][1]))}
	var serve := JanelaColecoes.falta(pp, j.mochila[12]) == ""
	ok((j.slot_da_peca(vine, int(vine.pecas[0][0]), int(vine.pecas[0][1])) == 12) == serve, "peca da mochila so vale se tem o pedido %s" % [pp])
	j.mochila = {12: peca(int(vine.pecas[0][0]), int(vine.pecas[0][1]), {"nivel": pp[0], "exc": pp[1], "sorte": pp[2] != 0, "opcao": pp[3]})}
	ok(j.slot_da_peca(vine, int(vine.pecas[0][0]), int(vine.pecas[0][1])) == 12, "a peca igual ao pedido serve")
	ok(JanelaColecoes._nome_pedido(ip).contains("Sphinx"), "nome do pedido (%s)" % JanelaColecoes._nome_pedido(ip))

	# buff das colecoes na fila de baixo, do lado do GS: so com set completo
	var bf := JanelaBuffs.new()
	bf.gear_score = 500
	bf.colecoes = {1: 15}
	ok(bf.lista() == [JanelaBuffs.GS], "sem set completo: so o GS (%s)" % [bf.lista()])
	bf.colecoes = {1: 31, 2: 31}
	ok(bf.lista().slice(0, 2) == [JanelaBuffs.GS, JanelaBuffs.COL], "set completo: buff da colecao do lado do GS")
	var dc := bf.linhas_dica(JanelaBuffs.COL).map(func(x): return x.t)
	ok(dc.has("Sets completos: 2 de 34") and dc.has(JanelaColecoes.texto_bonus({"tipo": "vel", "valor": 15})), "dica soma os bonus %s" % [dc])
	bf.free()
	ok(ResourceLoader.exists("res://icones/hud/buff_gs.png") and ResourceLoader.exists("res://icones/hud/buff_colecao.png"), "icones do GS e da colecao")

	print("falhas: %d" % falhas)
	quit(1 if falhas else 0)
