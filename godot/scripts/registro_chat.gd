class_name RegistroChat
extends Control
# O registro do chat no tema Joia (pedido do Murilo, 03/11: "esta poluindo bastante, permita que o usuario possa
# redimensionar ou personalizar o que ele quer que apareca"). No lugar do RichTextLabel solto do jogo.gd:
# - cada linha tem uma categoria (CATEGORIAS); a aba Geral mostra as que o jogador marcou na engrenagem, Conversa so
#   os canais de gente e Sistema so o que vem do jogo;
# - parado, sem fundo e so com as linhas novas (somem depois de N s, a escolha); com o mouse em cima, com a caixa
#   do Enter aberta ou com a engrenagem aberta ganha o fundo de vidro, mostra tudo e a roda do mouse rola;
# - 04/11 (pedido do Murilo): a faixa que acende o chat (abas e engrenagem) fica EMBAIXO e o painel acende pra cima;
#   em cima ficava no caminho do mouse e acendia sem querer; clicar e segurar na faixa arrasta o chat (desloc, salvo;
#   Tamanho padrao volta tamanho e lugar);
# - o canto de cima a direita (o puxador) muda largura e altura; a engrenagem tem letra, fundo, tempo, limpar e o
#   tamanho padrao. Tudo fica em user://chat.cfg.
# Coordenadas na tela de 640x480 (scale = largura/640), presas no canto de baixo a esquerda, em cima da caixa do Enter.

const ARQ := "user://chat.cfg"
const CATEGORIAS := [
	["conversa", "Conversa de quem esta perto"],
	["cochicho", "Cochicho"],
	["grupo", "Grupo"],
	["guilda", "Guilda e alianca"],
	["gens", "Gens"],
	["sistema", "Sistema e avisos do servidor"],
	["ganho", "Exp, zen e itens pegos"],
	["aviso", "Dicas e erros"],
]
const ABAS := [["Geral", []], ["Conversa", ["conversa", "cochicho", "grupo", "guilda", "gens"]], ["Sistema", ["sistema", "ganho", "aviso"]]]
const LETRAS := [["P", 6], ["M", 7], ["G", 8]]
const FUNDOS := ["No mouse", "Sempre", "Nunca"]
const TEMPOS := [["10 s", 10], ["30 s", 30], ["1 min", 60], ["Nunca", 0]]
const MAXIMO := 300
const X := 6.0
const CAB := 13.0                  # altura da faixa das abas (embaixo, 04/11) e do puxador (canto de cima)
const PADRAO := Vector2(250, 104)
const MIN := Vector2(150, 40)
const MAX := Vector2(430, 300)
const CONFIG := Vector2(176, 166)

var linhas: Array = []             # {t, c, ms}
var aba := 0
var geral := {}                    # categoria -> mostra na aba Geral
var letra := 1
var fundo := 0
var tempo := 1                     # 30 s
var tam := PADRAO
var caixa_aberta := false
var config_aberta := false
var texto: RichTextLabel
var _esc := 1.0
var _mouse := Vector2(-100, -100)
var _ativo := false
var _puxando := false
var desloc := Vector2.ZERO          # quanto o jogador arrastou o chat do lugar padrao (unidades de 640)
var _arrasto := Vector2(-1, -1)     # onde apertou na faixa (local); >= 0 enquanto segura
var _arrastou := false
var _sujo := true
var _proxima_limpeza := 0


