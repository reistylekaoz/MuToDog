class_name EfeitoSkill
# Efeitos das skills no jeito do cliente S6 (MuMain: SkillCast.cpp, ZzzCharacter.cpp
# AttackStage, ZzzEffect.cpp, ZzzEffectJoint.cpp), com as texturas e modelos dele
# (dados/efeitos, conversor efeitos). As contas do cliente sao em ticks de 25 por
# segundo e 100 unidades por tile: T e um tick, v() passa unidades/tick pra tiles/s.
# Uso: EfeitoSkill.criar(mundo, numero, quem, alvo, area): quem e alvo sao Node3D
# (Entidade) ou Vector3 (ponto no chao).

const T := 0.04
const BRANCO := Color(1, 1, 1)
const MAGIA := [1, 2, 3, 4, 5, 7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 38, 39, 45, 233, 214, 219, 221, 222, 223, 224, 225, 230]
const MAO_SUM := [217, 218, 219, 220, 221, 222]
const ESPADA := [19, 20, 21, 22, 23, 41, 42, 43, 47, 55, 56, 57]


static func v(por_tick: float) -> float:
	return por_tick / 100.0 / T


# sons das skills do Rage Fighter (Data/Sound/Ragefighter em OGG, dados/sons/rf): o jogo poe o Som aqui ao abrir
static var som: Som

static func _som_rf(nome: String) -> void:
	if som:
		som.tocar("res://dados/sons/rf/%s.ogg" % nome)


static func _pos(x) -> Vector3:
	if x == null:   # 16/11: alvo que sumiu no meio do Drain Life vinha null (SCRIPT ERROR no sum_skills_vivo.sh)
		return Vector3.ZERO
	if typeof(x) == TYPE_OBJECT:
		return (x as Node3D).global_position if is_instance_valid(x) else Vector3.ZERO
	return x


# Vector3, ou no que ainda existe
static func _vivo(x) -> bool:
	return x != null and (typeof(x) != TYPE_OBJECT or is_instance_valid(x))


static func _peito(x) -> Vector3:
	var p := _pos(x)
	if typeof(x) == TYPE_OBJECT and is_instance_valid(x) and x is Entidade and (x as Entidade).boneco:
		return p + Vector3.UP * (x as Entidade).boneco.altura * 0.5
	return p + Vector3.UP * 0.9


static func _rnd(a: float, b: float) -> float:
	return randf_range(a, b)


static func criar(pai: Node3D, n: int, quem, alvo, area := false) -> void:
	if pai == null or quem == null or alvo == null:
		return
	n = JanelaMaster.base(n)
	var e := EfeitoMU.criar(pai)
	var de := _pos(quem)
	var para := _pos(alvo)
	var frente := Vector3(para.x - de.x, 0, para.z - de.z)
	if frente.length() < 0.05:
		frente = -(quem as Node3D).global_basis.z if quem is Node3D else Vector3.FORWARD
	frente = Vector3(frente.x, 0, frente.z).normalized()
	var b: Boneco = (quem as Entidade).boneco if quem is Entidade else null
	if n in ESPADA and b:
		_brilho_lamina(e, b, n)
	if n in MAO_SUM and b:
		_mao_summoner(e, b, n)
	# magia sai no meio do gesto (AttackTime 15 do cliente; aqui o gesto e mais curto)
	if n in MAGIA:
		await e.get_tree().create_timer(0.3).timeout
		if not is_instance_valid(e):
			return
	match n:
		1: _veneno(e, alvo)
		2: _meteoro(e, para)
		3: _raio(e, quem, b, alvo)
		4: _bola_de_fogo(e, de, frente, alvo)
		5: _chama(e, para)
		7: _gelo(e, para)
		8: _tornado(e, de, frente)
		9: _espirito(e, quem)
		10: _fogo_do_inferno(e, quem)
		12: _aqua(e, de, frente)
		13: _cometa(e, para)
		14: _inferno(e, de)
		17: _bola_de_energia(e, de, alvo)
		38: _decadencia(e, para)
		39: _tempestade_de_gelo(e, para)
		41: _giro(e, quem, b, frente)
		42: _furia(e, de, frente)
		43: _estocada(e, quem, b, frente, alvo)
		47: _empalar(e, de, b, frente)
		55: _corte_de_fogo(e, quem, b, frente)
		56: _corte_de_poder(e, de, frente)
		24: _flechas(e, de, frente, para, [0.0, 15.0, -15.0])
		46, 51: _flechas(e, de, frente, para, [0.0], func(): _gelo_flecha(e, para))
		52: _penetrar(e, de, frente, para)
		26: _circulo_buff(e, alvo, Color(0.4, 0.6, 1.0), false)
		27: _circulo_buff(e, alvo, Color(0.4, 1.0, 0.6), true)
		28: _circulo_buff(e, alvo, Color(1.0, 0.6, 0.4), true)
		48, 234: _circulo_buff(e, alvo, Color(0.4, 0.6, 1.0), false)
		6: teleporte(e, quem, true)
		15: teleporte(e, alvo, true)
		11: _onda(e, de, frente)
		45: _lanca(e, quem, frente, alvo)
		30, 31, 32, 33, 34, 35, 36: _invocar(e, quem)
		44: _lua(e, quem, b, frente)
		232: _destruicao(e, quem, b, frente, para)
		235: _multiplas(e, de, frente)
		76: _plasma(e, quem, frente, [alvo], 1)
		16: _barreira(e, alvo, 60.0 * T, 0.2)
		40: _nova(e, quem)
		58: _nova_carga(e, quem, b)
		77: _flecha_infinita(e, quem, b)
		233: _expansao(e, quem, b)
		60, 66: _forca(e, de, frente)
		61: _explosao_de_fogo(e, quem, b, frente, alvo)
		62: _terremoto(e, quem, frente)
		63: _invocar_grupo(e, de)
		64: _critico(e, quem, b)
		65: _lanca_eletrica(e, de, frente)
		72: _abolir(e, de)
		67: _atordoar(e, de, frente)
		68, 71: _raio_que_cai(e, quem, alvo)
		69: _anel_de_espiritos(e, quem)
		70: _sumir(e, alvo)
		74: _rasgo(e, de, frente, alvo)
		78: _grito_de_fogo(e, de, frente)
		238: _caotico(e, quem, b, frente, alvo)
		57: _espiral(e, quem, frente)
		73: _raios_de_mana(e, de, frente)
		236, 492, 494: _golpe_de_chama(e, quem, b)
		237, 496: _tempestade(e, de, frente)
		# 14/11 (auditoria): Summoner e Rage Fighter caiam na bola de energia. Chain Lightning so com a corrente do
		# ReceiveChainMagic (jogo._corrente), como no original. O resto usa o efeito mais parecido que ja existe
		# (aproximado; o proprio do cliente esta na lista de pendentes da auditoria)
		215: pass
		# 16/11 (o Murilo: "efeitos de skill e animacao errados"): os buffs e debuffs da Summoner eram o circulo do
		# Heal da Elf e o Lightning Shock era o raio do Cancel Stun do castelo; agora os do cliente (secao no fim)
		217, 219, 220: _alice_alvo(e, quem, alvo, n)               # Damage Reflection, Sleep, Blind
		218: _alice_alvo(e, quem, quem, n)                         # Berserker (em si)
		221, 222: _alice_zin(e, quem, n)                           # Weakness, Innovation
		# 14/11 (pedido do dono): Summoner e RF com os efeitos do cliente (secao no fim do arquivo)
		214: _drain_life(e, quem, b, frente, alvo)                 # Drain Life
		49: _fire_breath(e, quem, frente)                          # Fire Breath (montado)
		223: _sahamutt(e, quem, para)                              # Explosion (Sahamutt)
		224: _neil(e, quem, frente, para)                          # Requiem (Neil)
		225: _lagle(e, para)                                       # Pollution (Lagle)
		230: _lightning_shock(e, quem, frente, alvo)               # Lightning Shock
		260: _killing_blow(e, quem, b, frente, alvo)
		261: _beast_uppercut(e, quem, frente, alvo)
		262: _chain_drive(e, quem, b, frente, alvo)
		264: _dragon_roar(e, quem, b, frente, alvo)
		# 15/11 (o Murilo: "efeitos reaproveitados de outros personagens"): os que restavam emprestados (Decay do DW,
		# Rageful Blow do DK, circulo de buff da Elf, Fire Burst do DL) viraram os do RageCreateEffect (MonkSystem.cpp)
		263: _dark_side(e, quem)
		265: _dragon_slasher(e, quem, frente, alvo)
		266, 267, 268: _nossas_forcas(e, quem, n - 266)
		269: _charge(e, quem, b, frente)
		270: _phoenix_shot(e, quem, frente, alvo)
		_:
			if n in ESPADA or (b and b.tem_arma_de_corte()):
				_faiscas(e, _peito(alvo), 8, Color(1, 0.8, 0.6))
			else:
				_bola_de_energia(e, de, alvo)


# golpe sem skill: com arco sai a flecha (CreateArrow); o rastro da espada o Boneco ja faz
static func golpe_comum(pai: Node3D, quem: Entidade, alvo: Entidade) -> void:
	if pai == null or quem.boneco == null or not quem.boneco.tem_arco():
		return
	var e := EfeitoMU.criar(pai)
	var d := alvo.global_position - quem.global_position
	d.y = 0
	_flechas(e, quem.global_position, d.normalized() if d.length() > 0.05 else -quem.global_basis.z, alvo.global_position, [0.0])


# --- pecas que muitas skills usam -----------------------------------------------------

# BITMAP_FIRE (Fire01): chama que sobe girando e some
static func fogo(e: EfeitoMU, p: Vector3, cor := BRANCO, esc := 1.0) -> void:
	var tam := 0.64 * _rnd(1.28, 1.92) * esc
	e.sprite("fire01", p + Vector3(_rnd(-0.1, 0.1), _rnd(-0.1, 0.1), _rnd(-0.1, 0.1)), tam, cor, 24 * T * 0.6,
		{vel = Vector3(_rnd(-1, 1), _rnd(0.5, 1.5), _rnd(-1, 1)), giro = _rnd(0, TAU), vgiro = _rnd(-3, 3), tam1 = tam * 0.3})


# luz no chao (AddTerrainLight): um brilho deitado
static func luz_chao(e: EfeitoMU, p: Vector3, cor: Color, raio: float, vida: float, op := {}) -> void:
	var c := cor
	c.a = 0.5
	var o := op.duplicate()
	o.entra = o.get("entra", 0.15)
	o.some = o.get("some", 0.4)
	e.chao("flare01", Vector3(p.x, _chao_em(e, p), p.z), raio * 2.0, c, vida, o)


static func _chao_em(e: EfeitoMU, p: Vector3) -> float:
	var m = e.get_parent()
	if m and m.has_method("altura_em"):
		return m.altura_em(p.x, -p.z) / 100.0
	return p.y


# MODEL_STONE1/2: pedrinhas que pulam e caem (sem somar: pedra de verdade)
static func pedras(e: EfeitoMU, p: Vector3, n: int) -> void:
	for i in n:
		e.modelo("stone0%d" % (1 + randi() % 2), p + Vector3(_rnd(-0.3, 0.3), 0.1, _rnd(-0.3, 0.3)), _rnd(0.5, 0.9), BRANCO, _rnd(0.6, 0.9),
			{solido = true, vel = Vector3(_rnd(-2, 2), _rnd(3, 5), _rnd(-2, 2)), acel = Vector3(0, -16, 0), vgiro = _rnd(-8, 8), some = 0.0})


# BITMAP_EXPLOTION: Explotion01 (4 x 4 quadros, 10 usados)
static func explosao(e: EfeitoMU, p: Vector3, tam := 1.6, cor := BRANCO) -> void:
	e.sprite("explotion01", p, tam, cor, 20 * T, {quadros = 10, colunas = 4, linhas = 4, some = 0.3, giro = _rnd(0, TAU)})


static func fumaca(e: EfeitoMU, p: Vector3, cor: Color, tam: float, vida := 1.2, vel := Vector3.ZERO) -> void:
	e.sprite("smoke01", p, tam, cor, vida, {vel = vel, giro = _rnd(0, TAU), vgiro = _rnd(-1, 1), tam1 = tam * 1.8, entra = 0.15, some = 0.7})


static func _faiscas(e: EfeitoMU, p: Vector3, n: int, cor: Color) -> void:
	for i in n:
		var d := Vector3(_rnd(-1, 1), _rnd(-0.2, 1), _rnd(-1, 1)).normalized()
		e.sprite("spark03", p, _rnd(0.15, 0.3), cor, _rnd(0.3, 0.6), {vel = d * _rnd(3, 6), acel = Vector3(0, -10, 0)})
	e.sprite("flare01", p, 1.2, cor, 0.25)


# rastro de pontos atras de uma cabeca que anda (CreateJoint com caudas)
static func cauda(e: EfeitoMU, tex: String, largura: float, cor: Color, vida: float, caudas: int, cabeca: Callable, op := {}) -> Dictionary:
	var st := {pts = [], acc = 0.0, ult = -1.0}
	var o := op.duplicate()
	o.cauda = o.get("cauda", 1.0)
	o.anda = func(p, _k):
		var h: Vector3 = cabeca.call(p.t)
		if st.pts.is_empty() or p.t - st.ult >= T:
			st.pts.push_front(h)
			st.ult = p.t
			while st.pts.size() > caudas:
				st.pts.pop_back()
		else:
			st.pts[0] = h
	return e.fita(tex, func(): return st.pts, null, largura, cor, vida, o)


# BITMAP_SHINY+2 (Shiny03) na ponta da arma: uma piscada em todo golpe de skill
static func _brilho_lamina(e: EfeitoMU, b: Boneco, n: int) -> void:
	if n == 42:
		return
	b.rastro(0.55, BRANCO, "motion_blur" if n == 56 else "motion_blur_r")
	await e.get_tree().create_timer(0.15).timeout
	if is_instance_valid(b):
		e.sprite("shiny03", b.ponta_arma(), 1.28 * 1.5, BRANCO, 18 * T, {pulso = true, some = 0.0,
			anda = func(p, _k): if is_instance_valid(b): p.no.global_position = b.ponta_arma()})


# --- mago ---------------------------------------------------------------------------

static func _veneno(e: EfeitoMU, alvo) -> void:
	var p := _pos(alvo)
	e.modelo("poison01", p, 1.0, BRANCO, 40 * T, {some = 0.25})
	for i in 10:
		var d := Vector3(_rnd(-1, 1), 0, _rnd(-1, 1)).normalized()
		fumaca(e, p + Vector3(d.x * 0.32, _rnd(0.32, 0.96), d.z * 0.32), Color(0.5, 1, 0.8), 0.64 * _rnd(0.8, 1.1), 50 * T, d * 1.2)
	luz_chao(e, p, Color(0.3, 1, 0.6), 2.0, 1.6)


static func _meteoro(e: EfeitoMU, para: Vector3) -> void:
	var de := para + Vector3(_rnd(1.3, 1.62), 4.0, 0)
	var n := e.voar(de, para, 8 * T, func(q):
		explosao(e, q + Vector3.UP * 0.8, 2.0)
		pedras(e, q, 6)
		luz_chao(e, q, Color(1, 0.3, 0.1), 2.5, 0.8))
	e.modelo("fire01", de, _rnd(1.0, 1.7), BRANCO, 1.0, {segue = n, dir = para - de, some = 0.0})
	e.tarefa(T, 8 * T, func(ef, _i): if EfeitoMU.voando(n): fogo(ef, n.global_position))


static func _raio(e: EfeitoMU, quem, b: Boneco, alvo) -> void:
	var mao := func(): return b.ponta_arma() if b and is_instance_valid(b) else _pos(quem) + Vector3.UP * 1.3
	var fim := func(): return _peito(alvo)
	e.tarefa(T * 2, 15 * T, func(ef, _i):
		ef.fita("jointthunder01", mao.call(), fim.call(), 0.5, BRANCO, T * 2.5, {raio = 0.25, pedacos = 10, some = 0.0})
		ef.fita("jointthunder01", mao.call(), fim.call(), 0.12, BRANCO, T * 2.5, {raio = 0.6, pedacos = 10, some = 0.0}))
	e.sprite("thunder01", mao.call(), 0.9, BRANCO, 15 * T, {giro = _rnd(0, TAU), vgiro = 6.0})
	luz_chao(e, _pos(alvo), Color(0.3, 0.3, 1), 2.0, 0.7)
	e.sprite("spark03", fim.call(), 1.5, Color(0.7, 0.8, 1), 15 * T)


static func _bola_de_fogo(e: EfeitoMU, de: Vector3, frente: Vector3, alvo) -> void:
	var a := de + Vector3.UP * 1.2 + frente * 0.3
	var b := _peito(alvo)
	var n := e.voar(a, b, a.distance_to(b) / v(50), func(q):
		pedras(e, q, 2)
		e.sprite("flare01", q, 1.6, Color(1, 0.6, 0.3), 0.3))
	e.modelo("fire01", a, _rnd(0.8, 1.1), BRANCO, a.distance_to(b) / v(50) + 0.05, {segue = n, dir = b - a, some = 0.0})
	e.tarefa(T, a.distance_to(b) / v(50), func(ef, _i): if EfeitoMU.voando(n): fogo(ef, n.global_position))
	luz_chao(e, a, Color(1, 0.3, 0.1), 1.5, a.distance_to(b) / v(50) + 0.1, {segue = n})


static func _chama(e: EfeitoMU, p: Vector3) -> void:
	luz_chao(e, p, Color(1, 0.4, 0), 3.0, 40 * T)
	e.tarefa(T, 40 * T, func(ef, i):
		for k in 3:
			var tam := 0.64 * _rnd(0.64, 1.28)
			ef.sprite("flame01", p + Vector3(_rnd(-0.25, 0.25), 0.1, _rnd(-0.25, 0.25)), tam, BRANCO, 20 * T,
				{vel = Vector3(0, _rnd(3, 5), 0), giro = _rnd(0, TAU), vgiro = _rnd(-2, 2), tam1 = tam * 0.5, entra = 0.1})
		if i % 8 == 0:
			pedras(ef, p, 1))


static func _gelo(e: EfeitoMU, p: Vector3) -> void:
	e.modelo("ice01", p, 0.8, BRANCO, 50 * T, {ritmo = 1.0, some = 0.4})
	for i in 5:
		var d := Vector3(_rnd(-1, 1), 0, _rnd(-1, 1)).normalized() * v(_rnd(6.4, 32)) * 0.5
		e.modelo("ice02", p + Vector3.UP * 0.5, _rnd(0.8, 1.1), BRANCO, _rnd(32, 47) * T,
			{vel = d + Vector3.UP * v(_rnd(8, 23)), acel = Vector3(0, -v(3) / T, 0), vgiro = 8.0, some = 0.3})
	for i in 3:
		fumaca(e, p + Vector3(_rnd(-0.4, 0.4), 0.3, _rnd(-0.4, 0.4)), Color(0.5, 0.6, 0.8), 0.8)


static func _tornado(e: EfeitoMU, de: Vector3, frente: Vector3) -> void:
	var dura := 59 * T
	var n := e.voar(de, de + frente * v(10) * dura, dura)
	e.modelo("storm01", de, 1.0, BRANCO, dura, {segue = n, uv_vel = Vector2(0, 2.5), some = 0.25, entra = 0.1})
	e.tarefa(T * 2, dura, func(ef, _i):
		if not EfeitoMU.voando(n):
			return
		var q := n.global_position
		fumaca(ef, q + Vector3.UP * 0.3, Color(0.4, 0.4, 0.45), 0.9, 0.8)
		if randf() < 0.5:
			ef.fita("jointthunder01", q + Vector3(_rnd(-2, 2), 7, _rnd(-2, 2)), q + Vector3.UP * 0.5, 0.1, BRANCO, T * 2, {raio = 0.4, pedacos = 12, some = 0.0})
		if randf() < 0.25:
			pedras(ef, q, 1))
	luz_chao(e, de, Color(0.2, 0.2, 0.3), 2.5, dura, {segue = n})


# Evil Spirit: 4 pares de fitas escuras (subtraindo) que voam e voltam pra quem soltou
static func _espirito(e: EfeitoMU, quem) -> void:
	var centro := func(): return _pos(quem) + Vector3.UP * 0.8
	for i in 4:
		for largura in [0.8, 0.2]:
			var st := {p = _pos(quem) + Vector3.UP, ang = deg_to_rad(90.0 * i) + _rnd(-0.2, 0.2), alt = 0.0}
			cauda(e, "jointspirit01", largura, Color(1, 1, 1), 49 * T, 6, func(t):
				# 70 por tick, virando 10 graus por tick pro centro, com tremida
				var dt := T if t > 0.0 else 0.0
				var c: Vector3 = centro.call()
				var para_c := atan2(c.x - st.p.x, c.z - st.p.z)
				var dif := wrapf(para_c - st.ang, -PI, PI)
				st.ang += clampf(dif, -deg_to_rad(10), deg_to_rad(10)) * (1.0 if t > 0.3 else 0.0) + _rnd(-0.25, 0.25)
				st.alt = clampf(st.alt + _rnd(-0.3, 0.3), -0.3, 1.5)
				st.p += Vector3(sin(st.ang), 0, cos(st.ang)) * v(70) * dt * 0.6
				st.p.y = c.y + 0.6 + st.alt
				return st.p
			, {menos = true, some = 0.3})


static func _fogo_do_inferno(e: EfeitoMU, quem) -> void:
	var p := _pos(quem)
	e.modelo("circle01", p, 1.0, BRANCO, 45 * T, {some = 0.5, segue = quem})
	e.modelo("circle02", p, 1.0, Color(0.6, 0.6, 0.6), 40 * T, {entra = 0.25, some = 0.6, uv_vel = Vector2(0, 0.25), segue = quem})
	luz_chao(e, p, Color(1, 0.8, 0.2), 4.0, 40 * T)
	e.tarefa(T * 2, 40 * T, func(ef, _i):
		if randf() < 0.5:
			pedras(ef, p + Vector3(_rnd(-3, 3), 0, _rnd(-3, 3)), 1))


static func _aqua(e: EfeitoMU, de: Vector3, frente: Vector3) -> void:
	var lado := frente.cross(Vector3.UP)
	var a := de + Vector3.UP * 1.0 + frente * 0.9 - lado * 0.2
	for i in 20:
		var q := a + frente * 0.5 * i
		e.sprite("spark03", q, 1.1, Color(0.5, 0.7, 1), 20 * T, {some = 0.4, entra = 0.05, giro = _rnd(0, TAU)})
	e.fita("jointlaser01", a, a + frente * 10.0, 0.6, Color(0.5, 0.7, 1), 20 * T, {some = 0.4, uv_vel = Vector2(-3, 0)})
	for i in 5:
		luz_chao(e, a + frente * 2.0 * i, Color(0.3, 0.5, 1), 1.0, 20 * T)


static func _cometa(e: EfeitoMU, para: Vector3) -> void:
	for k in 2:
		var de := para + Vector3(_rnd(2, 3), _rnd(3, 8), _rnd(-0.5, 0.5))
		var tempo := de.distance_to(para) / v(_rnd(50, 100))
		var n := e.voar(de, para, tempo, func(q):
			pedras(e, q, 6)
			e.sprite("ring", q + Vector3.UP * 0.3, 2.0, Color(0.5, 0.7, 1), 0.5, {tam1 = 4.0})
			explosao(e, q + Vector3.UP * 0.8, 2.2, Color(0.6, 0.8, 1)))
		e.modelo("blast01", de, _rnd(1.0, 1.7), BRANCO, tempo + 0.05, {segue = n, dir = para - de, some = 0.0})
		cauda(e, "jointlaser01", 1.0, Color(0.4, 0.6, 1), tempo + 0.3, 10, func(_t): return n.global_position if EfeitoMU.voando(n) else para)
	luz_chao(e, para, Color(0.2, 0.4, 1), 2.5, 1.0)


