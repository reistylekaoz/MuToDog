class_name LogCaca
extends JanelaMU
# Log de caca (16/11/2026, print do Murilo: o "Instant Hunting Log" da MuDream, "crie um log de dano para ele
# acompanhar"). Painel no canto de cima a esquerda (tecla K): tempo, dano, zen e exp por minuto e quando chega o proximo nivel;
# embaixo o dano no Boneco de Treino da saida de Lorencia (monstro 924): golpes, total, ultimo, maior, media e por
# segundo. Tudo sai do que o cliente ja recebe (C1 11 golpe dado, exp, zen e nivel). Arrasta segurando (lugar em
# user://hud.cfg, como o rastreio de missoes), botao direito volta pro canto, "Zerar" comeca de novo.

const LARG := 150.0
const ARQ := "user://hud.cfg"
const LINHA := 10.0
const BONECO := 924
const COR_ROTULO := Color8(190, 198, 210)

var desloc := Vector2.ZERO
var _inicio := Vector2.ZERO
var _desloc0 := Vector2.ZERO
var _segurando := false
var _moveu := false

# contas (tempo em ms do Time.get_ticks_msec)
var comeco := -1
var dano := 0
var zen := 0
var ultimo_zen := 0
var niveis := 0
var exp_total := 0
var ultima_exp := 0
var mortos := 0
var falta_exp := 0          # o jogo.gd diz quanto falta pro proximo nivel
var b_golpes := 0
var b_total := 0
var b_ultimo := 0
var b_maior := 0
var b_primeiro := -1
var b_fim := -1
var _rot_zerar := Rect2()


func _init() -> void:
	super("", LARG, 20)
	com_titulo = false
	mouse_filter = Control.MOUSE_FILTER_PASS
	var c := ConfigFile.new()
	if c.load(ARQ) == OK:
		desloc = c.get_value("log_caca", "desloc", desloc)


func zerar() -> void:
	comeco = -1
	dano = 0
	zen = 0
	ultimo_zen = 0
	niveis = 0
	exp_total = 0
	ultima_exp = 0
	mortos = 0
	b_golpes = 0
	b_total = 0
	b_ultimo = 0
	b_maior = 0
	b_primeiro = -1
	b_fim = -1
	queue_redraw()


func _comecar() -> void:
	if comeco < 0:
		comeco = Time.get_ticks_msec()


# golpe que eu dei (o servidor so manda o C1 11 de outro alvo pra quem bateu); numero = monstro (Entidade.numero)
func golpe(valor: int, numero: int) -> void:
	if valor <= 0:
		return
	_comecar()
	dano += valor
	if numero == BONECO:
		var agora := Time.get_ticks_msec()
		if b_primeiro < 0:
			b_primeiro = agora
		b_fim = agora
		b_golpes += 1
		b_total += valor
		b_ultimo = valor
		b_maior = maxi(b_maior, valor)
	queue_redraw()


func ganhou_zen(valor: int) -> void:
	_comecar()
	zen += valor
	ultimo_zen = valor
	queue_redraw()


func ganhou_exp(valor: int) -> void:
	_comecar()
	exp_total += valor
	ultima_exp = valor
	mortos += 1
	queue_redraw()


func subiu() -> void:
	_comecar()
	niveis += 1
	queue_redraw()


func _minutos() -> float:
	return maxf(1.0, float(Time.get_ticks_msec() - comeco) / 1000.0) / 60.0 if comeco >= 0 else 1.0


static func _hms(seg: int) -> String:
	return "%02d:%02d:%02d" % [seg / 3600, (seg / 60) % 60, seg % 60]


static func _mil(v: int) -> String:
	return JanelaQuestsMain._mil(v)


func _ajustar() -> void:
	if not is_inside_tree():
		return
	var v := get_viewport_rect().size
	_esc = minf(v.x / 640.0, v.y / 480.0)
	var w := v.x / _esc
	var h := v.y / _esc
	var canto := Vector2(4, 30)   # embaixo do Menu (F10), longe do chat
	var p := (canto + desloc).clamp(Vector2.ZERO, Vector2(maxf(0, w - LARG), maxf(0, h - A)))
	desloc = p - canto
	pos = p
	scale = Vector2(_esc, _esc)
	size = Vector2(L, A)
	position = pos * _esc
	queue_redraw()