func _init() -> void:
	for c in CATEGORIAS:
		geral[c[0]] = c[0] != "ganho"   # exp e zen de cada monstro sao o grosso da poluicao: fora da Geral de saida
	texto = RichTextLabel.new()
	texto.bbcode_enabled = true
	texto.scroll_following = true
	texto.scroll_active = true
	texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texto.add_theme_font_override("bold_font", load("res://fontes/negrito.tres"))   # negrito de verdade (o falso dobrava o nome)
	texto.add_theme_constant_override("outline_size", 3)
	texto.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	texto.add_theme_constant_override("line_separation", 0)
	var vazio := StyleBoxEmpty.new()
	texto.add_theme_stylebox_override("normal", vazio)
	texto.scroll_active = false
	var barra := texto.get_v_scroll_bar()
	barra.add_theme_stylebox_override("scroll", TemaJoia.caixa(TemaJoia.FUNDO_CAMPO, TemaJoia.TRILHO, 3))
	for k in ["grabber", "grabber_highlight", "grabber_pressed"]:
		barra.add_theme_stylebox_override(k, TemaJoia.caixa(TemaJoia.OURO if k != "grabber" else TemaJoia.OURO2, Color(0, 0, 0, 0), 3))
	barra.custom_minimum_size.x = 5
	add_child(texto)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	_carregar()
	get_viewport().size_changed.connect(_ajustar)
	_ajustar()


# --- o que entra ---------------------------------------------------------------------------

func adicionar(bb: String, categoria := "sistema") -> void:
	linhas.append({"t": bb, "c": categoria, "ms": Time.get_ticks_msec()})
	if linhas.size() > MAXIMO:
		linhas.pop_front()
	_sujo = true


# compatibilidade com quem ainda chama o RichTextLabel antigo
func append_text(t: String) -> void:
	adicionar(t.trim_suffix("\n"))


func limpar() -> void:
	linhas.clear()
	_sujo = true


func mostra(categoria: String) -> bool:
	if aba == 0:
		return geral.get(categoria, true)
	return categoria in ABAS[aba][1]


# linhas que aparecem agora (parado: so as novas)
func visiveis() -> Array:
	if _ativo or TEMPOS[tempo][1] <= 0:
		return linhas.filter(func(l): return mostra(l.c))
	var corte: int = Time.get_ticks_msec() - TEMPOS[tempo][1] * 1000
	return linhas.filter(func(l): return mostra(l.c) and l.ms >= corte)


func texto_puro() -> String:
	return texto.get_parsed_text()


# --- medidas -------------------------------------------------------------------------------

# o pe do registro na tela (em unidades de 640): a barra se prende no pe da tela de verdade, entao conta de baixo
func _base() -> float:
	var alto := get_viewport_rect().size.y / _esc if is_inside_tree() else 480.0
	return alto - (480.0 - HudMu.topo_chat()) - (CaixaChat.A + 3.0 if caixa_aberta else 0.0)


func rect_texto() -> Rect2:
	return Rect2(0, 0, tam.x, tam.y)


# a faixa de baixo: parado, so ela pega o mouse
func rect_faixa() -> Rect2:
	return Rect2(0, tam.y + 2, tam.x, CAB)


func rect_aba(i: int) -> Rect2:
	return Rect2(3 + i * 40, tam.y + 3, 38, CAB - 2)


func rect_engrenagem() -> Rect2:
	return Rect2(tam.x - 14, tam.y + 3, CAB - 2, CAB - 2)


func rect_puxador() -> Rect2:
	return Rect2(tam.x - 14, 0, 14, CAB)


func rect_config() -> Rect2:
	var y := clampf(0.0, -position.y / _esc, (_base() - CONFIG.y) - position.y / _esc)
	return Rect2(tam.x + 4, y, CONFIG.x, CONFIG.y)


func _ajustar() -> void:
	if not is_inside_tree():
		return
	var v := get_viewport_rect().size
	_esc = v.x / 640.0
	scale = Vector2(_esc, _esc)
	tam = tam.clamp(MIN, Vector2(MAX.x, minf(MAX.y, _base() - CAB - 30)))
	size = Vector2(tam.x, CAB + 2 + tam.y)
	var tela := v / _esc
	desloc.x = clampf(desloc.x, -X, tela.x - X - size.x)
	desloc.y = clampf(desloc.y, size.y - _base(), tela.y - _base())
	position = (Vector2(X, _base() - size.y) + desloc) * _esc
	texto.position = rect_texto().position + Vector2(4, 3)
	texto.size = rect_texto().size - Vector2(8, 2)
	texto.add_theme_font_size_override("normal_font_size", LETRAS[letra][1])
	texto.add_theme_font_size_override("bold_font_size", LETRAS[letra][1])
	_sujo = true
	queue_redraw()


