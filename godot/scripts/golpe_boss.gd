class_name GolpeBoss
extends Node3D
# Golpe especial da Sephora (07/11/2026, pedido do Murilo). O servidor (GolpeBoss.cs) decide quem morre e manda
# C1 FA 03 (aviso: as areas e a espera) e C1 FA 04 (impacto). Aqui so se desenha:
#  - aviso: a marca no chao (indicador.gdshader, malha que segue o relevo) enchendo ate a hora do golpe
#  - 1 Chuva de Cinzas: um meteoro cai em cada circulo e explode
#  - 2 Coroa de Chamas: pilares de fogo sobem no anel em volta dela
#  - 3 Eclipse: tudo em volta explode, menos as pocas de luz (azuis) onde da pra se salvar
# Areas: [x, y, raio_dentro, raio_fora, segura] em tiles do servidor.

const SHADER := preload("res://scripts/indicador.gdshader")
const VERMELHO := Color(1.0, 0.18, 0.04, 1.0)
const AZUL := Color(0.3, 0.75, 1.0, 1.0)
const NOMES := {1: "Chuva de Cinzas", 2: "Coroa de Chamas", 3: "Eclipse"}
const DICAS := {1: "saia do círculo vermelho", 2: "cole nela ou fuja pra longe", 3: "entre numa poça azul"}

var mundo: Node3D
var boss: Node3D
var tipo := 1
var espera := 3.0
var areas: Array = []
var _t := 0.0
var _marcas: Array[ShaderMaterial] = []
var _ef: EfeitoMU
var _caiu := false
var _explodiu := false
var _tremor := 0.0
var _sol: Node3D        # Eclipse: o sol negro (Meshy) que cresce no ceu e desce no impacto
var _sol_desceu := false

const MODELOS := "res://dados/boss/"
const LAVA := preload("res://scripts/lava_meshy.gdshader")
static var _cenas := {}
static var _mats := {}


# peca 3D do Meshy (ferramentas/sephora/efeitos, deixada leve pelo leve.py): sem sombra, e so a lava acende
# (lava_meshy.gdshader). tam = maior lado em metros; null sem o arquivo.
static func peca(nome: String, tam: float) -> Node3D:
	if not _cenas.has(nome):
		var c := MODELOS + nome + ".glb"
		_cenas[nome] = load(c) if ResourceLoader.exists(c) else null
	if _cenas[nome] == null:
		return null
	var m: Node3D = (_cenas[nome] as PackedScene).instantiate()
	var caixa := AABB()
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not _mats.has(nome):
			var orig := mi.get_active_material(0)
			var mat := ShaderMaterial.new()
			mat.shader = LAVA
			if orig is BaseMaterial3D:
				mat.set_shader_parameter("tex", orig.albedo_texture)
			_mats[nome] = mat
		mi.material_override = _mats[nome]
		caixa = caixa.merge(mi.mesh.get_aabb()) if caixa.size != Vector3.ZERO else mi.mesh.get_aabb()
	var maior := maxf(caixa.size.x, maxf(caixa.size.y, caixa.size.z))
	var raiz := Node3D.new()
	raiz.add_child(m)
	m.scale = Vector3.ONE * (tam / maxf(maior, 0.001))
	m.position = -caixa.get_center() * m.scale.x
	return raiz


static func aviso(pai: Node3D, mundo_: Node3D, boss_: Node3D, id: int, tipo_: int, espera_: float, areas_: Array) -> GolpeBoss:
	var velho := pai.get_node_or_null("golpe_%d" % id)
	if velho:
		velho.name = "golpe_velho"
		velho.queue_free()
	var g := GolpeBoss.new()
	g.name = "golpe_%d" % id
	g.mundo = mundo_
	g.boss = boss_
	g.tipo = tipo_
	g.espera = maxf(espera_, 0.5)
	g.areas = areas_
	pai.add_child(g)
	return g


static func impacto(pai: Node3D, id: int) -> void:
	var g := pai.get_node_or_null("golpe_%d" % id) as GolpeBoss
	if g:
		g.explodir()


