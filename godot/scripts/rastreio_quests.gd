class_name RastreioQuests
extends JanelaMU
# As missoes ativas no canto direito da tela (11/11/2026, o "Show quests in this map" da MuDream): o nome de cada
# main quest e a barra do monstro (x / total). Verde quando ja pode entregar no Zoak. Clique abre a janela (T).
# 12/11 (print do Murilo: "as missoes ficaram no meio da tela, permita que o usuario consiga arrastar"): presa na borda
# direita de verdade (a tela larga passa de 640), clicar e segurar arrasta, o lugar fica em user://hud.cfg (desloc a
# partir do canto padrao) e o botao direito volta pro canto.

signal abrir

const LARG := 128.0
const ARQ := "user://hud.cfg"
var janela: JanelaQuestsMain
var desloc := Vector2.ZERO       # quanto o jogador arrastou, a partir do canto padrao
var _inicio := Vector2.ZERO      # mouse e desloc quando apertou
var _desloc0 := Vector2.ZERO
var _segurando := false
var _moveu := false


func _init() -> void:
	super("", LARG, 20)
	com_titulo = false
	mouse_filter = Control.MOUSE_FILTER_PASS
	var c := ConfigFile.new()
	if c.load(ARQ) == OK:
		desloc = c.get_value("missoes", "desloc", desloc)


func _ajustar() -> void:
	if not is_inside_tree():
		return
	var v := get_viewport_rect().size
	_esc = minf(v.x / 640.0, v.y / 480.0)
	var w := v.x / _esc
	var h := v.y / _esc
	var p := (Vector2(w - LARG - 4, 118) + desloc).clamp(Vector2.ZERO, Vector2(maxf(0, w - LARG), maxf(0, h - A)))
	desloc = p - Vector2(w - LARG - 4, 118)
	pos = p
	scale = Vector2(_esc, _esc)
	size = Vector2(L, A)
	position = pos * _esc
	queue_redraw()


func atualizar() -> void:
	var n := janela.ativas().size() if janela else 0
	visible = n > 0
	A = 14 + n * 28
	_ajustar()
	queue_redraw()


func _draw() -> void:
	if janela == null:
		return
	var y := 0.0
	texto(Vector2(2, y), "Missoes (T)", TemaJoia.APAGADO.lightened(0.3), false, LARG - 4, HORIZONTAL_ALIGNMENT_RIGHT, 8)
	y += 12
	for id in janela.ativas():
		var e: Dictionary = janela.estado[id]
		var q := janela.quest(id, e.ativa)
		var pronto: bool = e.mortes >= q.quantidade
		var faixa := Rect2(0, y, LARG, 12)
		draw_rect(faixa, Color(0, 0, 0, 0.55))
		draw_rect(Rect2(0, y, 3, 12), JanelaQuestsMain.COR_NOME if pronto else JanelaQuestsMain.COR_MAIN)
		texto(Vector2(6, y + 1), q.nome, JanelaQuestsMain.COR_NOME if pronto else JanelaQuestsMain.COR_MAIN, false, LARG - 8, HORIZONTAL_ALIGNMENT_LEFT, 8)
		var b := Rect2(0, y + 13, LARG, 12)
		draw_rect(b, Color(0, 0, 0, 0.45))
		draw_rect(Rect2(b.position, Vector2(b.size.x * clampf(float(e.mortes) / maxf(1, q.quantidade), 0, 1), b.size.y)), Color(TemaJoia.OURO, 0.35))
		texto(Vector2(5, y + 14), "Entregar no Zoak" if pronto else q.monstro, TemaJoia.TEXTO, false, LARG / 2 + 10, HORIZONTAL_ALIGNMENT_LEFT, 8)
		texto(Vector2(0, y + 14), "%s/%s" % [JanelaQuestsMain._mil(e.mortes), JanelaQuestsMain._mil(q.quantidade)], TemaJoia.TEXTO, false,
			LARG - 4, HORIZONTAL_ALIGNMENT_RIGHT, 8)
		y += 28


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_segurando = true
			_moveu = false
			_inicio = ev.global_position
			_desloc0 = desloc
		elif _segurando:
			_segurando = false
			if _moveu:
				_salvar()
			else:
				abrir.emit()
		accept_event()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
		desloc = Vector2.ZERO
		_ajustar()
		_salvar()
		accept_event()
	elif ev is InputEventMouseMotion and _segurando:
		var d: Vector2 = (ev.global_position - _inicio) / _esc
		if _moveu or d.length() > 3:
			_moveu = true
			desloc = _desloc0 + d
			_ajustar()
		accept_event()


func _salvar() -> void:
	var c := ConfigFile.new()
	c.load(ARQ)
	c.set_value("missoes", "desloc", desloc)
	c.save(ARQ)