static func _inferno(e: EfeitoMU, de: Vector3) -> void:
	e.modelo("inferno01", de, 0.9, Color(0.8, 0.8, 0.8), 15 * T * 2, {ritmo = 0.5, some = 0.6})
	for i in 8:
		var a := deg_to_rad(45.0 * i)
		var q := de + Vector3(sin(a), 0, cos(a)) * 2.2
		explosao(e, q + Vector3.UP * 0.8, 1.8)
		pedras(e, q, 2)
		for k in 8:
			var d := Vector3(_rnd(-1, 1), _rnd(0.3, 1.2), _rnd(-1, 1))
			e.sprite("spark03", q + Vector3.UP * 0.8, _rnd(0.15, 0.3), Color(1, 0.7, 0.4), _rnd(24, 39) * T, {vel = d * 4.0, acel = Vector3(0, -12, 0)})
		luz_chao(e, q, Color(1, 0.4, 0.1), 1.5, 0.8)


static func _bola_de_energia(e: EfeitoMU, de: Vector3, alvo) -> void:
	var a := de + Vector3.UP * 1.0
	var b := _peito(alvo)
	var tempo := minf(a.distance_to(b) / v(60), 20 * T)
	var n := e.voar(a, b, tempo, func(q): e.sprite("spark03", q, 0.32 * 6, Color(0.6, 0.7, 1), 0.3))
	e.tarefa(T, tempo, func(ef, _i):
		if not EfeitoMU.voando(n):
			return
		ef.sprite("thunder01", n.global_position, 0.64 * _rnd(0.6, 1.3), BRANCO, 0.2, {giro = _rnd(0, TAU)})
		ef.sprite("spark03", n.global_position, 0.32 * 4, Color(0.6, 0.7, 1), 0.12))
	luz_chao(e, a, Color(0.3, 0.4, 1), 1.2, tempo, {segue = n})


static func _decadencia(e: EfeitoMU, para: Vector3) -> void:
	for k in 2:
		var de := para + Vector3(_rnd(2, 3), _rnd(5, 8), _rnd(-0.5, 0.5))
		var tempo := de.distance_to(para) / v(_rnd(50, 100))
		var n := e.voar(de, para, tempo, func(q):
			var anel := e.modelo("inferno01", q, 0.3, Color(0.3, 1, 0.3), 12 * T * 2, {tam1 = 0.3 + 0.04 * 24, some = 0.5})
			for i in 15:
				fumaca(e, q + Vector3(_rnd(-1, 1), 0.3, _rnd(-1, 1)), Color(0.1, 0.5, 0.1), 1.0, 1.0)
			pedras(e, q, 6)
			explosao(e, q + Vector3.UP * 0.8, 1.8, Color(0.6, 1, 0.5)))
		e.tarefa(T, tempo, func(ef, _i):
			if not EfeitoMU.voando(n):
				return
			var q := n.global_position
			ef.sprite("flare01", q, 0.64 * 3, Color(0.5, 0.5, 1), T * 1.5, {some = 0.0})
			ef.sprite("shiny02", q, 0.32 * _rnd(3, 4), BRANCO, T * 1.5, {giro = _rnd(0, TAU), some = 0.0})
			fogo(ef, q, Color(0.1, 1, 0)))
		cauda(e, "smoke01", 1.0, Color(0.3, 0.6, 0.3), tempo + 0.3, 10, func(_t): return n.global_position if EfeitoMU.voando(n) else para)
	luz_chao(e, para, Color(0.3, 1, 0.3), 2.5, 1.0)


static func _tempestade_de_gelo(e: EfeitoMU, para: Vector3) -> void:
	for i in 10:
		var de := para + Vector3(_rnd(-1.5, 1.5) + 1.0, 6.0 + _rnd(0, 0.5) * i * 0.2, _rnd(-1.5, 1.5))
		var fim := Vector3(de.x - 1.0, para.y, de.z)
		var tempo := (de.y - para.y) / v(_rnd(30, 60))
		var n := e.voar(de, fim, tempo, func(q):
			fumaca(e, q + Vector3.UP * 0.2, Color(0.24, 0.28, 0.8), 1.2, 1.0)
			e.modelo("blizzard", q, 0.5, BRANCO, 20 * T, {some = 1.0})
			if randf() < 0.2:
				e.modelo("ice02", q + Vector3.UP * 0.3, 0.8, BRANCO, 1.0, {vel = Vector3(_rnd(-1, 1), 3, _rnd(-1, 1)), acel = Vector3(0, -12, 0), vgiro = 8.0}))
		e.modelo("blizzard", de, 0.5, BRANCO, tempo + 0.05, {segue = n, entra = 0.6, some = 0.0})
		# por tick: fumaca (BITMAP_SMOKE 0, 1,5), Shiny02 e a luz (BITMAP_LIGHT = flare01) que
		# clareia 0,1 por tick ate ficar branca
		e.tarefa(T, tempo, func(ef, i):
			if not EfeitoMU.voando(n):
				return
			var q := n.global_position
			var luz := minf(0.1 * (i + 1), 1.0)
			fumaca(ef, q, Color(0.55, 0.6, 0.7), 0.64 * 1.5, 20 * T)
			ef.sprite("shiny02", q, 0.64 * _rnd(0.8, 1.4), Color(luz, luz, luz), T * 2, {giro = _rnd(0, TAU)})
			ef.sprite("flare01", q, 0.64, Color(luz, luz, luz), T * 2, {giro = _rnd(0, TAU)}))
	luz_chao(e, para, Color(0.3, 0.5, 1), 3.0, 1.5)


# --- cavaleiro e gladiador ---------------------------------------------------------

# Twisting Slash (MODEL_SKILL_WHEEL1 e 2): 5 copias da arma, uma por tick, saindo da frente do dono (0,-150
# girado pelo angulo dele; lanca a 180) e dando a volta a 18 graus por tick, 1 m acima. RenderWheelWeapon deita a
# arma (Angle[1] = 90) e gira ela no proprio cabo, no eixo de cima: Angle[2] + Direction[2], com o Direction
# descendo 30 por tick (48 graus por tick no total, no mesmo sentido da volta)
static func _giro(e: EfeitoMU, quem, b: Boneco, frente: Vector3) -> void:
	await e.get_tree().create_timer(0.2).timeout
	if not is_instance_valid(e) or typeof(quem) != TYPE_OBJECT or not is_instance_valid(quem):
		return
	var a0 := atan2(frente.x, frente.z)
	var raio := 1.8 if b and str(b._equip.get(0, "")).begins_with("3,") else 1.5
	for i in 5:
		var arma: Node3D = b.arma_copia() if b else null
		var alfa: float = [1.0, 0.6, 0.5, 0.4, 0.3][i]
		var p: Dictionary
		if arma:
			var suporte := Node3D.new()
			suporte.add_child(arma)
			suporte.rotation_degrees = Vector3(-90, 0, 0)   # coordenadas do MU (z pra cima) pro Godot
			suporte.scale = Vector3.ONE * 0.01
			p = e.no_pronto(suporte, _pos(quem), 1.0, Color(alfa, alfa, alfa), 25 * T,
				{some = 0.4, base = Basis(Vector3.BACK, -PI / 2)})   # Angle[1] = 90 do MU
		else:
			p = e.sprite("flare01", _pos(quem), 1.0, Color(1, 0.8, 0.6, alfa), 25 * T)
		var atraso := i * T
		p.anda = func(pp, _k):
			var n: float = maxf(pp.t - atraso, 0.0) / T
			var ang := a0 - deg_to_rad(18.0) * n
			var centro: Vector3 = _pos(quem) if is_instance_valid(quem) else pp.no.global_position
			pp.no.global_position = centro + Vector3(sin(ang) * raio, 1.0, cos(ang) * raio)
			pp.giro = ang - deg_to_rad(30.0) * (n + 1.0)
	e.tarefa(T, 25 * T, func(ef, i):
		if not is_instance_valid(quem):
			return
		var ang: float = a0 - deg_to_rad(18.0) * i
		var q := _pos(quem) + Vector3(sin(ang) * raio, 1.0, cos(ang) * raio)
		ef.sprite("flare01", q, 0.64 * 2, Color(1, 0.8, 0.6), T * 3)
		if i % 2 == 0:
			fumaca(ef, q, Color(0.35, 0.35, 0.4), 0.7, 0.6)
		for k in 2:
			ef.sprite("spark01", q, 0.2, Color(1, 0.9, 0.7), 0.3, {vel = Vector3(_rnd(-2, 2), _rnd(1, 4), _rnd(-2, 2))}))


# Rageful Blow: estouro na frente e o chao rachando em volta
static func _furia(e: EfeitoMU, de: Vector3, frente: Vector3) -> void:
	await e.get_tree().create_timer(9 * T).timeout
	if not is_instance_valid(e):
		return
	var p := de + frente * 0.8
	p.y = _chao_em(e, p)
	explosao(e, p + Vector3.UP * 0.5, 1.2)
	_faiscas(e, p + Vector3.UP * 0.5, 8, Color(1, 0.8, 0.5))
	e.modelo("flashing", p, 1.0, BRANCO, 0.6, {tam1 = 1.0 + 1.2 * 15 * 0.1, some = 0.7})
	for k in ["earthquake01", "earthquake02", "earthquake03"]:
		e.modelo(k, p, 1.5, BRANCO, 1.6, {some = 0.5, uv_vel = Vector2(0, 0.5)})
	for i in 5:
		var a := deg_to_rad(72.0 * i)
		var q := p + Vector3(sin(a), 0, cos(a)) * _rnd(1.0, 2.5)
		q.y = _chao_em(e, q)
		for k in ["earthquake04", "earthquake05"]:
			e.modelo(k, q, _rnd(0.4, 0.9), BRANCO, 1.6, {giro = a, some = 0.5})
	luz_chao(e, p, Color(1, 0, 0), 3.0, 1.4)
	pedras(e, p, 6)
	await e.get_tree().create_timer(T).timeout
	if not is_instance_valid(e):
		return
	for i in 5:
		var q := p
		var a := deg_to_rad(72.0 * i + 36.0)
		for k in 4:
			a += deg_to_rad(_rnd(50, 80) * (1 if randf() < 0.5 else -1)) * 0.4
			q += Vector3(sin(a), 0, cos(a)) * _rnd(0.85, 1.0)
			q.y = _chao_em(e, q)
			e.modelo("earthquake0%d" % (7 + k % 2), q, 1.0, BRANCO, 1.4 - k * 0.1, {giro = a, some = 0.5, entra = 0.05})


# Death Stab (AttackStage AT_SKILL_DEATHSTAB): nos ticks 2 a 8, 3 fitas vermelhas por tick
# (MODEL_SPEARSKILL 2) que vem de 14 tiles atras e se juntam na frente; nos ticks 6 a 12, de 2
# em 2, duas lancas de luz (MODEL_SPEAR 1, vivem 10 ticks) na ponta da arma, cada uma soltando
# por tick uma espiral azul BITMAP_FLARE 12 (70 ticks, 50 caudas, raio 26, anda 4/tick pra
# frente e desce 0,3/tick): juntas fazem a broca azul. O alvo toma o choque por 35 ticks.
static func _estocada(e: EfeitoMU, quem, b: Boneco, frente: Vector3, alvo) -> void:
	var ponta := func(): return b.ponta_arma() if b and is_instance_valid(b) else _pos(quem) + Vector3.UP * 1.2
	var lado := frente.cross(Vector3.UP).normalized()
	var foco: Vector3 = _pos(quem) + Vector3.UP * 1.2 + frente * 3.0
	# 10/11 ("o Death Stab esta reduzindo muito o fps"): eram 3 golpes seguidos = 255 fitas vivas, cada uma uma
	# malha e uma chamada de desenho. Agora 1 fita por tique na energia que junta (mais larga) e 3 por lanca na
	# espiral (eram 10 no mesmo caminho, atrasadas um tique: a mais larga cobre o mesmo desenho). testes/perf_estocada.gd
	for tick in range(2, 9):
		for i in 1:
			var ini := _pos(quem) - frente * _rnd(11, 17) + lado * _rnd(-3, 3) + Vector3.UP * _rnd(-1.8, 4.2)
			var bambo := Vector3(_rnd(-1, 1), _rnd(-0.5, 0.5), _rnd(-1, 1))
			var vida := (10 + i) * T
			var atraso := (tick - 2) * T
			cauda(e, "nskill", 0.9, Color(1, 0.3, 0.3), vida + atraso, 5, func(t):
				var k := clampf((t - atraso) / vida, 0, 1)
				return ini.lerp(foco, k) + bambo * sin(k * PI))
	await e.get_tree().create_timer(6 * T).timeout
	e.get_tree().create_timer(4 * T).timeout.connect(func():
		if is_instance_valid(e):
			_choque_estocada(e, alvo))
	for tick in range(6, 13, 2):
		if not is_instance_valid(e):
			return
		var base: Vector3 = ponta.call() + frente * (1.0 + (tick - 8) * 0.1)
		for lanca in 2:
			e.sprite("flare01", base, 0.8, Color(0.3, 0.3, 1), 10 * T)
			for k in 3:
				var atraso := k * 3 * T
				var fase := _rnd(0, 360)
				cauda(e, "flare", 1.8, Color(0.12, 0.12, 1), 70 * T + atraso, 25, func(t):
					var tk := maxf(t - atraso, 0.0) / T
					var a := (fase + 70.0 - tk) * 0.1
					return base + frente * 0.04 * tk + lado * (-cos(a) * 0.26) + Vector3.UP * (sin(a) * 0.26 - (20.0 + tk) * 0.003),
					{some = 0.3})
		await e.get_tree().create_timer(2 * T).timeout


# m_byHurtByDeathstab: o alvo do Death Stab com raios em volta por 35 ticks
static func _choque_estocada(e: EfeitoMU, alvo) -> void:
	if typeof(alvo) == TYPE_OBJECT and is_instance_valid(alvo) and alvo is Entidade:
		e.tarefa(T * 2, 35 * T, func(ef, _i):
			if not is_instance_valid(alvo):
				return
			var c := _pos(alvo)
			var h := (alvo as Entidade).boneco.altura if (alvo as Entidade).boneco else 1.7
			for k in 3:
				var a := c + Vector3(_rnd(-0.3, 0.3), _rnd(0.1, h), _rnd(-0.3, 0.3))
				ef.fita("jointthunder01", a, a + Vector3(_rnd(-0.5, 0.5), _rnd(-0.5, 0.5), _rnd(-0.5, 0.5)), 0.2, BRANCO, T * 2, {raio = 0.2, pedacos = 4, some = 0.0}))


# Impale: energia juntando na ponta, espiral pra frente e 3 lancas de luz
static func _empalar(e: EfeitoMU, de: Vector3, b: Boneco, frente: Vector3) -> void:
	var ponta: Vector3 = b.ponta_arma() if b else de + Vector3.UP * 1.2
	for i in 12:
		var dirr := Vector3(_rnd(-1, 1), _rnd(-1, 1), _rnd(-1, 1)).normalized()
		var ini := ponta + dirr
		e.fita("jointenergy01", ini, ponta, 0.08, Color(1, 1, 0.5), 12 * T, {some = 0.5,
			anda = func(p, k): p.fita[0] = ini.lerp(ponta, k * k)})
	await e.get_tree().create_timer(4 * T).timeout
	if not is_instance_valid(e):
		return
	var base := de + frente * 0.5 + Vector3.UP * 1.1
	for lado in [0.0, PI]:
		cauda(e, "flare", 0.5, BRANCO, 1.6, 30, func(t):
			var a: float = lado + t * 15.0
			var r := lerpf(0.97, 0.26, clampf(t / 1.2, 0, 1))
			return base + frente * v(2) * t * 2 + frente.cross(Vector3.UP) * cos(a) * r + Vector3.UP * sin(a) * r)
	await e.get_tree().create_timer(5 * T).timeout
	if not is_instance_valid(e):
		return
	for i in 3:
		var q := de + frente * 1.45 + Vector3.UP * 1.1 + Vector3(_rnd(-0.3, 0.3), _rnd(-0.3, 0.3), _rnd(-0.3, 0.3))
		e.modelo("ridingspear01", q, 1.5, Color(0.6, 0.6, 0.6), 20 * T, {dir = frente, vel = frente * v(5), some = 0.8})


# Fire Slash: leque de motion_blur_r2 varrendo 187 graus na frente
static func _corte_de_fogo(e: EfeitoMU, quem, b: Boneco, frente: Vector3) -> void:
	var mao: Vector3 = b.ponta_arma() if b else _pos(quem) + Vector3.UP * 1.2
	for i in 6:
		var dirr := Vector3(_rnd(-1, 1), _rnd(-1, 1), _rnd(-1, 1)).normalized()
		e.sprite("spark03", mao + dirr * 1.2, 0.3, BRANCO, 0.25, {vel = -dirr * 4.8})
	e.sprite("shiny02", mao, 0.32 * 3, BRANCO, 0.4, {giro = _rnd(0, TAU), vgiro = 4.0})
	await e.get_tree().create_timer(3 * T).timeout
	if not is_instance_valid(e):
		return
	var c := _pos(quem) + Vector3.UP * 1.0
	var a0 := atan2(frente.x, frente.z) + deg_to_rad(95)
	var fim := e.fita("motion_blur_r2", func(): return [], null, 1.5, BRANCO, 20 * T, {some = 0.5})
	var pts := []
	for k in 18:
		var a := a0 - deg_to_rad(11.0 * k)
		pts.append(c + Vector3(sin(a), 0, cos(a)) * 1.45)
	fim.anda = func(p, _k):
		var mostra := mini(int(p.t / T * 8) + 2, pts.size())
		p.fita[0] = func(): return pts.slice(0, mostra)
	for k in range(0, 18, 3):
		fogo(e, pts[k])


# Power Slash: 5 ondas (Magic02) em leque correndo pra frente
static func _corte_de_poder(e: EfeitoMU, de: Vector3, frente: Vector3) -> void:
	await e.get_tree().create_timer(0.15).timeout
	if not is_instance_valid(e):
		return
	for g in [-40.0, -20.0, 0.0, 20.0, 40.0]:
		var d := frente.rotated(Vector3.UP, deg_to_rad(g))
		var n := e.voar(de + d * 0.5, de + d * v(60) * 20 * T, 20 * T)
		e.modelo("magic02", de + d * 0.5, 1.0, Color(0.5, 0.5, 0.5), 20 * T, {segue = n, dir = d, uv_vel = Vector2(0, 5), some = 0.6})
		e.tarefa(T * 2, 20 * T, func(ef, _i):
			if EfeitoMU.voando(n):
				ef.sprite("flare01", n.global_position + Vector3.UP * 0.4, 0.64 * 3.5, Color(0.3, 0.6, 1), T * 3)
				ef.sprite("shiny02", n.global_position + Vector3.UP * 0.4, 0.32 * 1.5, BRANCO, T * 3, {giro = _rnd(0, TAU)}))
	luz_chao(e, de + frente * 2, Color(0.3, 0.5, 1), 2.0, 0.8)


# --- elfa ---------------------------------------------------------------------------

static func flecha(e: EfeitoMU, de: Vector3, d: Vector3, ate: float, ao_chegar := Callable(), modelo := "arrow01") -> Node3D:
	var a := de + Vector3.UP * 1.35 + d * 0.6
	var tempo := ate / v(70)
	var n := e.voar(a, a + d * ate, tempo, func(q): if ao_chegar.is_valid(): ao_chegar.call())
	e.modelo(modelo, a, 0.8, BRANCO, tempo + 0.05, {segue = n, dir = d, some = 0.0, soma = [1]})
	e.tarefa(T * 2, tempo, func(ef, _i):
		if EfeitoMU.voando(n):
			ef.sprite("fire01", n.global_position, 0.3, Color(0.8, 0.5, 0.2), 0.25, {giro = _rnd(0, TAU), tam1 = 0.1}))
	return n


static func _flechas(e: EfeitoMU, de: Vector3, frente: Vector3, para: Vector3, graus: Array, ao_chegar := Callable()) -> void:
	var dist := clampf(Vector2(para.x - de.x, para.z - de.z).length(), 1.0, 8.0)
	for i in graus.size():
		flecha(e, de, frente.rotated(Vector3.UP, deg_to_rad(graus[i])), dist, ao_chegar if i == 0 else Callable())


static func _gelo_flecha(e: EfeitoMU, p: Vector3) -> void:
	e.modelo("ice01", p, 0.8, Color(0.5, 0.5, 0.5), 2.0, {ritmo = 1.0, some = 0.3})
	for i in 3:
		fumaca(e, p + Vector3(_rnd(-0.3, 0.3), 0.3, _rnd(-0.3, 0.3)), Color(0.5, 0.6, 0.8), 0.7)


static func _penetrar(e: EfeitoMU, de: Vector3, frente: Vector3, _para: Vector3) -> void:
	var junta := de + frente * 1.0 + Vector3.UP * 1.5
	e.sprite("shiny02", junta, 0.32 * 4, BRANCO, 10 * T * 2, {giro = _rnd(0, TAU), vgiro = 5.0})
	for i in 8:
		var dirr := Vector3(_rnd(-1, 1), _rnd(-1, 1), _rnd(-1, 1)).normalized()
		e.sprite("spark03", junta + dirr * 1.2, 0.3, BRANCO, 0.3, {vel = -dirr * 4})
	await e.get_tree().create_timer(0.35).timeout
	if not is_instance_valid(e):
		return
	var n := flecha(e, de, frente, 10.0)
	e.modelo("piercing", n.global_position, 1.0, BRANCO, 10.0 / v(70), {segue = n, dir = frente, vgiro = deg_to_rad(90) / T, some = 0.0})
	var lado := frente.cross(Vector3.UP)
	for a0 in [0.0, PI / 2, PI, deg_to_rad(240)]:
		cauda(e, "flare02", 0.2, Color(0.5, 0.5, 0.5), 10.0 / v(70) + 0.4, 20, func(t):
			if not EfeitoMU.voando(n):
				return Vector3.ZERO
			var a: float = a0 + t * 20.0
			return n.global_position + lado * cos(a) * 0.18 + Vector3.UP * sin(a) * 0.18)


# Heal, Greater Defense, Greater Damage: circulo no chao abrindo e riscos de luz caindo
static func _circulo_buff(e: EfeitoMU, alvo, cor: Color, fitas: bool) -> void:
	var p := _pos(alvo)
	e.chao("magic_ground2", p, 0.2, cor, 20 * T, {tam1 = 3.0, some = 0.25, vgiro = 1.5, segue = alvo if typeof(alvo) == TYPE_OBJECT else null})
	e.tarefa(T, 20 * T, func(ef, _i):
		for k in 3:
			var d := Vector3(_rnd(-1, 1), _rnd(0.2, 1), _rnd(-1, 1)).normalized() * 2.0
			var ini := p + Vector3.UP * 1.2 + d
			var fim := p + Vector3.UP * 1.2
			ef.fita("jointenergy01", ini, ini.lerp(fim, 0.3), 0.1, BRANCO, 12 * T, {some = 0.5,
				anda = func(pp, k2): pp.fita[0] = ini.lerp(fim, k2); pp.fita[1] = ini.lerp(fim, minf(k2 + 0.3, 1.0))}))
	if fitas and typeof(alvo) == TYPE_OBJECT:
		for i in 5:
			var fase := _rnd(0, TAU)
			var vel := _rnd(1.5, 2.5)
			cauda(e, "flareblue", 0.2, Color(0.4, 0.8, 0.2), 3.0, 30, func(t):
				if not is_instance_valid(alvo):
					return Vector3.ZERO
				var a: float = fase + t * vel
				return _pos(alvo) + Vector3(sin(a) * 0.8, 1.1 + sin(a * 1.7 + fase) * 0.6, cos(a * 1.3) * 0.8)
			, {some = 0.3})

# --- skills da batalha do castelo (rodada 26, ZzzCharacter.cpp e ZzzEffectJoint.cpp) ---

# Stun: BITMAP_FLASH 7 abre 3 BITMAP_FLASH 6 (um no meio e um a 100 de cada lado, 50 pra frente), cada um
# nasce 130 acima e corre 40 por tick pra frente subindo um pouco, 25 ticks, 30 caudas, luz (0,8; 0,8; 1)
static func _atordoar(e: EfeitoMU, de: Vector3, frente: Vector3) -> void:
	var lado := frente.cross(Vector3.UP).normalized()
	for i in 3:
		var ini := de + lado * (i - 1) * 1.0 + frente * 0.5 + Vector3.UP * 1.3
		var sobe := sin(deg_to_rad(_rnd(70, 73))) * 0.1
		cauda(e, "flashing", 0.4, Color(0.8, 0.8, 1.0), 25 * T, 30, func(t):
			var k: float = t / T
			return ini + frente * 0.4 * k + Vector3.UP * sobe * k, {some = 0.4})