func abrir_caixa(aberta: bool) -> void:
	caixa_aberta = aberta
	_ajustar()


# --- desenho -------------------------------------------------------------------------------

func _process(_dt: float) -> void:
	if not is_visible_in_tree():
		return
	var m := get_local_mouse_position()
	var dentro := Rect2(Vector2.ZERO, size).has_point(m) or (config_aberta and rect_config().has_point(m))
	var ativo := caixa_aberta or config_aberta or _puxando or _arrasto.x >= 0.0 or (dentro and _passou_cabecalho)
	if not dentro and not _puxando:
		_passou_cabecalho = false
	if ativo != _ativo:
		_ativo = ativo
		texto.mouse_filter = Control.MOUSE_FILTER_PASS if ativo else Control.MOUSE_FILTER_IGNORE
		texto.scroll_active = ativo   # parado: sem barra de rolar (so as linhas novas, sempre no fim)
		_sujo = true
		queue_redraw()
	if not ativo and Time.get_ticks_msec() >= _proxima_limpeza:
		_proxima_limpeza = Time.get_ticks_msec() + 1000
		_sujo = true
	if _sujo:
		_sujo = false
		_montar()


var _passou_cabecalho := false
var _ultimo := ""


func _montar() -> void:
	var t := "\n".join(visiveis().map(func(l): return l.t))
	if t == _ultimo:
		return
	_ultimo = t
	texto.clear()
	texto.append_text(t)


func _draw() -> void:
	var f := get_theme_default_font()
	var com_fundo := fundo == 1 or (_ativo and (fundo == 0 or config_aberta or _puxando or _arrasto.x >= 0.0))
	if com_fundo:
		draw_style_box(TemaJoia.painel(8.0) if _ativo else TemaJoia.caixa(Color(0.06, 0.06, 0.07, 0.55), Color(0, 0, 0, 0), 8.0),
			Rect2(Vector2.ZERO, size))
	# faixa de baixo: forte quando ativo, so um fio quando parado (o ponto onde por o mouse)
	var alfa := 1.0 if _ativo else 0.35
	for i in ABAS.size():
		var r := rect_aba(i)
		var sob := r.has_point(_mouse) and _ativo
		if _ativo and (i == aba or sob):
			TemaJoia.botao(self, r, TemaJoia.SOB if sob else TemaJoia.NORMAL, "", r.size.y / 2.0)
		var cor := TemaJoia.OURO3 if i == aba else TemaJoia.APAGADO
		draw_string(f, Vector2(r.position.x, r.position.y + 8.2), ABAS[i][0], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 7,
			Color(cor, alfa))
	if _ativo:
		var g := rect_engrenagem()
		TemaJoia.botao(self, g, TemaJoia.SOB if g.has_point(_mouse) or config_aberta else TemaJoia.NORMAL, "", g.size.y / 2.0)
		_engrenagem(g.get_center(), 3.0, TemaJoia.OURO if not config_aberta else Color.WHITE)
		# puxador: tres riscos na diagonal
		var p := rect_puxador()
		for k in 3:
			var d := 3.0 + k * 3.0
			draw_line(Vector2(p.end.x - d, p.position.y + 2), Vector2(p.end.x - 2, p.position.y + d), Color(TemaJoia.OURO, 0.8), 1.0, true)
		TemaJoia.friso(self, Vector2(6, tam.y + 1.5), Vector2(tam.x - 6, tam.y + 1.5), 0.6)
	if config_aberta:
		_desenhar_config(f)


