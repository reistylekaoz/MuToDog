class_name Inventario
extends Control
# Janela do inventario do MU S6 (CNewUIMyInventory): 190 x 429 na tela de 640,
# colada na direita em cima da barra. Equipamento em cima, mochila 8 x 8 embaixo,
# zen no pe. Clique pega o item (vai junto do mouse), clique de novo larga onde
# estiver: na mochila, num slot de equipamento ou no chao (fora da janela).
# Botao direito usa (pocao, joia) ou equipa e tira. Joia em cima de outro item usa nele.

signal mover(de: int, para: int)
signal usar(slot: int, alvo: int)
signal fruta(slot: int)   # fruta (13,15): o jogo pergunta se soma ou tira antes de usar
signal armadura_caos(slot: int)   # Armor of Guardsman (13,29): o jogo pergunta quando abre o Chaos Castle
signal largar_no_chao(slot: int)
signal aviso(texto: String)
signal guardar_joia(slot: int)    # Ctrl + direito na joia: a pilha vai pro bau de joias
signal separar(slot: int)         # modo Separar (botao ou L) e clique numa pilha: o jogo pergunta quantas
signal abrir_bau_joias
signal agrupar                    # botao Agrupar: o servidor junta todas as joias da mochila em pilhas de ate 255
signal abrir_mercado
signal vender(slot: int)          # Alt + direito, ou Vender item no Mercado e clique no item: o item vai pro mercado do site

const PASTA := "res://dados/hud/"
const L := 190.0
const A := 429.0
const GRADE := Vector2(15, 200)
const CASA := 20.0
const MOCHILA := 12
const FIM := MOCHILA + 64   # 204 a 235 sao da loja pessoal (nao aparecem na mochila)
const BRINCO_DIR := 237     # brincos do S21: depois da loja pessoal (patch ferramentas/openmu-brinco.patch)
const BRINCO_ESQ := 238
const PET := 239            # rodada 29 (13/11): pet (anjo, imp...) na casa dele; o 8 ficou so da montaria (openmu-pet-slot.patch)
# slot -> [x, y, largura, altura, fundo] (SetEquipmentSlotInfo)
const EQUIP := {
	8: [15, 44, 46, 46, "*inv_montaria"], 2: [75, 44, 46, 46, "inv_elmo"], 7: [120, 44, 61, 46, "inv_asa"],
	1: [135, 87, 46, 66, "inv_arma_esq"], 3: [75, 87, 46, 66, "inv_armadura"], 0: [15, 87, 46, 66, "inv_arma_dir"],
	5: [15, 150, 46, 46, "inv_luvas"], 4: [75, 150, 46, 46, "inv_calca"], 6: [135, 150, 46, 46, "inv_botas"],
	11: [114, 150, 28, 28, "inv_anel"], 9: [54, 87, 28, 28, "inv_colar"], 10: [54, 150, 28, 28, "inv_anel"],
	238: [54, 119, 28, 28, ""], 237: [114, 119, 28, 28, ""],   # sem arte no S6: _fundo_brinco
	239: [54, 52, 28, 28, "*inv_pet_voa"],   # pet: entre a montaria e o elmo, no jeito do colar ("*" = peca_nova)
}
const NOMES_SLOT := {0: "mao direita", 1: "mao esquerda", 2: "elmo", 3: "armadura", 4: "calca", 5: "luvas",
	6: "botas", 7: "asa", 8: "montaria", 9: "colar", 10: "anel", 11: "anel", 237: "brinco direito", 238: "brinco esquerdo",
	239: "pet"}
const NO_SLOT := {2: "no", 5: "nas", 6: "nas", 9: "no", 10: "no", 11: "no", 237: "no", 238: "no", 239: "no"}   # o resto e "na"

var itens := {}            # slot -> item (cliente.gd item_de)
var zen := 0
var na_mao := -1           # slot do item que esta no mouse
var loja_npc: Control      # com a loja do NPC aberta, a caixa do item mostra o preco de venda
var colecoes: Control      # janela de Colecoes (12/11): com ela aberta, o direito poe a peca na casa dela
var bau: Control           # Guarda (bau ou maquina do caos): com ela aberta, o direito manda o item pra la
var esperando := -1        # slot que mandei mover e o servidor ainda nao respondeu
var _tex := {}
var _esc := 1.0
var _mouse := Vector2(-100, -100)   # em coordenadas da janela (190 x 429)
var _sair_apertado := false
var _negrito: FontVariation   # numero das pilhas de joia
var vendendo := false      # Vender item ligado: o proximo clique num item da mochila poe a venda
var separando := false     # botao Separar (L) ligado: o proximo clique numa pilha pergunta quantas tirar

