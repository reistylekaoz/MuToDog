class_name JanelaColecoes
extends JanelaMU
# Colecoes (12/11, rodada 27; refeita no jeito da janela Collections da MuDream, prints do Murilo de 12/11 14:02):
# - aba Todos os itens: a peca escolhida em cima (elmo, armadura, calca, luvas, botas, com as setas) e a grade com essa
#   peca de todos os sets; entregue acesa com visto, faltando apagada, na mochila com a borda piscando;
# - aba Sets: a lista dos sets na esquerda; na direita as 5 pecas, o bonus do set completo e o personagem vestindo ele;
# - + Adicionar item: a caixinha "Adicionar item a colecao" com uma casa: arraste a peca da mochila (ou clique com o
#   direito nela no inventario), confira o preco e aperte Entregar (C1 FB 41 [slot]);
# - Todas as classes: filtra os sets que a classe veste.
# Set completo liga o bonus pra sempre (servidor: GameLogic/Colecoes.cs). Os sets vem do dados/colecoes.json
# (ferramentas/colecoes.py gera ele e o do servidor). Abre pelo F10 (item Colecoes).

signal entregar(slot: int)
signal comprar(colecao: int, peca: int)

const VERDE := Color8(120, 230, 120)
const VERMELHO := Color8(255, 110, 90)
const CT := TITULO + 31.0           # topo do conteudo (embaixo das abas)
const PARTES := ["Elmo", "Armadura", "Calca", "Luvas", "Botas"]
const CLASSES := ["Todas as classes", "Dark Wizard", "Dark Knight", "Fairy Elf", "Magic Gladiator", "Dark Lord", "Summoner", "Rage Fighter"]
const NOMES_CLASSE := ["Dark Wizard", "Dark Knight", "Fairy Elf", "Magic Gladiator", "Dark Lord", "Summoner", "Rage Fighter"]
# aba Todos os itens
const CEL := Vector2(76, 84)
const COLS := 5
const GT := CT + 46.0
const LINHAS_GRADE := 3
# aba Sets
const CARTAO := 98.0
const LINHAS_SETS := 3
const PX := 118.0                   # comeco do painel da direita
const PW := 54.0                    # largura de cada peca no painel
# nome curto do bonus (o longo vem do colecoes.json)
const CURTO := {"vel": "Vel. ataque", "hp": "Vida", "def": "Defesa", "dano": "Dano", "sd": "SD", "reducao": "Reducao",
	"exc": "Dano exc.", "ignora": "Ignora def.", "reflete": "Reflete", "duplo": "Dano duplo"}

static var _dados := {}

var estado := {}          # colecao -> mascara (cliente.gd colecoes)
var pedidos := {}         # colecao -> [indice do pedido de cada peca] (deste personagem)
var mochila := {}         # slot -> item (Inventario.itens)
var zen_meu := 0
var inv: Control          # o inventario: o item na mao vai pra casa do Adicionar item
var aba := 0              # 0 todos os itens, 1 sets
var parte := 1            # aba 0: qual peca (0 elmo ... 4 botas)
var classe := -1          # filtro: -1 todas, 0 DW ... 6 RF
var primeira := 0         # aba 0: primeira linha da grade
var primeiro_set := 0     # aba 1: primeiro cartao da lista
var set_id := 1           # aba 1: o set aberto
var adicionar := false    # a caixinha Adicionar item esta aberta
var add_slot := -1        # o slot da mochila posto na casa
var lista_classe := false # a lista do filtro esta aberta
var compra := []          # [colecao, peca] da confirmacao de compra aberta
var _carrinho := []       # [Rect2, colecao, peca] dos carrinhos desenhados neste quadro
var _arrasta_x := -1.0    # girar o personagem arrastando
var _dica_aberta := false
var _sel := []            # [colecao, peca, slot] da ultima peca escolhida (testes)
var _sob := []            # [colecao, peca] com o mouse em cima
var _vp: SubViewport
var _boneco: Node3D
var _boneco_de := ""


func _init() -> void:
	super("Colecoes", 430, GT + LINHAS_GRADE * CEL.y + 12)


static func dados() -> Dictionary:
	if _dados.is_empty():
		var f := FileAccess.open("res://dados/colecoes.json", FileAccess.READ)
		if f:
			_dados = JSON.parse_string(f.get_as_text())
	return _dados


static func lista() -> Array:
	return dados().get("colecoes", [])


static func completa(c: Dictionary, mascara: int) -> bool:
	return mascara == (1 << c.pecas.size()) - 1


# o zen pra entregar a peca, igual ao Colecoes.Preco do servidor e ao Collections.xml da MuDream: base x (1 + 0,2 por
# nivel) x (1 + 0,35 por opcao excelente) x (1 + 0,2 por nivel do adicional) x 1,5 se ancient
static func preco(c: Dictionary, it: Dictionary) -> int:
	var f: Dictionary = dados().get("fator", {})
	var x: float = (1.0 + f.get("nivel", 0.0) * int(it.get("nivel", 0))) \
		* (1.0 + f.get("excelente", 0.0) * _bits(int(it.get("exc", 0)) & 63)) \
		* (1.0 + f.get("adicional", 0.0) * int(it.get("opcao", 0)))
	if int(it.get("anc", 0)) > 0:
		x *= 1.0 + f.get("ancient", 0.0)
	return roundi(float(c.zen) * x)


