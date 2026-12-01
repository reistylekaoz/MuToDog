class_name AuraSet
extends Node3D
# O que o cliente desenha em volta de quem veste um set completo (ZzzCharacter.cpp, RenderCharacter
# depois do CheckFullSet) e em volta de quem veste o set ancient inteiro (ExtendState, "Ancient blur").
# Fica como filho do Boneco (Boneco._atualizar_aura liga, desliga e muda o nivel); as pecas vao num
# EfeitoMU no mundo. Tudo no ritmo do cliente: 25 quadros por segundo, rand_fps_check(n) = 1 em n.
#
# Set +9 em diante: luz (Flare01, 1,3) nas maos e nos antebracos (ossos 33, 27, 26 e 42, 36, 35) na
# cor do cromo da bota pela metade (PartObjectColor(..., 0,5)).
# +10 em diante, 1 vez em 20 quadros: faisca (Flare, particula 0) subindo em espiral dos pes; no +11
# as vezes uma fita (joint Flare 0); +12 em diante duas fitas que abrem girando (joint Flare 18) e,
# +13 em diante, a fita que sobe ondulando (joint Flare+1 7).
# Sets Dragon Knight, Venom Mist, Sylphid Ray, Volcano, Sunlight e Aura +10 em diante: a "agua"
# (WATERFALL_2 subtipo 3, textura cra_04) subindo da cintura na cor do set, mais vezes quanto maior.
# +15: luzes azuis piscando no peito (osso 20), com rastro (joint Energy 55 e 56).
# Ancient inteiro: parado, a cada 100 quadros, duas fitas roxas (JointEnergy01) que giram fechando
# em volta e sobem (BITMAP_LIGHT 3 e joint Healing 9).

const Q := 0.04   # um quadro do cliente
const MU := 0.01  # 100 unidades do MU = 1 tile = 1 m
# bota (grupo 11) -> cor da agua; DRAGON_KNIGHT_BOOTS a SUNLIGHT_BOOTS e AURA_BOOTS
const AGUA := {"11,29": Color(0.65, 0.3, 0.1), "11,30": Color(0.1, 0.1, 0.9), "11,31": Color(0.0, 0.32, 0.24),
	"11,32": Color(0.5, 0.24, 0.8), "11,33": Color(0.6, 0.4, 0.0), "11,43": Color(0.6, 0.3, 0.4)}
# agua: 1 em n quadros por nivel (o +13 em diante solta em todo quadro)
const AGUA_CHANCE := {10: 4, 11: 3, 12: 2}
# maos e antebracos: LinkBone das armas (33 e 42), menos 6 e menos 7
const OSSOS_MAO := [33, 27, 26, 42, 36, 35]

var boneco: Boneco
var nivel := 0
var botas := ""
var ancient_completo := false

var _ef: EfeitoMU
var _acc := 0.0
var _t := 0.0
var _maos: Array = []      # sprites das luzes das maos
var _peito: Array = []     # +15: [shiny, pin] dos dois lados
var _rastro_peito: Array = [[], []]   # pontos de cada lado
var _fitas_peito: Array = []
var _quadros_ancient := 0.0   # ExtendStateTime


func _exit_tree() -> void:
	if _ef and is_instance_valid(_ef):
		_ef.queue_free()


# o EfeitoMU fica no mundo (as faiscas ficam onde nasceram, como no cliente); se ele se
# apagou sozinho (sem peca), nasce outro
func _efeito() -> EfeitoMU:
	if _ef == null or not is_instance_valid(_ef) or _ef.is_queued_for_deletion():
		var pai := boneco.get_parent()
		if pai is Entidade:
			pai = pai.get_parent()
		_ef = EfeitoMU.criar(pai if pai else boneco)
		_maos.clear()
		_peito.clear()
		_fitas_peito.clear()
		_rastro_peito = [[], []]
	return _ef


# ponto p (unidades do MU, no espaco do osso) no mundo; sem o osso, a cintura
func osso(i: int, p := Vector3.ZERO) -> Vector3:
	var esq := boneco.esqueleto
	var b := esq.find_bone("osso%d" % i) if esq else -1
	if b < 0:
		return boneco.global_position + Vector3.UP * 1.0
	return esq.to_global(esq.get_bone_global_pose(b) * p)


# deslocamento do MU (x, y no chao, z pra cima) no mundo do Godot
static func _mu(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, z, -y) * MU


static func _sorte(n: int) -> bool:
	return randi() % n == 0


func _process(d: float) -> void:
	if boneco == null or not is_instance_valid(boneco):
		return
	var ve := boneco.is_visible_in_tree()
	_t += d
	_luzes_fixas(ve)
	if not ve:
		return
	_acc = minf(_acc + d, Q * 5)
	while _acc >= Q:
		_acc -= Q
		_quadro()