# botoes do pe (10/11, bau de joias): ao lado do Fechar
const BOTAO_BAU := Rect2(104, 392, 38, 13)
const BOTAO_MERCADO := Rect2(144, 392, 38, 13)
const BOTAO_SEPARAR := Rect2(104, 407, 38, 13)
const BOTAO_AGRUPAR := Rect2(144, 407, 38, 13)


func _ready() -> void:
	for n in ["inv_fundo", "inv_topo", "inv_esq", "inv_dir", "inv_baixo", "inv_zen", "inv_casa", "inv_sair",
			"tab_ce", "tab_cd", "tab_be", "tab_bd", "tab_c", "tab_b", "tab_e", "tab_d"]:
		_tex[n] = HudMu.peca(PASTA + n + ".png")
	for e in EQUIP.values():
		if e[4] != "" and not e[4].begins_with("*"):
			_tex[e[4]] = HudMu.peca(PASTA + e[4] + ".png")
	mouse_filter = Control.MOUSE_FILTER_STOP
	get_viewport().size_changed.connect(_ajustar)
	_ajustar()
	visible = false


# do tamanho da tela de 640 x 480, sem passar da barra de baixo (51 de 480 na largura)
func _ajustar() -> void:
	var v := get_viewport_rect().size
	var barra := HudMu.altura() * v.x / 640.0
	_esc = minf(v.x / 640.0, (v.y - barra) / A)
	scale = Vector2(_esc, _esc)
	size = Vector2(L, A)
	position = Vector2(v.x - L * _esc, 0)
	queue_redraw()


func alternar() -> void:
	visible = not visible
	if not visible:
		soltar()
	queue_redraw()


func soltar() -> void:
	na_mao = -1
	queue_redraw()


func definir(lista: Dictionary) -> void:
	itens = lista
	na_mao = -1
	esperando = -1
	queue_redraw()


# --- servidor -------------------------------------------------------------------

func movido(slot: int, it: Dictionary) -> void:
	if esperando >= 0:
		itens.erase(esperando)
	esperando = -1
	itens[slot] = it
	queue_redraw()


func nao_moveu() -> void:
	esperando = -1
	queue_redraw()


func removido(slot: int) -> void:
	itens.erase(slot)
	if na_mao == slot:
		na_mao = -1
	queue_redraw()


func entrou(slot: int, it: Dictionary) -> void:
	itens[slot] = it
	queue_redraw()


func durabilidade(slot: int, v: int) -> void:
	if itens.has(slot):
		itens[slot].durabilidade = v
		queue_redraw()


# --- mochila ---------------------------------------------------------------------

static func casa(slot: int) -> Vector2i:
	return Vector2i((slot - MOCHILA) % 8, (slot - MOCHILA) / 8)


func _ocupado(ignorar: int) -> Array:
	var o := []
	o.resize(64)
	o.fill(false)
	for s in itens:
		if s < MOCHILA or s >= FIM or s == ignorar:
			continue
		var c := casa(s)
		var t := ItensMU.tamanho(itens[s])
		for y in t.y:
			for x in t.x:
				if c.x + x < 8 and c.y + y < 8:
					o[(c.y + y) * 8 + c.x + x] = true
	return o


func cabe(it: Dictionary, c: Vector2i, ignorar := -1) -> bool:
	var t := ItensMU.tamanho(it)
	if c.x < 0 or c.y < 0 or c.x + t.x > 8 or c.y + t.y > 8:
		return false
	var o := _ocupado(ignorar)
	for y in t.y:
		for x in t.x:
			if o[(c.y + y) * 8 + c.x + x]:
				return false
	return true


func lugar_livre(it: Dictionary, ignorar := -1) -> int:
	for y in 8:
		for x in 8:
			if cabe(it, Vector2i(x, y), ignorar):
				return MOCHILA + y * 8 + x
	return -1