# o pedido [nivel, excelentes, luck, adicional] da lista do colecoes.json (o servidor sorteia um por peca pra cada
# personagem, Colecoes.PedidoDe, e manda o indice no C2 FB 40)
static func pedido(indice: int) -> Array:
	var l: Array = dados().get("pedidos", [])
	return l[indice] if indice >= 0 and indice < l.size() else [0, 0, 0, 0]


# o zen do carrinho: o preco do item pedido (Colecoes.PrecoCompra), o luck nao conta, como nas prints deles
static func preco_compra(c: Dictionary, p: Array) -> int:
	var f: Dictionary = dados().get("fator", {})
	return roundi(float(c.zen) * (1.0 + f.get("nivel", 0.0) * int(p[0])) * (1.0 + f.get("excelente", 0.0) * _bits(int(p[1])))
		* (1.0 + f.get("adicional", 0.0) * int(p[3])))


# o item que a peca pede (o da dica): excelente com as opcoes, luck, adicional e o nivel
static func item_pedido(c: Dictionary, i: int, p: Array) -> Dictionary:
	var it := {"grupo": int(c.pecas[i][0]), "numero": int(c.pecas[i][1]), "nivel": int(p[0]), "sorte": int(p[2]) != 0,
		"skill": false, "exc": int(p[1]), "opcao": int(p[3]), "anc": 0, "durabilidade": 0}
	var d := DicaItem.dados_bmd(it)
	if not d.is_empty():
		it.durabilidade = DicaItem.dur_maxima(it, d, 0, int(p[1]), false)   # nova: cheia
	return it


# o que o item nao tem do pedido ("" tem tudo; Colecoes.Falta no servidor)
static func falta(p: Array, it: Dictionary) -> String:
	if int(it.get("nivel", 0)) < int(p[0]):
		return "+%d" % int(p[0])
	if (int(it.get("exc", 0)) & 63 & int(p[1])) != int(p[1]):
		return "as opcoes excelentes da dica"
	if int(p[2]) != 0 and not it.get("sorte", false):
		return "luck"
	if int(p[3]) > 0 and int(it.get("opcao", 0)) < int(p[3]):
		return "adicional +%d" % (int(p[3]) * 4)
	return ""


static func texto_bonus(b: Dictionary, curto := false) -> String:
	var t: Array = dados().get("tipos", {}).get(b.tipo, [b.tipo, ""])
	var v := float(b.valor)
	return "%s +%s%s" % [CURTO.get(b.tipo, t[0]) if curto else t[0], str(int(v)) if v == int(v) else str(v), t[1]]


# a soma dos bonus dos sets completos, por tipo
static func soma(est: Dictionary) -> Dictionary:
	var s := {}
	for c in lista():
		if completa(c, int(est.get(int(c.id), 0))):
			s[c.bonus.tipo] = s.get(c.bonus.tipo, 0.0) + float(c.bonus.valor)
	return s


# as classes que vestem o set (pela armadura, no Item.bmd): 7 numeros, 0 = nao veste
static func classes_do_set(c: Dictionary) -> Array:
	DicaItem._carregar()
	var p: Dictionary = DicaItem._bmd.get("8,%d" % int(c.pecas[0][1]), {})
	return p.get("classes", [1, 1, 1, 1, 1, 1, 1])


static func veste(c: Dictionary, cl: int) -> bool:
	return cl < 0 or int(classes_do_set(c)[cl]) > 0


# a classe que aparece vestindo o set: a do filtro, ou a primeira que veste (o MG so quando o set e so dele)
static func classe_da_vitrine(c: Dictionary, filtro := -1) -> int:
	var cs := classes_do_set(c)
	if filtro >= 0 and int(cs[filtro]) > 0:
		return filtro
	for i in 7:
		if i != 3 and int(cs[i]) > 0:
			return i
	return 3


# 0 elmo ... 4 botas (grupo 7 a 11)
static func parte_da_peca(p: Array) -> int:
	return int(p[0]) - 7


static func _bits(m: int) -> int:
	var n := 0
	while m:
		n += m & 1
		m >>= 1
	return n


func filtrados() -> Array:
	return lista().filter(func(c): return veste(c, classe))


# o pedido da peca i do set pra este personagem
func pedido_da_peca(id: int, i: int) -> Array:
	var l: Array = pedidos.get(id, [])
	return pedido(int(l[i]) if i < l.size() else -1)


func colecao(id: int) -> Dictionary:
	for c in lista():
		if int(c.id) == id:
			return c
	return {}


