class_name Aura
extends Node3D
# Aura por forca (proposta de 14/11/2026, pedido do Murilo): um conjunto de efeitos em volta do personagem que
# cresce com o Gear Score. 3 estilos pra ele escolher no painel de aprovacao (build/web/baixar/aura):
#   A  Chamas: chama subindo do chao num anel, brasas, nucleo claro e anel de energia nos degraus altos
#   B  Anel runico: circulo de runas girando no chao, pilares de luz em volta, runa flutuando no degrau 7
#   C  Orbita de luz: orbes com rastro girando em volta, faiscas eletricas, asas de luz e coroa no topo
# Texturas do Meshy em efeitos/aura/ (ferramentas/aura/meshy_aura.py e limpar.py), tudo em blend add
# com fog desligado (neste projeto o blend add com fog sai errado).
# No jogo (14/11, o Murilo aprovou o A): o servidor manda o degrau de cada jogador (C1 FB 70, AuraForca.cs) e o
# Boneco.por_aura_forca liga o estilo A. No navegador as texturas vem no mapas/mundo990.pck (PacoteMapa.AURA),
# baixado na primeira aura que aparece (o index.pck passava do teto de ~80 MB com elas).
# Uso: var a := Aura.new(); boneco.add_child(a); a.montar("A", Aura.degrau_de_gs(gs))

const PASTA := "res://efeitos/aura/"
# GS minimo de cada degrau (1 a 7); abaixo de 500 nao tem aura. Conta em ferramentas/aura/gs_distribuicao.py
const DEGRAUS := [0, 500, 1000, 1500, 2000, 2800, 3800, 4600]
const ESTILOS := {"A": "Chamas", "B": "Anel runico", "C": "Orbita de luz"}
# cor de cada degrau: branco azulado, verde, azul, roxo, laranja, vermelho, dourado
const CORES := [Color(0, 0, 0), Color(0.55, 0.8, 1.0), Color(0.2, 1.0, 0.35), Color(0.15, 0.45, 1.0),
	Color(0.7, 0.25, 1.0), Color(1.0, 0.55, 0.12), Color(1.0, 0.18, 0.15), Color(1.0, 0.78, 0.25)]

static var _tex := {}

var estilo := "A"
var degrau := 0
var leve := false        # LOD: longe ou passou dos 10 mais perto, so o brilho e um terco das chamas
var _gira: Array = []    # [Node3D, graus por segundo]
var _pulsa: Array = []   # [StandardMaterial3D, cor, frequencia, fase, amplitude]
var _t := 0.0


static func degrau_de_gs(gs: int) -> int:
	var d := 0
	for i in range(1, DEGRAUS.size()):
		if gs >= DEGRAUS[i]:
			d = i
	return d


static func textura(nome: String) -> Texture2D:
	if not _tex.has(nome):
		var cam := PASTA + nome + ".webp"
		var t: Texture2D = null
		if ResourceLoader.exists(cam):
			t = load(cam)
		elif FileAccess.file_exists(ProjectSettings.globalize_path(cam)):   # ainda sem .import (vitrine com --script)
			var img := Image.load_from_file(ProjectSettings.globalize_path(cam))
			img.generate_mipmaps()
			t = ImageTexture.create_from_image(img)
		else:   # navegador sem o pacote da aura: nao guarda, tenta de novo depois
			return null
		_tex[nome] = t
	return _tex[nome]


# as texturas ja estao a mao (no navegador, depois do mapas/mundo990.pck)
static func pronta() -> bool:
	return ResourceLoader.exists(PASTA + "chama.webp") or FileAccess.file_exists(ProjectSettings.globalize_path(PASTA + "chama.webp"))


static var _baixando := false
static var _esperam: Array = []   # weakref dos Boneco que pediram aura antes do pacote


# baixa o pacote da aura uma vez e refaz a aura de quem esperou
static func esperar(b: Boneco) -> void:
	_esperam.append(weakref(b))
	if _baixando or not b.is_inside_tree():
		return
	_baixando = true
	var ok: bool = await PacoteMapa.carregar(b.get_tree().root, PacoteMapa.AURA)
	_baixando = false
	var l := _esperam.duplicate()
	_esperam.clear()
	if not ok or not pronta():
		return
	for w in l:
		var o = w.get_ref()
		if o and is_instance_valid(o):
			o.refazer_aura_forca()


