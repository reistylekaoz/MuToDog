class_name AuraSephora
extends Node3D
# O que fica em volta da Sephora (07/11/2026, pedido do Murilo: "sensacao de poder"). Filho do Boneco
# (Boneco.nova_sephora); as pecas vao num EfeitoMU no mundo, como a AuraSet. Rainha das Cinzas: tudo em
# vermelho e laranja de brasa.
#  - circulo de magia no chao girando, com um anel por fora girando ao contrario, pulsando
#  - brasas subindo em volta e cinza escura saindo dos pes
#  - luz no cetro (mao direita) e uma luz de fogo que tremula no chao em volta dela
#  - a cada 4 s uma onda de choque no chao e, as vezes, um raio do cetro ate o chao
# Pouca peca de cada vez (~40): perto dela o PC do Murilo ja caiu a 8 fps (polido.gd).

const COR := Color(1.0, 0.35, 0.08)
const COR_FUNDO := Color(0.9, 0.12, 0.05)
const RAIO := 4.5   # metros, o circulo do chao

var boneco: Boneco
var _ef: EfeitoMU
var _fixas: Array = []    # circulo, anel e luz do cetro
var _luz: OmniLight3D
var _mao := -2            # osso da mao direita (-2: ainda nao procurou)
var _t := 0.0
var _brasa := 0.0
var _cinza := 0.0
var _onda := 2.0
var _raio := 3.0
var _frags: Array[Node3D] = []   # fragmentos de obsidiana (Meshy) girando em volta dela
const FRAGMENTOS := 5


func _ready() -> void:
	_luz = OmniLight3D.new()
	_luz.light_color = COR
	_luz.omni_range = 10.0
	_luz.shadow_enabled = false
	_luz.position = Vector3.UP * 2.0
	add_child(_luz)


func _exit_tree() -> void:
	if _ef and is_instance_valid(_ef):
		_ef.queue_free()


func _efeito() -> EfeitoMU:
	if _ef == null or not is_instance_valid(_ef) or _ef.is_queued_for_deletion():
		var pai := boneco.get_parent()
		if pai is Entidade:
			pai = pai.get_parent()
		_ef = EfeitoMU.criar(pai if pai else boneco)
		_fixas.clear()
	return _ef


func _cetro() -> Vector3:
	var esq := boneco.esqueleto
	if _mao == -2:
		_mao = -1
		if esq:
			for i in esq.get_bone_count():
				if esq.get_bone_name(i).ends_with("RightHand"):
					_mao = i
					break
	if _mao < 0:
		return boneco.global_position + Vector3.UP * boneco.altura * 0.6
	return esq.to_global(esq.get_bone_global_pose(_mao).origin)