# slot da mochila em que o item ocupa a casa c (ou -1)
func item_na_casa(c: Vector2i) -> int:
	for s in itens:
		if s < MOCHILA or s >= FIM:
			continue
		var p := casa(s)
		var t := ItensMU.tamanho(itens[s])
		if c.x >= p.x and c.y >= p.y and c.x < p.x + t.x and c.y < p.y + t.y:
			return s
	return -1


# o item esta vestido: slots 0 a 11, os dois brincos e o pet
static func vestido(s: int) -> bool:
	return s < MOCHILA or s == BRINCO_DIR or s == BRINCO_ESQ or s == PET


func _rect_slot(s: int) -> Rect2:
	if EQUIP.has(s):
		var e: Array = EQUIP[s]
		return Rect2(e[0], e[1], e[2], e[3])
	var c := casa(s)
	var t := ItensMU.tamanho(itens[s]) if itens.has(s) else Vector2i.ONE
	return Rect2(GRADE + Vector2(c) * CASA, Vector2(t) * CASA)


# CNewUIMyInventory::Update: do slot 0 ao 11, o primeiro em (x + 1, y, largura - 4, altura - 4); os aneis encostam
# nas luvas e na calca, e com o retangulo inteiro (na ordem do dicionario) as luvas e a calca pegavam 8 pontos do anel
func _equip_em(p: Vector2) -> int:
	for s in [PET, BRINCO_ESQ, BRINCO_DIR] + range(MOCHILA):
		var e: Array = EQUIP[s]
		if Rect2(e[0] + 1, e[1], e[2] - 4, e[3] - 4).has_point(p):
			return s
	return -1


func _casa_em(p: Vector2) -> Vector2i:
	var q := (p - GRADE) / CASA
	if q.x < 0 or q.y < 0 or q.x >= 8 or q.y >= 8:
		return Vector2i(-1, -1)
	return Vector2i(int(q.x), int(q.y))


# onde o item da mao cairia: a casa de cima a esquerda, com o item centrado no mouse
func _destino_mochila(p: Vector2) -> Vector2i:
	return _destino_de(itens[na_mao], p)


func _destino_de(it: Dictionary, p: Vector2) -> Vector2i:
	var t := ItensMU.tamanho(it)
	var q := (p - GRADE - Vector2(t - Vector2i.ONE) * CASA / 2.0) / CASA
	return Vector2i(floori(q.x), floori(q.y))


func slot_sob_mouse() -> int:
	var e := _equip_em(_mouse)
	if e >= 0 and itens.has(e):
		return e
	var c := _casa_em(_mouse)
	return item_na_casa(c) if c.x >= 0 else -1


# --- desenho ---------------------------------------------------------------------