# o EfeitoMU se apaga sozinho quando fica sem peca: nasce outro quando precisa
func _e() -> EfeitoMU:
	if _ef == null or not is_instance_valid(_ef) or _ef.is_queued_for_deletion():
		_ef = EfeitoMU.criar(self)
	return _ef


func _ready() -> void:
	if tipo == 3:
		_sol = peca("sephora_eclipse", 3.5)
		if _sol:
			add_child(_sol)
			_sol.global_position = _centro(areas[0]) + Vector3.UP * 11.0
			_sol.scale = Vector3.ONE * 0.05
			create_tween().tween_property(_sol, "scale", Vector3.ONE, espera * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for a: Array in areas:
		_marcas.append(_marca(a))
	# poca segura: coluna de luz azul subindo enquanto espera
	for a: Array in areas:
		if a[4]:
			var c := _centro(a)
			_e().tarefa(0.12, espera, func(ef: EfeitoMU, _i: int) -> void:
				var g := randf() * TAU
				var r := randf() * float(a[3]) * 0.8
				ef.sprite("shiny02", c + Vector3(cos(g) * r, 0.1, sin(g) * r), 0.6, AZUL, 1.2,
					{"vel": Vector3(0, randf_range(2.0, 4.0), 0), "tam1": 0.1, "some": 0.5}))


func centro_mundo(x: float, y: float) -> Vector3:
	if mundo and mundo.has_method("no_tile"):
		return mundo.no_tile(x, y)
	return Vector3(x + 0.5, 0.0, -(y + 0.5))


func _centro(a: Array) -> Vector3:
	return centro_mundo(a[0], a[1])


func _altura(wx: float, wz: float, padrao: float) -> float:
	if mundo and mundo.has_method("altura_em"):
		return mundo.altura_em(wx, -wz) / 100.0
	return padrao


# malha quadrada que segue o chao, com UV de -1 a 1
func _marca(a: Array) -> ShaderMaterial:
	var c := _centro(a)
	var r := float(a[3]) + 0.5
	var n := clampi(int(r * 3.0), 12, 40)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sobe := 0.12 if a[4] else 0.08
	for j in n + 1:
		for i in n + 1:
			var u := float(i) / n * 2.0 - 1.0
			var v := float(j) / n * 2.0 - 1.0
			var wx := c.x + u * r
			var wz := c.z + v * r
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3(u * r, _altura(wx, wz, c.y) - c.y + sobe, v * r))
	for j in n:
		for i in n:
			var k := j * (n + 1) + i
			st.add_index(k)
			st.add_index(k + 1)
			st.add_index(k + n + 1)
			st.add_index(k + 1)
			st.add_index(k + n + 2)
			st.add_index(k + n + 1)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("cor", AZUL if a[4] else VERMELHO)
	m.set_shader_parameter("dentro", float(a[2]) / r if a[2] > 0 else 0.0)
	m.render_priority = 1 if a[4] else 0
	mi.material_override = m
	add_child(mi)
	mi.global_position = c
	return m


func _process(d: float) -> void:
	_t += d
	var k := clampf(_t / espera, 0.0, 1.0)
	for m in _marcas:
		m.set_shader_parameter("progresso", k)
		m.set_shader_parameter("tempo", _t)
	# o meteoro sai do ceu um pouco antes, pra cair junto com o golpe
	if tipo == 1 and not _caiu and _t >= espera - 0.35:
		_caiu = true
		for a: Array in areas:
			_meteoro(_centro(a))
	if _sol and is_instance_valid(_sol):
		_sol.rotate_y(d * 1.5)
		# desce um pouco antes, pra bater no chao junto com o golpe
		if not _sol_desceu and _t >= espera - 0.25:
			_sol_desceu = true
			create_tween().tween_property(_sol, "global_position", _centro(areas[0]) + Vector3.UP * 1.0, 0.25).set_ease(Tween.EASE_IN)
	# o impacto do servidor nao chegou (pacote perdido): explode do mesmo jeito
	if not _explodiu and _t >= espera + 0.8:
		explodir()
	if _tremor > 0.0:
		_tremor -= d
		var cam: Camera3D = mundo.get("camera") if mundo else null
		if cam:
			var f := 0.12 * clampf(_tremor / 0.6, 0.0, 1.0)
			cam.h_offset = randf_range(-f, f) if _tremor > 0.0 else 0.0
			cam.v_offset = randf_range(-f, f) if _tremor > 0.0 else 0.0
	if _explodiu and _tremor <= 0.0 and _t > espera + 3.0:
		queue_free()


