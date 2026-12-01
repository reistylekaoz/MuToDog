class_name Guarda
extends Loja
# Bau (CNewUIStorageInventory) e Maquina do Caos (CNewUIMixInventory) do S6, no lugar da
# loja, colados a esquerda do inventario. Bau: grade 8 x 15 e o zen guardado, com campo e
# botoes pra guardar e tirar. Maquina do Caos: grade 8 x 4 e o botao Combinar (o OpenMU
# acha a receita pelos itens). Item da mochila na mao solto na grade guarda. Na grade, o
# botao esquerdo segura o item (solta em outra casa da grade ou na mochila) e o direito
# manda direto pra mochila; na mochila, o direito manda pra grade (inventario.gd).

signal guardar(de_inv: int, para: int)
signal retirar(slot: int)
signal retirar_em(slot: int, para: int)   # da grade pra uma casa escolhida da mochila
signal mover_grade(de: int, para: int)    # de uma casa da grade pra outra
signal zen_guardar(valor: int)
signal zen_tirar(valor: int)
signal combinar
signal cadeado             # botao da senha do bau

var modo := "bau"          # "bau" ou "caos"
var zen_bau := 0
var aviso := ""            # resultado da ultima mistura
var esperando := -1        # slot da grade que mandei mover
var na_mao := -1           # slot da grade com o item no mouse (botao esquerdo)
var trancado := false      # bau com senha e ainda trancado (C1 83 estado 1)
var tem_senha := false
const CADEADO := Rect2(87, 391, 36, 29)
var _campo: LineEdit


func _ready() -> void:
	super._ready()
	_tex.bau_cadeado = HudMu.peca(Inventario.PASTA + "bau_cadeado.png")
	_tex.bau_cadeado2 = HudMu.peca(Inventario.PASTA + "bau_cadeado2.png")
	_campo = LineEdit.new()
	_campo.placeholder_text = "quanto"
	_campo.position = Vector2(22, 352)
	_campo.size = Vector2(70, 16)
	_campo.add_theme_font_size_override("font_size", 9)
	_campo.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	# caixa baixinha (o tema padrao deixa o campo com o dobro da altura e cobre a ajuda)
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = Color(0.08, 0.06, 0.04, 0.95)
	caixa.border_color = Color(0.6, 0.5, 0.3)
	caixa.set_border_width_all(1)
	caixa.set_content_margin_all(2)
	caixa.content_margin_left = 4
	for k in ["normal", "focus", "read_only"]:
		_campo.add_theme_stylebox_override(k, caixa)
	_campo.custom_minimum_size = Vector2(70, 16)
	add_child(_campo)
	_campo.set_deferred("size", Vector2(70, 16))


func linhas() -> int:
	return 15 if modo == "bau" else 4


func abrir_guarda(m: String, nome_npc: String, lista: Dictionary) -> void:
	modo = m
	aviso = ""
	esperando = -1
	na_mao = -1
	_campo.visible = modo == "bau"
	_campo.text = ""
	abrir(nome_npc, lista)


func entrou(slot: int, it: Dictionary) -> void:
	if esperando >= 0 and esperando != slot:
		itens.erase(esperando)
	esperando = -1
	itens[slot] = it
	queue_redraw()


func saiu(slot: int) -> void:
	itens.erase(slot)
	esperando = -1
	if na_mao == slot:
		na_mao = -1
	queue_redraw()


func soltar_bau() -> void:
	na_mao = -1
	queue_redraw()


func segurando() -> Dictionary:
	return itens[na_mao] if na_mao >= 0 and itens.has(na_mao) else {}


# item da grade na mao solto numa casa da mochila (inventario.gd chama)
func soltar_na_mochila(para: int) -> void:
	var de := na_mao
	na_mao = -1
	esperando = de
	retirar_em.emit(de, para)