func _draw() -> void:
	ItensMU.segurando = na_mao >= 0 and itens.has(na_mao)
	draw_texture_rect(_tex.inv_fundo, Rect2(0, 0, L, A), false)
	draw_texture_rect(_tex.inv_topo, Rect2(0, 0, 190, 64), false)
	draw_texture_rect(_tex.inv_esq, Rect2(0, 64, 21, 320), false)
	draw_texture_rect(_tex.inv_dir, Rect2(L - 21, 64, 21, 320), false)
	draw_texture_rect(_tex.inv_baixo, Rect2(0, A - 45, 190, 45), false)
	var f := get_theme_default_font()
	_texto(HudMu.fonte_titulo(f), Vector2(0, 16), "Inventario", L, 11, HudMu.cor_titulo(Color(1, 0.9, 0.7)))
	# equipamento
	for s in EQUIP:
		var e: Array = EQUIP[s]
		var r := Rect2(e[0], e[1], e[2], e[3])
		if e[4] == "":
			_fundo_brinco(r)
		elif e[4].begins_with("*"):
			draw_texture_rect(HudMu.peca_nova(e[4].substr(1)), r, false)
		else:
			draw_texture_rect(_tex[e[4]], r, false)
		if itens.has(s) and s != na_mao:
			ItensMU.desenhar(self, itens[s], r.grow(-3), Color(1, 1, 1, 0.5) if s == esperando else Color.WHITE)
			if ItensMU.personal_inv.has(s):
				ItensMU.cadeado(self, r.grow(-3))
	# mochila: casas e moldura (CNewUIInventoryCtrl::Render)
	for y in 8:
		for x in 8:
			draw_texture_rect(_tex.inv_casa, Rect2(GRADE + Vector2(x, y) * CASA, Vector2(21, 21)), false)
	_moldura(Rect2(GRADE, Vector2(8, 8) * CASA))
	for s in itens:
		if vestido(s) or s >= FIM or s == na_mao:
			continue
		var r := _rect_slot(s)
		draw_rect(r.grow(-1), Color(0.25, 0.2, 0.45, 0.35))
		ItensMU.desenhar(self, itens[s], r.grow(-1), Color(1, 1, 1, 0.5) if s == esperando else Color.WHITE)
		if ItensMU.personal_inv.has(s):
			ItensMU.cadeado(self, r.grow(-1))
		if ItensMU.joia_bau(itens[s]) and itens[s].durabilidade > 1:
			# joia empilhada: a quantidade em cima, a direita, como um expoente (MuDream)
			if _negrito == null:
				_negrito = FontVariation.new()
				_negrito.base_font = f
				_negrito.variation_embolden = 0.8
			var fn: Font = _negrito
			var tq := str(itens[s].durabilidade)
			var wq := fn.get_string_size(tq, HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x
			draw_rect(Rect2(r.end.x - wq - 2.5, r.position.y + 0.5, wq + 2, 6.5), Color(0, 0, 0, 0.75))
			draw_string(fn, Vector2(r.end.x - wq - 1.5, r.position.y + 5.5), tq, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(1, 0.86, 0.3))
		elif itens[s].grupo == 14 and itens[s].durabilidade > 1:
			_texto(f, r.position + Vector2(0, r.size.y - 2), str(itens[s].durabilidade), r.size.x - 2, 7, Color(1, 0.95, 0.6), HORIZONTAL_ALIGNMENT_RIGHT)
	# onde o item da mao vai cair: verde se cabe, vermelho se nao
	if na_mao >= 0 and itens.has(na_mao):
		var it: Dictionary = itens[na_mao]
		var e := _equip_em(_mouse)
		if e >= 0:
			var ok := e in ItensMU.slots(it) and (not itens.has(e) or e == na_mao)
			var alvo_joia := ItensMU.chave(it) in ItensMU.JOIAS_ALVO and itens.has(e)
			draw_rect(_rect_slot(e), Color(0.2, 0.9, 0.3, 0.3) if ok or alvo_joia else Color(0.9, 0.1, 0.1, 0.35))
		elif _casa_em(_mouse).x >= 0:
			var c := _destino_mochila(_mouse)
			var t := ItensMU.tamanho(it)
			var ok := cabe(it, c, na_mao)
			var joia := ItensMU.chave(it) in ItensMU.JOIAS_ALVO and item_na_casa(_casa_em(_mouse)) not in [-1, na_mao]
			if _empilha_em(item_na_casa(_casa_em(_mouse))):
				draw_rect(_rect_slot(item_na_casa(_casa_em(_mouse))), Color(1.0, 0.8, 0.2, 0.4))
			elif joia:
				draw_rect(_rect_slot(item_na_casa(_casa_em(_mouse))), Color(0.2, 0.6, 1.0, 0.35))
			else:
				var r := Rect2(GRADE + Vector2(c) * CASA, Vector2(t) * CASA).intersection(Rect2(GRADE, Vector2(160, 160)))
				draw_rect(r, Color(0.2, 0.9, 0.3, 0.3) if ok else Color(0.9, 0.1, 0.1, 0.35))
	if _do_bau() and _casa_em(_mouse).x >= 0:
		var ib: Dictionary = bau.segurando()
		var cb := _destino_de(ib, _mouse)
		var rb := Rect2(GRADE + Vector2(cb) * CASA, Vector2(ItensMU.tamanho(ib)) * CASA).intersection(Rect2(GRADE, Vector2(160, 160)))
		draw_rect(rb, Color(0.2, 0.9, 0.3, 0.3) if cabe(ib, cb) else Color(0.9, 0.1, 0.1, 0.35))
	# zen
	draw_texture_rect(_tex.inv_zen, Rect2(11, 364, 170, 26), false)
	_texto(f, Vector2(50, 381), ItemChao._milhar(zen), 120, 10, Color(1, 0.86, 0.45), HORIZONTAL_ALIGNMENT_LEFT)
	# fechar
	var linha := 1 if Rect2(13, 391, 36, 29).has_point(_mouse) else 0
	draw_texture_rect_region(_tex.inv_sair, Rect2(13, 391, 36, 29), Rect2(0, 29 * linha, 36, 29))
	_texto(f, Vector2(52, 410), "Fechar (I)", 50, 9, Color(0.75, 0.75, 0.8), HORIZONTAL_ALIGNMENT_LEFT)
	_botao_pe(f, BOTAO_BAU, "Bau joias", false)
	_botao_pe(f, BOTAO_MERCADO, "Mercado", vendendo)
	_botao_pe(f, BOTAO_SEPARAR, "Separar", separando)
	_botao_pe(f, BOTAO_AGRUPAR, "Agrupar", false)
	if separando:
		_texto(f, Vector2(0, 196), "Clique numa pilha pra separar", L, 8, Color(1, 0.86, 0.3))
	elif vendendo:
		_texto(f, Vector2(0, 196), "Clique no item que vai pro mercado", L, 8, Color(1, 0.86, 0.3))
	# item na mao segue o mouse; dica do item embaixo do mouse
	if na_mao >= 0 and itens.has(na_mao):
		var t := Vector2(ItensMU.tamanho(itens[na_mao])) * CASA
		ItensMU.desenhar(self, itens[na_mao], Rect2(_mouse - t / 2.0, t), Color.WHITE, true)
		DicaItem.esconder(self)
	else:
		var s := slot_sob_mouse()
		if s >= 0:
			var topo := []
			if loja_npc and loja_npc.visible and not vestido(s):
				var v := DicaItem._milhar(ItensMU.preco_venda(itens[s]))
				topo.append(DicaItem._linha(DicaItem.t(63, [v]), Color8(255, 204, 26)))
			DicaItem.equipados = _equipados()
			Pets.onde = [0, s]
			DicaItem.mostrar(self, f, DicaItem.com_personal(DicaItem.linhas(itens[s], topo), ItensMU.personal_inv.has(s)), _rect_slot(s))
		else:
			DicaItem.esconder(self)


# os itens vestidos (slots 0 a 11 e brincos), pra caixa contar as pecas do set ancient
func _equipados() -> Array:
	var l := []
	for i in range(MOCHILA) + [BRINCO_DIR, BRINCO_ESQ, PET]:
		if itens.has(i):
			l.append(itens[i])
	return l


# fundo do slot de brinco no jeito do inv_colar e do inv_anel: quadro escuro, borda clara e a silhueta cinza
# (gancho, haste e a pedra em losango)
func _fundo_brinco(r: Rect2) -> void:
	if HudMu.dream():
		# a casa azul do anel (mesmo tamanho) com o brinco desenhado em cima, no tom da silhueta
		draw_texture_rect(HudMu.peca_nova("inv_brinco"), r, false)
		return
	draw_rect(r, Color8(16, 16, 16))
	draw_rect(r.grow(-1), Color8(110, 110, 110), false, 1.0)
	draw_rect(r.grow(-2), Color8(40, 40, 40), false, 1.0)
	var c := r.get_center()
	var cinza := Color8(78, 78, 78)
	draw_arc(c + Vector2(0, -7), 3.0, PI * 0.9, PI * 2.1, 10, cinza, 1.5)
	draw_line(c + Vector2(3, -7), c + Vector2(0, 0), cinza, 1.5)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -1), c + Vector2(4, 5), c + Vector2(0, 11), c + Vector2(-4, 5)]), cinza)