func explodir() -> void:
	if _explodiu:
		return
	_explodiu = true
	_tremor = 0.6
	for c in get_children():
		if c is MeshInstance3D:
			c.queue_free()
	if _sol and is_instance_valid(_sol):
		_sol.queue_free()
	_marcas.clear()
	match tipo:
		1:
			for a: Array in areas:
				_explosao(_centro(a), float(a[3]))
		2:
			_coroa(areas[0])
		_:
			_eclipse()


func _meteoro(alvo: Vector3) -> void:
	var de := alvo + Vector3(randf_range(-3, 3), 16.0, randf_range(-3, 3))
	var n := _e().voar(de, alvo, 0.35)
	_e().sprite("flare01", de, 3.0, VERMELHO, 0.4, {"segue": n})
	var pedra := peca("sephora_meteoro", 1.8)
	if pedra:
		n.add_child(pedra)
		pedra.rotation = Vector3(randf() * TAU, randf() * TAU, 0)
		create_tween().tween_property(pedra, "rotation:x", pedra.rotation.x + TAU * 1.5, 0.35)
	else:
		_e().sprite("fire01", de, 2.2, Color(1, 0.6, 0.2), 0.4, {"segue": n, "vgiro": 8.0})
	_e().tarefa(0.03, 0.35, func(ef: EfeitoMU, _i: int) -> void:
		ef.sprite("flare01", n.global_position, 1.4, Color(1, 0.35, 0.08), 0.45, {"tam1": 0.3, "some": 0.8}))


func _explosao(p: Vector3, raio: float) -> void:
	_e().sprite("explotion01", p + Vector3.UP * raio * 0.5, raio * 2.2, Color.WHITE, 0.8, {"quadros": 10, "colunas": 4, "linhas": 4})
	_e().sprite("flare01", p + Vector3.UP, raio * 3.0, VERMELHO, 0.35, {"tam1": raio, "some": 0.8})
	_e().chao("shockwave", p, 0.5, Color(1, 0.5, 0.2), 0.7, {"tam1": raio * 3.0, "some": 0.7})
	_e().chao("magic_ground2", p, raio * 2.0, Color(0.6, 0.15, 0.05), 2.5, {"vgiro": 1.0, "entra": 0.05, "some": 0.8})
	for i in 14:
		var g := randf() * TAU
		_e().sprite("spark01", p + Vector3.UP * 0.4, 0.5, Color(1, 0.6, 0.2), randf_range(0.7, 1.2),
			{"vel": Vector3(cos(g) * randf_range(3, 7), randf_range(4, 9), sin(g) * randf_range(3, 7)),
			"acel": Vector3(0, -18, 0), "tam1": 0.1, "some": 0.4})
	for i in 3:
		_e().sprite("smoke01", p + Vector3(randf_range(-1, 1), 0.8, randf_range(-1, 1)), raio, Color(0.35, 0.12, 0.05),
			1.6, {"vel": Vector3(0, 1.2, 0), "tam1": raio * 2.2, "entra": 0.1, "some": 0.7, "giro": randf() * TAU})