# as luzes que o cliente desenha em todo quadro (sprites): maos (+9) e peito (+15)
func _luzes_fixas(ve: bool) -> void:
	var tem_maos := ve and nivel >= 9
	if tem_maos and _maos.is_empty():
		var c := BrilhoMU.cor(botas) * 0.5
		for i in OSSOS_MAO.size():
			_maos.append(_efeito().sprite("flare01", osso(OSSOS_MAO[i]), 64 * 1.3 * MU, c, 1e9))
	elif not tem_maos and not _maos.is_empty():
		for p in _maos:
			p.vida = 0.0
		_maos.clear()
	for i in _maos.size():
		_maos[i].no.global_position = osso(OSSOS_MAO[i])
	var tem_peito := ve and nivel == 15
	if tem_peito and _peito.is_empty():
		for lado in 2:
			_peito.append(_efeito().sprite("shiny05", Vector3.ZERO, 0.1, Color(0.2, 0.4, 0.8), 1e9))
			_peito.append(_efeito().sprite("pin_lights", Vector3.ZERO, 0.1, Color(0.1, 0.15, 1.0), 1e9,
				{"giro": deg_to_rad(100.0 if lado == 0 else 80.0), "achata": 8.0}))
	elif not tem_peito and not _peito.is_empty():
		for p in _peito + _fitas_peito:
			p.vida = 0.0
		_peito.clear()
		_fitas_peito.clear()
		_rastro_peito = [[], []]
	if not _peito.is_empty():
		var r := sin(_t * 2.0)
		for lado in 2:
			var pos := osso(20, Vector3(13, 10, 3 if lado == 0 else -3))
			var sh: Dictionary = _peito[lado * 2]
			var pin: Dictionary = _peito[lado * 2 + 1]
			sh.no.global_position = pos
			pin.no.global_position = pos
			sh.tam0 = absf(64 * 0.5 * r) * MU
			sh.tam1 = sh.tam0
			pin.tam0 = absf(16 * (1.3 * r + 0.5)) * MU
			pin.tam1 = pin.tam0


# um quadro do cliente (rand_fps_check)
func _quadro() -> void:
	if nivel > 9:
		var cor_agua: Color = AGUA.get(botas, Color.BLACK)
		if AGUA.has(botas) and (nivel >= 13 or _sorte(AGUA_CHANCE.get(nivel, 4))):
			var lado := 20.0 if nivel >= 13 else 18.0
			for p in [Vector3(0, -lado, 50), Vector3(0, 0, 70), Vector3(0, lado, 50)]:
				_agua(osso(0, p), cor_agua)
		if _sorte(20):
			match nivel:
				10:
					_faisca()
				11:
					if _sorte(8):
						_fita_espiral(false, 0)
					else:
						_faisca()
				12:
					if _sorte(6):
						_fita_espiral(true, 0)
						_fita_espiral(true, 1)
					elif _sorte(3):
						_faisca()
				_:
					if _sorte(6):
						_fita_espiral(true, 0)
						_fita_espiral(true, 1)
					if _sorte(4):
						_faisca()
						_fita_ondula()
		if nivel == 15:
			for lado in 2:
				_rastro_do_peito(lado)
	if ancient_completo:
		# so parado (CurrentAction < PLAYER_WALK_MALE), a cada 100 quadros
		var parado := (boneco.pedida if boneco.pedida != "" else boneco.acao) == "parado"
		if parado and _quadros_ancient >= 100:
			_ancient()
			_quadros_ancient = 0
		_quadros_ancient += 1


# BITMAP_FLARE particula 0: gira em volta de onde nasceu (raio 40) subindo 1 a 5 por quadro,
# 60 quadros; tamanho 0,19 a 0,24 da textura, diminuindo 0,002 por quadro
func _faisca() -> void:
	var de := boneco.global_position
	var v0 := float(randi() % 300 - 150)
	var g := randf() * 4.0 + 1.0
	var esc := 0.19 + (randi() % 6) * 0.01
	_efeito().sprite("flare", de, 64 * esc * MU, Color(1, 1, 1), 60 * Q, {"some": 0.1, "tam1": 64 * (esc - 0.12) * MU,
		"giro": randf() * TAU,
		"anda": func(p: Dictionary, _k: float) -> void:
			var f: float = p.t / Q
			var c := (v0 + 60.0 - f) * 0.1
			p.no.global_position = de + _mu(sin(c) * 40.0, -cos(c) * 40.0, g * f)})