# Cancel Stun e Cancel Invisibility: BITMAP_FLASH 0 e 1, 1200 acima do alvo, cai de 70 por tick somando 20
# a cada tick ate entrar 150 no chao (so quando o alvo nao e quem usou)
static func _raio_que_cai(e: EfeitoMU, quem, alvo) -> void:
	if typeof(alvo) != TYPE_OBJECT or alvo == quem or not _vivo(alvo):
		return
	var p := _pos(alvo)
	var topo := p + Vector3.UP * 12.0
	cauda(e, "flashing", 1.2, BRANCO, 40 * T, 10, func(t):
		var k: float = t / T
		return topo - Vector3.UP * minf(0.7 * k + 0.1 * k * k, 13.5), {some = 0.3})
	e.chao("magic_ground2", p, 0.5, Color(0.8, 0.8, 1.0), 14 * T, {tam1 = 2.0, some = 0.5, vgiro = 2.0})


# Swell Mana: 36 BITMAP_JOINT_SPIRIT 21 a 100 de altura, um a cada 10 graus, inclinados 10 graus pra baixo,
# e 2 BITMAP_MAGIC+1 10 (o circulo azul no chao) em quem usou
static func _anel_de_espiritos(e: EfeitoMU, quem) -> void:
	var p := _pos(quem)
	var azul := Color(0.3, 0.5, 1.0)
	for k in 2:
		e.chao("magic_ground2", p, 0.4, azul, 20 * T, {tam1 = 3.0, some = 0.3, vgiro = 1.5 * (1 - 2 * k), segue = quem if typeof(quem) == TYPE_OBJECT else null})
	for i in 36:
		var d := Vector3(sin(deg_to_rad(i * 10.0)), 0, cos(deg_to_rad(i * 10.0)))
		var ini := p + Vector3.UP * 1.0
		cauda(e, "jointspirit01", 0.6, azul, 20 * T, 8, func(t):
			var k: float = t / T
			return ini + d * 0.25 * k - Vector3.UP * 0.04 * k, {some = 0.5})


# Invisibility: BITMAP_MAGIC+1 6 no alvo (o circulo que gira e some)
static func _sumir(e: EfeitoMU, alvo) -> void:
	if not _vivo(alvo):
		return
	e.chao("magic_ground2", _pos(alvo), 2.0, Color(0.6, 0.6, 1.0), 25 * T, {tam1 = 0.3, some = 0.6, vgiro = 3.0, segue = alvo if typeof(alvo) == TYPE_OBJECT else null})
	e.sprite("flare01", _pos(alvo) + Vector3.UP * 1.0, 2.5, Color(0.5, 0.5, 1.0), 12 * T, {tam1 = 0.2, some = 0.6})


# --- teleporte (CreateTeleportBegin / CreateTeleportEnd) -----------------------------

# BITMAP_SPARK+1 efeito: 10 ticks, cada tick uma coluna de 18 faiscas (Spark03, escala 6,
# a de baixo 12) de 24 em 24 unidades, cada uma saindo pra um lado a 50/tick e encolhendo 2/tick.
# sumir: Alpha -0.1 por tick (Begin); senao volta a aparecer (End).
static func teleporte(e: EfeitoMU, quem, sumir := true) -> void:
	e.tarefa(T, 9 * T, func(ef, i):
		if not _vivo(quem):
			return
		var p := _pos(quem)
		var luz: float = (10 - i) * 0.1
		for j in 18:
			var esc := 12.0 if j == 0 else 6.0
			ef.sprite("spark03", p + Vector3.UP * 0.24 * (j + 1), 0.32 * esc, Color(luz, luz, luz), esc / 2.0 * T,
				{vel = Vector3(_rnd(-1, 1), _rnd(-1, 1), _rnd(-1, 1)).normalized() * v(50), tam1 = 0.05, some = 0.0}))
	var b: Boneco = (quem as Entidade).boneco if quem is Entidade else null
	if b == null:
		return
	if not sumir:
		b.visible = true
	# cada teleporte marca o boneco: o sumir de um teleporte velho para quando a chegada vem
	var marca := Time.get_ticks_usec()
	b.set_meta("teleporte", marca)
	e.tarefa(T * 2, 10 * T, func(_ef, i):
		if is_instance_valid(b) and b.get_meta("teleporte", 0) == marca:
			var a: float = 1.0 - i * 0.2 if sumir else i * 0.2
			b.transparente(clampf(a, 0.0, 1.0))
			if sumir and a <= 0.0:
				b.visible = false)
	# a chegada so vem do servidor pro meu personagem e quando ele aceita: se em 1,2 s
	# ninguem trouxe o boneco de volta (outro jogador, teleporte recusado), aparece onde esta
	if sumir:
		e.tarefa(T, 32 * T, func(ef, i):
			if i == 30 and _vivo(quem) and is_instance_valid(b) and b.get_meta("teleporte", 0) == marca:
				teleporte(ef, quem, false))


# --- mago ---------------------------------------------------------------------------

# Power Wave: MODEL_MAGIC2 (Magic02) correndo 60/tick por 20 ticks, 4 fumacas por tick
# (BITMAP_SMOKE 3: 10 ticks, escala 0.8-1.1, saindo a 40-48/tick) e luz azul no chao
static func _onda(e: EfeitoMU, de: Vector3, frente: Vector3) -> void:
	var dura := 20 * T
	var n := e.voar(de, de + frente * v(60) * dura, dura)
	# BlendMeshLight = LifeTime * 0,1: nasce com brilho 2 e apaga ate 0 no fim
	e.modelo("magic02", de, 1.0, Color(2, 2, 2), dura, {segue = n, dir = frente, uv_vel = Vector2(0, 5), some = 1.0})
	e.tarefa(T, dura, func(ef, _i):
		if not EfeitoMU.voando(n):
			return
		for k in 4:
			var d := Vector3(_rnd(-1, 1), _rnd(-0.7, 0.7), _rnd(-1, 1)).normalized()
			ef.sprite("smoke01", n.global_position + Vector3.UP * 0.3, 0.64 * _rnd(0.8, 1.12), Color(0.6, 0.6, 0.6), 10 * T,
				{vel = d * v(_rnd(40, 48)) * 0.25, giro = _rnd(0, TAU), some = 0.6}))
	luz_chao(e, de, Color(0.3, 0.6, 1), 3.0, dura, {segue = n})


# Lance (AT_SKILL_JAVELIN): 3 Javelin girando a 1,5 de altura; 10 ticks quase parados
# (5/tick, giro acelerando), depois disparam (ate 50/tick) e cacam o alvo virando
# Velocity graus por tick (10, +1,5 por tick); no alvo grudam e soltam PoundingBall.
static func _lanca(e: EfeitoMU, quem, frente: Vector3, alvo) -> void:
	var de := _pos(quem) + Vector3.UP * 1.5
	for s in 3:
		var ang: float = deg_to_rad(_rnd(10, 90)) * (s - 1)
		var n := Node3D.new()
		e.add_child(n)
		n.global_position = de
		var st := {p = de, ang = atan2(frente.x, frente.z) + ang, anda = 5.0, vira = 10.0, giro = 2.0, preso = false}
		var lanca := e.modelo("javelin", de, 1.2, BRANCO, 35 * T, {segue = n, tam1 = 1.2 + 0.015 * 35, some = 10.0 / 35.0})
		luz_chao(e, de, Color(1, 0.6, 0.3), 2.0, 35 * T, {segue = n})
		e.tarefa(T, 35 * T, func(ef, i):
			var vida: int = 35 - i
			var mira: Vector3 = _pos(alvo) + Vector3.UP * 1.5 if _vivo(alvo) else st.p
			if vida < 25:
				if vida < 20 and not st.preso:
					var quer := atan2(mira.x - st.p.x, mira.z - st.p.z)
					st.ang += clampf(wrapf(quer - st.ang, -PI, PI), -deg_to_rad(st.vira), deg_to_rad(st.vira))
					if Vector2(mira.x - st.p.x, mira.z - st.p.z).length() < 1.0:
						st.preso = true
				st.vira += 1.5
				st.anda = minf(st.anda + 8.0, 50.0)
				st.giro = _rnd(30, 60)
			else:
				st.giro += 10.0
			if st.preso:
				st.p = mira
				if vida % 3 == 0:
					ef.sprite("poundingball", mira, 0.64 * _rnd(1.28, 2.56), Color(0.5, 0.5, 0.5), 15 * T, {giro = _rnd(0, TAU), some = 0.66})
			else:
				st.p += Vector3(sin(st.ang), 0, cos(st.ang)) * st.anda / 100.0
				if vida < 20:
					ef.sprite("poundingball", st.p, 0.64 * _rnd(1.28, 2.56), Color(0.5, 0.5, 0.5), 15 * T, {giro = _rnd(0, TAU), some = 0.66})
			var h := sin(vida * 0.1) * 0.3 * (s - 1)   # sub 1 e 2 sobem e descem
			n.global_position = st.p + Vector3.UP * h
			lanca.giro += deg_to_rad(st.giro))


# --- elfa ---------------------------------------------------------------------------

# Summon (BITMAP_MAGIC+1 sub 3): o mesmo circulo do Heal, laranja (1, 0.6, 0.4), no fim do
# gesto (AttackTime 1 -> 15). O bicho vem do servidor.
static func _invocar(e: EfeitoMU, quem) -> void:
	await e.get_tree().create_timer(14 * T).timeout
	if is_instance_valid(e) and _vivo(quem):
		_circulo_buff(e, quem, Color(1, 0.6, 0.4), false)


# Multi-Shot: MultiShot03 x2, 01 x3, 02 x2 abrindo na frente (escala 0 -> +0.25/0.2/0.3
# por tick, alfa vida/18, luz 0.8 0.9 1.6), a BladeTonedo 1,2 na frente, e 6 rajadas
# (de 2 em 2 ticks) de uma flecha em +-7/21/35 graus, com brilhos e riscos de faisca.
static func _multiplas(e: EfeitoMU, de: Vector3, frente: Vector3) -> void:
	var cor := Color(0.8, 0.9, 1.0)
	var boca := de + Vector3.UP * 1.35 + frente * 0.6
	for m in [["multishot03", 2, 12, 0.25, -0.2], ["multishot01", 3, 16, 0.2, 0.0], ["multishot02", 2, 13, 0.3, -0.2]]:
		for k in m[1]:
			e.modelo(m[0], boca + frente * m[4], 0.01, cor * (m[2] / 18.0), m[2] * T,
				{tam1 = m[3] * m[2], dir = frente, ritmo = 1.0 / 6.0, some = 1.0})
	var lamina := de + frente * 1.2 + Vector3.UP * 1.45
	e.modelo("bladetonedo", lamina, 1.0, cor, 14 * T, {dir = frente, some = 1.0})
	var st := {ult = -1}
	e.tarefa(T * 2, 10 * T, func(ef, _i):
		var r := randi() % 6
		while r == st.ult:
			r = randi() % 6
		st.ult = r
		var g: float = [7.0, 21.0, 35.0, -7.0, -21.0, -35.0][r]
		var d := frente.rotated(Vector3.UP, deg_to_rad(g))
		flecha(ef, de, d, 6.0)
		for k in 3:
			var q := lamina + Vector3(_rnd(-1, 1), _rnd(-1, 1), _rnd(-1, 1))
			ef.sprite("shiny02", q, 0.32 * _rnd(1.6, 3.0), Color(0.2, 0.3, 1), T * 2, {giro = _rnd(0, TAU)})
			ef.sprite("shiny02", q, 0.32 * _rnd(0.56, 1.05), BRANCO, T * 2, {giro = _rnd(0, TAU)})
			var ini := de + Vector3.UP * _rnd(1.6, 2.4)
			var vel := v(_rnd(14, 69))
			cauda(ef, "spark03", 0.187, BRANCO, _rnd(8, 17) * T, 4, func(t): return ini + d * vel * t, {some = 0.6}))


# --- cavaleiro ----------------------------------------------------------------------

# Crescent Moon Slash (AT_SKILL_RUSH): ate o quadro 5 do golpe, faiscas e fogo nos pes;
# depois a SwordForce: nasce a 1 de altura, cresce 0.9/tick por 3 ticks deixando copias
# (escala 3.5, 5 ticks), anda 10/tick (+2 por tick) e some em 12 ticks soltando faisca e fogo.
static func _lua(e: EfeitoMU, quem, b: Boneco, frente: Vector3, tex := "") -> void:
	if b:
		b.rastro(1.0, BRANCO, "motion_blur_r")
	e.tarefa(T, 17 * T, func(ef, _i):
		if _vivo(quem):
			_faisca_fogo(ef, _pos(quem) + Vector3(_rnd(-0.15, 0.15), 0.2, _rnd(-0.15, 0.15)), frente))
	await e.get_tree().create_timer(17 * T).timeout
	if not is_instance_valid(e) or not _vivo(quem):
		return
	var p0 := _pos(quem) + Vector3.UP * 1.0
	var n := Node3D.new()
	e.add_child(n)
	n.global_position = p0
	var forca := e.modelo("swordforce", p0, 0.01, BRANCO, 15 * T, {segue = n, dir = frente, some = 0.8, tex = tex})
	luz_chao(e, p0, Color(1, 0.8, 0.6), 1.0, 15 * T, {segue = n})
	e.tarefa(T, 15 * T, func(ef, i):
		var tam: float = 0.9 * (i + 1) if i < 3 else 2.7 - 0.05 * (i - 2)
		forca.tam0 = tam
		forca.tam1 = tam
		n.global_position = p0 + frente * (10.0 * i + i * i) / 100.0
		if i < 3:
			ef.modelo("swordforce", n.global_position, 3.5, Color(0.5, 0.5, 0.5), 5 * T, {dir = frente, some = 1.0, tex = tex})
		else:
			_faisca_fogo(ef, n.global_position - Vector3.UP * 1.0, frente))


# BITMAP_JOINT_SPARK (4 riscos curtos pra tras e pra cima) + BITMAP_FIRE sub 2 (10 ticks)
static func _faisca_fogo(e: EfeitoMU, q: Vector3, frente: Vector3) -> void:
	for k in 4:
		var d := (-frente * _rnd(0.2, 1.0) + Vector3.UP * _rnd(0.4, 1.0) + Vector3(_rnd(-0.3, 0.3), 0, _rnd(-0.3, 0.3))).normalized()
		e.sprite("spark01", q, 0.2, BRANCO, _rnd(8, 16) * T, {vel = d * v(_rnd(6, 26)), acel = Vector3(0, -10, 0), some = 0.5})
		e.sprite("fire01", q, 0.64 * _rnd(1.8, 2.1), BRANCO, 10 * T, {giro = _rnd(0, TAU), vel = d * v(_rnd(0, 4)), some = 0.6})


# Strike of Destruction (MODEL_BLOW_OF_DESTRUCTION sub 0 na frente, sub 1 no tile alvo):
# no tick 17 agua (NightWater01) e rachadura (knight_plancrack_a) na frente, uma fila de
# knight_plancrack_b de 55 em 55 rumo ao alvo; no alvo chuva de Waterfall3/5 azul por 10
# ticks, NightWater x2, knight_plancrack_grand e 5-7 pedras. Tremor de 15 a 24.
static func _destruicao(e: EfeitoMU, quem, b: Boneco, frente: Vector3, para: Vector3) -> void:
	if b:
		b.rastro(0.5, BRANCO, "motion_blur_r")
	var lado := frente.cross(Vector3.UP)
	var a := _pos(quem) + frente * 1.0 - lado * 0.2
	a.y = _chao_em(e, a)
	var c := para
	c.y = _chao_em(e, c)
	var azul := Color(0.3, 0.3, 1.0)
	await e.get_tree().create_timer(16 * T).timeout
	if not is_instance_valid(e):
		return
	e.tarefa(T, 9 * T, func(ef, _i):
		for k in 8:   # o cliente solta 15 por tick; 8 da o mesmo volume
			var q := c + Vector3(_rnd(-1.5, 1.5), _rnd(-0.5, 1.5), _rnd(-1.5, 1.5))
			ef.sprite("waterfall5" if randf() < 0.5 else "waterfall3", q, 0.64 * _rnd(1.6, 2.5), Color(0.5, 0.5, 1), 30 * T,
				{vel = Vector3.UP * v(2), acel = Vector3.UP * -v(0.6) / T, tam1 = 0.64 * 3.0, giro = _rnd(0, TAU), some = 0.8})
			if randf() < 0.5:
				fumaca(ef, q, Color(0.6, 0.6, 0.8), 0.64, 0.8))
	await e.get_tree().create_timer(T).timeout
	if not is_instance_valid(e):
		return
	for k in 2:
		e.modelo("nightwater01", a, 0.9, azul, 25 * T, {giro = _rnd(0, TAU), some = 1.0})
	e.modelo("knight_plancrack_a", a + Vector3.UP * 0.1, 1.2 + _rnd(0, 0.45), azul, 25 * T, {giro = _rnd(0, TAU), ritmo = 0.3, some = 0.4})
	var dir := Vector3(c.x - a.x, 0, c.z - a.z)
	var pedacos := int(dir.length() / 1.0) + 1
	var giro0 := atan2(frente.x, frente.z) + PI / 2
	for i in pedacos:
		var q := a + dir.normalized() * 0.55 * i
		q.y = _chao_em(e, q) + 0.15
		var g := deg_to_rad(_rnd(10, 30)) * (1 if i % 2 == 0 else -1)
		e.modelo("knight_plancrack_b", q, 1.0, azul, 25 * T, {giro = giro0 + g, ritmo = 0.3, some = 0.4})
	e.modelo("nightwater01", c, 2.0, azul, 25 * T, {giro = _rnd(0, TAU), some = 1.0})
	e.modelo("nightwater01", c, 1.0, azul, 25 * T, {giro = _rnd(0, TAU), some = 1.0})
	e.modelo("knight_plancrack_grand", c + Vector3.UP * 0.3, 1.2, azul, 40 * T, {giro = _rnd(0, TAU), some = 0.4})
	for i in 5 + randi() % 3:
		var g := _rnd(0, TAU)
		pedras(e, c + Vector3(sin(g), 0, cos(g)) * _rnd(0, 1.5), 1)
	luz_chao(e, c, Color(0.3, 0.3, 1), 2.5, 1.0)


# --- todos (Fenrir) -----------------------------------------------------------------

# Plasma Storm (MODEL_FENRIR_SKILL_THUNDER): de 1,4 na frente e 1,3 de altura, 2 pares de
# raios (largura 100 e 80) pra cada alvo, 20 ticks, refeitos todo tick (MoveHumming de 50
# com tremida); mais 6 espirais BITMAP_FLARE_FORCE de raio em volta de quem soltou.
# tipo: 0 preto, 1 vermelho, 2 azul, 3 dourado (opcao excelente do Fenrir).
static func _plasma(e: EfeitoMU, quem, frente: Vector3, alvos: Array, tipo := 1) -> void:
	var cor_raio := [Color(0.7, 1, 0.7), Color(1, 0.6, 0.6), Color(0.7, 0.7, 1), Color(0.9, 0.9, 0.3),
		Color(0.1, 0.8, 0.1), Color(1, 0.3, 0.2), Color(0.2, 0.3, 1), Color(0.8, 0.8, 0.1)]
	var boca := func(): return _pos(quem) + frente * 1.4 + Vector3.UP * 1.3
	for k in alvos.size():
		var alvo = alvos[k]
		var fim := func(): return (_pos(alvo) if _vivo(alvo) else _pos(quem)) + Vector3.UP * 0.8
		var sub2: int = (3 if k == 0 else 4) + tipo
		for j in 2:
			e.fita("jointthunder01", boca, fim, 1.0, cor_raio[tipo], 20 * T, {raio = 0.4, pedacos = 12, some = 0.5})
			e.fita("jointthunder01" if sub2 < 4 else "flashing", boca, fim, 0.8, cor_raio[mini(sub2, 7)], 20 * T, {raio = 0.4, pedacos = 12, some = 0.5})
	var cor_espiral: Color = cor_raio[mini(tipo, 2)]
	for k in 6:
		var c0: Vector3 = _pos(quem) + frente * (0.1 + _rnd(-0.2, 0.2)) + Vector3.UP * 2.8
		var eixo := Vector3(_rnd(-1, 1), _rnd(-1, 1), _rnd(-1, 1)).normalized()
		var u := eixo.cross(Vector3.UP).normalized() if absf(eixo.y) < 0.99 else Vector3.RIGHT
		var w := eixo.cross(u)
		var pts := []
		for s in 30:
			var a := -deg_to_rad(20.0) * s
			pts.append(c0 + eixo * (3.0 * s + s * s) / 100.0 + (u * cos(a) + w * sin(a)) * maxf(0.8 - 0.025 * s, 0.05))
		var atraso := _rnd(2, 4) * T
		var f := e.fita("jointthunder01", func(): return [], null, 0.6, cor_espiral, 20 * T + atraso, {some = 0.5})
		f.anda = func(p, _k):
			var tk: float = maxf(p.t - atraso, 0.0) / T
			var mostra := mini(int(tk * tk) + 1, pts.size())
			p.fita[0] = func(): return pts.slice(0, mostra)


# --- ossos (indices do MU: 28 mao direita, 29 junto da mao, 37 mao esquerda) -----------

static func _pos_osso(b: Boneco, k: int) -> Vector3:
	return b.esqueleto.global_transform * b.esqueleto.get_bone_global_pose(k).origin


static func _osso(b: Boneco, i: int) -> Vector3:
	if b and is_instance_valid(b) and b.esqueleto:
		var k := b.esqueleto.find_bone("osso%d" % i)
		if k >= 0:
			return _pos_osso(b, k)
	if b and is_instance_valid(b):
		return b.global_position + Vector3.UP * b.altura * 0.6
	return Vector3.ZERO


# indices do esqueleto (de, ate, passo) que existem
static func _ossos(b: Boneco, de := 0, ate := 999, passo := 1) -> Array:
	var r := []
	if b and is_instance_valid(b) and b.esqueleto:
		for i in range(de, mini(ate, b.esqueleto.get_bone_count()), passo):
			r.append(i)
	return r


# --- Nova ---------------------------------------------------------------------------

# Nova (58, comeco): o mago carregando (PLAYER_SKILL_HELL_BEGIN). Cada tick: luz azul
# (BITMAP_LIGHT tipo 6) em 20 ossos, mais forte a cada estagio, e 3 riscos de energia
# (CreateForce, BITMAP_JOINT_HEALING tipo 8) vindo de 5 tiles pro corpo.
# Para quando a Nova sai (_nova poe ativo = false). Estagio: meta "nova_estagio" do
# servidor (sobe 1 a cada 500 ms, ate 12); sem ela, conta pelo tempo.
static func _nova_carga(e: EfeitoMU, quem, b: Boneco) -> void:
	var estado := {ativo = true}
	if quem is Node:
		(quem as Node).set_meta("nova_carga", estado)
	var t0 := e.t
	e.tarefa(T, 8.0, func(ef, _i):
		if not estado.ativo or not _vivo(quem):
			return
		var c: int = (quem as Node).get_meta("nova_estagio", mini(int((ef.t - t0) / 0.5), 12)) if quem is Node else mini(int((ef.t - t0) / 0.5), 12)
		# o cliente soma c+1 copias por osso; aqui uma so, mais clara
		var cor := Color(0.3, 0.3, 1) * minf(1.0 + c * 0.35, 4.0)
		var ossos := _ossos(b, 0, 40, 2)
		for k in ossos:
			var tam := 0.64 * (1.3 + c * 0.08) * _rnd(0.5, 1.0)
			var vida := _rnd(10, 19) * T
			ef.sprite("flare01", _pos_osso(b, k), tam, cor, vida,
				{vel = Vector3(0, v(2.5), 0), tam1 = tam * pow(0.95, vida / T), giro = _rnd(0, TAU), some = 0.8})
		if ossos.is_empty():
			ef.sprite("flare01", _peito(quem), 0.64 * 3, cor, 10 * T, {some = 0.8})
		var fim := _pos(quem) + Vector3.UP
		for k in 3:
			var a := deg_to_rad(_rnd(0, 90))
			var h := deg_to_rad(_rnd(0, 360))
			var ini := _pos(quem) + Vector3(sin(h) * cos(a) * 5.0, sin(a) * 5.0 + 1.2, cos(h) * cos(a) * 5.0)
			var dist := maxf(ini.distance_to(fim), 0.1)
			var cor2 := Color(0.5, 0.5, _rnd(0.5, 1.0))
			# velocidade 0 subindo 4 por tick: n ticks andam 2 n (n + 1) unidades
			var cab := func(t: float) -> Vector3:
				var n: float = t / T
				return ini.lerp(fim, clampf(2.0 * n * (n + 1.0) / (dist * 100.0), 0.0, 1.0))
			cauda(ef, "jointenergy01", 0.1, cor2, 17 * T, 3, cab, {some = 0.35})
			ef.sprite("flare01", ini, 0.64, cor2, 17 * T, {some = 0.35,
				anda = func(p, _k): p.no.global_position = cab.call(p.t)}))