# botao direito num item da mochila com a grade aberta: vai pra primeira casa livre
func guardar_da_mochila(s: int) -> void:
	if esperando >= 0 or inv.esperando >= 0 or not inv.itens.has(s):
		return
	var para := lugar_livre(inv.itens[s])
	if para < 0:
		inv.aviso.emit("%s cheio." % ("Bau" if modo == "bau" else "Maquina"))
		return
	inv.esperando = s
	guardar.emit(s, para)


# botao direito num item da grade: vai pra primeira casa livre da mochila
func _mandar_pra_mochila(s: int) -> void:
	if s < 0 or esperando >= 0 or (inv and inv.esperando >= 0):
		return
	if modo == "bau" and trancado:
		cadeado.emit()   # trancado: o servidor nao deixa tirar; abre o teclado pra destrancar
		return
	esperando = s
	retirar.emit(s)


func _process(_d: float) -> void:
	if na_mao >= 0:
		queue_redraw()   # o item na mao segue o mouse tambem em cima da mochila


# --- grade ----------------------------------------------------------------------

func _ocupado(ignorar: int) -> Array:
	var o := []
	o.resize(COLUNAS * linhas())
	o.fill(false)
	for s in itens:
		if s == ignorar:
			continue
		var c := casa(s)
		var t := ItensMU.tamanho(itens[s])
		for y in t.y:
			for x in t.x:
				if c.x + x < COLUNAS and c.y + y < linhas():
					o[(c.y + y) * COLUNAS + c.x + x] = true
	return o


func cabe(it: Dictionary, c: Vector2i, ignorar := -1) -> bool:
	var t := ItensMU.tamanho(it)
	if c.x < 0 or c.y < 0 or c.x + t.x > COLUNAS or c.y + t.y > linhas():
		return false
	var o := _ocupado(ignorar)
	for y in t.y:
		for x in t.x:
			if o[(c.y + y) * COLUNAS + c.x + x]:
				return false
	return true


func lugar_livre(it: Dictionary) -> int:
	for y in linhas():
		for x in COLUNAS:
			if cabe(it, Vector2i(x, y)):
				return y * COLUNAS + x
	return -1


func _destino(it: Dictionary) -> Vector2i:
	var t := ItensMU.tamanho(it)
	var q := (_mouse - GRADE - Vector2(t - Vector2i.ONE) * CASA / 2.0) / CASA
	return Vector2i(floori(q.x), floori(q.y))


# --- botoes (na barra de baixo da janela) -----------------------------------------

func _botoes() -> Dictionary:
	if modo == "bau":
		return {"guardar": Rect2(96, 350, 44, 20), "tirar": Rect2(142, 350, 30, 20)}
	return {"combinar": Rect2(55, 340, 80, 24)}


func _botao(r: Rect2, t: String, f: Font) -> void:
	var sob := r.has_point(_mouse)
	draw_rect(r, Color(0.35, 0.25, 0.1, 0.95) if sob else Color(0.2, 0.15, 0.08, 0.95))
	draw_rect(r, Color(0.8, 0.65, 0.3), false, 1.0)
	_texto(f, r.position + Vector2(0, r.size.y / 2 + 3), t, r.size.x, 9, Color(1, 0.9, 0.6))