func _process(d: float) -> void:
	if boneco == null or not is_instance_valid(boneco):
		return
	var morto := boneco.acao == "morre"
	var ve := boneco.is_visible_in_tree() and not morto
	_luz.visible = ve
	_girar_fragmentos(ve, d)
	if not ve:
		for p in _fixas:
			p.vida = 0.0
		_fixas.clear()
		return
	_t += d
	var e := _efeito()
	var pe := boneco.global_position
	if _fixas.is_empty():
		_fixas.append(e.chao("magic_ground2", pe, RAIO * 2.0, COR, 1e9, {"segue": boneco, "vgiro": 0.4}))
		_fixas.append(e.chao("ring", pe, RAIO * 2.6, COR_FUNDO, 1e9, {"segue": boneco, "vgiro": -0.6}))
		_fixas.append(e.sprite("flare01", _cetro(), 1.6, COR, 1e9))
	# pulso lento do circulo e tremor da luz do fogo
	var pulso := 0.75 + 0.25 * sin(_t * 2.2)
	_fixas[0].cor = COR * Color(1, 1, 1, pulso)
	_fixas[1].cor = COR_FUNDO * Color(1, 1, 1, 0.5 + 0.3 * sin(_t * 1.3 + 1.0))
	_fixas[2].no.global_position = _cetro()
	_fixas[2].tam0 = 1.4 + 0.4 * sin(_t * 5.0)
	_fixas[2].tam1 = _fixas[2].tam0
	_luz.light_energy = 2.0 + 0.6 * sin(_t * 9.0) * sin(_t * 3.7)

	_brasa += d
	while _brasa >= 0.07:
		_brasa -= 0.07
		var g := randf() * TAU
		var r := randf_range(1.0, RAIO)
		var p := pe + Vector3(cos(g) * r, 0.2, sin(g) * r)
		e.sprite("spark01", p, randf_range(0.25, 0.5), COR * Color(1, randf_range(0.8, 1.3), 1), randf_range(1.2, 2.2),
			{"vel": Vector3(randf_range(-0.3, 0.3), randf_range(1.5, 3.2), randf_range(-0.3, 0.3)), "tam1": 0.05, "some": 0.5})
	_cinza += d
	while _cinza >= 0.35:
		_cinza -= 0.35
		var g := randf() * TAU
		var p := pe + Vector3(cos(g), 0.4, sin(g)) * randf_range(0.5, 2.0)
		# fumaca de brasa somada (smoke01): a de alfa (smoke02_t) tem canto com alfa 0,06 e empilhada vira quadrado,
		# e a de subtrair saia quadrado branco no opengl3
		e.sprite("smoke01", p, 1.5, Color(0.3, 0.1, 0.04), 2.5,
			{"vel": Vector3(0, 0.8, 0), "tam1": 4.0, "entra": 0.2, "some": 0.6, "vgiro": randf_range(-1, 1)})
	_onda -= d
	if _onda <= 0.0:
		_onda = 4.0
		e.chao("shockwave", pe, 2.0, COR, 1.0, {"tam1": RAIO * 3.5, "some": 0.7})
		e.chao("magic_ground2", pe, RAIO * 2.0, Color(1, 0.6, 0.2), 0.6, {"tam1": RAIO * 2.4, "vgiro": 2.0, "some": 1.0})
	_raio -= d
	if _raio <= 0.0:
		_raio = randf_range(2.0, 4.5)
		var g := randf() * TAU
		var alvo := pe + Vector3(cos(g), 0.05, sin(g)) * randf_range(2.0, RAIO)
		e.fita("jointthunder01", _cetro(), alvo, 0.5, Color(1, 0.45, 0.2), 0.35, {"raio": 0.6, "pedacos": 10, "some": 0.5})
		e.sprite("flare01", alvo, 2.0, COR, 0.4, {"tam1": 0.5, "some": 0.6})


# 5 fragmentos de obsidiana com lava (ferramentas/sephora/efeitos, 07/11/2026) girando devagar em volta dela, subindo
# e descendo, cada um girando no proprio eixo. Filhos da aura: andam e somem junto com ela.
func _girar_fragmentos(ve: bool, d: float) -> void:
	if _frags.is_empty():
		if not ve:
			return
		for i in FRAGMENTOS:
			var f := GolpeBoss.peca("sephora_fragmento", 1.0 + 0.15 * (i % 3))
			if f == null:
				return
			add_child(f)
			f.scale = Vector3(0.6, 1.6, 0.6)   # esticado vira lasca
			f.rotation = Vector3(randf() * 0.6, randf() * TAU, randf() * 0.6)
			_frags.append(f)
	for i in _frags.size():
		var f := _frags[i]
		f.visible = ve
		if not ve:
			continue
		var g := _t * 0.5 + TAU * i / _frags.size()
		f.position = Vector3(cos(g) * 3.0, 3.0 + 0.6 * (i % 3) + 0.35 * sin(_t * 1.4 + i), sin(g) * 3.0)
		f.rotate_y(d * (0.8 + 0.2 * i))
		f.rotate_x(d * 0.5)