# Nova (40): solta (PLAYER_SKILL_HELL_START). Por (estagio + 1) ticks, 36 espiritos azuis
# (BITMAP_JOINT_SPIRIT tipo 6, somados) saem a 1 tile de altura em direcoes sorteadas,
# 50 unidades/tick acelerando 5/tick, 20 ticks; luz flare01 crescendo de 4 a 8; so 1 em 5
# deixa rastro. No ultimo tick, um anel regular de 36 (tipo 7, so luz) a 10/tick.
static func _nova(e: EfeitoMU, quem) -> void:
	var estagio := 12
	if quem is Node:
		var no := quem as Node
		if no.has_meta("nova_carga"):
			no.get_meta("nova_carga").ativo = false
			no.remove_meta("nova_carga")
		estagio = no.get_meta("nova_estagio", 12)
	var cor := Color(0.3, 0.3, 1)
	luz_chao(e, _pos(quem), cor, 5.0, (estagio + 20) * T)
	for tick in estagio + 1:
		if tick > 0:
			await e.get_tree().create_timer(T).timeout
			if not is_instance_valid(e):
				return
		var c := _pos(quem) + Vector3.UP
		for i in 36:
			_nova_raio(e, c, deg_to_rad(i * _rnd(10, 19)), v(50), cor, randi() % 5 == 0)
			if tick == estagio:
				_nova_raio(e, c, deg_to_rad(i * 10.0), v(10), cor, false)


static func _nova_raio(e: EfeitoMU, c: Vector3, ang: float, vel: float, cor: Color, rastro: bool) -> void:
	var sobe := deg_to_rad(10.0)
	var d := Vector3(sin(ang) * cos(sobe), sin(sobe), cos(ang) * cos(sobe))
	var a := v(5) / T
	e.sprite("flare01", c, 0.64 * 4, cor, 20 * T, {vel = d * vel, acel = d * a, tam1 = 0.64 * 8, some = 0.5, giro = _rnd(0, TAU)})
	if rastro:
		cauda(e, "jointspirit01", 0.6, cor, 20 * T, 5, func(t): return c + d * (vel * t + 0.5 * a * t * t), {some = 0.5})


# alvo morto pela Nova (m_byDieType): 30 ticks de faiscas azuis saindo dos ossos
# (BITMAP_LIGHT tipo 5: luz x0,9 e tamanho x0,95 por tick). O empurrao pra tras e do jogo.
static func _nova_morte(e: EfeitoMU, alvo) -> void:
	var b: Boneco = (alvo as Entidade).boneco if alvo is Entidade else null
	e.tarefa(T, 30 * T, func(ef, _i):
		if not _vivo(alvo):
			return
		var ossos := _ossos(b, 0, 32)
		for k in 10:
			var q := _pos_osso(b, ossos.pick_random()) if not ossos.is_empty() else _peito(alvo) + Vector3(_rnd(-0.3, 0.3), _rnd(-0.5, 0.5), _rnd(-0.3, 0.3))
			var tam := 0.64 * _rnd(0.5, 2.5)
			ef.sprite("flare01", q, tam, Color(0.3, 0.3, 1), 20 * T, {tam1 = tam * 0.36, some = 1.0}))


# --- Soul Barrier ---------------------------------------------------------------------

# Soul Barrier (16): 5 fitas flareBlue (MODEL_SPEARSKILL tipo 0) passeando em volta do alvo
# num Lissajous 3D (0,8 tile pros lados, 1,2 pra cima/baixo, centro a 1,2 de altura), rastro
# de 30 ticks que anda junto com o alvo. Largura 0,2 no gesto, 0,5 quando o buff entra
# (o cliente apaga e recria). Dura o buff: de queue_free no EfeitoMU quando o buff sair.
static func _barreira(e: EfeitoMU, alvo, dura := 60.0, largura := 0.5) -> void:
	if not _vivo(alvo):
		return
	for j in 5:
		var semente := randi() % 100000
		var rel: Array = []
		var st := {ult = -1.0}
		var ponto := func(t: float) -> Vector3:
			var f := t * 25.0
			if semente % 2 == 0:
				f = -f
			f += semente * 53731.0
			var a := sin((f + 55555.0) * 0.048)
			var tx := a * cos(f * 0.0613)
			var ty := a * sin(f * 0.0613)
			var tz := cos((f + 55555.0) * 0.048)
			var s2 := sin((f + 11111.0) * 0.1113)
			var c2 := cos((f + 11111.0) * 0.1113)
			var dx := c2 * ty - s2 * tz
			var dy := s2 * ty + c2 * tz
			# MU (x, y, z em cima) -> Godot (x, z, -y)
			return Vector3(dx * 0.8, 1.2 + tx * 1.2, -dy * 0.8)
		e.fita("flareblue", func():
			var c := _pos(alvo)
			return rel.map(func(q): return c + q)
		, null, largura, BRANCO, dura, {cauda = 1.0, some = 0.0, entra = 0.0,
			anda = func(p, _k):
				if not _vivo(alvo):
					p.t = p.vida
					return
				var h: Vector3 = ponto.call(p.t)
				if rel.is_empty() or p.t - st.ult >= T:
					rel.push_front(h)
					st.ult = p.t
					while rel.size() > 30:
						rel.pop_back()
				else:
					rel[0] = h})


# golpe num alvo com Soul Barrier, de um atacante virado pra ele (menos de 10 graus):
# Protect02 (MODEL_MAGIC_CAPSULE2), 20 ticks, apagando nos ultimos 10
static func barreira_golpe(pai: Node3D, alvo, atacante) -> void:
	if pai == null or not _vivo(alvo) or not _vivo(atacante):
		return
	var e := EfeitoMU.criar(pai)
	var d := _pos(atacante) - _pos(alvo)
	d.y = 0
	e.modelo("protect02", _pos(alvo), 0.9, BRANCO, 20 * T, {segue = alvo if typeof(alvo) == TYPE_OBJECT else null, dir = d, some = 0.5})


# --- Infinity Arrow -------------------------------------------------------------------

# Infinity Arrow (77), 40 ticks: ArrowSre02/03/04 no pe do elfo apagando (x0,95 por tick);
# ArrowSre05 na mao (osso 29) crescendo x1,2 por tick, 15 ticks; fitas flare02 laranja
# (BITMAP_FLARE+1 tipo 16) saindo da mao: 10 ticks subindo num circulo de 0,4 tile
# (7 unidades/tick, 10 graus/tick) e voltam pra mao. No cliente sao 8 por tick; aqui 8 a cada 2.
static func _flecha_infinita(e: EfeitoMU, quem, b: Boneco) -> void:
	var seg = quem if typeof(quem) == TYPE_OBJECT else null
	var mao := func() -> Vector3: return _osso(b, 29) if b else _peito(quem)
	for m in [["arrowsre02", ""], ["arrowsre03", ""], ["arrowsre04", "jointspirit03_t"]]:
		e.modelo(m[0], _pos(quem), 1.0, BRANCO, 40 * T, {segue = seg, tex = m[1], some = 0.9, ritmo = 0.3})
	e.modelo("arrowsre05", mao.call(), 1.0, Color(1, 0.5, 0.3), 15 * T, {tam1 = pow(1.2, 15), some = 1.0,
		anda = func(p, _k): if _vivo(quem): p.no.global_position = mao.call()})
	var frente: Vector3 = -(quem as Node3D).global_basis.z if quem is Node3D else Vector3.FORWARD
	var h0 := atan2(frente.x, frente.z)
	var w := deg_to_rad(10.0)
	var r := 0.07 / w
	e.tarefa(T * 2, 40 * T, func(ef, _i):
		if not _vivo(quem):
			return
		for k in 8:
			var a8 := TAU * k / 8.0
			var p0: Vector3 = mao.call() + Vector3(sin(a8) * 0.5, _rnd(-0.3, 0.3), cos(a8) * 0.5)
			var p10 := p0 + Vector3(r * (cos(h0 - w * 10) - cos(h0)), 0.25, r * (sin(h0) - sin(h0 - w * 10)))
			cauda(ef, "flare02", 0.2, Color(1, 0.5, 0.3), 35 * T, 8, func(t):
				var n: float = t / T
				if n <= 10.0:
					var th: float = h0 - w * n
					return p0 + Vector3(r * (cos(th) - cos(h0)), 0.025 * n, r * (sin(h0) - sin(th)))
				return p10.lerp(mao.call() if _vivo(quem) else p10, clampf((n - 10.0) / 6.0, 0.0, 1.0))
			, {some = 10.0 / 35.0}))


# --- Expansion of Wizardry ------------------------------------------------------------

# Expansion of Wizardry (233), 45 ticks: Magic_Powerup no mago (0,7; 0,4; 0,9) apagando nos
# ultimos 20; nos ticks 0, 10 e 20, 2 ShockWave (5 tiles, encolhendo 0,15/tick) e 1 TwLight
# (6 tiles, girando 10 graus/tick) no chao, 30 ticks; ArrowSre06 nas duas maos (40 ticks);
# 15 ticks de fantasmas roxos (2Line_Gost) espiralando pra dentro; nos ultimos 20 ticks,
# luz em todos os ossos apagando.
static func _expansao(e: EfeitoMU, quem, b: Boneco) -> void:
	var seg = quem if typeof(quem) == TYPE_OBJECT else null
	var roxo := Color(0.4, 0.3, 0.9)
	e.modelo("magic_powerup", _pos(quem), 0.9, Color(0.7, 0.4, 0.9), 45 * T, {segue = seg, some = 20.0 / 45.0, ritmo = 0.3})
	e.tarefa(10 * T, 20 * T, func(ef, _i):
		var q := _pos(quem)
		for s in 2:
			ef.chao("shockwave", q, 5.0, roxo, 30 * T, {tam1 = 0.5, entra = 0.33, some = 0.33, segue = seg})
		ef.chao("twlighthik01", q, 6.0, roxo, 30 * T, {tam1 = 1.5, entra = 0.33, some = 0.33, vgiro = deg_to_rad(10) / T, segue = seg}))
	_maos_arrowsre06(e, b)
	e.tarefa(T, 15 * T, func(ef, _i):
		for s in 2:
			_fantasma(ef, quem))
	e.tarefa(T, 45 * T, func(ef, i):
		if i < 25 or b == null or not is_instance_valid(b):
			return
		var k: float = (45 - i) * 0.05
		for o in _ossos(b):
			ef.sprite("flare01", _pos_osso(b, o), 0.64 * 1.5, Color(0.7 * k, 0.3 * k, 0.9 * k), T * 1.5, {some = 0.0}))


# ArrowSre06 nas maos (ossos 28 e 37): cresce x1,05/tick ate faltarem 15 ticks e encolhe
# (aqui um pulso ate 3x); azul (0,2; 0,2; 0,9); 40 ticks
static func _maos_arrowsre06(e: EfeitoMU, b: Boneco) -> void:
	if b == null or not is_instance_valid(b):
		return
	for osso in [28, 37]:
		e.modelo("arrowsre06", _osso(b, osso), 3.0, Color(0.2, 0.2, 0.9), 40 * T, {pulso = true, some = 0.25, ritmo = 0.3,
			anda = func(p, _k): if is_instance_valid(b): p.no.global_position = _osso(b, osso)})


# BITMAP_2LINE_GHOST tipo 1: nasce a 3 tiles, 2 a 3 de altura, 20 a 30 unidades/tick,
# indo 65 graus fora da linha pro centro (espiral pra dentro), 90 graus perto; 25 a 35 ticks
static func _fantasma(e: EfeitoMU, quem) -> void:
	var c0 := _pos(quem)
	var ang := _rnd(0, TAU)
	var st := {p = c0 + Vector3(sin(ang) * 3.0, _rnd(2, 3), cos(ang) * 3.0), t = 0.0}
	var alvo_y: float = st.p.y + _rnd(-1, 1)
	var vel := v(_rnd(20, 30))
	cauda(e, "2line_gost", _rnd(0.2, 0.3), Color(0.3, 0.2, 0.9), _rnd(25, 35) * T, 15, func(t):
		var dt: float = t - st.t
		st.t = t
		var para := Vector3(c0.x - st.p.x, 0, c0.z - st.p.z)
		if para.length() > 0.01:
			var d := para.normalized().rotated(Vector3.UP, deg_to_rad(65.0 if para.length() > 0.6 else 90.0))
			st.p += d * vel * dt
		st.p.y = move_toward(st.p.y, alvo_y, 1.0 * dt)
		return st.p
	, {some = 0.3})


# buff Expansion of Wizardry no ar: flare01 (1,8) em todos os ossos pulsando
# ((|sin t| + 0,2) / 2 x (0,7; 0,3; 0,9)); a cada 6 s, ArrowSre06 nas maos.
# Dura o buff: de queue_free no EfeitoMU quando o buff sair (ou o alvo ficar invisivel).
static func _expansao_aura(e: EfeitoMU, quem, b: Boneco, dura: float) -> void:
	if b == null or not is_instance_valid(b):
		return
	for k in _ossos(b):
		e.sprite("flare01", _pos_osso(b, k), 0.64 * 1.8, Color(0, 0, 0), dura, {some = 0.0,
			anda = func(p, _k):
				if not is_instance_valid(b):
					p.t = p.vida
					return
				p.no.global_position = _pos_osso(b, k)
				var l := (absf(sin(Time.get_ticks_msec() * 0.001)) + 0.2) * 0.5
				p.cor = Color(0.7 * l, 0.3 * l, 0.9 * l)})
	e.tarefa(6.0, dura, func(ef, i):
		if i > 0 and _vivo(quem):
			_maos_arrowsre06(ef, b))


# --- gladiador (Spiral Slash, Mana Rays, Flame Strike, Gigantic Storm) ---------------

# mao direita (osso 33): onde a arma encaixa
static func _mao(b: Boneco, quem) -> Vector3:
	if b and is_instance_valid(b):
		for r in b._rastros.values():
			if is_instance_valid(r) and is_instance_valid(r.arma):
				return r.arma.global_position
	return _pos(quem) + Vector3.UP * 1.1


# Spiral Slash (BITMAP_FLARE 23): 5 fitas de Flare varrendo 2 tiles em volta, em espiral.
# Chave 2 e 3 no quadro 2,3 do gesto (0,4 por tick), 0, 1 e 4 no quadro 5.
static func _espiral(e: EfeitoMU, quem, frente: Vector3) -> void:
	var a0 := atan2(frente.x, frente.z)
	for par in [[2, 6], [3, 6], [0, 13], [1, 13], [4, 13]]:
		_espiral_fita(e, quem, a0, par[0], par[1] * T)


static func _espiral_fita(e: EfeitoMU, quem, a0: float, chave: int, atraso: float) -> void:
	await e.get_tree().create_timer(atraso).timeout
	if not is_instance_valid(e) or not _vivo(quem):
		return
	var alt: float = [2.0, 0.1, 2.0, 0.1, 1.0][chave]
	var lado: float = [-1.0, -1.0, 1.0, 1.0, -1.0][chave]
	var inclina: float = deg_to_rad([3.0, -3.0, 3.0, -3.0, 0.0][chave])
	var centro := _pos(quem) + Vector3.UP * alt
	var vida := 24 - chave   # LifeTime: espera 4-chave, varre 12, encolhe 8
	var st := {yaw = a0 + deg_to_rad([90.0, 90.0, -90.0, -90.0, 180.0][chave]), pitch = 0.0, d1 = 5.0, d2 = 1.0, pts = [], tick = 0}
	var p := e.fita("flare", func(): return st.pts, null, 0.4, BRANCO, vida * T, {some = 10.0 / vida})
	p.anda = func(pp, _k):
		while st.tick < int(pp.t / T):
			st.tick += 1
			var resta: int = vida - st.tick
			if resta >= 20 or (resta < 8 and st.pts.is_empty()):
				continue
			if resta < 8:   # parou: cauda nova na cabeca, a fita encolhe ate ela
				st.pts.push_front(st.pts[0])
				if st.pts.size() > 14:
					st.pts.pop_back()
				continue
			for i in int(st.d2):
				st.d1 += 1.5
				st.yaw += deg_to_rad(st.d1) * lado
				st.pitch += inclina
				st.d1 = minf(st.d1, 15.0)
				st.pts.push_front(centro + Vector3(sin(st.yaw) * cos(st.pitch), -sin(st.pitch), cos(st.yaw) * cos(st.pitch)) * 2.0)
				if st.pts.size() > 14:
					st.pts.pop_back()
				if st.pts.size() >= 14:
					break
			st.d2 += 4.0


# Mana Rays (BITMAP_JOINT_FORCE 4): fita de Hole saindo a 1,3 de altura e acelerando,
# com saca-rolhas de flareBlue e brilho azul na cabeca a cada tick
static func _raios_de_mana(e: EfeitoMU, de: Vector3, frente: Vector3) -> void:
	await e.get_tree().create_timer(15 * T).timeout   # quadro 3 do gesto a 0,2 por tick
	if not is_instance_valid(e):
		return
	var ini := de + Vector3.UP * 1.3
	var lado := frente.cross(Vector3.UP)
	var azul := Color(0.1, 0.6, 1)
	var st := {d = 0.0, vel = 8.0, ac = 3.0}
	cauda(e, "hole", 0.4, BRANCO, 20 * T, 13, func(_t): return ini + frente * st.d / 100.0, {some = 0.5, cauda = 0.0})
	e.tarefa(T, 19 * T, func(ef, i):
		st.d += st.vel
		st.vel += st.ac
		st.ac += 15.5 if i <= 4 else 0.5
		if st.d > 1500.0:   # passou de 15 tiles: nao se ve mais
			return
		var q: Vector3 = ini + frente * st.d / 100.0
		ef.sprite("flare01", q, 0.64 * 1.6, azul, T, {some = 0.0})
		ef.sprite("shiny02", q, 0.32 * 1.5, azul, T, {giro = ef.t * 1.75, some = 0.0})
		var fase := _rnd(0, TAU)
		cauda(ef, "flareblue", 0.3, BRANCO, 15 * T, 15, func(t):
			var l := maxf(15.0 - t / T, 1.0)
			var k := fase + l * 0.8
			return q + frente * v(2) * t + lado * (-cos(k) * l * 0.02) + Vector3.UP * (sin(k) * l * 0.02)
		, {cauda = 0.0, some = 0.3}))


# Flame Strike (MODEL_EFFECT_FLAME_STRIKE): FlameStrike animado na mao (angulo 0, como no
# cliente), entra e sai em 10 ticks; malha 1 troca de linha da folha 4x4 a cada 0,2 s.
# Rastros motion_blur_r e Lava nos quadros 5 a 13 do gesto (0,69 por tick).
static func _golpe_de_chama(e: EfeitoMU, quem, b: Boneco) -> void:
	var mao := func() -> Vector3: return _mao(b, quem)
	e.modelo("flamestrike", mao.call(), 1.0, BRANCO, 25 * T, {ritmo = 0.69, entra = 0.4, some = 0.4,
		anda = func(pp, _k):
			pp.no.global_position = mao.call()
			if pp.has("mats") and pp.mats.size() > 1:
				(pp.mats[1] as ShaderMaterial).set_shader_parameter("uv_desl", Vector2(0, (int(pp.t / 0.2) % 4) * 0.25))})
	if b == null:
		return
	await e.get_tree().create_timer(5 / 17.25).timeout
	if not is_instance_valid(e) or not is_instance_valid(b):
		return
	b.rastro(8 / 17.25 + 0.3, BRANCO, "motion_blur_r")
	cauda(e, "lava", 0.6, BRANCO, 8 / 17.25 + 0.4, 12, func(_t): return b.ponta_arma() if is_instance_valid(b) else Vector3.ZERO, {some = 0.5})


# Gigantic Storm (BITMAP_JOINT_THUNDER efeito): 5 pontos a 2 tiles (72 graus, o 1o atras),
# 20 ticks de raios do ceu (8 tiles), Magic_Ground2, fumaca, pedras e energy02 no chao
static func _tempestade(e: EfeitoMU, de: Vector3, frente: Vector3) -> void:
	await e.get_tree().create_timer(13 * T).timeout   # quadro 7 do gesto a 0,55 por tick
	if not is_instance_valid(e):
		return
	var cor := Color(0.45, 0.45, 0.7)
	for i in 5:
		var q := de - frente.rotated(Vector3.UP, deg_to_rad(72.0 * i)) * 2.0
		q.y = _chao_em(e, q)
		var ceu := q + Vector3.UP * 8.0
		e.tarefa(T, 20 * T, func(ef, k):
			var a := q + Vector3(_rnd(-0.5, 0.5), 0, _rnd(-0.5, 0.5))
			if randf() < 0.5:
				ef.fita("jointthunder01", ceu + Vector3(_rnd(-0.5, 0.5), 0, _rnd(-0.5, 0.5)), a, _rnd(0.1, 0.5), BRANCO,
					_rnd(2, 3) * T, {raio = 0.3, pedacos = 16, some = 0.0})
			if k < 10 and randf() < 0.5:
				ef.chao("magic_ground2", a, 0.0, cor, 20 * T, {tam1 = 3.0, some = 0.25})
			if randf() < 0.25:
				var s := 0.64 * _rnd(2.8, 3.3)
				ef.sprite("smoke01", a, s, cor, 22 * T, {vel = Vector3.UP * v(8.7), tam1 = s * 1.25, giro = _rnd(0, TAU), some = 0.6})
			if randf() < 0.25:
				pedras(ef, q, 1)
			if k < 15 and randf() < 0.2:
				ef.chao("energy02", a, 1.5, Color(0.15, 0.15, 0.4), 30 * T, {some = 0.33}))




# --- Dark Lord ----------------------------------------------------------------------

static func _espera(e: EfeitoMU, s: float) -> bool:
	await e.get_tree().create_timer(s).timeout
	return is_instance_valid(e)


# modelo deitado no chao posto em pe virado pra d (Angle[0] = 90 do cliente)
static func _de_pe(d: Vector3) -> Basis:
	return Basis.looking_at(d, Vector3.UP) * Basis(Vector3.RIGHT, -PI / 2)


# MODEL_DARKLORD_SKILL: a estrela laranja que pisca na mao (2, cruzadas a 45 graus)
static func _estrela_dl(e: EfeitoMU, p: Vector3) -> void:
	for s in [1.0, -1.0]:
		e.modelo("darklordskill", p, 0.2, Color(1, 0.6, 0.3), 10 * T,
			{ritmo = 0.1, base = Basis(Vector3.RIGHT, deg_to_rad(45)) * Basis(Vector3.FORWARD, deg_to_rad(45) * s)})


# MODEL_WAVES: anel em pe que cresce acelerando (0,01 + 0,07 por tick) e apaga /1,5 por tick
static func _onda_dl(e: EfeitoMU, q: Vector3, base: Basis, s0: float, maximo: float, cresce: float, acel: float) -> void:
	e.modelo("m_waves", q, s0, BRANCO, 15 * T, {base = base, some = 0.0, anda = func(p, _k):
		var n: float = p.t / T
		p.tam0 = minf(s0 + cresce * n + acel * 0.5 * n * n, maximo)
		p.tam1 = p.tam0
		var l := pow(1.5, -n)
		p.cor = Color(l, l, l)})


