extends SceneTree
# MU Helper insiste no item recusado (12/11): o servidor recusa o pegar (posicao atrasada, item de outro dono) e o item
# continua no chao; o helper pede de novo ate TENTAR vezes, deixa de lado por ESQUECER segundos e depois volta a tentar.
# Antes ele desistia do item pra sempre na primeira recusa.

class JogoFalso:
	extends Node
	var eu: Entidade
	var itens := {}
	var entidades := {}
	var alvo_id := -1
	var item_alvo := -1
	var skill_numero := -1
	var npc_alvo := -1
	var pedidos := []
	func pegar_item(id: int) -> void:
		pedidos.append(id)
		item_alvo = -1   # do lado, manda o pegar na hora (jogo._ir_ao_alvo) e o servidor nao responde

var falhas := 0


func ok(c: bool, t: String) -> void:
	print(("ok    " if c else "FALHA ") + t)
	if not c:
		falhas += 1


func _init() -> void:
	var j := JogoFalso.new()
	root.add_child(j)
	j.eu = Entidade.new()
	j.eu.tile = Vector2i(100, 100)
	var it := ItemChao.new()
	it.id = 7
	it.tile = Vector2i(101, 100)
	it.dados = {"grupo": 14, "numero": 13, "nivel": 0}
	it.nome = "Jewel of Bless"
	j.itens[7] = it
	var h := MuHelper.new()
	h.jogo = j
	h.c.joia = true
	ok(h._pegar() == false and j.pedidos == [7], "ve a joia e manda pegar")
	for i in 40:
		h._pegar()
	ok(j.pedidos.size() == MuHelper.TENTAR, "recusado: pediu %d vezes (quer %d)" % [j.pedidos.size(), MuHelper.TENTAR])
	ok(h._tentados.has(7) and h._item == -1, "depois deixa de lado e volta pro resto (ataque)")
	ok(h._pegar() == true, "deixado de lado: nao trava o helper")
	h._tentados[7] = 0.0   # passaram os ESQUECER segundos
	h._pegar()
	ok(j.pedidos.size() == MuHelper.TENTAR + 1, "passado o tempo, tenta de novo")
	# o item some (pegou): segue pro proximo sem marcar nada
	j.itens.erase(7)
	ok(h._pegar() == true and h._item == -1 and not h._tentativas.has(7), "item sumiu: libera")
	print("falhas: %d" % falhas)
	j.eu.free()
	it.free()
	h.free()
	quit(1 if falhas else 0)