func _moldura(r: Rect2) -> void:
	var x0 := r.position.x - 4
	var y0 := r.position.y - 3
	var x1 := r.end.x - 9
	var y1 := r.end.y - 8
	draw_texture_rect(_tex.tab_c, Rect2(x0 + 14, y0, x1 - x0 - 14, 14), false)
	draw_texture_rect(_tex.tab_b, Rect2(x0 + 14, y1, x1 - x0 - 14, 14), false)
	draw_texture_rect(_tex.tab_e, Rect2(x0, y0 + 14, 14, y1 - y0 - 14), false)
	draw_texture_rect(_tex.tab_d, Rect2(x1, y0 + 14, 14, y1 - y0 - 14), false)
	draw_texture_rect(_tex.tab_ce, Rect2(x0, y0, 14, 14), false)
	draw_texture_rect(_tex.tab_cd, Rect2(x1, y0, 14, 14), false)
	draw_texture_rect(_tex.tab_be, Rect2(x0, y1, 14, 14), false)
	draw_texture_rect(_tex.tab_bd, Rect2(x1, y1, 14, 14), false)


func _botao_pe(f: Font, r: Rect2, t: String, ligado: bool) -> void:
	var sob := r.has_point(_mouse)
	TemaJoia.botao(self, r, TemaJoia.APERTADO if ligado else (TemaJoia.SOB if sob else TemaJoia.NORMAL), "pri" if ligado else "", 3.0)
	_texto(f, Vector2(r.position.x, r.end.y - 3), t, r.size.x, 8, Color.WHITE)