# Force / Force Wave (60, 66): 2 ondas na frente, cada uma com 2 riscos (BITMAP_PIERCING)
# de 6 tiles, e o MODEL_PIERCING2 parado no corpo soltando aneis que crescem
static func _forca(e: EfeitoMU, de: Vector3, frente: Vector3) -> void:
	if not await _espera(e, 12 * T):
		return
	var base := _de_pe(frente)
	for i in 2:
		var q := de + Vector3(_rnd(-0.5, 0.5), 1.3 + _rnd(-0.5, 0.5), _rnd(-0.5, 0.5))
		_onda_dl(e, q, base, _rnd(0.1, 0.6), 2.0, 0.01, 0.07)
		for c in [Color(1, 0.8, 0.6), BRANCO]:
			e.fita("piercing", q, q + frente * 6.0, _rnd(0.7, 1.1), c, 10 * T, {some = 0.0,
				anda = func(p, _k): p.cor = c * pow(1.4, -p.t / T)})
	e.modelo("m_piercing", de + Vector3.UP * 1.0, 1.0, BRANCO, 20 * T, {base = base, some = 0.3})   # vida estimada
	e.tarefa(T, 15 * T, func(ef, i):
		_onda_dl(ef, de, base, (20 - i) * 0.05, 1.5, 0.0, 0.01))


# Fire Burst (61): 3 MODEL_PIER_PART saem da arma (+90, 0, -90 graus) e curvam ate o
# alvo cada vez mais rapido, deixando pecas menores e fogo; estrela na mao
static func _explosao_de_fogo(e: EfeitoMU, quem, b: Boneco, frente: Vector3, alvo) -> void:
	if not await _espera(e, 12 * T):
		return
	var mao: Vector3 = b.ponta_arma() if b else _pos(quem) + Vector3.UP * 1.2
	_estrela_dl(e, mao)
	var sts := []
	for i in 3:
		var alto := 2.0 if i == 0 else 1.0   # topo do alvo (BoundingBoxMax) ou metade
		var st := {q = mao, d = frente.rotated(Vector3.UP, deg_to_rad([90.0, 0.0, -90.0][i])), ult = 0.0, chegou = false}
		sts.append(st)
		e.modelo("pierpart", mao, 1.2, BRANCO, 20 * T, {dir = st.d, some = 0.15, anda = func(p, _k):
			var dt: float = p.t - st.ult
			st.ult = p.t
			var meta := _pos(alvo).lerp(_peito(alvo), alto)
			var falta: Vector3 = meta - st.q
			if falta.length() < 0.3:
				st.chegou = true
			if not st.chegou:
				st.d = (st.d as Vector3).lerp(falta.normalized(), minf(1.0, dt / (3 * T))).normalized()
				st.q += st.d * minf(v(26) * (2.0 + 0.1 * p.t / T) * dt, falta.length())
			p.no.global_position = st.q
			p.base = Basis.looking_at(st.d, Vector3.UP)})
	e.tarefa(T, 20 * T, func(ef, _i):
		for st in sts:
			if st.chegou:
				continue
			ef.modelo("pierpart", st.q, 0.5, BRANCO, 10 * T, {dir = st.d, entra = 0.3, some = 0.5})
			ef.sprite("fire02", st.q, _rnd(0.4, 0.7), BRANCO, 15 * T, {vel = Vector3(0, 0.5, 0), giro = _rnd(0, TAU), tam1 = 0.1}))


# Earthshake (62, so no Dark Horse): o cavalo empina (acao 3), onda de choque no chao
# a cada 10 ticks, aneis de pedra que sobem na batida das patas, tremor e o chao rachando
static func _terremoto(e: EfeitoMU, quem, frente: Vector3) -> void:
	var de := _pos(quem)
	e.tarefa(10 * T, 20 * T, func(ef, _i):
		var c := _pos(quem)
		c.y = _chao_em(ef, c)
		ef.chao("shockwave", c, 20.0, BRANCO, 20 * T, {tam1 = 0.5, some = 0.3}))
	if not await _espera(e, 10 * T):
		return
	_furia(e, de, frente)   # MODEL_SKILL_FURY_STRIKE tipo 2 aos 19 ticks (_furia espera 9)
	if not await _espera(e, 13 * T):
		return
	e.tarefa(T, 6 * T, func(ef, i):
		if randf() < 0.5:
			return
		var r: float = 0.75 * i
		var a0 := _rnd(0, TAU)
		for k in 6:
			var a := a0 + TAU * k / 6.0
			_pedra_do_chao(ef, _pos(quem) + Vector3(sin(a), 0, cos(a)) * r))
	_tremer(e, 20 * T, 0.08)


# MODEL_GROUND_STONE / GROUND_STONE2: sobe do chao, fumaca e pedrinhas no 5o tick
static func _pedra_do_chao(e: EfeitoMU, q: Vector3) -> void:
	q.y = _chao_em(e, q)
	var dois := randf() < 0.5
	e.modelo("groundstone2" if dois else "groundstone", q, _rnd(1.0, 1.3) if dois else _rnd(1.2, 1.5), BRANCO, 40 * T,
		{solido = true, ritmo = 0.3, giro = _rnd(0, TAU), some = 0.0})
	luz_chao(e, q, Color(0.79, 0.72, 0.49), 1.0, 40 * T)
	var atraso := _rnd(4, 7) * T
	e.tarefa(atraso, atraso, func(ef, i):
		if i == 1:
			fumaca(ef, q + Vector3.UP * 0.3, Color(0.5, 0.45, 0.4), 1.0, 1.0, Vector3(0, 0.5, 0))
			pedras(ef, q, 3))


# EarthQuake do cliente: a camera treme
static func _tremer(e: EfeitoMU, dura: float, forca: float) -> void:
	var cam := e.get_viewport().get_camera_3d()
	if cam == null:
		return
	e.tarefa(T, dura, func(_ef, i):
		if not is_instance_valid(cam):
			return
		var fim: bool = i >= int(dura / T)
		cam.h_offset = 0.0 if fim else _rnd(-forca, forca)
		cam.v_offset = 0.0 if fim else _rnd(-forca, forca))


# Summon (63, PARTY_TELEPORT): circulo magico azul no chao por 10 s (MODEL_CIRCLE 2 com
# Magic_b e MODEL_CIRCLE_LIGHT 3 correndo a textura), fagulhas azuis subindo e fitas
# azuis que caem de 6 tiles
static func _invocar_grupo(e: EfeitoMU, de: Vector3) -> void:
	if not await _espera(e, 5 * T):
		return
	var c := de
	c.y = _chao_em(e, c) + 0.05
	e.modelo("circle01", c, 1.0, Color(0.5, 0.5, 1), 250 * T, {tex = "magic_b", entra = 0.04, some = 0.04})
	e.modelo("circle02", c, 1.0, Color(0.05, 0.05, 1), 250 * T, {entra = 0.04, some = 0.04, uv_vel = Vector2(0, -0.25)})
	e.tarefa(T, 220 * T, func(ef, i):
		if randf() < 0.5:
			return
		var a := _rnd(0, TAU)
		var q := c + Vector3(sin(a), 0, cos(a)) * _rnd(0, 2)
		ef.sprite("flareblue", q, 0.64 * 0.2, BRANCO, _rnd(30, 40) * T, {acel = Vector3(0, 2.5, 0), some = 0.4})
		if i < 210:
			var vida := _rnd(25, 75) * T
			var cai := vida - 25 * T
			var v0 := v(_rnd(35, 55))
			var cab := func(t: float) -> Vector3:
				var s := maxf(t - cai, 0.0)
				return q + Vector3.UP * maxf(6.0 - v0 * s - 0.5 * v(5) / T * s * s, 0.0)
			cauda(ef, "flareblue", 0.4, BRANCO, vida, 10, cab, {some = 0.3}))


# Increase Critical Damage (64): estrela nas duas maos e a aura do buff
static func _critico(e: EfeitoMU, quem, b: Boneco) -> void:
	if not await _espera(e, 8 * T):
		return
	for q in ([b.ponta_arma(), _osso(b, 37)] if b else [_peito(quem)]):
		_estrela_dl(e, q)
	_aura_critico(e, quem, b, 6.0)


# aura do buff (BITMAP_FLARE_FORCE 1): a cada 1,2 s, 5 a 7 riscos de Fire04 saem da arma
# enrolando; 1 em 20 vem com a estrela. 'dura': o tempo do buff que o servidor mandou
static func aura_critico(pai: Node3D, quem: Entidade, dura: float) -> void:
	_aura_critico(EfeitoMU.criar(pai), quem, quem.boneco, dura)


static func _aura_critico(e: EfeitoMU, quem, b: Boneco, dura: float) -> void:
	e.tarefa(1.2, dura, func(ef, _i):
		if not _vivo(quem):
			return
		var mao: Vector3 = b.ponta_arma() if b and is_instance_valid(b) else _peito(quem)
		for k in randi_range(5, 7):
			var d := Vector3(_rnd(-1, 1), _rnd(-0.3, 1), _rnd(-1, 1)).normalized()
			var eixo := d.cross(Vector3.UP).normalized() if absf(d.y) < 0.95 else Vector3.RIGHT
			var giro := _rnd(8, 14) * (1 if randf() < 0.5 else -1)
			cauda(ef, "fire04", 0.2, BRANCO, 15 * T, 10, func(t):
				return mao + d.rotated(eixo, giro * t * 0.3) * t * 2.0)
		if randi() % 20 == 0:
			_estrela_dl(ef, mao))


# Electric Spike (65): raio largo de JointThunder01 que sai na frente do peito e corre
# 9 tiles em 6 ticks, com 4 espirais finas fechando em volta
static func _lanca_eletrica(e: EfeitoMU, de: Vector3, frente: Vector3) -> void:
	if not await _espera(e, 14 * T):
		return
	var o := de + frente * 0.9 + Vector3.UP * 1.0
	var cor := Color(1, 0.8, 1)
	var lado := frente.cross(Vector3.UP)
	# passos dados ate o tick n: 0, 2, 4, 6... por tick; o passo k anda 3 + 2k unidades
	var passos := func(n: float) -> float: return maxf(n * (n - 1.0), 0.0)
	var longe := func(s: float) -> float: return minf((s * s + 2.0 * s) / 100.0, 9.6)
	e.fita("jointthunder01", o, o, 2.5, cor, 20 * T, {cauda = 1.0, some = 0.5,
		anda = func(p, _k): p.fita[0] = o + frente * longe.call(passos.call(p.t / T))})
	for s in 4:
		var fase: float = [PI, PI, 0.0, 0.0][s]
		var sinal: float = [1.0, -1.0, 1.0, -1.0][s]
		var atraso := _rnd(2, 4) * T if s < 2 else 0.0
		var st := {pts = []}
		e.fita("jointthunder01", func(): return st.pts, null, 1.0, cor, 20 * T + atraso, {some = 0.5,
			anda = func(p, _k):
				var ate := mini(int(passos.call(maxf(p.t - atraso, 0.0) / T)), 32)
				st.pts = []
				for k in range(ate, maxi(ate - 30, 0) - 1, -1):
					var a := fase + sinal * deg_to_rad(20.0 * k)
					var r := maxf(0.8 - 0.025 * k, 0.0)
					st.pts.append(o + frente * longe.call(float(k)) + (lado * cos(a) + Vector3.UP * sin(a)) * r)})


# Abolish Magic (72, REMOVAL_BUFF): 6 fitas de Flare02 que giram em volta fechando de 8
# tiles ate o corpo, sobem juntas e abrem de novo, com onda de choque no meio
static func _abolir(e: EfeitoMU, de: Vector3) -> void:
	if not await _espera(e, 10 * T):
		return
	var cores := [Color(1, 1, 0.8), Color(1, 0.8, 1), Color(0.8, 1, 1)]
	var angs := [45.0, 135.0, 225.0, 90.0, 180.0, 270.0]
	var alts := [1.0, 0.9, 0.8, 0.8, 0.7, 0.6]
	for j in 6:
		var sub := j % 3   # SPEARSKILL 5, 6, 7: so 5 e 6 soltam a onda
		var st := {pts = [], ang = deg_to_rad(angs[j]), r = 8.0, w = 0, c = de + Vector3.UP * alts[j], larg = 1.7, n = 0}
		e.fita("flare02", func(): return st.pts, null, 1.7, cores[sub], 60 * T, {cauda = 1.0, some = 10.0 / 60.0,
			anda = func(p, _k):
				while st.n < int(p.t / T):
					st.n += 1
					for i in 3:
						st.ang += deg_to_rad(10)
						st.pts.push_front(st.c + Vector3(sin(st.ang), 0, cos(st.ang)) * st.r)
						if st.pts.size() > 30:
							st.pts.pop_back()
						if st.w == 0:
							st.r *= 0.95
							if st.r < 0.1:
								st.r = -0.1
						if st.w > 40:
							st.r -= 0.2
							st.ang -= deg_to_rad(5)
							st.larg += 0.15
						if st.r < 0:
							if st.w == 40 and sub < 2:
								e.chao("shockwave", Vector3(de.x, _chao_em(e, de), de.z), 1.0, cores[sub], 15 * T, {tam1 = 31.0, some = 0.5})
							st.w += 1
							if st.w < 20:
								st.r = -0.3
								st.larg = 0.4
							else:
								st.c.y += 0.05
					st.larg -= 0.05
				p.fita[2] = maxf(st.larg, 0.05)})


# Fire Blast (74, SPACE_SPLIT): MODEL_PIER_PART 2 rasga o chao ate o alvo e a cada 3
# ticks solta uma labareda de Inferno que sobe
static func _rasgo(e: EfeitoMU, de: Vector3, frente: Vector3, alvo) -> void:
	if not await _espera(e, 12 * T):
		return
	var st := {q = de - Vector3.UP * 0.2, d = frente, ult = 0.0}
	e.modelo("pierpart", st.q, 1.0, BRANCO, 20 * T, {dir = frente, some = 0.15, anda = func(p, _k):
		var dt: float = p.t - st.ult
		st.ult = p.t
		var falta := _pos(alvo) - (st.q as Vector3)
		falta.y = 0
		if falta.length() > 0.3:
			st.d = (st.d as Vector3).lerp(falta.normalized(), minf(1.0, dt * (50.0 + 2.4 * p.t / T) / 90.0 / T)).normalized()
		st.q += st.d * v(40) * dt
		st.q.y = _chao_em(e, st.q) - 0.2
		p.no.global_position = st.q
		p.base = Basis.looking_at(st.d, Vector3.UP)})
	e.tarefa(3 * T, 20 * T, func(ef, _i): _labareda(ef, st.q, st.d))


# BITMAP_JOINT_FORCE 2: fita de Inferno que sobe acelerando (3,5 por tick nos 5 primeiros)
static func _labareda(e: EfeitoMU, q: Vector3, d: Vector3) -> void:
	var cab := func(t: float) -> Vector3:
		var n := t / T
		var sobe := n + 1.75 * n * (n - 1) if n <= 5 else 40.0 + (n - 5) * 18.5 + 0.25 * (n - 5) * (n - 6)
		return q + d * v(8) * t + Vector3.UP * sobe / 100.0
	cauda(e, "inferno", 1.5, BRANCO, 20 * T, 12, cab, {some = 0.25})


# Fire Scream (78): 3 trilhas (meio e +-10 graus) de MODEL_DARK_SCREAM e
# MODEL_DARK_SCREAM_FIRE rentes ao chao, soltando chamas e um rastro de Inferno
static func _grito_de_fogo(e: EfeitoMU, de: Vector3, frente: Vector3) -> void:
	if not await _espera(e, 12 * T):
		return
	var lado := frente.cross(Vector3.UP)
	for faixa in [[0.0, 0.0], [0.8, 10.0], [-0.8, -10.0]]:
		var d: Vector3 = frente.rotated(Vector3.UP, deg_to_rad(faixa[1]))
		var ini: Vector3 = de + lado * faixa[0] + frente * 0.6
		var onde := func(t: float) -> Vector3:
			var q: Vector3 = ini + d * v(35) * minf(t, 19 * T)
			q.y = _chao_em(e, q) + 0.03
			return q
		for m in [["darkfirescrem02", 0.9, 0.04], ["darkfirescrem01", 2.3, 0.14]]:
			e.modelo(m[0], ini, m[1], BRANCO, 19 * T, {dir = d, tam1 = maxf(m[1] - m[2] * 19, 0.0), some = 0.2,
				anda = func(p, _k): p.no.global_position = onde.call(p.t)})
		cauda(e, "inferno", 1.5, BRANCO, 20 * T + 19 * T, 13, func(t): return onde.call(t), {some = 0.5})
		e.tarefa(T, 19 * T, func(ef, i):
			var q: Vector3 = onde.call(i * T)
			for m in [[0.9, 0.04], [2.3, 0.14]]:
				var s := maxf(m[0] - m[1] * i, 0.0)
				var tam := maxf(s - 0.4, 0.05) * 3.5 * 0.64
				ef.sprite("flame01", q, tam, Color(0.6, 0.6, 0.6), 33 * T,
					{vel = Vector3.UP * v(_rnd(1.8, 2.8) * s), tam1 = tam * 0.2, giro = _rnd(0, TAU), some = 0.5}))


# Chaotic Diseier (238): brilho na lamina e no corpo, 8 fantasmas (2Line_Gost
# subtraindo) que serpenteiam pra frente, 2 em 3 com a cabeca de Desair, e o estouro no alvo
static func _caotico(e: EfeitoMU, quem, b: Boneco, frente: Vector3, alvo) -> void:
	var de := _pos(quem)
	if b:
		_brilho_lamina(e, b, 238)
		var ossos := _ossos(b)
		for i in 5:
			if not ossos.is_empty():
				e.sprite("shiny05", _pos_osso(b, ossos.pick_random()), 2.0 * 0.64, Color(0.5, 0.5, 0.5), 10 * T, {giro = _rnd(0, TAU)})
	for i in 8:
		var vida: int = 67 if randf() < 0.5 else 75
		var vel := v(_rnd(40, 60))
		var st := {q = de + Vector3(_rnd(-1.19, 1.21), _rnd(0.49, 1.09), 0), d = frente, n = 0}
		var cabeca := func(t: float) -> Vector3:
			while st.n < int(t / T):
				st.n += 1
				var resta: int = vida - st.n
				st.d = (st.d as Vector3).rotated(Vector3.UP, deg_to_rad(10.0 if resta % 16 <= 7 else -10.0))
				st.q += st.d * vel * T
			return st.q + st.d * vel * (t - st.n * T)
		cauda(e, "2line_gost", _rnd(0.21, 2.2), BRANCO, vida * T, 26, cabeca, {menos = true, cauda = 0.0, some = 0.2})
		if randi() % 3 < 2:
			e.modelo("desair", st.q, 1.0, BRANCO, vida * T, {solido = true, some = 0.0, anda = func(p, _k):
				p.no.global_position = cabeca.call(p.t)
				p.base = Basis.looking_at(st.d, Vector3.UP)})
		e.tarefa(2 * T, vida * T, func(ef, _i): fumaca(ef, st.q, Color(0.3, 0.3, 0.3), 0.4, 0.6))
	if _vivo(alvo) and typeof(alvo) == TYPE_OBJECT:
		var p := _pos(alvo) + Vector3.UP * 0.8
		explosao(e, p, 1.6)
		_faiscas(e, p, 20, BRANCO)


# --- Chain Lightning (rodada 25) ----------------------------------------------------

# C1 BF 0A (ReceiveChainMagic): um MODEL_CHAIN_LIGHTNING por alvo, na ordem. O primeiro (SubType 0) sai das
# duas maos (ossos 37 e 28) com 4 fitas de BITMAP_JOINT_THUNDER cada (largura 50 e 10, luz 0,4 0,4 1); os
# outros saem do alvo anterior, 80 acima, pro proximo. Vive 20 ticks; no tick 15 de vida, BITMAP_LIGHT
# (0,2 0,2 0,8) em cada osso do alvo. Alvo morto ou sumido corta a fita.
static func corrente(pai: Node3D, quem: Node3D, alvos: Array) -> void:
	if pai == null or quem == null or alvos.is_empty():
		return
	var e := EfeitoMU.criar(pai)
	var b: Boneco = (quem as Entidade).boneco if quem is Entidade else null
	var cor := Color(0.4, 0.4, 1.0)
	if b:
		_mao_corrente(e, b)
	var antes: Node3D = quem
	for i in alvos.size():
		var alvo: Node3D = alvos[i]
		if alvo == null or not is_instance_valid(alvo) or alvo == antes:
			antes = alvo
			continue
		var de: Node3D = antes
		var primeiro := i == 0
		e.tarefa(T, 20 * T, func(ef, k):
			if not is_instance_valid(alvo) or not is_instance_valid(de):
				return
			var fim := _pos(alvo)
			if primeiro:
				for osso in [37, 28]:
					var mao := _osso(b, osso) if b else _peito(de)
					for j in 2:
						ef.fita("jointthunder01", mao, fim, 0.5, cor, T * 2, {raio = 0.3, pedacos = 10, some = 0.0})
						ef.fita("jointthunder01", mao, fim, 0.1, cor, T * 2, {raio = 0.5, pedacos = 10, some = 0.0})
			else:
				var ini := _pos(de) + Vector3.UP * 0.8
				ef.fita("jointthunder01", ini, fim, 0.5, cor, T * 2, {raio = 0.3, pedacos = 10, some = 0.0})
				ef.fita("jointthunder01", ini, fim, 0.1, cor, T * 2, {raio = 0.5, pedacos = 10, some = 0.0})
			if k == 5:
				var bo: Boneco = (alvo as Entidade).boneco if alvo is Entidade else null
				var ossos := _ossos(bo)
				for o in ossos:
					ef.sprite("flare01", _pos_osso(bo, o), 0.64 * _rnd(2.0, 4.0) * 0.5, Color(0.2, 0.2, 0.8), 10 * T, {some = 0.8})
				if ossos.is_empty():
					ef.sprite("flare01", _peito(alvo), 1.5, Color(0.2, 0.2, 0.8), 10 * T, {some = 0.8}))
		antes = alvo


# --- Rage Fighter e Summoner no jeito do cliente (14/11) ------------------------------
# MonkSystem::RageCreateEffect + MoveHandlers.cpp (RF) e CSummonSystem::CreateSummonObject (Summoner).
# Os modelos (wolf_head_effect, wolf_head_effect2, knight_plancrack_dragon, volcano_of_monk) vem no
# index.pck; os 3 bichos da Summoner (summon_sahamutt, summon_neil, summon_lagul) e as facas da Neil
# vem no mapas/mundo992.pck (PacoteMapa.INVOCACAO) no navegador, baixado na primeira invocacao.

# rumo sorteado do jeito do Move_MODEL_WOLF_HEAD_EFFECT: giro de passo*(1, 3 ou 5) pra um lado e,
# 2 vezes em 3, o mesmo pra cima ou pra baixo
static func _rumo_lobo(frente: Vector3, passo: float) -> Vector3:
	var g: float = passo * [1.0, 3.0, 5.0][randi() % 3]
	var d := frente.rotated(Vector3.UP, deg_to_rad(g if randf() < 0.5 else -g))
	var s := randi() % 3
	if s > 0:
		d = d.rotated(d.cross(Vector3.UP).normalized(), deg_to_rad(g if s == 1 else -g))
	return d.normalized()