func _draw() -> void:
	draw_texture_rect(_tex.inv_fundo, Rect2(0, 0, L, A), false)
	draw_texture_rect(_tex.inv_topo, Rect2(0, 0, 190, 64), false)
	draw_texture_rect(_tex.inv_esq, Rect2(0, 64, 21, 320), false)
	draw_texture_rect(_tex.inv_dir, Rect2(L - 21, 64, 21, 320), false)
	draw_texture_rect(_tex.inv_baixo, Rect2(0, A - 45, 190, 45), false)
	var f := get_theme_default_font()
	_texto(f, Vector2(0, 16), "Bau" if modo == "bau" else "Maquina do Caos", L, 11, Color(1, 0.9, 0.7))
	_texto(f, Vector2(0, 34), npc, L, 9, Color(0.85, 0.85, 0.9))
	var n := linhas()
	for y in n:
		for x in COLUNAS:
			draw_texture_rect(_tex.inv_casa, Rect2(GRADE + Vector2(x, y) * CASA, Vector2(21, 21)), false)
	_moldura(Rect2(GRADE, Vector2(COLUNAS, n) * CASA))
	var sob := slot_sob_mouse()
	for s in itens:
		var r := _rect(s)
		var cor := Color(0.45, 0.35, 0.15, 0.45) if s == sob else Color(0.25, 0.2, 0.45, 0.35)
		if s == esperando or s == na_mao:
			cor = Color(0.5, 0.5, 0.5, 0.3)
		draw_rect(r.grow(-1), cor)
		ItensMU.desenhar(self, itens[s], r.grow(-1), Color(1, 1, 1, 0.4) if s == na_mao else Color.WHITE)
		if modo == "bau" and ItensMU.personal_bau.has(s):
			ItensMU.cadeado(self, r.grow(-1))
		if itens[s].grupo == 14 and itens[s].durabilidade > 1:
			_texto(f, r.position + Vector2(0, r.size.y - 2), str(itens[s].durabilidade), r.size.x - 2, 7, Color(1, 0.95, 0.6), HORIZONTAL_ALIGNMENT_RIGHT)
	var da_mochila := inv != null and inv.na_mao >= 0 and inv.itens.has(inv.na_mao)
	var meu := segurando()
	if (da_mochila or not meu.is_empty()) and Rect2(GRADE, Vector2(COLUNAS, n) * CASA).has_point(_mouse):
		var it: Dictionary = inv.itens[inv.na_mao] if da_mochila else meu
		var d := _destino(it)
		var ok := cabe(it, d, na_mao)
		draw_rect(Rect2(GRADE + Vector2(d) * CASA, Vector2(ItensMU.tamanho(it)) * CASA), Color(0.2, 0.8, 0.3, 0.3) if ok else Color(0.9, 0.2, 0.2, 0.3))
	var y0 := 375.0
	if modo == "bau":
		_texto(f, Vector2(22, 345), "Zen no bau: %s" % ItemChao._milhar(zen_bau), 150, 9, Color(1, 0.86, 0.45), HORIZONTAL_ALIGNMENT_LEFT)
	else:
		_texto(f, Vector2(0, GRADE.y + n * CASA + 22), "Ponha os itens da receita e clique Combinar.", L, 8, Color(0.85, 0.85, 0.9))
		_texto(f, Vector2(0, GRADE.y + n * CASA + 36), "Ex.: item +9 com Bless, Soul e Chaos vira +10.", L, 8, Color(0.7, 0.7, 0.75))
		if aviso != "":
			_texto(f, Vector2(0, 325), aviso, L, 9, Color(0.6, 1, 0.6) if aviso.begins_with("Deu certo") else Color(1, 0.6, 0.4))
	for k in _botoes():
		_botao(_botoes()[k], {"guardar": "Guardar", "tirar": "Tirar", "combinar": "Combinar"}[k], f)
	var ajuda := "Solte aqui pra guardar" if da_mochila else ("Solte na grade ou na mochila" if not meu.is_empty()
		else "Direito: vai pra mochila · Esquerdo: segura")
	_texto(f, Vector2(0, y0), ajuda, L, 9, Color(1, 0.86, 0.45))
	var linha := 1 if Rect2(13, 391, 36, 29).has_point(_mouse) else 0
	draw_texture_rect_region(_tex.inv_sair, Rect2(13, 391, 36, 29), Rect2(0, 29 * linha, 36, 29))
	if modo == "bau":
		# cadeado fechado com o bau trancado, aberto sem senha ou destrancado (newui_Bt_lock e lock02)
		var em_cima := CADEADO.has_point(_mouse)
		draw_texture_rect_region(_tex.bau_cadeado if trancado else _tex.bau_cadeado2, CADEADO,
			Rect2(0, 29 if em_cima else 0, 36, 29))
		_texto(f, Vector2(126, 404), "Trancado" if trancado else ("Com senha" if tem_senha else "Sem senha"), 60, 8,
			Color(1, 0.6, 0.4) if trancado else Color(0.75, 0.75, 0.8), HORIZONTAL_ALIGNMENT_LEFT)
		_texto(f, Vector2(126, 414), "Esc fecha", 60, 8, Color(0.6, 0.6, 0.65), HORIZONTAL_ALIGNMENT_LEFT)
		if em_cima:
			DicaItem.mostrar(self, f, [{"t": DicaItem.t(242), "cor": DicaItem.BRANCO}], CADEADO)
			return
	else:
		_texto(f, Vector2(52, 410), "Fechar (Esc)", 120, 9, Color(0.75, 0.75, 0.8), HORIZONTAL_ALIGNMENT_LEFT)
	if not meu.is_empty():
		# por ultimo, por cima da janela e da mochila do lado
		var t := Vector2(ItensMU.tamanho(meu)) * CASA
		ItensMU.desenhar(self, meu, Rect2(get_local_mouse_position() - t / 2.0, t), Color.WHITE, true)
		DicaItem.esconder(self)
	elif sob >= 0 and not da_mochila:
		Pets.onde = [1, sob]
		DicaItem.mostrar(self, f, DicaItem.com_personal(DicaItem.linhas(itens[sob]), modo == "bau" and ItensMU.personal_bau.has(sob)), _rect(sob))
	else:
		DicaItem.esconder(self)