# o slot da mochila com essa peca que entra (a de menor preco), ou -1
func slot_da_peca(c: Dictionary, g: int, n: int) -> int:
	var melhor := -1
	for k in mochila:
		var it: Dictionary = mochila[k]
		var i := -1
		for j in c.pecas.size():
			if int(c.pecas[j][0]) == g and int(c.pecas[j][1]) == n:
				i = j
		if k >= Inventario.MOCHILA and it.grupo == g and it.numero == n and i >= 0 and falta(pedido_da_peca(int(c.id), i), it) == "":
			if melhor < 0 or preco(c, it) < preco(c, mochila[melhor]):
				melhor = k
	return melhor


# [colecao, peca] de um item, ou [] se ele nao e de nenhum set
func peca_do_item(it: Dictionary) -> Array:
	for c in lista():
		for i in c.pecas.size():
			if int(c.pecas[i][0]) == int(it.get("grupo", -1)) and int(c.pecas[i][1]) == int(it.get("numero", -1)):
				return [c, i]
	return []


func abrir() -> void:
	_sel = []
	centrar()
	visible = true
	trazer()
	print("TESTE colecoes janela %d sets, estado %s" % [lista().size(), estado])
	queue_redraw()


func definir(e: Dictionary) -> void:
	estado = e
	if add_slot >= 0 and not mochila.has(add_slot):
		add_slot = -1
	queue_redraw()


# --- desenho ------------------------------------------------------------------------

func _casa(r: Rect2, acesa := false) -> void:
	draw_style_box(TemaJoia.caixa(Color8(9, 13, 24), TemaJoia.OURO3 if acesa else TemaJoia.TRILHO, 4, 2 if acesa else 1), r)
	var q := 5.0
	for c: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		var dx := q if c.x == r.position.x else -q
		var dy := q if c.y == r.position.y else -q
		draw_line(c + Vector2(dx, 0), c, TemaJoia.OURO2, 1.5)
		draw_line(c + Vector2(0, dy), c, TemaJoia.OURO2, 1.5)


func _rotulo(r: Rect2, t: String, cor := TemaJoia.TEXTO) -> void:
	draw_style_box(TemaJoia.caixa(Color8(14, 20, 34), TemaJoia.TRILHO, 3), r)
	texto(Vector2(r.position.x, r.position.y + (r.size.y - 12) / 2), _cortar(t, r.size.x - 4), cor, true, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 9)


# a peca com o estado: entregue (acesa e visto), na mochila (borda piscando), faltando (apagada)
func _peca(r: Rect2, c: Dictionary, i: int) -> void:
	var g := int(c.pecas[i][0])
	var n := int(c.pecas[i][1])
	var dada: bool = (int(estado.get(int(c.id), 0)) & (1 << i)) != 0
	var na_mochila := not dada and slot_da_peca(c, g, n) >= 0
	_casa(r, dada)
	ItensMU.desenhar(self, {"grupo": g, "numero": n, "nivel": 0}, r.grow(-minf(r.size.x, r.size.y) * 0.12), Color.WHITE if dada else Color(1, 1, 1, 0.32))
	if dada:
		var p := r.end - Vector2(13, 12)
		draw_circle(p + Vector2(5, 5), 6, Color8(20, 60, 30))
		draw_line(p + Vector2(1.5, 5), p + Vector2(4, 8), VERDE, 2)
		draw_line(p + Vector2(4, 8), p + Vector2(9, 2), VERDE, 2)
	elif na_mochila:
		var a := 0.55 + 0.45 * sin(Time.get_ticks_msec() / 220.0)
		draw_style_box(TemaJoia.caixa(Color(0, 0, 0, 0), Color(TemaJoia.OURO3, a), 4, 2), r.grow(1))
	if not dada:
		_desenhar_carrinho(Rect2(r.end - Vector2(15, 15), Vector2(13, 13)), int(c.id), i)
	if r.has_point(_mouse) and not adicionar and not lista_classe:
		_sob = [int(c.id), i]


# o carrinho no canto da peca que falta: compra ela com zen (o "Purchasing Zen Price" da MuDream)
func _desenhar_carrinho(r: Rect2, id: int, i: int) -> void:
	var em_cima := r.grow(2).has_point(_mouse) and not adicionar and not lista_classe and compra.is_empty()
	draw_style_box(TemaJoia.caixa(Color8(120, 24, 24) if em_cima else Color8(80, 14, 18), Color8(220, 170, 90) if em_cima else Color8(150, 90, 50), 2), r)
	var o := r.position
	var cor := Color8(255, 236, 200)
	draw_polyline(PackedVector2Array([o + Vector2(2, 3.5), o + Vector2(3.5, 3.5), o + Vector2(5, 8.5), o + Vector2(10.5, 8.5), o + Vector2(11, 5), o + Vector2(4.2, 5)]), cor, 1.2)
	draw_circle(o + Vector2(5.5, 10.5), 1.1, cor)
	draw_circle(o + Vector2(9.8, 10.5), 1.1, cor)
	_carrinho.append([r.grow(2), id, i])