func _engrenagem(c: Vector2, r: float, cor: Color) -> void:
	draw_arc(c, r * 0.55, 0, TAU, 16, cor, 1.0, true)
	for k in 8:
		var a := k * TAU / 8.0
		draw_line(c + Vector2(cos(a), sin(a)) * r * 0.8, c + Vector2(cos(a), sin(a)) * r * 1.25, cor, 1.0, true)


# --- engrenagem ----------------------------------------------------------------------------

# cada item da engrenagem: [nome, Rect2 relativo a rect_config]
func itens_config() -> Array:
	var l := []
	var y := 18.0
	for c in CATEGORIAS:
		l.append(["cat:" + c[0], Rect2(8, y, CONFIG.x - 16, 10)])
		y += 11
	y += 4
	for i in LETRAS.size():
		l.append(["letra:%d" % i, Rect2(56 + i * 22, y, 20, 11)])
	y += 14
	for i in FUNDOS.size():
		l.append(["fundo:%d" % i, Rect2(40 + i * 44, y, 42, 11)])
	y += 14
	for i in TEMPOS.size():
		l.append(["tempo:%d" % i, Rect2(40 + i * 33, y, 31, 11)])
	y += 17
	l.append(["padrao", Rect2(8, y, 78, 13)])
	l.append(["limpar", Rect2(90, y, 78, 13)])
	return l


func _desenhar_config(f: Font) -> void:
	var c := rect_config()
	draw_style_box(TemaJoia.painel(8.0), c)
	draw_string(f, c.position + Vector2(0, 10), "O que aparece na aba Geral", HORIZONTAL_ALIGNMENT_CENTER, c.size.x, 7, TemaJoia.OURO)
	var m := _mouse - c.position
	var rot_y := {}
	for it in itens_config():
		var n: String = it[0]
		var r: Rect2 = it[1]
		var sob := r.has_point(m)
		var q := Rect2(c.position + r.position, r.size)
		if n.begins_with("cat:"):
			var k := n.substr(4)
			TemaJoia.marcar(self, Rect2(q.position + Vector2(0, 1), Vector2(8, 8)), geral[k])
			var nome: String = CATEGORIAS.filter(func(x): return x[0] == k)[0][1]
			draw_string(f, q.position + Vector2(12, 8), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 7,
				Color.WHITE if sob else TemaJoia.TEXTO)
			continue
		var partes := n.split(":")
		var marcado := false
		var legenda := ""
		match partes[0]:
			"letra":
				marcado = int(partes[1]) == letra
				legenda = LETRAS[int(partes[1])][0]
				rot_y["Letra"] = q.position.y
			"fundo":
				marcado = int(partes[1]) == fundo
				legenda = FUNDOS[int(partes[1])]
				rot_y["Fundo"] = q.position.y
			"tempo":
				marcado = int(partes[1]) == tempo
				legenda = TEMPOS[int(partes[1])][0]
				rot_y["Some em"] = q.position.y
			"padrao":
				legenda = "Tamanho padrao"
			"limpar":
				legenda = "Limpar o chat"
		var e := TemaJoia.SOB if sob else TemaJoia.NORMAL
		TemaJoia.botao(self, q, e, "pri" if marcado else "", q.size.y / 2.0)
		draw_string(f, q.position + Vector2(0, q.size.y - 3), legenda, HORIZONTAL_ALIGNMENT_CENTER, q.size.x, 6.5 if q.size.x > 25 else 7,
			TemaJoia.cores(e, "pri" if marcado else "")[2])
	for k in rot_y:
		draw_string(f, Vector2(c.position.x + 8, rot_y[k] + 8.5), k, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, TemaJoia.APAGADO)