# Killing Blow (260): MODEL_WOLF_HEAD_EFFECT sub0 preso no osso 27 (mao do golpe), escala 1,5, luz e alfa = vida / 20,
# por 10 / 0,4 (PlaySpeed do PLAYER_SKILL_THRUST) = 25 tiques. Ate faltar 3, a cada tique: 3 riscos BITMAP_PIN_LIGHT
# (largura 5) e 2 cabecas filhas no rumo sacudido (Move_MODEL_WOLF_HEAD_EFFECT): sub1 escala 1,2 a 1,6 por 2 a 3
# tiques a 50 por tique, sub2 escala 0,8 a 1,0 por 3 a 5 tiques a 40 por tique. No alvo, o BITMAP_SBUMB (20 tiques):
# enquanto falta menos de 17, um estouro por tique (Sbumb, folha de 4 quadros) a +-0,4 tile e 0,3 a 1,5 de altura,
# escala (1,5 a 1,68) x 2,1; som do golpe nos tiques 5, 11 e 14 (vida 15, 9 e 6).
# 17/11: antes as cabecas ficavam paradas na mao, sem a principal, e o Sbumb saia com os 4 quadros achatados.
static func _killing_blow(e: EfeitoMU, quem, b: Boneco, frente: Vector3, alvo) -> void:
	_som_rf("rage_thrust")
	var mao := func() -> Vector3: return _osso(b, 27) if b and is_instance_valid(b) else _peito(quem) + frente * 0.3
	e.modelo("wolf_head_effect", mao.call(), 1.5, BRANCO, 25 * T, {dir = frente, some = 0.0,
		anda = func(p, _k):
			p.no.global_position = mao.call()
			p.cor = BRANCO * clampf((25.0 - p.t / T) / 20.0, 0.0, 1.0)})
	e.tarefa(T, 20 * T, func(ef, i):
		if i in [5, 11, 14]:
			_som_rf("rage_thrust_att")
		if i < 3 or not _vivo(alvo):
			return
		var c := _pos(alvo)
		ef.sprite("sbumb", c + Vector3(_rnd(-0.4, 0.4), _rnd(0.3, 1.5), _rnd(-0.4, 0.4)), _rnd(1.5, 1.68) * 2.1 * 0.5, BRANCO, 4 * T,
			{quadros = 4, colunas = 4, linhas = 1, some = 0.3}))
	e.tarefa(T, 22 * T, func(ef, i):
		var q: Vector3 = mao.call()
		var luz := clampf((25.0 - i) / 20.0, 0.0, 1.0)
		for k in 3:
			var p := q + Vector3(0, _rnd(0.06, 0.34), 0) + frente.cross(Vector3.UP) * _rnd(-0.1, 0.1)
			ef.fita("pin_lights", p, p + frente * 0.6, 0.08, BRANCO, 5 * T, {some = 1.0})
		var d1 := _rumo_lobo(frente, _rnd(7, 9))
		var d2 := _rumo_lobo(frente, _rnd(7, 9))
		ef.modelo("wolf_head_effect", q, 1.2 + (randi() % 5) * 0.1, BRANCO * luz, (2 + randi() % 2) * T, {dir = d1, vel = d1 * v(50), some = 0.5})
		ef.modelo("wolf_head_effect", q, 0.8 + (randi() % 3) * 0.1, BRANCO * luz, (3 + randi() % 3) * T, {dir = d2, vel = d2 * v(40), some = 0.5}))


# Beast Uppercut (261): RageCreateEffect no quadro 2 do PLAYER_SKILL_STAMP (5 tiques) cria o MODEL_DOWN_ATTACK_DUMMY_R
# (down_right_punch.bmd, so ossos) e, quando ele chega no quadro 6, o _L (down_left_punch.bmd), os 2 a 0,8 quadro por
# tique. O osso 0 deixa a fita BITMAP_FORCEPILLAR (largura 50) com um BITMAP_FLARE marrom (0,47; 0,36; 0,24) na ponta;
# o direito bate no quadro 3 e o esquerdo no quadro 5: CreateBomb3 no alvo e o som do golpe. O caminho do osso 0 de
# cada quadro saiu com 'conversor ossos' (17/11; antes era um arco inventado, com pedras e faiscas a mais).
const _SOCO_D := [[47, 19.2, 192.2], [47, 19.2, 192.2], [20.9, -148.8, 138.8], [-47.8, -108.4, 79.7], [-77.1, -56.2, 54.1],
	[-62.4, -14.2, 57.4], [-47.8, 8.4, 60.7], [-47.8, 8.4, 60.7]]
const _SOCO_E := [[-101.5, 7.7, 58.5], [-101.5, 7.7, 58.5], [-43.6, -127.1, 59.2], [20.9, -131.6, 134.3], [47.2, -89.6, 191.3],
	[50.5, -40.2, 181.8], [13.5, 20.6, 224.1], [15.3, -18.9, 239.4], [17.1, -59.2, 244.3]]

static func _beast_uppercut(e: EfeitoMU, quem, frente: Vector3, alvo) -> void:
	_som_rf("rage_stamp")
	if not await _espera(e, 5 * T):
		return
	for soco in [[_SOCO_D, 6.0, 3.0], [_SOCO_E, 8.0, 5.0]]:
		var cam: Array = soco[0]
		var ponto := func(t: float) -> Vector3:
			var f := clampf(t / T * 0.8, 0.0, cam.size() - 1.0)
			var a: int = mini(int(f), cam.size() - 2)
			return _mu_ponto(_pos(quem), frente, cam[a]).lerp(_mu_ponto(_pos(quem), frente, cam[a + 1]), f - a)
		var dura: float = soco[1] / 0.8 * T
		cauda(e, "force_pillar", 0.5, Color(0.95, 0.72, 0.48), dura + 8 * T, 8, func(t): return ponto.call(minf(t, dura)), {some = 0.4})
		e.tarefa(T, dura, func(ef, i):
			ef.sprite("flare01", ponto.call(i * T), 1.5, Color(0.47, 0.36, 0.24), 2 * T))
		if not await _espera(e, soco[2] / 0.8 * T):
			return
		_som_rf("rage_stamp_att")
		var c := _pos(alvo) if _vivo(alvo) else _pos(quem) + frente * 1.5
		explosao(e, c + Vector3.UP * 0.5, 1.6 * 0.9)
		if not await _espera(e, dura - soco[2] / 0.8 * T):
			return


# Chain Drive (262): BITMAP_SWORDEFF, a fita !SwordEff (largura 100, cor 0,6; 0,6; 1) entre os ossos 5 e 4 do RF a
# cada tique enquanto dura o PLAYER_SKILL_GIANTSWING. No quadro 6 (15 tiques a 0,4): MODEL_SHOCKWAVE01 tipo 0 (luz
# 0,4; 0,5; 1, desenhado 2 vezes, escala 1 +0,2 por tique, luz x0,65, afasta 30 por tique, 6 tiques, inclinado 60
# graus), o MODEL_WOLF_HEAD_EFFECT2 tipo 3 (osso 4, 10 tiques, alfa = vida / 20) que a cada tique solta as cabecas
# tipo 4 e 6 da mao (osso 27) voando a 40 e 50 por tique, e o BITMAP_DAMAGE1 no alvo (rajadas a cada 4 tiques,
# escala 2,1, luz 0,6; 0,94; 1). No quadro 11 (28 tiques): MODEL_SHOCKWAVE02 deitado (0,5, 2 vezes, +0,1 e luz x0,8
# por tique, 17 tiques), lobo tipo 5 (escala 1,5 no osso 27), 2 MODEL_SHOCKWAVE_SPIN01 com a textura Damage1 (0,5 e
# 0,9, giram 10 graus por tique pra lados opostos, luz x0,9) e o BITMAP_SHINY+4 no alvo (Ring, um por tique, 16 tiques).
# As cabecas da Chain Drive: luz 0,4; 0,4; 0,6 x 0,3 somada (azul apagado). 17/11: as ondas de choque nao carregavam.
const _LOBO2 := Color(0.4, 0.4, 0.6) * 0.3 * 1.5

static func _lobo2(e: EfeitoMU, osso: Callable, filhos: Callable, frente: Vector3, tam: float) -> void:
	e.modelo("wolf_head_effect2", osso.call(), tam, _LOBO2 * 0.5, 10 * T, {dir = frente, some = 0.0,
		anda = func(p, _k):
			p.no.global_position = osso.call()
			p.cor = _LOBO2 * clampf((10.0 - p.t / T) / 20.0, 0.0, 1.0)})
	e.tarefa(T, 8 * T, func(ef, _i):
		var q: Vector3 = filhos.call()
		var d4 := _rumo_lobo(frente, _rnd(2, 4))
		var d6 := _rumo_lobo(frente, _rnd(2, 4))
		ef.modelo("wolf_head_effect2", q, 0.7 + (randi() % 3) * 0.1, _LOBO2, (5 + randi() % 2) * T, {dir = d4, vel = d4 * v(40), some = 0.5})
		ef.modelo("wolf_head_effect2", q, 1.2 + (randi() % 5) * 0.1, _LOBO2, (2 + randi() % 2) * T, {dir = d6, vel = d6 * v(50), some = 0.5}))


static func _chain_drive(e: EfeitoMU, quem, b: Boneco, frente: Vector3, alvo) -> void:
	_som_rf("rage_giantswing")
	var o4 := func() -> Vector3: return _osso(b, 4) if b and is_instance_valid(b) else _peito(quem)
	var o5 := func() -> Vector3: return _osso(b, 5) if b and is_instance_valid(b) else _peito(quem) + frente * 0.3
	var o27 := func() -> Vector3: return _osso(b, 27) if b and is_instance_valid(b) else _peito(quem) + frente * 0.3
	e.tarefa(T, 32 * T, func(ef, _i):
		ef.fita("swordeff", o5.call(), o4.call(), 1.0, Color(0.6, 0.6, 1.0), 4 * T, {some = 1.0}))
	if not await _espera(e, 15 * T):
		return
	_som_rf("rage_giantswing_att")
	var de := _pos(quem)
	var chao := _chao_em(e, de)
	var cor1 := Color(0.4, 0.5, 1.0) * 2.0
	var q1 := de + frente * 0.8
	e.modelo("shockwave01", Vector3(q1.x, chao + 1.0, q1.z), 1.0, cor1, 6 * T, {some = 0.0,
		base = Basis.looking_at(-frente, Vector3.UP) * Basis(Vector3.RIGHT, deg_to_rad(60)),
		anda = func(p, _k):
			var n: float = p.t / T
			var t := 1.0 + 0.2 * n
			p.tam0 = t
			p.tam1 = t
			p.cor = cor1 * pow(0.65, n)
			var ida := 0.3 * (1.0 - pow(0.99, n + 1.0)) / 0.01
			var q := q1 + frente * ida
			p.no.global_position = Vector3(q.x, maxf(chao + 0.6, chao + 0.2 + 0.8 * t * 0.5), q.z)})
	_lobo2(e, o4, o27, frente, 1.0)
	e.tarefa(T, 17 * T, func(ef, i):
		if i % 4 != 0 or i == 0 or not _vivo(alvo):
			return
		var c := _pos(alvo) + Vector3(_rnd(-0.4, 0.5), _rnd(0.5, 1.5), _rnd(-0.4, 0.5))
		var t0 := (1.5 + (randi() % 5) * 0.01) * 1.4 * 0.5
		ef.sprite("damage1", c, t0, Color(0.6, 0.94, 1.0), 5 * T, {giro = _rnd(0, TAU), some = 0.6, anda = _mu_tique(t0, 1.2, 9.0, Color(0.6, 0.94, 1.0), 0.8)}))
	if not await _espera(e, 13 * T):
		return
	_som_rf("rage_giantswing_att")
	var q4: Vector3 = o4.call()
	var cor2 := Color(0.5, 0.5, 1.0) * 2.0
	var q2 := q4 + frente * 0.8
	e.modelo("shockwave02", q2, 0.5, cor2, 17 * T, {some = 0.0,
		base = Basis.looking_at(-frente, Vector3.UP) * Basis(Vector3.RIGHT, deg_to_rad(90)),
		anda = func(p, _k):
			var n: float = p.t / T
			var t := 0.5 + 0.1 * n
			p.tam0 = t
			p.tam1 = t
			p.cor = cor2 * pow(0.8, n)
			p.no.global_position = q2 + frente * (0.25 * (1.0 - pow(0.95, n + 1.0)) / 0.05)})
	_lobo2(e, o27, o27, frente, 1.5)
	for s in [[0.5, 1.0], [0.9, -1.0]]:
		e.modelo("shockwave_spin01", q4 + frente * 0.8 - Vector3.UP * 0.2, s[0], BRANCO, 20 * T,
			{tex = "damage1", base = Basis.looking_at(frente, Vector3.UP) * Basis(Vector3.RIGHT, deg_to_rad(90)),
			vgiro = deg_to_rad(10.0) / T * s[1], some = 0.0, anda = _mu_tique(s[0], 1.01, 9.0, BRANCO, 0.9)})
	e.tarefa(T, 16 * T, func(ef, _i):
		if not _vivo(alvo):
			return
		var c := _pos(alvo) + Vector3(_rnd(-0.4, 0.6), _rnd(0.5, 1.5), _rnd(-0.4, 0.6))
		ef.sprite("ring", c, 1.9 * 0.5, BRANCO, 8 * T, {giro = _rnd(0, TAU), some = 0.6}))


# Dragon Roar (264): BITMAP_LAVA (PLAYER_SKILL_DRAGONLORE, 0,3 por tique): do quadro 2 ao 8 (tiques 7 a 27) fitas de
# lava de largura 20 nos ossos 36 e 28. No quadro 5 (17 tiques): MODEL_SHOCKWAVE01 tipo 1 (luz 1; 0,12; 0 x5 com a
# textura Damage2, escala x1,24, altura x1,19 e luz x0,45 por tique), o anel no chao (MODEL_SHOCKWAVE_GROUND01 tipo 1,
# luz 1; 0,1; 0) e fogo FireHik subindo do corpo a 7 por tique. MODEL_BLOW_OF_DESTRUCTION tipo 2: chao tremendo do
# tique 15 ao 35 e, no tique 20, o dragao rachando o chao (MODEL_DRAGON_LOWER_DUMMY = knight_plancrack_dragon, escala
# 0,8, a 0,55 tile na direcao do alvo, girado de 45 a 224 graus, cerca de 0,65 quadro por tique, alfa x0,96 por
# tique) com a luz vermelha. O vulcao e o fogo de cada alvo vem do aviso de cada golpe (dragon_roar_alvo).
static func _dragon_roar(e: EfeitoMU, quem, b: Boneco, frente: Vector3, alvo) -> void:
	_som_rf("rage_dragonlower")
	var o36 := func() -> Vector3: return _osso(b, 36) if b and is_instance_valid(b) else _peito(quem)
	var o28 := func() -> Vector3: return _osso(b, 28) if b and is_instance_valid(b) else _peito(quem)
	if not await _espera(e, 7 * T):
		return
	cauda(e, "lava", 0.2, BRANCO, 20 * T, 10, func(_t): return o36.call(), {some = 0.5})
	cauda(e, "lava", 0.2, BRANCO, 20 * T, 10, func(_t): return o28.call(), {some = 0.5})
	if not await _espera(e, 8 * T):
		return
	_tremer(e, 20 * T, 0.06)
	if not await _espera(e, 2 * T):
		return
	var de := _pos(quem)
	var chao := Vector3(de.x, _chao_em(e, de), de.z)
	var vermelho := Color(1.0, 0.12, 0.0) * 5.0
	e.modelo("shockwave01", chao + Vector3.UP * 0.3, 1.0, vermelho, 12 * T, {tex = "damage2", some = 0.0,
		anda = func(p, _k):
			var n: float = p.t / T
			var t := minf(pow(1.24, n), 8.0)
			p.tam0 = t
			p.tam1 = t
			p.cor = vermelho * pow(0.45, n)
			p.no.global_position = chao + Vector3.UP * minf(0.3 * pow(1.19, n), 3.0)})
	e.modelo("shockwave_ground01", chao, 1.0, Color(1.0, 0.1, 0.0) * 3.0, 20 * T, {tam1 = 6.0, some = 0.7})
	e.tarefa(T, 15 * T, func(ef, i):
		var q := chao + Vector3(_rnd(-0.3, 0.3), 0.2 + i * 0.07, _rnd(-0.3, 0.3))
		var tex := "firehik01" if randi() % 2 == 0 else "firehik03"
		ef.sprite(tex, q, _rnd(1.8, 2.2) * 0.5, BRANCO, 12 * T, {vel = Vector3.UP * 1.5, giro = _rnd(0, TAU), tam1 = 0.3, some = 0.6})
		for k in 4:
			var r := Vector3(_rnd(-0.5, 0.5), 0, _rnd(-0.5, 0.5))
			ef.sprite("firehik01", q + r, _rnd(1.8, 2.2) * 0.3, BRANCO * 0.5, 10 * T, {vel = Vector3.UP * 1.0, giro = _rnd(0, TAU), tam1 = 0.2, some = 0.6}))
	if not await _espera(e, 3 * T):
		return
	var para := _pos(alvo) if _vivo(alvo) else de + frente * 2.0
	var d := Vector3(para.x - de.x, 0, para.z - de.z)
	d = d.normalized() if d.length() > 0.05 else frente
	var q := de + d * 0.55
	q.y = _chao_em(e, q) + 0.1
	var ouro := Color(1.0, 0.8, 0.2)
	e.modelo("knight_plancrack_dragon", q, 0.8, ouro, 75 * T,
		{dir = Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(45.0 + randi() % 180)), ritmo = 0.65, some = 0.2,
		anda = func(p, _k): p.cor = ouro * pow(0.96, p.t / T)})
	e.chao("flare01_red", q, 3.0, Color(1, 1, 1, 0.6), 40 * T, {entra = 0.1, some = 0.5})


# Dragon Roar em cada alvo (ReceiveMagic, WSclient.cpp): MODEL_TARGETMON_EFFECT (100 tiques de fogo FireHik em ossos
# sorteados do alvo) e, nos 3 primeiros, MODEL_VOLCANO_OF_MONK: o 1o na hora (escala 0,8), o 2o depois de 18 a 27 tiques
# e o 3o depois de 28 a 47 (escala 1). O vulcao (100 tiques, 0,6 quadro por tique) solta 4 MODEL_VOLCANO_STONE, a luz
# vermelha no chao e fogo subindo ate 4 tiles; com 10 tiques de vida, mais 4 pedras e o anel MODEL_SHOCKWAVE_GROUND01.
static func dragon_roar_alvo(pai: Node3D, alvo, n: int) -> void:
	if pai == null or not _vivo(alvo):
		return
	var e := EfeitoMU.criar(pai)
	_som_rf("rage_dragonlower_att")
	e.tarefa(T, 100 * T, func(ef, i):
		if i % 2 or not _vivo(alvo):
			return
		var c := _peito(alvo) + Vector3(_rnd(-0.3, 0.3), _rnd(-0.6, 0.6), _rnd(-0.3, 0.3))
		ef.sprite("firehik01" if randi() % 2 else "firehik03", c, _rnd(0.5, 0.9) * 0.6, BRANCO, 10 * T,
			{vel = Vector3.UP * 1.2, giro = _rnd(0, TAU), tam1 = 0.15, some = 0.6}))
	if n > 3:
		return
	var esc := 0.8
	if n > 1:
		esc = 1.0
		if not await _espera(e, (18 + randi() % 10 if n == 2 else 28 + randi() % 20) * T):
			return
	var c := _pos(alvo) if _vivo(alvo) else Vector3.ZERO
	if c == Vector3.ZERO:
		return
	c.y = _chao_em(e, c)
	e.modelo("volcano_of_monk", c, esc, BRANCO, 100 * T, {ritmo = 0.6, entra = 0.03, some = 0.2,
		anda = func(p, _k):
			var f: float = 100.0 - p.t / T
			p.cor = BRANCO * clampf(f * 0.03, 0.0, 1.0)})
	_pedras_vulcao(e, c, esc)
	e.chao("flare01_red", c, esc * 3.0, Color(1, 1, 1, 0.6), 100 * T, {entra = 0.05, some = 0.3})
	e.tarefa(T, 80 * T, func(ef, i):
		var h := minf(i * 0.011, 4.0)
		ef.sprite("firehik01" if randi() % 2 else "firehik03", c + Vector3(_rnd(-0.15, 0.15), 0.2 + h, _rnd(-0.15, 0.15)),
			(randi() % 5 + 8) * 0.19 * esc * 0.3, BRANCO, 12 * T, {vel = Vector3.UP * 1.5, giro = _rnd(0, TAU), tam1 = 0.2, some = 0.6}))
	if not await _espera(e, 90 * T):
		return
	_pedras_vulcao(e, c, esc)
	e.modelo("shockwave_ground01", c, 1.0, Color(1.0, 0.1, 0.0) * 3.0, 20 * T, {tam1 = 4.0, some = 0.7})


# MODEL_VOLCANO_STONE: 4 pedras pulando (25 por tique pra cima, 6 a 19 pro lado, gravidade 2 a 3), 30 a 40 tiques
static func _pedras_vulcao(e: EfeitoMU, c: Vector3, esc: float) -> void:
	for k in 4:
		var lado := Vector3.FORWARD.rotated(Vector3.UP, _rnd(0, TAU)) * v(_rnd(6.4, 19.2))
		e.modelo("volcano_stone", c + Vector3.UP * 0.2, esc + _rnd(5, 24) * 0.06 * 0.5, BRANCO, _rnd(30, 40) * T,
			{solido = true, vel = lado + Vector3.UP * v(25), acel = Vector3.DOWN * _rnd(2, 3) / 100.0 / T / T, vgiro = _rnd(-6, 6), some = 0.0})


# --- Rage Fighter: o resto do RageCreateEffect (15/11) -----------------------------------------------------------
# Tamanhos: o RenderTerrainAlphaBitmap de escala S cobre S tiles; particula de escala S ~ S x 0,5 tile; modelo em escala 1
# = o tamanho do BMD. As contas por tique (x1,08, x0,9...) viram potencia do tempo (cresce/apaga abaixo).

# p.tam e p.cor por tique como no cliente: tam = tam0 x mult^n (ate teto), cor = cor0 x luz^n
static func _mu_tique(tam0: float, mult: float, teto: float, cor0: Color, luz: float) -> Callable:
	return func(p, _k):
		var n: float = p.t / T
		var t := minf(tam0 * pow(mult, n), teto)
		p.tam0 = t
		p.tam1 = t
		p.cor = Color(cor0.r, cor0.g, cor0.b, cor0.a) * pow(luz, n)


# ponto do modelo do MU (x, y, z em unidades do MU) virado pra 'frente': o modelo olha pra -y, a direita e -x
static func _mu_ponto(de: Vector3, frente: Vector3, q: Array) -> Vector3:
	var dir := frente.cross(Vector3.UP).normalized()
	return de + frente * (-q[1] / 100.0) + dir * (-q[0] / 100.0) + Vector3.UP * (q[2] / 100.0)


# BITMAP_EVENT_CLOUD (clouds2 no chao): escala x1,08 por tique ate 3 (tipo 0) ou 5 (tipo 1), luz x0,9, 30 tiques
static func _nuvem_rf(e: EfeitoMU, c: Vector3, cor: Color, teto: float) -> void:
	e.chao("clouds2", c, 1.0, cor, 30 * T, {some = 0.0, vgiro = -8.7, anda = _mu_tique(1.0, 1.08, teto, cor, 0.9)})


# BITMAP_MAGIC tipo 13/14 (Magic_Ground1 desenhado 2 vezes): escala 1 x1,1 por tique, luz x0,95 (metade depois de 4), some em 8
static func _magic_ground_rf(e: EfeitoMU, c: Vector3, cor: Color) -> void:
	for k in 2:
		e.chao("magic_ground1", c, 1.0, cor, 22 * T, {some = 0.3, anda = func(p, _k):
			var n: float = p.t / T
			var t := pow(1.1, n)
			p.tam0 = t
			p.tam1 = t
			p.cor = cor * pow(0.95, n) * (0.5 if t > 4.0 else 1.0)})


# MODEL_WINDFOCE (wind_foce, luz x6 no cliente): gira em volta de quem (0,3 grau por ms; 0,9 nos tipos 2 e 3),
# escala +0,1 por tique ate 3, alfa x0,92 e luz x0,9 (x0,85 nos tipos 2 e 3) por tique. 'filhos': tiques em que solta
# um tipo 3 (o vento rapido) na cor 'cor_filho'.
static func _vento_rf(e: EfeitoMU, quem, cor: Color, rapido: bool, vida: int, filhos: Array, cor_filho: Color) -> void:
	var c := _pos(quem)
	c.y = _chao_em(e, c)
	var luz := 0.85 if rapido else 0.9
	e.modelo("wind_foce", c, 1.0, cor * 2.0, vida * T, {some = 0.0, vgiro = deg_to_rad(-900.0 if rapido else -300.0),
		segue = quem if typeof(quem) == TYPE_OBJECT else null,
		anda = func(p, _k):
			var n: float = p.t / T
			var t := minf(1.0 + 0.1 * n, 3.0)
			p.tam0 = t
			p.tam1 = t
			p.cor = cor * 2.0 * pow(0.92 * luz, n)})
	for f in filhos:
		e.tarefa(f * T, f * T + 0.001, func(ef, i):
			if i == 0:
				return
			_vento_rf(ef, quem, cor_filho, true, 70, [], cor_filho))