func _conteudo() -> void:
	_sob = []
	_carrinho = []
	botao("aba0", Rect2(10, TITULO + 6, 86, 18), "Todos os itens")
	botao("aba1", Rect2(100, TITULO + 6, 60, 18), "Sets")
	botao("add", Rect2(164, TITULO + 6, 100, 18), "+ Adicionar item")
	draw_rect(Rect2([10, 100][aba], TITULO + 25, [86, 60][aba], 2), TemaJoia.OURO3)
	botao("classe", Rect2(L - 120, TITULO + 6, 110, 18), CLASSES[classe + 1] + "  v")
	TemaJoia.friso(self, Vector2(8, CT - 2), Vector2(L - 8, CT - 2), 0.5)
	if aba == 0:
		_aba_itens()
	else:
		_aba_sets()


func _rect_parte(i: int) -> Rect2:
	return Rect2((L - 200) / 2 + i * 40 + 3, CT + 5, 34, 34)


func _rect_seta(d: int) -> Rect2:
	return Rect2(_rect_parte(0).position.x - 28, CT + 5, 22, 34) if d < 0 else Rect2(_rect_parte(4).end.x + 6, CT + 5, 22, 34)


func _rect_celula(k: int) -> Rect2:
	var x0 := (L - 14 - COLS * CEL.x) / 2
	return Rect2(x0 + (k % COLS) * CEL.x, GT + (k / COLS) * CEL.y, CEL.x, CEL.y)


# [colecao, peca] da parte escolhida, nos sets do filtro
func _itens_da_parte() -> Array:
	var r := []
	for c in filtrados():
		for i in c.pecas.size():
			if parte_da_peca(c.pecas[i]) == parte:
				r.append([c, i])
	return r


func _aba_itens() -> void:
	for i in 5:
		var r := _rect_parte(i)
		_casa(r, i == parte)
		ItensMU.desenhar(self, {"grupo": 7 + i, "numero": 29, "nivel": 0}, r.grow(-4), Color.WHITE if i == parte else Color(0.75, 0.75, 0.8))
	for d in [-1, 1]:
		var rs := _rect_seta(d)
		var c := rs.get_center()
		var cor: Color = TemaJoia.OURO3 if rs.has_point(_mouse) else TemaJoia.OURO2
		draw_colored_polygon(PackedVector2Array([c + Vector2(-5 * d, -7), c + Vector2(6 * d, 0), c + Vector2(-5 * d, 7)]), cor)
	var itens := _itens_da_parte()
	var linhas := ceili(itens.size() / float(COLS))
	primeira = clampi(primeira, 0, maxi(0, linhas - LINHAS_GRADE))
	for k in mini(itens.size() - primeira * COLS, LINHAS_GRADE * COLS):
		var e: Array = itens[primeira * COLS + k]
		var cel := _rect_celula(k)
		var c: Dictionary = e[0]
		_rotulo(Rect2(cel.position.x + 3, cel.position.y + 2, cel.size.x - 6, 14),
			ItensMU.nome({"grupo": int(c.pecas[e[1]][0]), "numero": int(c.pecas[e[1]][1]), "nivel": 0}))
		_peca(Rect2(cel.position.x + (cel.size.x - 60) / 2, cel.position.y + 19, 60, 60), c, e[1])
	if itens.is_empty():
		texto(Vector2(10, GT + 60), "Nenhum set com essa peca pra essa classe.", TemaJoia.APAGADO.lightened(0.3), false, L - 20, HORIZONTAL_ALIGNMENT_CENTER)
	rolagem(Rect2(L - 16, GT, 8, LINHAS_GRADE * CEL.y), linhas, LINHAS_GRADE, primeira)


func _rect_cartao(k: int) -> Rect2:
	return Rect2(8, CT + 6 + k * CARTAO, 98, CARTAO - 4)


func _rect_peca_set(c: Dictionary, i: int) -> Rect2:
	var x0 := PX + (L - PX - 8 - 5 * PW) / 2
	return Rect2(x0 + parte_da_peca(c.pecas[i]) * PW + 4, CT + 26, PW - 8, 46)


func _rect_vitrine() -> Rect2:
	return Rect2(PX, CT + 128, L - PX - 8, A - 8 - (CT + 128))