static func material(nome: String, cor: Color, billboard := BaseMaterial3D.BILLBOARD_DISABLED) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	m.billboard_mode = billboard
	m.billboard_keep_scale = true
	m.albedo_texture = textura(nome)
	m.albedo_color = cor
	if billboard == BaseMaterial3D.BILLBOARD_PARTICLES:
		m.vertex_color_use_as_albedo = true
	return m


static func _clara(c: Color, quanto: float) -> Color:
	return c.lerp(Color(1, 1, 1), quanto)


func montar(e: String, d: int, lod := false) -> void:
	for f in get_children():
		f.free()
	_gira.clear()
	_pulsa.clear()
	estilo = e
	degrau = clampi(d, 0, 7)
	leve = lod
	if degrau == 0:
		return
	match estilo:
		"A":
			_chamas()
		"B":
			_runico()
		_:
			_orbita()


func _process(dt: float) -> void:
	_t += dt
	for g in _gira:
		(g[0] as Node3D).rotate_y(deg_to_rad(g[1]) * dt)
	for p in _pulsa:
		var k: float = 1.0 + p[4] * sin(_t * p[2] + p[3])
		(p[0] as StandardMaterial3D).albedo_color = (p[1] as Color) * k


# um quad com a textura; deitado = no chao, olhando pra cima
func _quad(pai: Node3D, nome: String, tam: Vector2, cor: Color, pos: Vector3, deitado := false,
		billboard := BaseMaterial3D.BILLBOARD_DISABLED, pulso := 0.0, freq := 2.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = tam
	mi.mesh = q
	var m := material(nome, cor, billboard)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	if deitado:
		mi.rotation_degrees.x = -90
	pai.add_child(mi)
	if pulso > 0.0:
		_pulsa.append([m, cor, freq, randf() * TAU, pulso])
	return mi


func _particulas(nome: String, n: int, vida: float, tam: Vector2, rampa: Array) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.amount = n
	c.lifetime = vida
	c.local_coords = false
	c.randomness = 0.5
	var q := QuadMesh.new()
	q.size = tam
	q.material = material(nome, Color(1, 1, 1), BaseMaterial3D.BILLBOARD_PARTICLES)
	c.mesh = q
	var g := Gradient.new()
	var offs := PackedFloat32Array()
	var cores := PackedColorArray()
	for pt in rampa:
		offs.append(pt[0])
		cores.append(pt[1])
	g.offsets = offs
	g.colors = cores
	c.color_ramp = g
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(c)
	return c


static func _curva(pontos: Array) -> Curve:
	var cv := Curve.new()
	for p in pontos:
		cv.add_point(Vector2(p[0], p[1]))
	return cv


# ---------- A: chamas ----------
func _chamas() -> void:
	var d := degrau
	var t := (d - 1) / 6.0
	var cor: Color = CORES[d]
	var r := 0.75 + 0.55 * t
	_quad(self, "brilho", Vector2.ONE * r * 2.6, cor * 0.45, Vector3(0, 0.03, 0), true, 0, 0.25, 3.0)
	var ch := _particulas("chama", (10 + 7 * d) / (3 if leve else 1), 0.8 + 0.45 * t, Vector2(0.32 + 0.22 * t, 0.8 + 0.7 * t),
		[[0.0, Color(0, 0, 0, 0)], [0.15, _clara(cor, 0.15)], [0.6, cor * 0.6], [1.0, Color(0, 0, 0, 0)]])
	ch.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	ch.emission_ring_axis = Vector3.UP
	ch.emission_ring_radius = r * 0.62
	ch.emission_ring_inner_radius = r * 0.42
	ch.emission_ring_height = 0.05
	ch.direction = Vector3.UP
	ch.spread = 6.0
	ch.gravity = Vector3(0, 0.6 + 0.6 * t, 0)
	ch.initial_velocity_min = 0.35 + 0.4 * t
	ch.initial_velocity_max = 0.7 + 0.7 * t
	ch.scale_amount_min = 0.7
	ch.scale_amount_max = 1.15
	ch.scale_amount_curve = _curva([[0.0, 0.5], [0.3, 1.0], [1.0, 0.35]])
	ch.position.y = 0.25 + 0.2 * t
	if leve:
		return
	if d >= 3:
		var br := _particulas("faisca", 6 + 4 * d, 1.4, Vector2.ONE * 0.13,
			[[0.0, _clara(cor, 0.6)], [0.7, cor], [1.0, Color(0, 0, 0, 0)]])
		br.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		br.emission_ring_axis = Vector3.UP
		br.emission_ring_radius = r * 0.8
		br.emission_ring_inner_radius = r * 0.2
		br.emission_ring_height = 0.1
		br.direction = Vector3.UP
		br.spread = 25.0
		br.initial_velocity_min = 0.8
		br.initial_velocity_max = 1.8 + t
		br.gravity = Vector3.ZERO
		br.damping_min = 0.3
		br.damping_max = 0.6
	if d >= 5:
		var nu := _particulas("chama", 6 + 3 * d, 0.7, Vector2(0.22, 0.7 + 0.4 * t),
			[[0.0, Color(0, 0, 0, 0)], [0.2, _clara(cor, 0.7) * 0.7], [1.0, Color(0, 0, 0, 0)]])
		nu.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		nu.emission_ring_axis = Vector3.UP
		nu.emission_ring_radius = r * 0.95
		nu.emission_ring_inner_radius = r * 0.8
		nu.emission_ring_height = 0.05
		nu.direction = Vector3.UP
		nu.spread = 4.0
		nu.gravity = Vector3(0, 1.2, 0)
		nu.initial_velocity_min = 0.6
		nu.initial_velocity_max = 1.1
		nu.position.y = 0.3
	if d >= 6:
		var piv := Node3D.new()
		add_child(piv)
		_quad(piv, "energia", Vector2.ONE * r * 2.5, cor * 0.8, Vector3(0, 0.05, 0), true, 0, 0.2, 4.0)
		_gira.append([piv, 70.0])
	if d >= 7:
		var piv2 := Node3D.new()
		add_child(piv2)
		_quad(piv2, "energia", Vector2.ONE * r * 1.7, _clara(cor, 0.4) * 0.7, Vector3(0, 0.06, 0), true, 0, 0.25, 5.0)
		_gira.append([piv2, -110.0])


# ---------- B: anel runico ----------
func _runico() -> void:
	var d := degrau
	var t := (d - 1) / 6.0
	var cor: Color = CORES[d]
	var r := 0.8 + 0.8 * t
	var piv := Node3D.new()
	add_child(piv)
	_quad(piv, "runa", Vector2.ONE * r * 2.0, cor * (0.85 + 0.3 * t), Vector3(0, 0.03, 0), true, 0, 0.18, 2.5)
	_gira.append([piv, 18.0 + 14.0 * t])
	if d >= 2:
		_quad(self, "brilho", Vector2.ONE * r * 2.4, cor * 0.3, Vector3(0, 0.02, 0), true, 0, 0.3, 2.0)
	if d >= 3:
		var piv2 := Node3D.new()
		add_child(piv2)
		_quad(piv2, "runa", Vector2.ONE * r * 1.1, _clara(cor, 0.35) * 0.8, Vector3(0, 0.04, 0), true, 0, 0.2, 3.0)
		_gira.append([piv2, -(30.0 + 20.0 * t)])
	var np: int = [0, 0, 0, 2, 3, 4, 6, 8][d]
	var alto := 1.3 + 1.6 * t
	for i in np:
		var a := TAU * i / np
		_quad(piv, "pilar", Vector2(0.28 + 0.12 * t, alto), _clara(cor, 0.1) * 0.8,
			Vector3(cos(a) * r * 0.86, alto * 0.5, sin(a) * r * 0.86), false, BaseMaterial3D.BILLBOARD_FIXED_Y, 0.35, 3.0 + i)
	if d >= 2:
		var fa := _particulas("faisca", 4 + 4 * d, 1.6, Vector2.ONE * 0.12,
			[[0.0, Color(0, 0, 0, 0)], [0.15, _clara(cor, 0.6)], [1.0, Color(0, 0, 0, 0)]])
		fa.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		fa.emission_ring_axis = Vector3.UP
		fa.emission_ring_radius = r * 0.9
		fa.emission_ring_inner_radius = r * 0.5
		fa.emission_ring_height = 0.02
		fa.direction = Vector3.UP
		fa.spread = 5.0
		fa.gravity = Vector3.ZERO
		fa.initial_velocity_min = 0.5
		fa.initial_velocity_max = 1.0 + t
	if d >= 7:
		var piv3 := Node3D.new()
		add_child(piv3)
		_quad(piv3, "runa", Vector2.ONE * 0.9, _clara(cor, 0.3), Vector3(0, 2.25, 0), true, 0, 0.2, 2.0)
		_gira.append([piv3, 60.0])


# ---------- C: orbita de luz ----------
func _orbita() -> void:
	var d := degrau
	var t := (d - 1) / 6.0
	var cor: Color = CORES[d]
	var r := 0.7 + 0.35 * t
	var no: int = [0, 2, 2, 3, 3, 4, 5, 6][d]
	for camada in (2 if d >= 4 else 1):
		var piv := Node3D.new()
		add_child(piv)
		piv.position.y = 1.0 + 0.25 * camada
		piv.rotation_degrees.z = 18.0 if camada == 0 else -28.0
		var giro := Node3D.new()
		piv.add_child(giro)
		_gira.append([giro, (120.0 + 60.0 * t) * (1 if camada == 0 else -1)])
		var n := no if camada == 0 else maxi(no - 2, 2)
		for i in n:
			var a := TAU * i / n
			var p := Vector3(cos(a) * r * (1.0 + 0.15 * camada), 0, sin(a) * r * (1.0 + 0.15 * camada))
			_quad(giro, "brilho", Vector2.ONE * (0.32 + 0.22 * t), _clara(cor, 0.3), p, false,
				BaseMaterial3D.BILLBOARD_ENABLED, 0.25, 6.0 + i)
			var ra := _particulas("faisca", 14 + 2 * d, 0.45 + 0.15 * t, Vector2.ONE * (0.14 + 0.06 * t),
				[[0.0, _clara(cor, 0.4)], [1.0, Color(0, 0, 0, 0)]])
			ra.reparent(giro, false)
			ra.position = p
			ra.spread = 180.0
			ra.initial_velocity_min = 0.0
			ra.initial_velocity_max = 0.1
			ra.gravity = Vector3.ZERO
			ra.scale_amount_curve = _curva([[0.0, 1.0], [1.0, 0.2]])
	if d >= 2:
		var pc := Node3D.new()
		add_child(pc)
		_quad(pc, "energia", Vector2.ONE * (1.4 + 1.0 * t), cor * 0.5, Vector3(0, 0.03, 0), true, 0, 0.25, 3.0)
		_gira.append([pc, -50.0])
	if d >= 3:
		var el := _particulas("faisca", 6 + 3 * d, 0.18, Vector2.ONE * 0.2,
			[[0.0, _clara(cor, 0.7)], [1.0, Color(0, 0, 0, 0)]])
		el.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
		el.emission_sphere_radius = r * 1.2
		el.position.y = 1.0
		el.spread = 180.0
		el.initial_velocity_max = 0.3
		el.gravity = Vector3.ZERO
	if d >= 5:
		var tam := 1.5 + 0.45 * (d - 5)
		# atras das costas: o Boneco olha pra +Z
		_quad(self, "asas", Vector2(tam * 1.25, tam), _clara(cor, 0.2) * (0.55 + 0.1 * (d - 5)),
			Vector3(0, 1.3 + 0.1 * (d - 5), -0.3), false, 0, 0.18, 1.8)
	if d >= 7:
		_quad(self, "coroa", Vector2.ONE * 0.55, _clara(cor, 0.2), Vector3(0, 2.2, 0), false,
			BaseMaterial3D.BILLBOARD_ENABLED, 0.2, 2.5)