# Dark Side (263), o lancamento: BITMAP_EVENT_CLOUD tipo 1 (1; 0,6; 0,6), BITMAP_MAGIC tipo 14 (1; 0,4; 0) e
# MODEL_WINDFOCE tipo 2 (1; 0,5; 0,2), que solta o tipo 3 (1; 0,5; 0) nos tiques 10 e 20. O RF fica no
# PLAYER_SKILL_DARKSIDE_READY ate os alvos chegarem (C1 4B: dark_side_alvos).
static func _dark_side(e: EfeitoMU, quem) -> void:
	_som_rf("rage_darkside")
	var c := _pos(quem)
	c.y = _chao_em(e, c)
	_nuvem_rf(e, c, Color(1, 0.6, 0.6), 5.0)
	_magic_ground_rf(e, c, Color(1, 0.4, 0))
	# 17/11, pelo FPS: um vento so (o cliente solta mais 2 nos tiques 10 e 20) e vida 40 no lugar de 70
	_vento_rf(e, quem, Color(1, 0.5, 0.2), true, 40, [], Color(1, 0.5, 0))


# Dark Side, os golpes (CMonkSystem::DarksideRendering): o RF se repete em cada alvo, uma copia por alvo na
# PLAYER_SKILL_DARKSIDE_ATTACK (acao 251), somada e meio apagada. A primeira sai de quem soltou; as outras nascem a
# 1,5 tile do alvo, girando 60 graus por copia (SetDummy), e correm ate ele (distancia = quadro^2 x 0,05 tile).
# Passou de 0,3 tile: MODEL_SHOCKWAVE01 em pe atras (tipo 3, 0,8); chegou: BITMAP_DAMAGE2 no alvo (escala x1,2 e
# luz x0,55 por tique, 15 tiques, 0,8 a 1 tile acima do chao).
# 17/11 (o Murilo: "a dark side ta diminuindo muito o fps"): uma copia por alvo eram ate 5 bonecos inteiros (asa,
# brilho, montaria) a cada golpe, +2 mil nos e o script de 80 pra 270 ms com o helper soltando sem parar. Agora e
# uma copia so, leve (corpo e armas, sem brilho, asa, montaria e pet), que pula de alvo em alvo (6 tiques cada).
const DS_TIQUES := 6

static func dark_side_alvos(pai: Node3D, quem, alvos: Array) -> void:
	if pai == null or quem == null or alvos.is_empty():
		return
	var e := EfeitoMU.criar(pai)
	var b: Boneco = (quem as Entidade).boneco if quem is Entidade else null
	var copia := _ds_copia(pai, b)
	var uso := Time.get_ticks_usec()
	if copia:
		copia.set_meta("ds_uso", uso)
	var n := 0
	for k in alvos.size():
		var alvo = alvos[k]
		if not _vivo(alvo):
			continue
		var fim := _pos(alvo)
		var ini := _pos(quem)
		if n > 0:
			ini = fim + Vector3(1.5, 0, 1.5).rotated(Vector3.UP, deg_to_rad(60.0 * k))
		_copia_dark_side(e, copia, ini, fim, n * DS_TIQUES * T)
		n += 1
	if not await _espera(e, (n * DS_TIQUES + 2) * T):
		return
	if copia and is_instance_valid(copia) and copia.get_meta("ds_uso", 0) == uso:
		copia.visible = false   # so esconde se outro Dark Side nao pegou a copia no meio


# a copia de cada RF fica guardada e escondida (carregar o classe_rf a cada golpe dava pico de 200 ms no script)
static var _ds_copias := {}   # id do boneco -> [boneco, copia]

static func _ds_copia(pai: Node3D, b: Boneco) -> Boneco:
	for k in _ds_copias.keys():
		var par: Array = _ds_copias[k]
		if not is_instance_valid(par[0]) or not is_instance_valid(par[1]):
			if is_instance_valid(par[1]):
				par[1].queue_free()
			_ds_copias.erase(k)
	if b == null or not is_instance_valid(b) or not b.tem("rf_lado_escuro_ataque"):
		return null
	var copia: Boneco = _ds_copias.get(b.get_instance_id(), [null, null])[1]
	if copia == null:
		copia = Boneco.novo("classe_rf")
		if copia == null:
			return null
		pai.add_child(copia)
		_ds_copias[b.get_instance_id()] = [b, copia]
	elif copia.get_parent() != pai:
		copia.reparent(pai)
	copia.visible = false
	var v := b.vestido()
	var leve := {}
	for s in range(7):
		leve[s] = v.get(s, "")
	copia.vestir(leve)
	return copia


static func _copia_dark_side(e: EfeitoMU, copia: Boneco, ini: Vector3, fim: Vector3, atraso: float) -> void:
	if atraso > 0.0 and not await _espera(e, atraso):
		return
	var d := Vector3(fim.x - ini.x, 0, fim.z - ini.z)
	var dist := d.length()
	d = d.normalized() if dist > 0.01 else Vector3.FORWARD
	if copia and is_instance_valid(copia):
		copia.visible = true
		copia.global_position = ini
		copia.rotation.y = atan2(-d.x, -d.z)
		copia.tocar("rf_lado_escuro_ataque")
		# meio apagada e clara no cliente (RENDER_BRIGHT com o Alpha da copia)
		copia.tinta_buff(Color(1.5, 1.5, 1.5), 0.5)
	var st := {anda = 0.0, choque = false}
	e.tarefa(T, DS_TIQUES * T, func(ef, i):
		if st.anda >= dist:
			return
		# corre como no cliente (quadro^2 x 0,05 tile); no ultimo tique chega de qualquer jeito
		st.anda = dist if i >= DS_TIQUES - 2 else minf(dist, 0.05 * float(i + 1) * float(i + 1))
		var q: Vector3 = ini + d * st.anda
		if copia and is_instance_valid(copia):
			copia.global_position = q
			if i == 1:
				copia.tinta_buff(Color(1.5, 1.5, 1.5), 0.5)   # as pecas que chegaram depois do vestir
		if st.anda > 0.3 and not st.choque:
			st.choque = true
			# tipo 3: textura Damage2 desenhada 2 vezes, escala x1,15 e luz x0,7 por tique
			ef.modelo("shockwave01", q + Vector3.UP * 0.9, 0.8, Color(2, 2, 2), 10 * T,
				{tex = "damage2", base = Basis.looking_at(d, Vector3.UP) * Basis(Vector3.RIGHT, deg_to_rad(90)), some = 0.0,
				anda = _mu_tique(0.8, 1.15, 9.0, Color(2, 2, 2), 0.7)})
		if st.anda >= dist:
			_som_rf("rage_darkside_att")
			ef.sprite("damage2", fim + Vector3.UP * _rnd(0.8, 1.0), 0.5, BRANCO, 12 * T,
				{giro = _rnd(0, TAU), anda = _mu_tique(0.5 * _rnd(1.1, 1.2), 1.2, 9.0, BRANCO, 0.55)}))


# Dragon Slasher (265, AT_SKILL_DRAGON_KICK): MODEL_MULTI_SHOT1/2/3 no pe de quem chuta, virados pro alvo (luz
# 0,8; 0,9; 1,6), e o MODEL_DRAGON_KICK_DUMMY: um BMD so de ossos (3 ossos, 19 quadros; caminho tirado com
# 'conversor ossos dragon_kick_dummy.bmd') que entre o osso 1 e o 2 desenha o BITMAP_GROUND_WIND do quadro 4 ao 5 do
# PLAYER_SKILL_DRAGONKICK (o chute girando a 1,34 de altura). Do quadro 5 ao 8, no alvo (luz 0,7; 0,7; 1): Thunder01
# (BITMAP_ENERGY), lighting_mega01 e faiscas Spark03 subindo.
const _DRAGON_KICK := [[[-47, 0, 8], [-130, 0, 8]], [[-47, 2, 12], [-130, 6, 12]], [[-46, 8, 25], [-128, 22, 25]],
	[[-44, 16, 44], [-122, 45, 44]], [[-39, 25, 67], [-109, 70, 67]], [[-32, 34, 91], [-90, 94, 91]],
	[[-24, 40, 114], [-67, 112, 114]], [[-15, 44, 134], [-43, 123, 134]], [[-49, -6, 134], [-132, -16, 134]],
	[[-8, -47, 134], [-15, -130, 134]], [[38, -13, 134], [117, -37, 134]], [[41, 7, 134], [124, 21, 134]],
	[[35, 27, 134], [103, 76, 134]], [[21, 41, 134], [60, 115, 134]], [[14, 44, 134], [40, 124, 134]],
	[[7, 46, 134], [20, 129, 134]], [[0, 47, 134], [-1, 130, 134]], [[-22, 41, 134], [-63, 114, 134]],
	[[-39, 25, 134], [-109, 70, 134]]]

static func _multi_shot_rf(e: EfeitoMU, de: Vector3, frente: Vector3) -> void:
	var cor := Color(0.8, 0.9, 1.6)
	var pe := Vector3(de.x, _chao_em(e, de), de.z)
	# MODEL_MULTI_SHOT3 x2 e 2 x2 a 20 atras, MULTI_SHOT1 x3 no meio; o Create soma (-10, -60, 135) girado: 0,6 tile a
	# frente e 1,35 de altura (17/11: antes nasciam no chao). Escala 0 +0,25/0,2/0,3 por tique, alfa = vida / 18.
	# Virados com -frente: com dir = frente o leque abria pra tras (foto de 15/11)
	var dir := frente.cross(Vector3.UP).normalized()
	for m in [["multishot03", 2, 12, 0.25, 0.2], ["multishot01", 3, 16, 0.2, 0.0], ["multishot02", 2, 13, 0.3, 0.2]]:
		var q: Vector3 = pe + frente * (0.6 - m[4]) + dir * 0.1 + Vector3.UP * 1.35
		for k in m[1]:
			e.modelo(m[0], q, 0.01, cor * (m[2] / 18.0), m[2] * T, {tam1 = m[3] * m[2], dir = -frente, ritmo = 1.0 / 6.0, some = 1.0})


static func _dragon_slasher(e: EfeitoMU, quem, frente: Vector3, alvo) -> void:
	_som_rf("rage_dragonkick")
	_multi_shot_rf(e, _pos(quem), frente)
	var luz := Color(0.7, 0.7, 1.0)
	# quadro 4 do chute (PlaySpeed 0,4: 10 tiques): o rastro do dummy em 5 tiques
	if not await _espera(e, 10 * T):
		return
	# do quadro 6 do dummy em diante (o giro a 1,34 de altura; antes e so a subida)
	e.tarefa(T * 0.4, 5 * T, func(ef, i):
		var q: int = mini(6 + i, _DRAGON_KICK.size() - 1)
		var de := _pos(quem)
		var a := _mu_ponto(de, frente, _DRAGON_KICK[q][0])
		var z := _mu_ponto(de, frente, _DRAGON_KICK[q][1])
		ef.fita("ground_wind", a, z, 1.5, luz * 1.3, 8 * T, {some = 1.0}))
	if not await _espera(e, 3 * T):
		return
	# quadros 5 a 8 (12 tiques): 2 rodadas por tique de 4 estouros subindo em volta do alvo; no quadro 8, o som do golpe
	e.tarefa(T, 12 * T, func(ef, n):
		if n == 7:
			_som_rf("rage_dragonkick_att")
		if not _vivo(alvo):
			return
		for j in 2:
			var q: Vector3 = _pos(alvo) + Vector3.UP * 0.3
			var esc := _rnd(0.5, 0.9) * 1.5 * 1.8
			for i in 4:
				ef.sprite("thunder01", q, esc * 0.35, luz * 0.7, 4 * T, {giro = _rnd(0, TAU), tam1 = esc * 0.45, some = 0.8})
				ef.sprite("lighting_mega01", q, esc * 0.9 * 0.4, luz * 0.8, 4 * T, {giro = _rnd(0, TAU), some = 0.8})
				if i % 2:
					ef.sprite("spark03", q, 0.25, luz, 10 * T, {vel = Vector3(_rnd(-1, 1), _rnd(1, 3), _rnd(-1, 1)), acel = Vector3(0, -6, 0)})
					q += Vector3(_rnd(0.2, 0.6), _rnd(0.25, 0.55), _rnd(0.1, 0.4))
				else:
					q += Vector3(_rnd(-0.3, -0.1), _rnd(0.3, 0.6), _rnd(-0.1, 0.2)))


# Increase Health / Increase Block / Ignore Defense (266-268, *_UP_OURFORCES): o RF solta no proprio pe, cada um na
# sua cor (0 azul, 1 roxo, 2 vermelho; tipos 0/1/2 do BITMAP_SWORD_EFFECT_MONO e 0/4/5 do MODEL_WINDFOCE):
# SwordEff_mono por 15 tiques (2 de cada 3 solta uma particula que cresce x1,2 por tique ate 6 e volta x0,8, luz
# x0,94); no tique 1 um MODEL_SHOCKWAVE01; 3 MODEL_SHOCKWAVE_GROUND01 (1; 0,85; 0,7) e 3 BITMAP_EVENT_CLOUD; o
# MODEL_WINDFOCE que solta o vento rapido nos tiques 10 e 20 e o BITMAP_MAGIC tipo 13.
const _OURFORCES := [
	[Color(0.2, 0.4, 1.0), Color(0.6, 0.65, 1.0), Color(0.65, 0.8, 1.0), Color(0.5, 0.55, 1.0), Color(0.5, 0.55, 0.9), Color(0.4, 0.4, 1.0)],
	[Color(0.5, 0.28, 1.0), Color(1.0, 0.35, 1.0), Color(0.8, 0.4, 1.0), Color(0.85, 0.2, 1.0), Color(0.78, 0.2, 1.0), Color(0.7, 0.5, 1.0)],
	[Color(1.0, 0.15, 0.0), Color(1.0, 0.1, 0.0), Color(1.0, 0.3, 0.2), Color(1.0, 0.2, 0.0), Color(1.0, 0.15, 0.0), Color(1.0, 0.12, 0.0)]]

static func _nossas_forcas(e: EfeitoMU, quem, tipo: int) -> void:
	var cores: Array = _OURFORCES[clampi(tipo, 0, 2)]
	var c := _pos(quem)
	c.y = _chao_em(e, c)
	var mono: Color = cores[0]
	_som_rf("rage_buff_1" if randi() % 2 == 0 else "rage_buff_2")
	# a particula fica onde o RF soltou e sobe 31 x escala (17/11: antes seguia o RF)
	var base := c + Vector3.UP * 0.6
	e.tarefa(T, 15 * T, func(ef, i):
		if i % 3 == 0:
			return
		ef.sprite("swordeff_mono", base, 0.5, mono, 20 * T, {some = 0.0, anda = func(p, _k):
			var n: float = p.t / T
			var t := 0.5 * pow(1.2, n) if n < 10.0 else 3.1 * pow(0.8, n - 10.0)
			if t < 0.5 and n > 10.0:
				p.t = p.vida
			p.tam0 = t
			p.tam1 = t
			p.no.global_position = base + Vector3.UP * 0.31 * t
			p.cor = mono * pow(0.94, n)}))
	e.modelo("shockwave01", c + Vector3.UP * 0.1, 1.0, cores[5], 15 * T, {tam1 = 2.5, some = 0.7})
	for i in 3:
		e.modelo("shockwave_ground01", c, 1.0 - i * 0.15, cores[1], 20 * T, {tam1 = (1.0 - i * 0.15) * 3.0, some = 0.7})
		_nuvem_rf(e, c, cores[2], 3.0)
	_vento_rf(e, quem, cores[3], false, 50, [10, 20], cores[3])
	_magic_ground_rf(e, c, cores[4])


# Charge (269, AT_SKILL_OCCUPY): no cliente e a investida do cavaleiro (AT_SKILL_RUSH, ZzzCharacter.cpp): faiscas e
# fogo no pe ate o quadro 5 e a MODEL_SWORD_FORCE tipo 2, a azul (knightSt_blue). 17/11: antes soltava os MULTI_SHOT do
# Dragon Slasher, que o Occupy nao tem.
static func _charge(e: EfeitoMU, quem, b: Boneco, frente: Vector3) -> void:
	await _lua(e, quem, b, frente, "knightst_blue")


# Phoenix Shot (270): CreateEffect(MODEL_PHOENIX_SHOT) no alvo, virado de quem soltou pro alvo. O MuMain que temos
# nao traz o Move nem o Render dele; o phoenix_shot_effect.bmd e so ossos (8 ossos, 19 quadros, tirados com
# 'conversor ossos'): o centro a 1,18 de altura e duas asas (ossos 1-3 e 5-7) que batem em volta do alvo ate 2 tiles.
# Aqui as asas viram o rastro de lava do RF (BITMAP_LAVA, o do Dragon Roar) nas pontas e chamas nos ossos do meio;
# no fim, o estouro de fogo no centro. Rastro e chama sao escolha nossa (o caminho e o do BMD).
const _FENIX := [[[1, 67, 119], [1, 87, 119], [1, -87, 116], [1, -94, 116]], [[-15, 75, 119], [-20, 103, 119], [-17, -86, 116], [-21, -109, 116]],
	[[-54, 68, 119], [-80, 108, 119], [-56, -70, 116], [-86, -118, 116]], [[-76, 27, 119], [-133, 60, 119], [-71, -24, 116], [-144, -67, 116]],
	[[-78, -5, 119], [-159, 2, 119], [-74, 5, 116], [-168, -2, 116]], [[-77, -28, 119], [-166, -51, 119], [-74, 27, 116], [-167, 51, 116]],
	[[-76, -53, 119], [-156, -105, 119], [-73, 51, 116], [-156, 105, 116]], [[-64, -80, 119], [-126, -157, 119], [-62, 78, 116], [-126, 156, 116]],
	[[-38, -101, 119], [-71, -194, 119], [-37, 98, 116], [-72, 194, 116]], [[0, -103, 119], [0, -202, 119], [0, 100, 116], [0, 204, 116]],
	[[34, -84, 119], [72, -173, 119], [34, 83, 116], [74, 177, 116]], [[58, -49, 119], [127, -105, 119], [59, 50, 116], [133, 110, 116]],
	[[62, -7, 119], [140, -15, 119], [65, 8, 116], [152, 17, 116]], [[45, 24, 119], [102, 57, 119], [47, -25, 116], [113, -64, 116]],
	[[17, 35, 119], [39, 84, 119], [18, -37, 116], [45, -97, 116]], [[-2, 26, 119], [-8, 67, 119], [-2, -27, 116], [-11, -83, 116]],
	[[-7, 12, 119], [-25, 37, 119], [-7, -12, 116], [-35, -51, 116]], [[-3, 4, 119], [-22, 18, 119], [-3, -4, 116], [-37, -29, 116]],
	[[-1, 2, 119], [-19, 12, 119], [0, -2, 116], [-35, -21, 116]]]

static func _phoenix_shot(e: EfeitoMU, quem, frente: Vector3, alvo) -> void:
	# o golpe sai no meio do PLAYER_SKILL_PHOENIX_SHOT (10 quadros a 0,4): quadro 4
	if not await _espera(e, 10 * T):
		return
	var c := _pos(alvo) if _vivo(alvo) else _pos(quem) + frente * 2.0
	c.y = _chao_em(e, c)
	var d := Vector3(c.x - _pos(quem).x, 0, c.z - _pos(quem).z)
	d = d.normalized() if d.length() > 0.05 else frente
	var dura := 19 * 2 * T   # 19 quadros a 0,5 por tique
	var quadro := func(t: float, k: int) -> Vector3:
		var f := clampf(t / dura * 18.0, 0.0, 18.0)
		var a: int = mini(int(f), 17)
		return _mu_ponto(c, d, _FENIX[a][k]).lerp(_mu_ponto(c, d, _FENIX[a + 1][k]), f - a)
	for k in [1, 3]:
		cauda(e, "lava", 0.5, Color(1, 0.7, 0.4), dura + 6 * T, 12, func(t): return quadro.call(t, k), {some = 0.5})
	e.tarefa(T, dura, func(ef, i):
		for k in [0, 2]:
			ef.sprite("flame01", quadro.call(i * T, k), _rnd(0.5, 0.7), Color(1, 0.6, 0.3), 8 * T, {vel = Vector3.UP * 1.0, giro = _rnd(0, TAU), tam1 = 0.15})
		ef.sprite("flame01", c + Vector3.UP * 1.18, _rnd(0.8, 1.1), Color(1, 0.6, 0.3), 4 * T, {giro = _rnd(0, TAU)}))
	luz_chao(e, c, Color(1, 0.4, 0.1), 2.0, dura)
	if not await _espera(e, dura):
		return
	explosao(e, c + Vector3.UP * 1.0, 2.0, Color(1, 0.7, 0.4))
	_faiscas(e, c + Vector3.UP * 1.0, 10, Color(1, 0.6, 0.3))


# Summoner: o bicho so vem no pacote 992 no navegador; sem ele (download falhou), fica o efeito antigo
static func _invocacao_pronta(e: EfeitoMU) -> bool:
	if not PacoteMapa.precisa_invocacao():
		return true
	var ok: bool = await PacoteMapa.carregar(e.get_tree().root, PacoteMapa.INVOCACAO)
	return ok and is_instance_valid(e)


# Explosion (223, Sahamutt): nasce a 1,5 a 4,5 tiles do Summoner (x e y sorteados), escala 0,35, aparece
# (alfa +0,05 por tique ate 0,3), corre ate o ponto (quadros 4 a 10 da acao 1, a 0,5 por tique: distancia/13
# por tique, depois /45) e no quadro 11 explode (CreateBomb3) e some; fogo (BITMAP_FIRE_CURSEDLICH) no corpo.
# 80 tiques de vida.
static func _sahamutt(e: EfeitoMU, quem, para: Vector3) -> void:
	if not await _invocacao_pronta(e):
		_meteoro(e, para)
		return
	var de := _pos(quem)
	var ini := de + Vector3(_rnd(1.5, 4.5) * (1 if randf() < 0.5 else -1), 0, _rnd(1.5, 4.5) * (1 if randf() < 0.5 else -1))
	ini.y = _chao_em(e, ini)
	var d := Vector3(para.x - ini.x, 0, para.z - ini.z)
	var dist := d.length()
	d = d.normalized() if dist > 0.05 else Vector3.FORWARD
	var st := {q = ini}
	var m := e.modelo("summon_sahamutt", ini, 0.35, BRANCO, 60 * T, {dir = d, entra = 0.1, some = 0.15, ritmo = 0.5, anda = func(p, _k):
		var tk: float = p.t / T
		# 6 tiques aparecendo, depois a acao 1: quadro = (tk - 6) * 0,5
		var quadro := (tk - 6.0) * 0.5
		if quadro > 4.0 and quadro < 12.0:
			var passo := dist / (13.0 if quadro < 10.0 else 45.0)
			st.q += d * passo * minf(p.t - p.get("ult", p.t), 0.1) / T
		p.ult = p.t
		var q: Vector3 = st.q
		q.y = _chao_em(e, q)
		p.no.global_position = q})
	e.tarefa(2 * T, 28 * T, func(ef, _i):
		ef.sprite("fire01", (st.q as Vector3) + Vector3(_rnd(-0.3, 0.3), _rnd(0.3, 1.0), _rnd(-0.3, 0.3)), 0.6, Color(1, 0.6, 0.4), 10 * T,
			{vel = Vector3.UP, giro = _rnd(0, TAU), tam1 = 0.2}))
	if not await _espera(e, 28 * T):
		return
	for i in 4:
		var c: Vector3 = st.q
		c.y = _chao_em(e, c)
		explosao(e, c + Vector3(_rnd(-0.4, 0.4), 0.6, _rnd(-0.4, 0.4)), 2.0)
		if i == 0:
			pedras(e, c, 4)
			luz_chao(e, c, Color(1, 0.5, 0.2), 2.0, 30 * T)
		if not await _espera(e, 3 * T):
			return