func _aba_sets() -> void:
	var sets := filtrados()
	if sets.is_empty():
		texto(Vector2(10, CT + 60), "Nenhum set pra essa classe.", TemaJoia.APAGADO.lightened(0.3), false, L - 20, HORIZONTAL_ALIGNMENT_CENTER)
		return
	if not sets.any(func(c): return int(c.id) == set_id):
		set_id = int(sets[0].id)
	primeiro_set = clampi(primeiro_set, 0, maxi(0, sets.size() - LINHAS_SETS))
	for k in mini(LINHAS_SETS, sets.size() - primeiro_set):
		var c: Dictionary = sets[primeiro_set + k]
		var r := _rect_cartao(k)
		var feito := completa(c, int(estado.get(int(c.id), 0)))
		var aberto := int(c.id) == set_id
		if aberto:
			draw_style_box(TemaJoia.caixa(Color(TemaJoia.OURO, 0.10), TemaJoia.OURO2, 4), r.grow(2))
		_rotulo(Rect2(r.position.x + 3, r.position.y + 2, r.size.x - 6, 14), c.nome, TemaJoia.OURO3 if feito or aberto else TemaJoia.TEXTO)
		var q := Rect2(r.position.x + 14, r.position.y + 19, r.size.x - 28, r.size.y - 22)
		_casa(q, aberto)
		ItensMU.desenhar(self, {"grupo": 8, "numero": int(c.pecas[0][1]), "nivel": 0}, q.grow(-6), Color.WHITE if feito or aberto else Color(0.7, 0.7, 0.75))
		texto(Vector2(q.position.x, q.end.y - 12), "%d/%d" % [_bits(int(estado.get(int(c.id), 0))), c.pecas.size()],
			VERDE if feito else TemaJoia.APAGADO.lightened(0.3), true, q.size.x - 4, HORIZONTAL_ALIGNMENT_RIGHT, 8)
	rolagem(Rect2(108, CT + 6, 6, LINHAS_SETS * CARTAO - 4), sets.size(), LINHAS_SETS, primeiro_set)
	# o set aberto: as pecas e o bonus
	var c := colecao(set_id)
	var m := int(estado.get(set_id, 0))
	var caixa := Rect2(PX, CT + 6, L - PX - 8, 116)
	draw_style_box(TemaJoia.caixa(Color8(10, 15, 28, 235), TemaJoia.TRILHO, 4), caixa)
	var x0 := PX + (caixa.size.x - 5 * PW) / 2
	for pi in 5:
		_rotulo(Rect2(x0 + pi * PW + 3, CT + 10, PW - 6, 13), PARTES[pi], TemaJoia.TEXTO)
	for i in c.pecas.size():
		_peca(_rect_peca_set(c, i), c, i)
	if c.pecas.size() == 4:
		var rv0 := Rect2(x0 + 4, CT + 26, PW - 8, 46)
		_casa(rv0)
		texto(Vector2(rv0.position.x, rv0.position.y + 17), "sem elmo", TemaJoia.APAGADO, false, rv0.size.x, HORIZONTAL_ALIGNMENT_CENTER, 8)
	var feito := completa(c, m)
	texto(Vector2(PX, CT + 77), ("Set completo: o bonus ja esta ligado pra sempre." if feito else
		"Se completar o set inteiro, voce ganha pra sempre:"), VERDE if feito else TemaJoia.TEXTO, false, caixa.size.x, HORIZONTAL_ALIGNMENT_CENTER, 9)
	texto(Vector2(PX, CT + 91), "◆ %s   (%d/%d)" % [texto_bonus(c.bonus), _bits(m), c.pecas.size()], TemaJoia.OURO3, true, caixa.size.x, HORIZONTAL_ALIGNMENT_CENTER, 10)
	texto(Vector2(PX, CT + 106), "Cada peca pede um item seu (veja a dica): entregue ou compre no carrinho",
		TemaJoia.APAGADO.lightened(0.3), false, caixa.size.x, HORIZONTAL_ALIGNMENT_CENTER, 8)
	# o personagem vestindo o set, num fundo escuro com brilho roxo
	var rv := _rect_vitrine()
	draw_polygon(PackedVector2Array([rv.position, Vector2(rv.end.x, rv.position.y), rv.end, Vector2(rv.position.x, rv.end.y)]),
		PackedColorArray([Color8(36, 20, 64), Color8(36, 20, 64), Color8(7, 9, 18), Color8(7, 9, 18)]))
	draw_circle(Vector2(rv.get_center().x, rv.end.y - 14), rv.size.y * 0.32, Color(0.55, 0.35, 1.0, 0.10))
	draw_circle(Vector2(rv.get_center().x, rv.end.y - 14), rv.size.y * 0.18, Color(0.65, 0.5, 1.0, 0.10))
	_vitrine(c)
	if _vp:
		draw_texture_rect(_vp.get_texture(), rv, false)
	draw_style_box(TemaJoia.caixa(Color(0, 0, 0, 0), TemaJoia.TRILHO, 4), rv)
	texto(Vector2(rv.position.x + 6, rv.end.y - 15), NOMES_CLASSE[classe_da_vitrine(c, classe)], TemaJoia.APAGADO.lightened(0.35), false, -1, HORIZONTAL_ALIGNMENT_LEFT, 8)