func _coroa(a: Array) -> void:
	var c := _centro(a)
	var r0 := float(a[2])
	var r1 := float(a[3])
	# fragmentos de obsidiana (Meshy) brotando do chao no anel, inclinados pra fora
	for i in 16:
		var g := TAU * i / 16 + randf() * 0.2
		var r := lerpf(r0, r1, randf_range(0.35, 0.7))
		var f := peca("sephora_fragmento", randf_range(1.6, 2.4))
		if f == null:
			break
		add_child(f)
		f.scale = Vector3(0.55, 1.8, 0.55)   # o fragmento do Meshy saiu pedra: esticado vira lasca
		var p := Vector3(c.x + cos(g) * r, 0.0, c.z + sin(g) * r)
		p.y = _altura(p.x, p.z, c.y)
		f.global_position = p + Vector3.DOWN * 3.0
		f.rotation = Vector3(0, -g, deg_to_rad(randf_range(15, 35)))
		var tw := f.create_tween()
		tw.tween_property(f, "global_position", p + Vector3.UP * 0.8, 0.12).set_delay(randf() * 0.1)
		tw.tween_interval(0.9)
		tw.tween_property(f, "global_position", p + Vector3.DOWN * 3.0, 0.6).set_ease(Tween.EASE_IN)
	var n := 18
	for i in n:
		var g := TAU * i / n
		for r in [lerpf(r0, r1, 0.5)]:
			var p := Vector3(c.x + cos(g) * r, 0.0, c.z + sin(g) * r)
			p.y = _altura(p.x, p.z, c.y)
			var atraso := randf() * 0.15
			_e().sprite("fire01", p + Vector3.UP * 0.5, 1.8, Color(1, 0.45, 0.1), 1.1 + atraso,
				{"vel": Vector3(0, randf_range(5, 9), 0), "tam1": 3.2, "entra": 0.1, "some": 0.6, "vgiro": randf_range(-2, 2)})
			if i % 3 == 0:
				_e().sprite("flame01", p + Vector3.UP * 1.5, 2.5, VERMELHO, 0.9, {"vel": Vector3(0, 4, 0), "tam1": 4.0, "some": 0.7})
	for i in 8:
		var g := TAU * i / 8 + 0.3
		var p := Vector3(c.x + cos(g) * (r0 + r1) * 0.5, c.y, c.z + sin(g) * (r0 + r1) * 0.5)
		_e().sprite("explotion01", p + Vector3.UP * 1.5, 4.0, Color.WHITE, 0.8, {"quadros": 10, "colunas": 4, "linhas": 4})
	_e().chao("shockwave", c, r0 * 2.0, Color(1, 0.5, 0.2), 0.8, {"tam1": r1 * 2.6, "some": 0.6})
	_e().chao("ring", c, r1 * 2.0, VERMELHO, 1.5, {"vgiro": 2.0, "some": 0.8})


func _eclipse() -> void:
	var grande: Array = areas[0]
	var c := _centro(grande)
	var r := float(grande[3])
	var seguras: Array = areas.slice(1)
	var cetro := boss.global_position + Vector3.UP * 5.0 if boss and is_instance_valid(boss) and boss.is_inside_tree() else c + Vector3.UP * 5.0
	_e().sprite("flare01", cetro, 30.0, Color(1, 0.4, 0.15), 0.5, {"tam1": 6.0, "some": 0.9})
	_e().chao("shockwave", c, 1.0, Color(1, 0.55, 0.25), 1.0, {"tam1": r * 3.0, "some": 0.6})
	var feitas := 0
	var tentativas := 0
	while feitas < 16 and tentativas < 80:
		tentativas += 1
		var g := randf() * TAU
		var d := sqrt(randf()) * r
		var tx := float(grande[0]) + cos(g) * d
		var ty := float(grande[1]) + sin(g) * d
		var livre := true
		for s: Array in seguras:
			if Vector2(tx - s[0], ty - s[1]).length() <= float(s[3]) + 0.8:
				livre = false
		if not livre:
			continue
		feitas += 1
		var p := centro_mundo(tx, ty)
		var atraso := feitas * 0.05
		get_tree().create_timer(atraso).timeout.connect(func() -> void:
			var ef := _e()
			ef.fita("jointthunder01", p + Vector3(randf_range(-2, 2), 14, randf_range(-2, 2)), p, 0.8, Color(1, 0.5, 0.25), 0.3,
				{"raio": 0.8, "pedacos": 10, "some": 0.5})
			ef.sprite("explotion01", p + Vector3.UP * 1.2, randf_range(3.0, 4.5), Color.WHITE, 0.8, {"quadros": 10, "colunas": 4, "linhas": 4}))
	for s: Array in seguras:
		var p := _centro(s)
		_e().sprite("shiny02", p + Vector3.UP * 1.0, 4.0, AZUL, 1.0, {"tam1": 1.0, "some": 0.8})
		_e().chao("magic_ground2", p, float(s[3]) * 2.0, AZUL, 1.2, {"vgiro": -2.0, "some": 0.8})