# joint BITMAP_FLARE 0 (largura 10, 100 quadros, sobe 0 a 1,5 por quadro) e 18 (largura 20 que
# cresce, 50 quadros, sobe 2,2 a 5, raio que abre, gira pro lado do 'sentido'); cauda de 20
func _fita_espiral(abre: bool, sentido: int) -> void:
	var de := boneco.global_position
	var d1 := float(randi() % 500 - 250)
	var vida := 50 if abre else 100
	var sobe := ((randi() % 250 + 200) / 100.0) * 1.1 if abre else (randi() % 150) / 100.0
	var st := {"pts": []}
	var ef := _efeito()
	var p := ef.fita("flare", func() -> Array: return st.pts, null, (20.0 if abre else 10.0) * MU, Color(1, 1, 1),
		vida * Q, {"some": 0.2, "cauda": 1.0})
	ef.tarefa(Q, vida * Q, func(_e: EfeitoMU, i: int) -> void:
		var life := float(vida - i)
		var c := ((d1 + life * 2.0) * 0.1) * (-1.0 if sentido == 1 else 1.0) if abre else (d1 + life) * 0.1
		var r := 40.0 + (i * 0.1 if abre else 0.0)
		var cab := de + _mu(cos(c) * r, -sin(c) * r, sobe * i)
		st.pts.push_front(cab)
		if st.pts.size() > 20:
			st.pts.pop_back()
		if abre:
			p.fita[2] = (20.0 + i * 0.2) * MU)


# joint BITMAP_FLARE + 1 subtipo 7: nasce a 40 do corpo, sobe 10 por quadro freando 0,1 e
# ondula pro lado (seno da vida / 2,5, amplitude 15 que cai); 40 quadros, cauda de 16
func _fita_ondula() -> void:
	var a := float(randi() % 360)
	var de := boneco.global_position + _mu(cos(a) * 40.0, -sin(a) * 40.0, 0)
	var st := {"pts": [], "z": 0.0, "v": 10.0, "amp": 15.0}
	var ef := _efeito()
	ef.fita("flare", func() -> Array: return st.pts, null, 20.0 * MU, Color(1, 1, 1), 40 * Q,
		{"some": 15.0 / 40.0, "cauda": 1.0})
	ef.tarefa(Q, 40 * Q, func(_e: EfeitoMU, i: int) -> void:
		var life := 40.0 - i
		st.z += st.v
		st.v -= 0.1
		st.amp -= 0.1
		st.pts.push_front(de + _mu(sin(life / 2.5) * st.amp, 0, st.z))
		if st.pts.size() > 16:
			st.pts.pop_back())


# WATERFALL_2 subtipo 3 (textura cra_04): 12 quadros, tamanho 0,54 a 0,9 que cai 0,038 por
# quadro, sobe 2 por quadro (+0,08), treme pros lados; a cor cai 2% por quadro e 10% nos ultimos 10
func _agua(pos: Vector3, cor: Color) -> void:
	var esc := (randi() % 3 + 3) * 0.18
	var de := pos + _mu(randi() % 20 - 10, randi() % 20 - 10, 0)
	var st := {"pos": de, "vz": 2.0}
	_efeito().sprite("cra_04", de, 64 * esc * MU, cor, 12 * Q, {"tam1": 64 * (esc - 0.038 * 12) * MU,
		"giro": randf() * TAU, "some": 0.7,
		"anda": func(p: Dictionary, _k: float) -> void:
			st.vz += 0.08
			st.pos += _mu(randf_range(-1, 1), randf_range(-1, 1), st.vz)
			p.no.global_position = st.pos})


# +15: rastro azul das luzes do peito (joint JointLaser01 55 e 56, largura 6)
func _rastro_do_peito(lado: int) -> void:
	var pts: Array = _rastro_peito[lado]
	pts.push_front(osso(20, Vector3(13, 10, 3 if lado == 0 else -3)))
	if pts.size() > 10:
		pts.pop_back()
	if pts.size() == 2 and _fitas_peito.size() < 2:
		_fitas_peito.append(_efeito().fita("jointlaser01", func() -> Array: return pts, null, 6.0 * MU, Color(0.09, 0.09, 0.8), 1e9,
			{"cauda": 1.0}))


# Ancient blur (BITMAP_LIGHT 3, 30 quadros): nos quadros 0 e 15 solta um joint Healing 9 virado
# meia volta do outro: comeca a 50 do corpo e fecha 1 por quadro (50 quadros) girando 0,2 por
# quadro e subindo 1 por quadro a partir de 10; segue o personagem; cauda de 20
func _ancient() -> void:
	var giro := boneco.global_rotation.y
	for n in 2:
		var ang := rad_to_deg(giro) + 180.0 * (n + 1)
		var st := {"pts": []}
		var ef := _efeito()
		var comeca := func() -> void:
			ef.fita("jointenergy01", func() -> Array: return st.pts, null, 10.0 * MU, Color(1, 0.5, 1) * 0.6, 50 * Q,
				{"some": 0.3, "cauda": 1.0})
			ef.tarefa(Q, 50 * Q, func(_e: EfeitoMU, i: int) -> void:
				if not is_instance_valid(boneco):
					return
				var a: float = (ang + 2.0 * i) * 0.1
				var r := 50.0 - i
				st.pts.push_front(boneco.global_position + _mu(sin(a) * r, cos(a) * r, 10.0 + i))
				if st.pts.size() > 20:
					st.pts.pop_back())
		if n == 0:
			comeca.call()
		else:
			ef.tarefa(15 * Q, 15 * Q, func(_e: EfeitoMU, i: int) -> void:
				if i == 1:
					comeca.call())