# SubViewport com o personagem da classe vestindo o set, girando devagar
func _vitrine(c: Dictionary) -> void:
	var cl := classe_da_vitrine(c, classe)
	var chave := "%d:%d" % [int(c.id), cl]
	if _vp == null:
		_vp = SubViewport.new()
		_vp.own_world_3d = true
		_vp.transparent_bg = true
		_vp.msaa_3d = Viewport.MSAA_4X
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(_vp)
		var cam := Camera3D.new()
		cam.fov = 28
		_vp.add_child(cam)
		cam.look_at_from_position(Vector3(0, 1.05, 5.2), Vector3(0, 0.88, 0))
		var sol := DirectionalLight3D.new()
		sol.rotation_degrees = Vector3(-35, 25, 0)
		sol.light_energy = 1.3
		_vp.add_child(sol)
		var amb := WorldEnvironment.new()
		amb.environment = Environment.new()
		amb.environment.background_mode = Environment.BG_CLEAR_COLOR
		amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		amb.environment.ambient_light_color = Color8(150, 140, 190)
		amb.environment.ambient_light_energy = 0.9
		_vp.add_child(amb)
	var rv := _rect_vitrine()
	var k := maxf(_esc, 1.0) * 1.5
	var tam := Vector2i(roundi(rv.size.x * k), roundi(rv.size.y * k))
	if _vp.size != tam:
		_vp.size = tam
	if chave == _boneco_de:
		return
	_boneco_de = chave
	if _boneco:
		_boneco.queue_free()
		_boneco = null
	var b: Node3D = Boneco.da_classe(cl << 2)
	if b == null:
		return
	_vp.add_child(b)
	b.rotation.y = PI   # o Boneco olha pro -Z: de frente pra camera, como a vitrine deles
	b.tocar("parado")
	var eq := {"niveis": {}, "exc": {}}
	for p in c.pecas:
		var s := int(p[0]) - 5
		eq[s] = "%d,%d" % [int(p[0]), int(p[1])]
		eq.niveis[s] = 15   # com o brilho de +15, como as pecas douradas da vitrine deles
		eq.exc[s] = true
	b.vestir(eq)
	_boneco = b
	print("TESTE colecoes vitrine %s veste %s" % [NOMES_CLASSE[cl], c.nome])


func _por_cima() -> void:
	if lista_classe:
		draw_style_box(TemaJoia.caixa(Color8(10, 15, 28, 250), TemaJoia.OURO2, 3), Rect2(L - 120, TITULO + 25, 110, 14 * CLASSES.size() + 4))
		for i in CLASSES.size():
			var ri := _rect_item_classe(i)
			if ri.has_point(_mouse):
				draw_rect(ri, Color(1, 1, 1, 0.08))
			texto(Vector2(ri.position.x + 6, ri.position.y + 1), CLASSES[i], TemaJoia.OURO3 if i - 1 == classe else TemaJoia.TEXTO, false, -1, HORIZONTAL_ALIGNMENT_LEFT, 9)
	elif not compra.is_empty():
		_caixa_compra()
	elif adicionar:
		_caixa_adicionar()
	elif _sob:
		_dica()
	if (_sob.is_empty() or lista_classe or adicionar or not compra.is_empty()) and _dica_aberta:
		_dica_aberta = false
		DicaItem.esconder(self)


func _rect_compra() -> Rect2:
	return Rect2((L - 250) / 2, CT + 70, 250, 120)


# "Do you want to purchase the selected item for %s %s?" deles
func _caixa_compra() -> void:
	draw_rect(Rect2(MOLDURA, TITULO, L - 2 * MOLDURA, A - TITULO - MOLDURA), Color(0, 0, 0, 0.55))
	var r := _rect_compra()
	var c := colecao(compra[0])
	var ped := item_pedido(c, compra[1], pedido_da_peca(compra[0], compra[1]))
	var z := preco_compra(c, pedido_da_peca(compra[0], compra[1]))
	var pode := zen_meu >= z
	draw_style_box(TemaJoia.caixa(Color8(12, 19, 36, 252), TemaJoia.OURO2, 5, 2), r)
	texto(Vector2(r.position.x, r.position.y + 7), "Comprar peca da colecao", TemaJoia.TITULO, true, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 10)
	var casa := Rect2(r.position.x + 12, r.position.y + 26, 44, 44)
	_casa(casa, true)
	ItensMU.desenhar(self, ped, casa.grow(-5))
	var x := casa.end.x + 8
	var w := r.end.x - x - 8
	texto(Vector2(x, r.position.y + 28), _nome_pedido(ped), TemaJoia.OURO3, true, w, HORIZONTAL_ALIGNMENT_LEFT, 9)
	texto(Vector2(x, r.position.y + 42), "Comprar pra %s por %s zen?" % [c.nome, BarraBoss.milhar(z)], TemaJoia.TEXTO, false, w, HORIZONTAL_ALIGNMENT_LEFT, 8)
	texto(Vector2(x, r.position.y + 56), "Voce tem %s zen." % BarraBoss.milhar(zen_meu) if pode else "Zen insuficiente.",
		TemaJoia.APAGADO.lightened(0.35) if pode else VERMELHO, false, w, HORIZONTAL_ALIGNMENT_LEFT, 8)
	botao("sim_compra", Rect2(r.position.x + 14, r.end.y - 26, 100, 18), "Comprar", pode)
	botao("nao_compra", Rect2(r.end.x - 114, r.end.y - 26, 100, 18), "Cancelar")


func _rect_item_classe(i: int) -> Rect2:
	return Rect2(L - 118, TITULO + 27 + i * 14, 106, 14)


func _rect_adicionar() -> Rect2:
	return Rect2((L - 230) / 2, CT + 40, 230, 184)


func _rect_casa_add() -> Rect2:
	var r := _rect_adicionar()
	return Rect2(r.get_center().x - 34, r.position.y + 28, 68, 68)


