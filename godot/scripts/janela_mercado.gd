class_name JanelaMercado
extends JanelaMU
# Mercado de jogador pra jogador (10/11, pedido do Murilo, no jeito do market da MuDream): o item entra no mercado
# por aqui (Vender item, ou Alt + direito no item da mochila), a compra e no site (joia do bau ou TDC) e quem
# comprou retira aqui. Cancelar devolve pela mesma lista de retirar.
# Servidor: GameLogic/MercadoJoias.cs, pacotes C1/C2 FB 10 a 14 (cliente.gd vender_mercado, cancelar_oferta, ...).

signal vender_item                       # liga o modo de escolher o item na mochila
signal moeda_escolhida(slot: int, grupo: int, numero: int)
signal cancelar(id: int)
signal retirar(id: int)
signal abrir_site

const LINHA := 19.0
const MARGEM := 8.0
const CABE := 10                         # linhas visiveis na lista
const TOPO_LISTA := 50.0
const MOEDAS_POR_LINHA := 7
const TDC := "255,255"

var ofertas: Array = []                  # [{id, moeda_grupo, moeda_numero, preco, item}]
var entregas: Array = []                 # [{id, motivo, item}]
var vendendo := -1                       # slot do item escolhido, esperando a moeda
var item_vendendo := {}
var _primeira := 0
var _carregou := false


func _init() -> void:
	super("Mercado", 260.0, TITULO + TOPO_LISTA + CABE * LINHA + 30)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


static func moedas() -> Array:
	return ItensMU.JOIAS_BAU + [TDC]


static func nome_moeda(g: int, n: int) -> String:
	if "%d,%d" % [g, n] == TDC:
		return "TDC"
	return ItensMU.nome(JanelaBauJoias.item_falso("%d,%d" % [g, n])).replace("Jewel of ", "").replace("Jewel Of ", "")


func abrir() -> void:
	if not visible:
		pos = Vector2(640 - 190 - L - 4, 20)
		_ajustar()
	visible = true
	trazer()
	print("TESTE mercado aberto")


func alternar() -> void:
	if visible:
		fechar()
	else:
		abrir()


func definir(lo: Array, le: Array) -> void:
	ofertas = lo
	entregas = le
	_carregou = true
	_primeira = clampi(_primeira, 0, maxi(0, _linhas().size() - CABE))
	print("TESTE mercado %d a venda, %d pra retirar" % [ofertas.size(), entregas.size()])
	queue_redraw()


func escolher_moeda(slot: int, it: Dictionary) -> void:
	vendendo = slot
	item_vendendo = it
	abrir()
	queue_redraw()


# a lista desenhada: cabecalhos e linhas
func _linhas() -> Array:
	var l := [{"cab": "Para retirar (%d)" % entregas.size()}]
	for e in entregas:
		l.append({"entrega": e})
	if entregas.is_empty():
		l.append({"vazio": "Nada pra retirar. O que voce comprar no site aparece aqui."})
	l.append({"cab": "A venda (%d de 30)" % ofertas.size()})
	for o in ofertas:
		l.append({"oferta": o})
	if ofertas.is_empty():
		l.append({"vazio": "Nenhum item a venda. Use Vender item ou Alt + direito."})
	return l


func _rect_moeda(i: int) -> Rect2:
	var lado := 24.0
	return Rect2(MARGEM + (i % MOEDAS_POR_LINHA) * (lado + 10), TITULO + 44 + int(i / MOEDAS_POR_LINHA) * (lado + 18), lado + 8, lado + 14)