func alternar() -> void:
	visible = not visible
	_ajustar()


func _process(_dt: float) -> void:
	# o tempo corre na tela uma vez por segundo
	if visible and comeco >= 0 and Engine.get_process_frames() % 30 == 0:
		queue_redraw()


func _linhas() -> Array:
	var seg := (Time.get_ticks_msec() - comeco) / 1000 if comeco >= 0 else 0
	var m := _minutos()
	var por_min_exp := int(exp_total / m)
	var l := [
		["Tempo de caca", _hms(seg)],
		[],
		["Dano por minuto", _mil(int(dano / m))],
		["Zen por minuto", _mil(int(zen / m))],
		["Ultimo zen", _mil(ultimo_zen)],
		[],
		["Subiu de nivel", str(niveis)],
		["Exp por minuto", _mil(por_min_exp)],
		["Exp por monstro", _mil(exp_total / maxi(1, mortos))],
		["Ultima exp", _mil(ultima_exp)],
		["Proximo nivel em", _hms(falta_exp * 60 / por_min_exp) if por_min_exp > 0 and falta_exp > 0 else "--:--:--"],
	]
	if b_golpes > 0:
		var b_seg := maxf(1.0, float(b_fim - b_primeiro) / 1000.0)
		l.append_array([
			[],
			["Boneco de Treino", ""],
			["Golpes", _mil(b_golpes)],
			["Dano total", _mil(b_total)],
			["Ultimo golpe", _mil(b_ultimo)],
			["Maior golpe", _mil(b_maior)],
			["Media por golpe", _mil(b_total / b_golpes)],
			["Dano por segundo", _mil(int(b_total / b_seg))],
		])
	return l


func _draw() -> void:
	var l := _linhas()
	var alto := 14.0 + LINHA + 4.0
	for x in l:
		alto += LINHA if not x.is_empty() else 4.0
	alto += 12.0
	if absf(alto - A) > 0.5:
		A = alto
		_ajustar()
		return
	draw_rect(Rect2(0, 0, LARG, A), Color(TemaJoia.VIDRO, 0.78))
	draw_rect(Rect2(0, 0, LARG, A), Color(TemaJoia.OURO2, 0.9), false, 1.0)
	draw_rect(Rect2(1, 1, LARG - 2, 13), Color(TemaJoia.OURO, 0.16))
	texto(Vector2(0, 2), "Log de caca (K)", TemaJoia.TITULO, true, LARG, HORIZONTAL_ALIGNMENT_CENTER, 8)
	var y := 18.0
	for x in l:
		if x.is_empty():
			y += 4
			continue
		if x[1] == "":
			# titulo da parte do boneco
			draw_line(Vector2(6, y - 1), Vector2(LARG - 6, y - 1), Color(TemaJoia.OURO2, 0.5), 1.0)
			texto(Vector2(6, y), x[0], TemaJoia.OURO3, true, LARG - 12, HORIZONTAL_ALIGNMENT_LEFT, 8)
		else:
			texto(Vector2(6, y), x[0] + ":", COR_ROTULO, false, LARG - 12, HORIZONTAL_ALIGNMENT_LEFT, 8)
			texto(Vector2(6, y), x[1], TemaJoia.TEXTO, false, LARG - 12, HORIZONTAL_ALIGNMENT_RIGHT, 8)
		y += LINHA
	_rot_zerar = Rect2(LARG - 44, A - 12, 40, 10)
	draw_rect(_rot_zerar, Color(TemaJoia.OURO, 0.18))
	texto(_rot_zerar.position + Vector2(0, 0), "Zerar", TemaJoia.OURO3, false, _rot_zerar.size.x, HORIZONTAL_ALIGNMENT_CENTER, 8)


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
			elif _rot_zerar.has_point(ev.position):
				zerar()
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
	c.set_value("log_caca", "desloc", desloc)
	c.save(ARQ)