# a caixinha Adicionar item a colecao: uma casa, o que a peca e e o preco, Entregar e Fechar
func _caixa_adicionar() -> void:
	draw_rect(Rect2(MOLDURA, TITULO, L - 2 * MOLDURA, A - TITULO - MOLDURA), Color(0, 0, 0, 0.55))
	var r := _rect_adicionar()
	draw_style_box(TemaJoia.caixa(Color8(12, 19, 36, 252), TemaJoia.OURO2, 5, 2), r)
	texto(Vector2(r.position.x, r.position.y + 7), "Adicionar item a colecao", TemaJoia.TITULO, true, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 10)
	var casa := _rect_casa_add()
	_casa(casa, casa.has_point(_mouse))
	var pode := false
	var it: Dictionary = mochila.get(add_slot, {})
	var y := casa.end.y + 8
	var sub := TemaJoia.APAGADO.lightened(0.35)
	if it:
		ItensMU.desenhar(self, it, casa.grow(-6))
		texto(Vector2(r.position.x, y), ItensMU.nome(it), TemaJoia.OURO3, true, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 9)
		var cp := peca_do_item(it)
		var msg := "Essa peca nao faz parte de nenhuma colecao."
		var cor := VERMELHO
		if cp:
			var c: Dictionary = cp[0]
			var ja: bool = (int(estado.get(int(c.id), 0)) & (1 << int(cp[1]))) != 0
			var f := falta(pedido_da_peca(int(c.id), int(cp[1])), it)
			if ja:
				msg = "Essa peca do %s ja foi entregue." % c.nome
			elif f != "":
				msg = "Nao serve: o %s pede %s." % [c.nome, f]
			else:
				msg = "Serve no %s: entrega sem zen." % c.nome
				cor = VERDE
				pode = true
		texto(Vector2(r.position.x + 6, y + 14), msg, cor, false, r.size.x - 12, HORIZONTAL_ALIGNMENT_CENTER, 8)
	else:
		texto(Vector2(r.position.x + 6, y), "Arraste a peca da mochila pra casa,", sub, false, r.size.x - 12, HORIZONTAL_ALIGNMENT_CENTER, 8)
		texto(Vector2(r.position.x + 6, y + 12), "ou clique nela com o direito no inventario.", sub, false, r.size.x - 12, HORIZONTAL_ALIGNMENT_CENTER, 8)
	texto(Vector2(r.position.x + 6, r.end.y - 44), "A peca some e entra na colecao.", sub, false, r.size.x - 12, HORIZONTAL_ALIGNMENT_CENTER, 8)
	botao("entregar", Rect2(r.position.x + 14, r.end.y - 26, 94, 18), "Entregar", pode)
	botao("fechar_add", Rect2(r.end.x - 108, r.end.y - 26, 94, 18), "Fechar")


# o nome do item pedido como a dica escreve ("Excellent Leather Helm +9")
static func _nome_pedido(it: Dictionary) -> String:
	var l := DicaItem.linhas(it)
	for x: Dictionary in l:
		if String(x.get("t", "")).contains(ItensMU.nome({"grupo": it.grupo, "numero": it.numero, "nivel": 0})):
			return x.t
	return ItensMU.nome(it)


func _dica() -> void:
	var c := colecao(_sob[0])
	var i: int = _sob[1]
	var dada: bool = (int(estado.get(_sob[0], 0)) & (1 << i)) != 0
	var topo := []
	var ouro := Color8(255, 204, 26)
	if dada:
		topo.append(DicaItem._linha("Ja esta na colecao do %s." % c.nome, VERDE))
	else:
		var ped := pedido_da_peca(_sob[0], i)
		var z := preco_compra(c, ped)
		topo.append(DicaItem._linha("Preco de compra: %s zen" % BarraBoss.milhar(z), ouro, true))
		if zen_meu < z:
			topo.append(DicaItem._linha("Zen insuficiente.", VERMELHO))
		if slot_da_peca(c, int(c.pecas[i][0]), int(c.pecas[i][1])) >= 0:
			topo.append(DicaItem._linha("Voce tem uma que serve na mochila: entrega sem zen", VERDE))
		else:
			topo.append(DicaItem._linha("Ou entregue um igual a este (nivel, opcoes, luck e adicional)", TemaJoia.TEXTO))
	topo.append(DicaItem._vazia())
	var r := Rect2(_mouse - Vector2(20, 20), Vector2(40, 40))
	for k in _carrinho:
		if k[1] == _sob[0] and k[2] == i:
			r = k[0]
	DicaItem.mostrar(self, get_theme_default_font(), DicaItem.linhas(item_pedido(c, i, pedido_da_peca(_sob[0], i)), topo), r)
	_dica_aberta = true


func _process(dt: float) -> void:
	if visible:
		queue_redraw()   # a borda dourada pisca e o personagem gira
		if _boneco and aba == 1 and _arrasta_x < 0.0:
			# solto: volta devagar pra frente
			_boneco.rotation.y = lerp_angle(_boneco.rotation.y, PI, minf(1.0, dt * 2.0))


# --- acoes --------------------------------------------------------------------------