func _conteudo() -> void:
	botao("vender", Rect2(MARGEM, TITULO + 6, 90, 16), "Vender item", vendendo < 0)
	botao("site", Rect2(L - MARGEM - 110, TITULO + 6, 110, 16), "Comprar no site")
	if vendendo >= 0:
		_conteudo_moeda()
		return
	var l := _linhas()
	var y0 := TITULO + 30
	for i in range(_primeira, mini(l.size(), _primeira + CABE)):
		var x: Dictionary = l[i]
		var r := Rect2(MARGEM, y0 + (i - _primeira) * LINHA, L - MARGEM * 2 - 8, LINHA - 2)
		if x.has("cab"):
			texto(Vector2(r.position.x, r.position.y + 4), x.cab, TemaJoia.TITULO, true, r.size.x)
			TemaJoia.friso(self, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.end.y), 0.5)
		elif x.has("vazio"):
			texto(Vector2(r.position.x + 4, r.position.y + 4), x.vazio, TemaJoia.APAGADO.lightened(0.3), false, r.size.x, HORIZONTAL_ALIGNMENT_LEFT, 8)
		else:
			var em_cima := r.has_point(_mouse)
			draw_style_box(TemaJoia.caixa(Color8(9, 15, 27) if not em_cima else Color8(16, 26, 44), TemaJoia.OURO2, 3.0), r)
			var d: Dictionary = x.get("oferta", x.get("entrega"))
			ItensMU.desenhar(self, d.item, Rect2(r.position + Vector2(3, 1), Vector2(15, 15)))
			texto(Vector2(r.position.x + 22, r.position.y + 2), ItensMU.nome(d.item) + (" +%d" % d.item.nivel if d.item.nivel > 0 else ""), Color.WHITE, false, 100)
			if x.has("oferta"):
				texto(Vector2(r.position.x + 124, r.position.y + 2), "%s %s" % [ItemChao._milhar(d.preco), nome_moeda(d.moeda_grupo, d.moeda_numero)],
					Color8(255, 210, 90), false, 62)
				botao("c%d" % d.id, Rect2(r.end.x - 52, r.position.y + 1, 50, r.size.y - 2), "Cancelar")
			else:
				texto(Vector2(r.position.x + 124, r.position.y + 2), "comprado" if d.motivo == 1 else "devolvido",
					Color8(140, 220, 140) if d.motivo == 1 else TemaJoia.APAGADO.lightened(0.3), false, 62)
				botao("r%d" % d.id, Rect2(r.end.x - 52, r.position.y + 1, 50, r.size.y - 2), "Retirar")
	if l.size() > CABE:
		rolagem(Rect2(L - MARGEM - 6, y0, 6, CABE * LINHA), l.size(), CABE, _primeira)
	if not _carregou:
		texto(Vector2(MARGEM, y0 + 4), "Carregando...", TemaJoia.APAGADO, false, L - 16)
	texto(Vector2(MARGEM, A - 20), "Alt + direito na mochila vende. O dinheiro cai no bau de joias.", TemaJoia.APAGADO.lightened(0.3), false, L - 16, HORIZONTAL_ALIGNMENT_LEFT, 8)


func _conteudo_moeda() -> void:
	var y := TITULO + 28
	ItensMU.desenhar(self, item_vendendo, Rect2(MARGEM, y - 2, 14, 14))
	texto(Vector2(MARGEM + 18, y), "Vender " + ItensMU.nome(item_vendendo) + ". Receber em qual moeda?", Color.WHITE, false, L - 30, HORIZONTAL_ALIGNMENT_LEFT, 9)
	var m := moedas()
	for i in m.size():
		var r := _rect_moeda(i)
		var em_cima := r.has_point(_mouse)
		draw_style_box(TemaJoia.caixa(Color8(9, 15, 27) if not em_cima else Color8(22, 36, 60), TemaJoia.OURO if em_cima else TemaJoia.OURO2, 3.0), r)
		var p := (m[i] as String).split(",")
		if m[i] == TDC:
			draw_circle(r.position + Vector2(r.size.x / 2, 13), 9, Color8(212, 174, 106))
			draw_circle(r.position + Vector2(r.size.x / 2, 13), 7, Color8(150, 110, 40))
			texto(Vector2(r.position.x, r.position.y + 8), "T", Color8(255, 240, 200), true, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 9)
		else:
			ItensMU.desenhar(self, JanelaBauJoias.item_falso(m[i]), Rect2(r.position + Vector2(4, 1), Vector2(24, 24)))
		texto(Vector2(r.position.x - 4, r.end.y - 12), nome_moeda(int(p[0]), int(p[1])).replace(" refine stone", "").left(8), Color.WHITE, false, r.size.x + 8, HORIZONTAL_ALIGNMENT_CENTER, 7)
	botao("voltar", Rect2((L - 70) / 2, A - 24, 70, 15), "Voltar")


func _clique(p: Vector2, _duplo: bool) -> void:
	if vendendo < 0:
		return
	var m := moedas()
	for i in m.size():
		if _rect_moeda(i).has_point(p):
			var k := (m[i] as String).split(",")
			var slot := vendendo
			vendendo = -1
			queue_redraw()
			moeda_escolhida.emit(slot, int(k[0]), int(k[1]))
			return


func _roda(_p: Vector2, passo: int) -> void:
	_primeira = clampi(_primeira + passo, 0, maxi(0, _linhas().size() - CABE))
	queue_redraw()


func _apertou(nome: String) -> void:
	match nome:
		"vender":
			vender_item.emit()
		"site":
			abrir_site.emit()
		"voltar":
			vendendo = -1
			queue_redraw()
		_:
			if nome.begins_with("c"):
				cancelar.emit(int(nome.substr(1)))
			elif nome.begins_with("r"):
				retirar.emit(int(nome.substr(1)))
