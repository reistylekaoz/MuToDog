class_name JanelaBauJoias
extends JanelaMU
# Bau de joias (10/11, pedido do Murilo, no jeito do "Jewels Bank" da MuDream): uma linha por joia com o icone,
# o nome, quantas tem e o botao Retirar (o jogo pergunta quantas). Guardar e Ctrl + direito na joia da mochila.
# O saldo e da conta e mora no servidor (estudo.banco_joias), o mesmo que a loja do site usa.
# Servidor: GameLogic/BancoJoias.cs e C1 FB (cliente.gd pedir_bau_joias, guardar_joia, retirar_joia).

signal retirar(grupo: int, numero: int, nome: String, tem: int)

const LINHA := 19.0
const MARGEM := 8.0
const TOPO := 4.0
const PE := 50.0

var saldo := {}     # "g,n" -> quantidade
var _carregou := false


func _init() -> void:
	super("Bau de joias", 236.0, TITULO + TOPO + ItensMU.JOIAS_BAU.size() * LINHA + PE)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func abrir() -> void:
	if not visible:
		pos = Vector2(640 - 190 - L - 4, 20)   # do lado do inventario
		_ajustar()
	visible = true
	trazer()
	print("TESTE bau de joias aberto")


func alternar() -> void:
	if visible:
		fechar()
	else:
		abrir()


func definir(lista: Array) -> void:
	saldo.clear()
	for j in lista:
		saldo["%d,%d" % [int(j.grupo), int(j.numero)]] = int(j.quantidade)
	_carregou = true
	print("TESTE bau de joias %s" % [saldo])
	queue_redraw()


static func item_falso(k: String) -> Dictionary:
	var p := k.split(",")
	return {"grupo": int(p[0]), "numero": int(p[1]), "nivel": 0, "sorte": false, "skill": false, "exc": 0,
		"durabilidade": 1, "opcao": 0, "anc": 0, "bytes": PackedByteArray(), "tier": 0, "bonus": -1, "tiers": []}


func _rect_linha(i: int) -> Rect2:
	return Rect2(MARGEM, TITULO + TOPO + i * LINHA, L - MARGEM * 2, LINHA - 2)


func _conteudo() -> void:
	var f := get_theme_default_font()
	for i in ItensMU.JOIAS_BAU.size():
		var k: String = ItensMU.JOIAS_BAU[i]
		var r := _rect_linha(i)
		var em_cima := r.has_point(_mouse)
		draw_style_box(TemaJoia.caixa(Color8(9, 15, 27) if not em_cima else Color8(16, 26, 44), TemaJoia.OURO2, 3.0), r)
		var it := item_falso(k)
		ItensMU.desenhar(self, it, Rect2(r.position + Vector2(3, 1), Vector2(15, 15)))
		var q: int = saldo.get(k, 0)
		texto(Vector2(r.position.x + 22, r.position.y + 2), ItensMU.nome(it), TemaJoia.TITULO if q > 0 else TemaJoia.APAGADO, false, 110)
		texto(Vector2(r.position.x + 120, r.position.y + 2), ItemChao._milhar(q) if _carregou else "...",
			Color.WHITE if q > 0 else TemaJoia.APAGADO, q > 0, 46, HORIZONTAL_ALIGNMENT_RIGHT)
		botao("r%d" % i, Rect2(r.end.x - 50, r.position.y + 1, 48, r.size.y - 2), "Retirar", q > 0)
	var y := A - PE + 4
	TemaJoia.friso(self, Vector2(8, y), Vector2(L - 8, y), 0.6)
	texto(Vector2(MARGEM, y + 3), "Guardar: Ctrl + botao direito na joia da mochila.", TemaJoia.APAGADO.lightened(0.3), false, L - 16, HORIZONTAL_ALIGNMENT_LEFT, 8)
	texto(Vector2(MARGEM, y + 14), "O saldo e da conta e vale na loja do site.", TemaJoia.APAGADO.lightened(0.3), false, L - 16, HORIZONTAL_ALIGNMENT_LEFT, 8)
	botao("fechar", Rect2((L - 60) / 2, A - 18, 60, 14), "Fechar")


func _apertou(nome: String) -> void:
	if nome == "fechar":
		fechar()
	elif nome.begins_with("r"):
		var k: String = ItensMU.JOIAS_BAU[int(nome.substr(1))]
		var it := item_falso(k)
		retirar.emit(it.grupo, it.numero, ItensMU.nome(it), int(saldo.get(k, 0)))