func _apertou_config(n: String) -> void:
	var p := n.split(":")
	match p[0]:
		"cat":
			geral[p[1]] = not geral[p[1]]
		"letra":
			letra = int(p[1])
		"fundo":
			fundo = int(p[1])
		"tempo":
			tempo = int(p[1])
		"padrao":
			tam = PADRAO
			desloc = Vector2.ZERO
		"limpar":
			limpar()
	print("TESTE chat config %s" % n)
	_salvar()
	_ajustar()


# --- mouse ---------------------------------------------------------------------------------

func _has_point(p: Vector2) -> bool:
	if config_aberta and rect_config().has_point(p):
		return true
	if _ativo:
		return Rect2(Vector2.ZERO, size).has_point(p)
	return rect_faixa().has_point(p)   # parado: so a faixa de baixo pega o mouse (o resto clica no mundo)


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		_mouse = ev.position
		if rect_faixa().has_point(ev.position):
			_passou_cabecalho = true
		if _arrasto.x >= 0.0:
			if not _arrastou and ev.position.distance_to(_arrasto) > 3.0:
				_arrastou = true
			if _arrastou:
				desloc += ev.position - _arrasto
				_ajustar()
		if _puxando:
			var base := _base() + desloc.y - CAB - 2
			tam = Vector2(ev.position.x + 7, base - (position.y / _esc + ev.position.y)).clamp(MIN, MAX)
			_ajustar()
		queue_redraw()
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if not ev.pressed:
			if _arrasto.x >= 0.0:
				_arrasto = Vector2(-1, -1)
				if _arrastou:
					_salvar()
					print("TESTE chat lugar %d %d" % [desloc.x, desloc.y])
			if _puxando:
				_puxando = false
				_salvar()
				print("TESTE chat tamanho %d %d" % [tam.x, tam.y])
			accept_event()
			return
		if config_aberta and rect_config().has_point(ev.position):
			var m: Vector2 = ev.position - rect_config().position
			for it in itens_config():
				if it[1].has_point(m):
					_apertou_config(it[0])
			accept_event()
			return
		if _ativo and rect_puxador().has_point(ev.position):
			_puxando = true
		elif _ativo and rect_engrenagem().has_point(ev.position):
			config_aberta = not config_aberta
		else:
			for i in ABAS.size():
				if rect_aba(i).has_point(ev.position):
					aba = i
					_passou_cabecalho = true
					_sujo = true
					print("TESTE chat aba %s" % ABAS[i][0])
			# segurar na faixa arrasta o chat (soltar sem mexer e so o clique da aba)
			if rect_faixa().has_point(ev.position):
				_arrasto = ev.position
				_arrastou = false
				_passou_cabecalho = true
		queue_redraw()
		accept_event()


func fechar_config() -> void:
	config_aberta = false
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_mouse = Vector2(-100, -100)
		queue_redraw()


# --- user://chat.cfg -----------------------------------------------------------------------

func _salvar() -> void:
	var c := ConfigFile.new()
	c.set_value("chat", "geral", geral)
	c.set_value("chat", "letra", letra)
	c.set_value("chat", "fundo", fundo)
	c.set_value("chat", "tempo", tempo)
	c.set_value("chat", "tam", tam)
	c.set_value("chat", "desloc", desloc)
	c.set_value("chat", "aba", aba)
	c.save(ARQ)


func _carregar() -> void:
	var c := ConfigFile.new()
	if c.load(ARQ) != OK:
		return
	var g: Dictionary = c.get_value("chat", "geral", {})
	for k in g:
		if geral.has(k):
			geral[k] = g[k]
	letra = clampi(c.get_value("chat", "letra", letra), 0, LETRAS.size() - 1)
	fundo = clampi(c.get_value("chat", "fundo", fundo), 0, FUNDOS.size() - 1)
	tempo = clampi(c.get_value("chat", "tempo", tempo), 0, TEMPOS.size() - 1)
	aba = clampi(c.get_value("chat", "aba", aba), 0, ABAS.size() - 1)
	tam = c.get_value("chat", "tam", tam)
	desloc = c.get_value("chat", "desloc", desloc)