# Requiem (224, Neil): nasce 1 tile na frente do Summoner virado como ele, escala 1, alfa ate 0,7. No quadro
# 8 da animacao (0,35 por tique: 23 tiques) caem as facas no alvo (MODEL_SUMMONER_SUMMON_NEIL_NIFE1 =
# nelleff_nife01, 50 tiques); no quadro 10 (29 tiques) a marca no chao na frente da Neil e no alvo
# (NEIL_GROUND1 = nell_nifegrund01). 80 tiques de vida.
static func _neil(e: EfeitoMU, quem, frente: Vector3, para: Vector3) -> void:
	if not await _invocacao_pronta(e):
		_decadencia(e, para)
		return
	var q := _pos(quem) + frente * 1.0
	q.y = _chao_em(e, q) + 0.1
	e.modelo("summon_neil", q, 1.0, BRANCO * 0.7, 80 * T, {dir = frente, entra = 0.2, some = 0.25, ritmo = 0.35})
	if not await _espera(e, 23 * T):
		return
	var c := Vector3(para.x, _chao_em(e, para), para.z)
	e.modelo("nelleff_nife01", c, 1.0, BRANCO, 50 * T, {dir = frente, entra = 0.1, some = 0.4, ritmo = 0.35})
	if not await _espera(e, 6 * T):
		return
	var g := q + frente * 0.6
	g.y = _chao_em(e, g) + 0.05
	e.modelo("nell_nifegrund01", g, 1.0, BRANCO, 50 * T, {dir = frente, entra = 0.05, some = 0.4})
	e.modelo("nell_nifegrund01", c + Vector3.UP * 0.05, 1.0, BRANCO, 50 * T, {dir = frente, entra = 0.05, some = 0.4})
	_faiscas(e, c + Vector3.UP * 0.5, 10, Color(0.8, 0.6, 1.0))


# Pollution (225, Lagle): no ponto, 160 tiques (6,4 s) de fumaca e nuvem roxa (BITMAP_SMOKE, BITMAP_CLOUD em
# +-2 a 2,5 tiles, 1 vez em 5 tiques; a nuvem aqui e outra fumaca: a Clouds tem borda) e o Lagle (escala 100/70 = 1,43) a +-1,5 tile, aparecendo em 16 tiques
# e sumindo nos ultimos 30, andando com o espirito (BITMAP_JOINT_SPIRIT 24) que o leva.
static func _lagle(e: EfeitoMU, para: Vector3) -> void:
	if not await _invocacao_pronta(e):
		_veneno(e, para)
		return
	var c := Vector3(para.x, _chao_em(e, para), para.z)
	var ini := c + Vector3(_rnd(-1.5, 1.5), 0, _rnd(-1.5, 1.5))
	var a0 := _rnd(0, TAU)
	e.modelo("summon_lagul", ini, 1.43, BRANCO, 160 * T, {entra = 0.1, some = 0.19, ritmo = 0.25, anda = func(p, _k):
		var a: float = a0 + p.t * 0.6
		var q := c + (ini - c) * 0.5 + Vector3(cos(a), 0, sin(a)) * 0.8
		q.y = _chao_em(e, q) + 0.3
		p.no.global_position = q
		p.base = Basis.looking_at(Vector3(-sin(a), 0, cos(a)), Vector3.UP)})
	e.tarefa(5 * T, 160 * T, func(ef, _i):
		fumaca(ef, c + Vector3(_rnd(-2.5, 2.5), 0.3, _rnd(-2.5, 2.5)), Color(0.6, 0.1, 1.0, 0.8), 1.4, 1.6)
		fumaca(ef, c + Vector3(_rnd(-2, 2), 0.5, _rnd(-2, 2)), Color(0.6, 0.1, 1.0, 0.6), 2.0, 1.2))


# Drain Life (214): MODEL_ALICE_DRAIN_LIFE (MoveHandlers.cpp). Por 80 tiques: luzes vermelhas (BITMAP_LIGHT+2)
# no corpo de quem soltou e, nos ultimos 60, no alvo; dos tiques 10 a 14, ate 4 fantasmas
# (BITMAP_DRAIN_LIFE_GHOST, gostmark01) saem do osso 18 1 tile na frente e voam zigue-zagueando pro alvo
# (a 1 de altura) acelerando 2 por tique; no tique 16 o alvo pisca em todos os ossos.
static func _drain_life(e: EfeitoMU, quem, b: Boneco, frente: Vector3, alvo) -> void:
	var verm := Color(1.0, 0.2, 0.2)
	e.tarefa(T, 80 * T, func(ef, i):
		var n := 0 if randf() < 0.1 else (1 if randf() < 0.78 else 2)
		for k in n:
			if _vivo(quem):
				ef.sprite("flare01", _pos(quem) + Vector3(_rnd(-0.4, 0.4), 0.8 + _rnd(-1.0, 0.8), _rnd(-0.3, 0.3)), 0.5, verm, 10 * T, {pulso = true, some = 0.0})
			if i >= 20 and _vivo(alvo):
				ef.sprite("flare01", _pos(alvo) + Vector3(_rnd(-0.4, 0.4), 0.8 + _rnd(-1.0, 0.8), _rnd(-0.3, 0.3)), 0.5, verm, 10 * T, {pulso = true, some = 0.0}))
	if not await _espera(e, 10 * T):
		return
	var o18 := func() -> Vector3: return _osso(b, 18) if b and is_instance_valid(b) else _peito(quem)
	for tk in 5:
		for k in randi() % 5:
			var ini: Vector3 = o18.call() + frente * 1.0 + Vector3(_rnd(0, 0.5), _rnd(0, 0.5), _rnd(0, 0.5))
			var zig := frente.cross(Vector3.UP).normalized() * _rnd(-1.4, 1.4) + Vector3.UP * _rnd(-0.5, 0.5)
			cauda(e, "gostmark01", 0.4, Color(0.8, 0.1, 0.2) * 1.5, 20 * T, 10, func(t):
				var fim := _pos(alvo) + Vector3.UP * 1.0 if _vivo(alvo) else ini + frente * 3.0
				var kk := clampf(t / (14 * T), 0, 1)
				kk = kk * kk
				return ini.lerp(fim, kk) + zig * sin(kk * PI), {some = 0.4})
		if not await _espera(e, T):
			return
	if not await _espera(e, 2 * T):
		return
	if _vivo(alvo):
		var bo: Boneco = (alvo as Entidade).boneco if typeof(alvo) == TYPE_OBJECT and alvo is Entidade else null
		var ossos := _ossos(bo, 0, 999, 2)
		for o in ossos:
			e.sprite("flare01", _pos_osso(bo, o), 0.6, verm, 12 * T, {some = 0.8})
		if ossos.is_empty():
			e.sprite("flare01", _peito(alvo), 1.5, verm, 12 * T, {some = 0.8})


# Fire Breath (49, AT_SKILL_RIDER, so montado no Dinorant): BITMAP_SHOTGUN (ZzzEffect.cpp, Move_BITMAP_SHOTGUN),
# criado no quadro 5 do PLAYER_SKILL_RIDER. Nasce 0,2 tile a frente e 0,5 acima e anda 0,3 tile por tique por
# 10 tiques no rumo do golpe; a cada tique 2 BITMAP_FIRE+2 (0,2 de cada lado) que crescem (15 - vida) / 20 x 2
# a 4; ao nascer, 2 leques de 20 faiscas (BITMAP_JOINT_SPARK) nas ventas (0,6 de altura); no ultimo tique o
# CreateBomb2: 20 faiscas e a explosao (BITMAP_EXPLOTION+1).
static func _fire_breath(e: EfeitoMU, quem, frente: Vector3) -> void:
	if not await _espera(e, 0.3):
		return
	var lado := frente.cross(Vector3.UP).normalized()
	var ini: Vector3 = _pos(quem) + frente * 0.2 + Vector3.UP * 0.5
	for s in [-0.2, 0.3]:
		var q: Vector3 = _pos(quem) + frente * 0.2 + lado * s + Vector3.UP * 0.6
		for i in 20:
			var d := frente.rotated(lado, deg_to_rad(_rnd(5, 25))).rotated(frente, deg_to_rad(i * 18))
			e.sprite("spark03", q, _rnd(0.15, 0.3), Color(1, 0.8, 0.5), _rnd(0.3, 0.5), {vel = d * _rnd(2, 4), acel = Vector3(0, -6, 0)})
	luz_chao(e, ini + frente * 1.5, Color(0.5, 0.5, 0.8), 2.0, 12 * T)
	e.tarefa(T, 10 * T, func(ef, i):
		var p: Vector3 = ini + frente * 0.3 * (i + 1)
		var esc: float = (5.0 + i) / 20.0 * _rnd(2, 4)
		for k in [1.0, -1.0]:
			fogo(ef, p + lado * 0.2 * k, BRANCO, esc * 0.6)
		if i == 9:
			explosao(ef, p + Vector3.UP * 0.3, 1.6)
			_faiscas(ef, p + Vector3.UP * 0.3, 20, Color(1, 0.8, 0.5)))


# --- Summoner no jeito do cliente (16/11) -----------------------------------------------
# ZzzCharacter.cpp (o bloco do AttackTime e o das acoes PLAYER_SKILL_SLEEP e CHAIN_LIGHTNING), MoveHandlers.cpp
# (Move_MODEL_ALICE_BUFFSKILL_EFFECT, Move_BITMAP_MAGIC_ZIN, Move_MODEL_SUMMONER_CASTING_EFFECT1,
# Move_MODEL_LIGHTNING_SHOCK) e ZzzEffect.cpp (o CreateEffect de cada um).

# enquanto a Summoner toca a acao (a pe ou a montada, que comeca igual; ate 'max' s), f(ef) a cada tique
static func _durante(e: EfeitoMU, b: Boneco, acao: String, maxs: float, f: Callable) -> void:
	e.tarefa(T, maxs, func(ef, i):
		if not is_instance_valid(b) or (i > 2 and not b.acao.begins_with(acao)):
			return
		f.call(ef))


# PLAYER_SKILL_CHAIN_LIGHTNING: nas duas maos (ossos 37 e 28), a cada tique 2 MODEL_FENRIR_THUNDER subtipo 2
# (lightning_type01 girado ao acaso, escala 0,1 a 0,3, +-0,2 de cada lado, 4 tiques, com BITMAP_LIGHT 2 em
# luz - 0,3) e o BITMAP_LIGHT 1,5 azul (0,4 0,4 0,8) parado na mao
static func _mao_corrente(e: EfeitoMU, b: Boneco) -> void:
	var cor := Color(0.4, 0.4, 0.8)
	_durante(e, b, "sum_corrente", 1.2, func(ef):
		for osso in [37, 28]:
			var m := _osso(b, osso)
			ef.sprite("flare01", m, 0.64 * 1.5, cor, T * 1.5, {some = 0.0})
			for k in 2:
				var q := m + Vector3(_rnd(-0.2, 0.2), _rnd(-0.2, 0.2), _rnd(-0.2, 0.2))
				var giro := Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, randf() * TAU))
				ef.modelo("lightning_type01", q, _rnd(0.1, 0.3), BRANCO, 4 * T, {base = giro, some = 0.75})
				ef.sprite("flare01", q, 0.64 * 2.0, Color(0.1, 0.1, 0.5), 2 * T, {some = 0.5}))


# cor da mao (PLAYER_SKILL_SLEEP ... SLEEP_FENRIR): shiny e pin_light por skill
const COR_MAO := {217: [Color(0.8, 0.5, 0.2), Color(0.8, 0.5, 0.2)], 218: [Color(1.0, 0.1, 0.2), Color(1.0, 0.1, 0.2)],
	219: [Color(0.5, 0.2, 0.8), Color(0.7, 0.0, 0.8)], 220: [BRANCO, BRANCO], 221: [Color(0.8, 0.1, 0.1), Color(0.8, 0.1, 0.1)],
	222: [Color(0.25, 1.0, 0.7), Color(0.25, 1.0, 0.7)]}

# Sleep, Blind, Damage Reflection, Berserker, Weakness e Innovation tocam PLAYER_SKILL_SLEEP; na mao esquerda
# (osso 37) 2 BITMAP_SHINY+5 (shiny05, 1 e 0,7, girando pros 2 lados) e 2 BITMAP_PIN_LIGHT (1,7 e 1,5) a cada tique
static func _mao_summoner(e: EfeitoMU, b: Boneco, n: int) -> void:
	var c: Array = COR_MAO.get(n, [BRANCO, BRANCO])
	_durante(e, b, "sum_sono", 1.2, func(ef):
		var m := _osso(b, 37)
		var g := Time.get_ticks_msec() * 0.0006 * TAU
		ef.sprite("shiny05", m, 0.64 * 1.0, c[0], T * 1.5, {giro = g, some = 0.0})
		ef.sprite("shiny05", m, 0.64 * 0.7, c[0], T * 1.5, {giro = -g, some = 0.0})
		ef.sprite("pin_lights", m, 0.64 * 1.7, c[1], T * 1.5, {giro = _rnd(0, TAU), some = 0.0})
		ef.sprite("pin_lights", m, 0.64 * 1.5, c[1], T * 1.5, {giro = _rnd(0, TAU), some = 0.0}))


# BITMAP_MAGIC+1 subtipo 11 (12 no Blind): o Magic_Ground2 abrindo de 0 a 3 em 20 tiques em quem soltou, e
# MODEL_ALICE_BUFFSKILL_EFFECT (elshildring, 34 tiques, escala 0,1 + 0,035 por tique, gira 8 graus por tique) e
# EFFECT2 (elshildring2, 35 tiques, 0,15, gira pro outro lado) 1 m acima do alvo, acendendo 0,05 por tique ate
# faltar 20 e apagando depois; no meio, 2 BITMAP_LIGHT 5 e 2 shiny 2 e 1 girando, na cor do subtipo
# (Sleep 0: roxo, Blind 1: branco, Damage Reflection 2: laranja; o Berserker usa o 0 em si, com a luz vermelha)
static func _alice_alvo(e: EfeitoMU, quem, alvo, n: int) -> void:
	var circulo: Color = {217: Color(0.8, 0.5, 0.2), 218: Color(1.0, 0.1, 0.2), 219: Color(0.7, 0.3, 0.8), 220: BRANCO}[n]
	var anel: Color = {217: Color(0.8, 0.5, 0.2), 218: Color(1.0, 0.1, 0.2), 219: Color(0.8, 0.3, 0.9), 220: BRANCO}[n]
	var sub := 1 if n == 220 else (2 if n == 217 else 0)
	var luz: Color = [Color(0.8, 0.1, 0.9), BRANCO, Color(0.8, 0.5, 0.2)][sub]
	var brilho: Color = [Color(0.7, 0.6, 0.9), BRANCO, Color(0.8, 0.5, 0.2)][sub]
	var sq = quem if typeof(quem) == TYPE_OBJECT else null
	e.chao("magic_ground2", _pos(quem), 0.0, circulo, 20 * T, {tam1 = 3.0, some = 0.25, segue = sq})
	if not _vivo(alvo):
		return
	var sa = alvo if typeof(alvo) == TYPE_OBJECT else null
	var cima := _pos(alvo) + Vector3.UP * 1.0
	# alfa sobe 0,05 por tique (14 tiques ate 0,7) e cai do mesmo jeito nos ultimos 20
	for m in [["elshildring", 0.1, 34, 1.0], ["elshildring2", 0.15, 35, -1.0]]:
		var vida: float = m[2] * T
		var sobe: float = (float(m[2]) - 20.0) / float(m[2])
		e.modelo(m[0], cima, m[1], anel * 0.7, vida, {tam1 = m[1] + 0.035 * m[2], vgiro = deg_to_rad(8.0) / T * m[3],
			entra = sobe, some = 1.0 - sobe, segue = sa})
	e.tarefa(T, 34 * T, func(ef, i):
		if not _vivo(alvo):
			return
		var k := minf(i * 0.05, 0.7) if i < 14 else maxf(0.7 - (i - 14) * 0.05, 0.0)
		var p := _pos(alvo) + Vector3.UP * 1.0
		var g := Time.get_ticks_msec() * 0.0006 * TAU
		if sub != 1:
			ef.sprite("flare01", p, 0.64 * 5.0, luz * k, T * 1.5, {some = 0.0})
		else:
			ef.sprite("flare01", p, 0.64 * 5.0, luz * k * 0.6, T * 1.5, {some = 0.0})
		ef.sprite("shiny05", p, 0.64 * 2.0, brilho * k, T * 1.5, {giro = g, some = 0.0})
		ef.sprite("shiny05", p, 0.64 * 1.0, brilho * k, T * 1.5, {giro = -g, some = 0.0}))


# Weakness (221) e Innovation (222, AT_SKILL_ALICE_ENERVATION) em quem soltou: BITMAP_MAGIC_ZIN (mzine_typer2 no
# chao) subtipo 1 escala 7 (40 tiques, alfa ate 0,7, luz / 2,5), subtipo 0 escala 2 (50 tiques, luz x 2) e 3 do
# subtipo 2 (30 tiques, crescendo 0,1 por tique ate 3,5); os 3 circulos de invocacao (Suhwanzin2, 22 e 222,
# escala 0,6, 40 tiques, girando 3 graus por tique, BlendMeshLight ate 0,5); o BITMAP_SHINY+6 e os pinos de luz
static func _alice_zin(e: EfeitoMU, quem, n: int) -> void:
	var fraco := n == 221
	var luz := Color(2.0, 0.1, 0.1) if fraco else Color(0.25, 1.0, 0.7)
	var luz2 := Color(2.0, 0.4, 0.3) if fraco else luz
	var p := _pos(quem)
	var sq = quem if typeof(quem) == TYPE_OBJECT else null
	e.chao("mzine_typer2", p, 7.0, luz * 0.7 / 2.5, 40 * T, {entra = 0.3, some = 0.5, segue = sq})
	e.chao("mzine_typer2", p, 2.0, luz2 * 2.0, 50 * T, {entra = 0.4, some = 0.4, segue = sq})
	for s in [1.0, 0.2, 0.1]:
		e.chao("mzine_typer2", p, s, luz2, 30 * T, {tam1 = minf(s + 0.1 * 30, 3.5), entra = 0.33, some = 0.66, segue = sq})
	for m in [["suhwanzin2", 1.0], ["suhwanzin22", -1.0], ["suhwanzin222", 1.0]]:
		e.modelo(m[0], p + Vector3.UP * 0.05, 0.6, luz2 * 0.5, 40 * T, {vgiro = deg_to_rad(3.0) / T * m[1], entra = 0.25, some = 0.5, segue = sq})
	var brilho := Color(1.4, 0.2, 0.2) if fraco else luz
	e.sprite("shiny05", p + Vector3.UP * 0.6, 0.64 * 4.0, brilho, 30 * T, {vgiro = 2.0, entra = 0.2, some = 0.6, segue = sq})
	e.tarefa(2 * T, 30 * T, func(ef, _i):
		var q := p + Vector3(_rnd(-2.5, 2.5), _rnd(0.5, 1.5), _rnd(-2.5, 2.5))
		ef.sprite("pin_lights", q, 0.64 * 1.0, brilho, 20 * T, {vel = Vector3(0, 1.5, 0), giro = _rnd(0, TAU), some = 0.6}))


# Lightning Shock (230): MODEL_LIGHTNING_SHOCK subtipo 0 nasce 2,8 m acima de quem soltou e, depois de 5 tiques,
# cai (0,75 m por tique mais a gravidade, 0,2 pra frente) com shiny vermelho girando, Magic_Ground, pinos de luz,
# 11 brilhos e os raios BITMAP_LIGHTNING_MEGA; no chao vira o subtipo 1: 5 BITMAP_MAGIC 12 em roda (1,5 m),
# 3 rachaduras (MODEL_KNIGHT_PLANCRACK_A), 12 tiques de raios vermelhos no chao ate 4 m e fumaca vermelha.
# No alvo (eDeBuff_LightningShockDamage) o subtipo 2: 3 rachaduras menores.
static func _lightning_shock(e: EfeitoMU, quem, frente: Vector3, alvo) -> void:
	var st := {p = _pos(quem) + Vector3.UP * 2.8, v = 0.0, g = 1.0, i = 0, chao = false}
	var chao_y := _chao_em(e, _pos(quem))
	e.tarefa(T, 20 * T, func(ef, _i):
		if st.chao:
			return
		st.i += 1
		if st.i > 5:
			st.g += 0.1
			st.v += st.g
			st.p += frente * 0.2 - Vector3.UP * (0.75 + st.v * 0.01)
		var p: Vector3 = st.p
		var g := Time.get_ticks_msec() * 0.0006 * TAU
		var f := 0.8
		ef.sprite("shiny02", p, 0.64 * 4.0 * f, Color(1, 0.4, 0.4), T * 1.5, {giro = g, some = 0.0})
		ef.sprite("shiny02", p, 0.64 * 3.0 * f, Color(1, 0.4, 0.4), T * 1.5, {giro = -g, some = 0.0})
		ef.sprite("magic_ground1", p, 0.64 * 1.0 * f, Color(1, 0.2, 0.2), T * 1.5, {giro = g, some = 0.0})
		ef.sprite("magic_ground1", p, 0.64 * 0.5 * f, Color(1, 0.2, 0.2), T * 1.5, {giro = -g, some = 0.0})
		for k in 2:
			ef.sprite("pin_lights", p, 0.64 * 2.0 * f, Color(1, 0.4, 0.4), T * 1.5, {giro = _rnd(0, TAU), some = 0.0})
		for k in 11:
			var q := p + Vector3(_rnd(-0.35, 0.35), _rnd(-0.35, 0.35), _rnd(-0.35, 0.35))
			ef.sprite("flare01", q, 0.64 * 2.2, Color(1, 0.2, 0.1), T * 1.5, {some = 0.0})
			if randi() % 3 == 0:
				ef.sprite("lighting_mega01", q, _rnd(0.32, 1.12), Color(1, 0.7, 0.4), 4 * T, {giro = _rnd(0, TAU), some = 0.5})
		if p.y <= chao_y:
			st.chao = true
			_lightning_shock_chao(ef, Vector3(p.x, chao_y, p.z), frente))
	if typeof(alvo) == TYPE_OBJECT and is_instance_valid(alvo) and alvo != quem:
		if not await _espera(e, 9 * T):
			return
		if _vivo(alvo):
			for k in 3:
				e.modelo("knight_plancrack_a", _pos(alvo) + Vector3.UP * 0.1, _rnd(0.5, 0.8), Color(1, 0.4, 0.2), 15 * T, {giro = _rnd(0, TAU), some = 0.5})


static func _lightning_shock_chao(e: EfeitoMU, c: Vector3, frente: Vector3) -> void:
	e.sprite("damage1", c + Vector3.UP * 0.5, 2.5, Color(1, 0.8, 0.5), 12 * T, {tam1 = 4.0, some = 0.6})
	e.sprite("damage1", c + Vector3.UP * 0.5, 2.0, Color(1, 0, 0), 12 * T, {tam1 = 3.5, some = 0.6})
	for i in 5:
		var q := c + frente.rotated(Vector3.UP, deg_to_rad(i * 72.0)) * 1.5
		e.chao("magic_ground1", q, 0.0, Color(1, 0.2, 0.05), 20 * T, {tam1 = 3.0, some = 0.25})
	for k in 3:
		e.modelo("knight_plancrack_a", c + Vector3.UP * 0.1, 1.0 + (randi() % 4) * 0.1, Color(1, 0.4, 0.2), 25 * T, {giro = _rnd(0, TAU), some = 0.4})
	e.tarefa(T, 12 * T, func(ef, _i):
		for k in 4:
			var q := c + Vector3(_rnd(-0.35, 0.35), _rnd(0.0, 0.7), _rnd(-0.35, 0.35))
			ef.sprite("lighting_mega01", q, _rnd(0.32, 1.12), Color(1, 0.7, 0.4), 4 * T, {giro = _rnd(0, TAU), some = 0.5})
		for k in 6:
			var d := Vector3(_rnd(-1, 1), 0, _rnd(-1, 1)).normalized() * _rnd(0, 4.0)
			ef.sprite("lighting_mega01", c + d + Vector3.UP * 0.2, _rnd(0.22, 0.82), Color(1, 0, 0), 4 * T, {giro = _rnd(0, TAU), some = 0.5})
		fumaca(ef, c + Vector3.UP * 0.1, Color(1, 0, 0, 0.6), 1.2, 0.8))
