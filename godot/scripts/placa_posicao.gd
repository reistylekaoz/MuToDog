class_name PlacaPosicao
extends Control
# A placa do canto de cima do cliente (CNewUIHeroPositionInfo): Minimap_positionA de 22x25 em 0,0, a B esticada
# na largura WidenX (80 + 20% = 96, UV 0.1 a 22.4/32) e a C de 73x20 do MacroUI depois dela. O texto
# "Mapa (x , y)" branco em 10,5, centrado em WidenX + 20. Os botoes do MU Helper (MacroUI_Setup e Start/Stop,
# 18x13) em WidenX + 41 e WidenX + 59. Depois deles o botao de ajuda (F1) que abre os comandos do jogo.
# HUD dream (06/11, o jeito do MuDream): em cima a esquerda a faixa "Menu (F10)" e o canal; em cima a direita o mapa
# com a posicao e a hora do servidor (Brasilia), em dourado. Os botoes do helper vao pra barra de baixo.

signal ajuda
signal menu

const MENU_D := Rect2(3, 2, 54, 8)
const CANAL_D := Rect2(60, 2, 46, 8)
const DOURADO := Color8(255, 200, 70)

const WIDEN := 96.0
const AJUDA := Rect2(WIDEN + 22 + 73 + 2, 2, 16, 16)

var texto := "":
	set(t):
		if t != texto:
			texto = t
			queue_redraw()
var canal := 1:
	set(c):
		canal = c
		queue_redraw()
var _tex := {}
var _sobre := false
var _seg := -1
var _sans: FontVariation


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	for n in ["pos_a", "pos_b", "pos_c"]:
		_tex[n] = load("res://dados/hud/%s.png" % n)
	JanelaMU.carregar()
	get_viewport().size_changed.connect(_ajustar)
	_ajustar()


func _ajustar() -> void:
	var v := get_viewport_rect().size
	scale = Vector2.ONE * v.x / 640.0
	position = Vector2.ZERO
	size = Vector2(640, 25) if HudMu.dream() else Vector2(AJUDA.end.x + 2, 25)
	for c in get_children():
		if c is TextureButton:
			c.visible = not HudMu.dream()


# so o botao de ajuda (ou a faixa do menu, no dream) pega o clique; o resto da placa deixa passar pro jogo
func _has_point(p: Vector2) -> bool:
	if HudMu.dream():
		return MENU_D.has_point(p)
	return AJUDA.has_point(p)


# hora do servidor: o OpenMU daqui roda no horario de Brasilia (UTC-3)
static func hora_servidor() -> String:
	var t := Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_system()) - 3 * 3600)
	return "%02d:%02d:%02d" % [t.hour, t.minute, t.second]


func _process(_d: float) -> void:
	if HudMu.dream():
		var s: int = Time.get_time_dict_from_system().second
		if s != _seg:
			_seg = s
			queue_redraw()


func botao(b: TextureButton, x: float) -> void:
	b.custom_minimum_size = Vector2(18, 13)
	b.size = Vector2(18, 13)
	b.position = Vector2(WIDEN + x, 0)
	b.visible = not HudMu.dream()
	add_child(b)


func _faixa(r: Rect2, sobre: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.04, 0.07, 0.72)
	sb.border_color = Color(DOURADO, 0.75) if sobre else Color8(70, 74, 92, 220)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(1)
	draw_style_box(sb, r)


func _texto(f: Font, p: Vector2, s: String, tam: float, cor: Color, alinha := HORIZONTAL_ALIGNMENT_LEFT, larg := -1.0) -> void:
	# desenha no tamanho da tela (escala 1) pra nao borrar
	var k := scale.x
	draw_set_transform(p, 0.0, Vector2(1.0 / k, 1.0 / k))
	var t := maxi(roundi(tam * k), 1)
	var l := larg * k if larg > 0.0 else -1.0
	# sombra cheia embaixo do contorno: com o mapa claro (VisualDream) so o contorno nao segurava a leitura
	draw_string_outline(f, Vector2(1.5, 1.5), s, alinha, l, t, maxi(roundi(1.6 * k), 1), Color(0, 0, 0, 0.75))
	draw_string(f, Vector2(1.5, 1.5), s, alinha, l, t, Color(0, 0, 0, 0.9))
	draw_string_outline(f, Vector2.ZERO, s, alinha, l, t, maxi(roundi(1.6 * k), 1), Color(0, 0, 0, 0.9))
	draw_string(f, Vector2.ZERO, s, alinha, l, t, cor)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw() -> void:
	if HudMu.dream():
		var f := get_theme_default_font()
		_faixa(MENU_D, _sobre)
		for k in 3:
			draw_rect(Rect2(MENU_D.position + Vector2(2.5, 1.9 + k * 1.6), Vector2(4.5, 0.8)), Color8(200, 200, 210))
		_texto(f, MENU_D.position + Vector2(9.5, 6.1), "Menu (F10)", 5.2, DOURADO if not _sobre else Color8(255, 236, 190))
		_faixa(CANAL_D, false)
		_texto(f, CANAL_D.position + Vector2(0, 6.1), "Canal %d" % canal, 5.2, DOURADO, HORIZONTAL_ALIGNMENT_CENTER, CANAL_D.size.x)
		if _sans == null:
			_sans = FontVariation.new()
			_sans.base_font = f
			_sans.variation_embolden = 0.7
		_texto(_sans, Vector2(0, 7.6), texto, 5.6, DOURADO, HORIZONTAL_ALIGNMENT_RIGHT, 637.0)
		_texto(_sans, Vector2(0, 15.2), "Hora do servidor: " + hora_servidor(), 5.6, DOURADO, HORIZONTAL_ALIGNMENT_RIGHT, 637.0)
		return
	draw_texture_rect(_tex.pos_a, Rect2(0, 0, 22, 25), false)
	draw_texture_rect_region(_tex.pos_b, Rect2(22, 0, WIDEN, 25), Rect2(0.1, 0, 22.3, 25))
	draw_texture_rect(_tex.pos_c, Rect2(22 + WIDEN, 0, 73, 20), false)
	var f := get_theme_default_font()
	draw_string(f, Vector2(10, 5 + 9), texto, HORIZONTAL_ALIGNMENT_CENTER, WIDEN + 20, 9, Color(1, 1, 1))
	draw_texture_rect(JanelaMU.tex.win_button, AJUDA, false, Color(1.25, 1.25, 1.25) if _sobre else Color(1, 1, 1))
	draw_string(f, Vector2(AJUDA.position.x, AJUDA.position.y + 12), "?", HORIZONTAL_ALIGNMENT_CENTER, AJUDA.size.x,
		11, Color8(255, 255, 255) if _sobre else JanelaMU.TEXTO)


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		var s: bool = (MENU_D if HudMu.dream() else AJUDA).has_point(ev.position)
		if s != _sobre:
			_sobre = s
			queue_redraw()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if HudMu.dream():
			menu.emit()
		else:
			ajuda.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _sobre:
		_sobre = false
		queue_redraw()