func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		_mouse = ev.position
		if inv and inv.na_mao >= 0:
			inv.mouse_fora(get_global_transform() * ev.position)
		queue_redraw()
	elif ev is InputEventMouseButton and ev.pressed:
		_mouse = ev.position
		if ev.button_index == MOUSE_BUTTON_LEFT:
			_clique()
		elif ev.button_index == MOUSE_BUTTON_RIGHT:
			if na_mao >= 0 or (inv and inv.na_mao >= 0):
				soltar_bau()
				if inv:
					inv.soltar()
			else:
				_mandar_pra_mochila(slot_sob_mouse())
		accept_event()
		queue_redraw()


func _valor() -> int:
	var t := _campo.text.strip_edges().replace(".", "")
	return int(t) if t.is_valid_int() else 0


func _clique() -> void:
	if Rect2(13, 391, 36, 29).has_point(_mouse) or Rect2(160, 2, 26, 22).has_point(_mouse):
		fechar.emit()
		return
	if modo == "bau" and CADEADO.has_point(_mouse):
		cadeado.emit()
		return
	var b := _botoes()
	for k in b:
		if b[k].has_point(_mouse):
			match k:
				"guardar": zen_guardar.emit(_valor())
				"tirar": zen_tirar.emit(_valor())
				"combinar":
					aviso = "Combinando..."
					combinar.emit()
			return
	if esperando >= 0 or (inv and inv.esperando >= 0):
		return
	if inv and inv.na_mao >= 0 and inv.itens.has(inv.na_mao):
		var it: Dictionary = inv.itens[inv.na_mao]
		var d := _destino(it)
		if not cabe(it, d):
			return
		var de := inv.na_mao
		inv.esperando = de
		inv.soltar()
		guardar.emit(de, d.y * COLUNAS + d.x)
		return
	if na_mao >= 0 and itens.has(na_mao):
		if not Rect2(GRADE, Vector2(COLUNAS, linhas()) * CASA).has_point(_mouse):
			return
		var d2 := _destino(itens[na_mao])
		var para := d2.y * COLUNAS + d2.x
		if para == na_mao:
			soltar_bau()
		elif cabe(itens[na_mao], d2, na_mao):
			esperando = na_mao
			na_mao = -1
			mover_grade.emit(esperando, para)
		return
	var s := slot_sob_mouse()
	if s >= 0 and modo == "bau" and trancado:
		cadeado.emit()   # trancado: o servidor nao deixa tirar; abre o teclado pra destrancar
		return
	if s >= 0:
		na_mao = s