# o meio da peca i do set na linha da aba Sets (teste: s:colmouse,<linha>,<peca>)
func _rect_peca(linha: int, i: int) -> Rect2:
	aba = 1
	var sets := filtrados()
	set_id = int(sets[clampi(primeiro_set + linha, 0, sets.size() - 1)].id)
	return _rect_peca_set(colecao(set_id), i)


# a peca de um set clicada: se esta na mochila, abre a caixinha com ela na casa
func clicar_peca(id: int, i: int) -> void:
	var c := colecao(id)
	if not c or (int(estado.get(id, 0)) & (1 << i)) != 0:
		_sel = []
		return
	var slot := slot_da_peca(c, int(c.pecas[i][0]), int(c.pecas[i][1]))
	_sel = [id, i, slot] if slot >= 0 else []
	print("TESTE colecoes escolheu %s peca %d slot %d" % [c.nome, i, slot])
	if slot >= 0:
		colocar(slot)
	queue_redraw()


# o carrinho da peca: abre a confirmacao (o servidor confere o zen de novo)
func abrir_compra(id: int, i: int) -> void:
	if (int(estado.get(id, 0)) & (1 << i)) != 0:
		return
	compra = [id, i]
	adicionar = false
	lista_classe = false
	print("TESTE colecoes carrinho %d peca %d: %d zen, pede %s" % [id, i, preco_compra(colecao(id), pedido_da_peca(id, i)), pedido_da_peca(id, i)])
	queue_redraw()


# poe o item da mochila na casa do Adicionar item (direito no inventario, arrastar ou clique na peca)
func colocar(slot: int) -> void:
	if slot < Inventario.MOCHILA or not mochila.has(slot):
		return
	adicionar = true
	lista_classe = false
	add_slot = slot
	print("TESTE colecoes casa com o slot %d" % slot)
	queue_redraw()


func _clique(p: Vector2, _duplo: bool) -> void:
	if lista_classe:
		for i in CLASSES.size():
			if _rect_item_classe(i).has_point(p):
				classe = i - 1
				primeira = 0
				primeiro_set = 0
		lista_classe = false
		return
	if not compra.is_empty():
		return
	for k in _carrinho:
		if k[0].has_point(p) and not adicionar:
			abrir_compra(k[1], k[2])
			return
	if adicionar:
		if _rect_casa_add().has_point(p) and inv and inv.na_mao >= 0:
			var s: int = inv.na_mao
			inv.soltar()
			colocar(s)
		return
	if aba == 0:
		for d in [-1, 1]:
			if _rect_seta(d).has_point(p):
				parte = (parte + d + 5) % 5
				primeira = 0
		for i in 5:
			if _rect_parte(i).has_point(p):
				parte = i
				primeira = 0
		var itens := _itens_da_parte()
		for k in mini(itens.size() - primeira * COLS, LINHAS_GRADE * COLS):
			if _rect_celula(k).has_point(p):
				var e: Array = itens[primeira * COLS + k]
				clicar_peca(int(e[0].id), e[1])
	else:
		var sets := filtrados()
		for k in mini(LINHAS_SETS, sets.size() - primeiro_set):
			if _rect_cartao(k).has_point(p):
				set_id = int(sets[primeiro_set + k].id)
		var c := colecao(set_id)
		for i in c.pecas.size():
			if _rect_peca_set(c, i).has_point(p):
				clicar_peca(set_id, i)


# arrastar o personagem gira ele
func _gui_input(ev: InputEvent) -> void:
	if aba == 1 and _boneco and compra.is_empty() and not adicionar:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			var p: Vector2 = ev.position   # ja vem na medida da janela (como o _mouse da JanelaMU)
			_arrasta_x = p.x if ev.pressed and _rect_vitrine().has_point(p) else -1.0
		elif ev is InputEventMouseMotion and _arrasta_x >= 0.0:
			var px: float = ev.position.x
			_boneco.rotation.y += (px - _arrasta_x) * 0.03
			_arrasta_x = px
	super(ev)


func _roda(p: Vector2, passo: int) -> void:
	if adicionar or lista_classe:
		return
	if aba == 0:
		primeira = clampi(primeira + passo, 0, maxi(0, ceili(_itens_da_parte().size() / float(COLS)) - LINHAS_GRADE))
	elif p.x < PX:
		primeiro_set = clampi(primeiro_set + passo, 0, maxi(0, filtrados().size() - LINHAS_SETS))
	queue_redraw()


func _apertou(nome: String) -> void:
	match nome:
		"aba0", "aba1":
			aba = int(nome.substr(3))
			adicionar = false
			compra = []
			lista_classe = false
		"add":
			adicionar = true
			lista_classe = false
			add_slot = -1
		"classe":
			lista_classe = not lista_classe
		"entregar":
			if add_slot >= 0:
				print("TESTE colecoes entregar slot %d" % add_slot)
				entregar.emit(add_slot)
				add_slot = -1
		"fechar_add":
			adicionar = false
			add_slot = -1
		"sim_compra":
			if not compra.is_empty():
				print("TESTE colecoes comprar %d peca %d" % [compra[0], compra[1]])
				comprar.emit(compra[0], compra[1])
				compra = []
		"nao_compra":
			compra = []
	queue_redraw()