# a pilha do slot recebe o item da mao (mesma joia, cabe mais): soltar em cima junta, ate 255
func _empilha_em(alvo: int) -> bool:
	if na_mao < 0 or alvo < 0 or alvo == na_mao or not itens.has(na_mao) or not itens.has(alvo):
		return false
	var a: Dictionary = itens[na_mao]
	var b: Dictionary = itens[alvo]
	return ItensMU.joia_bau(a) and ItensMU.chave(a) == ItensMU.chave(b) and ItensMU.joia_bau(b) and int(b.durabilidade) < ItensMU.PILHA


func ligar_vender() -> void:
	vendendo = true
	separando = false
	soltar()
	aviso.emit("Mercado: clique no item da mochila que vai a venda.")
	queue_redraw()


func alternar_separar() -> void:
	vendendo = false
	separando = not separando
	soltar()
	if separando:
		aviso.emit("Separar: clique na pilha de joias.")


# so pede quando tem 2 pilhas da mesma joia com espaco pra juntar (senao avisa aqui mesmo)
func pedir_agrupar() -> void:
	vendendo = false
	separando = false
	soltar()
	var visto := {}
	for s in itens:
		if s >= MOCHILA and s < FIM and ItensMU.joia_bau(itens[s]):
			var k = ItensMU.chave(itens[s])
			visto[k] = visto.get(k, []) + [int(itens[s].durabilidade)]
	for k in visto:
		var l: Array = visto[k]
		if l.size() > 1 and l.count(ItensMU.PILHA) < l.size() - 1:
			agrupar.emit()
			return
	aviso.emit("Nada pra agrupar: as joias ja estao juntas.")


func _texto(f: Font, p: Vector2, t: String, largura: float, tam: int, cor: Color, al := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	draw_string_outline(f, p, t, al, largura, tam, 2, Color(0, 0, 0, 0.9))
	draw_string(f, p, t, al, largura, tam, cor)



# --- mouse -----------------------------------------------------------------------

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		_mouse = ev.position
		queue_redraw()
	elif ev is InputEventMouseButton and ev.pressed:
		_mouse = ev.position
		if ev.button_index == MOUSE_BUTTON_LEFT:
			_clique(ev.position)
		elif ev.button_index == MOUSE_BUTTON_RIGHT:
			var s := slot_sob_mouse()
			if na_mao >= 0 or _do_bau():
				soltar()
				if bau:
					bau.soltar_bau()
			elif ev.alt_pressed and s >= MOCHILA and s < FIM:
				vender.emit(s)
			elif ev.ctrl_pressed and s >= MOCHILA and s < FIM:
				if ItensMU.joia_bau(itens[s]):
					guardar_joia.emit(s)
				else:
					aviso.emit("Ctrl + direito guarda so joia no bau de joias.")
			elif s >= MOCHILA and s < FIM and bau and bau.visible:
				bau.guardar_da_mochila(s)
			elif s >= MOCHILA and s < FIM and colecoes and colecoes.visible:
				colecoes.colocar(s)   # Colecoes aberta: o direito poe a peca na casa do Adicionar item
			else:
				usar_ou_equipar(s)
		accept_event()
		queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and na_mao < 0:
		_mouse = Vector2(-100, -100)
		queue_redraw()


# mouse fora da janela com item na mao: o jogo segue mostrando o item
func mouse_fora(p_tela: Vector2) -> void:
	_mouse = (p_tela - position) / _esc
	queue_redraw()


func _clique(p: Vector2) -> void:
	if Rect2(13, 391, 36, 29).has_point(p) or Rect2(160, 2, 26, 22).has_point(p):
		alternar()
		return
	if BOTAO_BAU.has_point(p):
		abrir_bau_joias.emit()
		return
	if BOTAO_SEPARAR.has_point(p):
		alternar_separar()
		return
	if BOTAO_AGRUPAR.has_point(p):
		pedir_agrupar()
		return
	if BOTAO_MERCADO.has_point(p):
		abrir_mercado.emit()
		return
	if esperando >= 0:
		return
	if vendendo and na_mao < 0:
		var sv := slot_sob_mouse()
		vendendo = false
		if sv >= MOCHILA and sv < FIM:
			vender.emit(sv)
		return
	if separando and na_mao < 0:
		var sp := slot_sob_mouse()
		if sp >= MOCHILA and sp < FIM and ItensMU.joia_bau(itens[sp]) and int(itens[sp].durabilidade) > 1:
			separando = false
			separar.emit(sp)
		elif sp >= 0:
			aviso.emit("So pilha de joia com 2 ou mais separa.")
		else:
			separando = false
		return
	if _do_bau():
		# item da grade do bau na mao: solta numa casa da mochila
		var ib: Dictionary = bau.segurando()
		var d := _destino_de(ib, p)
		if _casa_em(p).x < 0:
			aviso.emit("Solte na mochila.")
		elif cabe(ib, d):
			bau.soltar_na_mochila(MOCHILA + d.y * 8 + d.x)
		else:
			aviso.emit("Nao cabe ai.")
		return
	if na_mao < 0:
		var s := slot_sob_mouse()
		if s >= 0:
			na_mao = s
		return
	var it: Dictionary = itens[na_mao]
	var joia := ItensMU.chave(it) in ItensMU.JOIAS_ALVO
	var e := _equip_em(p)
	if e >= 0:
		if e == na_mao:
			soltar()
		elif joia and itens.has(e):
			_usar_em(na_mao, e)
		elif itens.has(e):
			aviso.emit("Ja tem item %s." % _no(e))
		elif e not in ItensMU.slots(it):
			aviso.emit("%s nao vai %s." % [ItensMU.nome(it), _no(e)])
		else:
			_mandar(na_mao, e)
		return
	var c := _casa_em(p)
	if c.x < 0:
		return
	var embaixo := item_na_casa(c)
	if _empilha_em(embaixo):
		_mandar(na_mao, embaixo)
		return
	if joia and embaixo not in [-1, na_mao]:
		_usar_em(na_mao, embaixo)
		return
	var d := _destino_mochila(p)
	var para := MOCHILA + d.y * 8 + d.x
	if para == na_mao:
		soltar()
	elif cabe(it, d, na_mao):
		_mandar(na_mao, para)
	else:
		aviso.emit("Nao cabe ai.")


func _do_bau() -> bool:
	return bau != null and bau.visible and bau.na_mao >= 0


func _mandar(de: int, para: int) -> void:
	esperando = de
	na_mao = -1
	mover.emit(de, para)


func _usar_em(joia: int, alvo: int) -> void:
	na_mao = -1
	usar.emit(joia, alvo)


# botao direito: pocao e afins usa; equipamento vai pro slot dele ou volta pra mochila
func usar_ou_equipar(s: int) -> void:
	if s < 0 or esperando >= 0:
		return
	var it: Dictionary = itens[s]
	if ItensMU.chave(it) in ItensMU.JOIAS_ALVO:
		aviso.emit("Pegue a joia e solte em cima do item.")
		return
	if ItensMU.chave(it) == "13,15" and not vestido(s):
		fruta.emit(s)
		return
	if ItensMU.chave(it) == "13,29" and not vestido(s):
		armadura_caos.emit(s)
		return
	if ItensMU.consome(it):
		usar.emit(s, 0)
		return
	if vestido(s):
		var livre := lugar_livre(it)
		if livre < 0:
			aviso.emit("Mochila cheia.")
		else:
			_mandar(s, livre)
		return
	var opcoes: Array = ItensMU.slots(it)
	if opcoes.is_empty():
		return
	for e in opcoes:
		if not itens.has(int(e)):   # o JSON traz 10.0; a chave do inventario e int
			_mandar(s, int(e))
			return
	aviso.emit("Tire o que esta %s antes." % _no(int(opcoes[0])))


# "no anel", "nas luvas", "na asa"
func _no(e: int) -> String:
	return "%s %s" % [NO_SLOT.get(e, "na"), NOMES_SLOT[e]]
