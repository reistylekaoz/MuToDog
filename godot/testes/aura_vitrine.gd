extends SceneTree
# Vitrine da aura por forca (proposta de 14/11/2026): bonecos no chao claro da Lorencia (VisualDream) com a aura
# (scripts/aura.gd) de cada estilo e degrau, e grava os quadros pra virar video (ferramentas/aura/gravar.sh).
# Precisa de tela (Xvfb :77).
# Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --resolution WxH --fixed-fps 20 \
#        --script res://testes/aura_vitrine.gd -- <pasta> <modo> <estilo> [quadros]
#   modo perto: um boneco por degrau 1..7, camera de perto  -> <pasta>/<estilo><d>/0000.png ...
#   modo jogo : 7 bonecos lado a lado (degrau 1 a 7), camera do jogo (26 m, 49 graus) -> <pasta>/<estilo>jogo/...
#   modo fps  : 7 bonecos sem aura e com a aura 7 de cada estilo, sem --fixed-fps; imprime ms por quadro

const AuraS = preload("res://scripts/aura.gd")
const TILE := "res://dados/mundo1/dream/tiles/2.png"
# classe (numero do servidor) e o conjunto vestido de cada boneco (VESTIDOS do Doppelganger, boneco.gd)
const BONECOS := [
	[4, {0: "0,13", 2: "7,1", 3: "8,1", 4: "9,1", 5: "10,1", 6: "11,1"}],          # DK
	[0, {0: "5,9", 1: "6,15", 2: "7,18", 3: "8,18", 4: "9,18", 5: "10,18", 6: "11,18"}],   # DW
	[8, {0: "4,15", 1: "4,17", 2: "7,13", 3: "8,13", 4: "9,13", 5: "10,13", 6: "11,13"}],  # Elf
	[20, {0: "5,18", 2: "7,40", 3: "8,40", 4: "9,40", 5: "10,40", 6: "11,40"}],      # Summoner
	[24, {}],                                                                     # RF
]

var raiz: Node3D
var cam: Camera3D


func _cena() -> void:
	if raiz:
		raiz.free()
	raiz = Node3D.new()
	root.add_child(raiz)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.5, 0.52, 0.5)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.62, 0.64, 0.72)
	env.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	raiz.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, -150, 0)
	sol.light_color = Color(1.0, 0.95, 0.86)
	sol.light_energy = 0.65
	raiz.add_child(sol)
	var chao := MeshInstance3D.new()
	chao.mesh = PlaneMesh.new()
	chao.mesh.size = Vector2(60, 60)
	var mc := StandardMaterial3D.new()
	mc.albedo_texture = load(TILE)
	mc.uv1_scale = Vector3(30, 30, 1)
	mc.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	chao.mesh.material = mc
	raiz.add_child(chao)
	cam = Camera3D.new()
	cam.fov = 35
	cam.far = 200
	raiz.add_child(cam)


func _boneco(i: int, x: float, estilo: String, d: int) -> Boneco:
	var p: Array = BONECOS[i % BONECOS.size()]
	var b := Boneco.da_classe(p[0])
	raiz.add_child(b)
	b.position = Vector3(x, 0, 0)
	b.rotation_degrees.y = 200   # quase de frente pra camera, um pouco de lado (as asas aparecem)
	if not (p[1] as Dictionary).is_empty():
		b.vestir(p[1])
	b.tocar("parado")
	if d > 0:
		var a: Node3D = AuraS.new()
		b.add_child(a)
		a.montar(estilo, d)
	return b


func _gravar(pasta: String, n: int) -> void:
	DirAccess.make_dir_recursive_absolute(pasta)
	for i in 30:   # as particulas enchem
		await process_frame
	for i in n:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%04d.png" % [pasta, i])
		await process_frame


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var pasta: String = a[0]
	var modo: String = a[1]
	var estilo: String = a[2] if a.size() > 2 else "A"
	var n: int = int(a[3]) if a.size() > 3 else 60
	root.add_child(ModelosMU.new())
	await process_frame
	if modo == "perto":
		for d in range(1, 8):
			_cena()
			_boneco(["A", "B", "C"].find(estilo) + d - 1, 0, estilo, d)
			cam.transform = Transform3D(Basis(), Vector3(0, 3.3, 5.6)).looking_at(Vector3(0, 1.0, 0))
			await _gravar("%s/%s%d" % [pasta, estilo, d], n)
			print("GRAVOU %s%d" % [estilo, d])
	elif modo == "jogo":
		_cena()
		for d in range(1, 8):
			_boneco(d - 1, (d - 4) * 2.7, estilo, d)
		var inc := deg_to_rad(49.0)
		cam.transform = Transform3D(Basis(), Vector3(0, 26.0 * sin(inc), 26.0 * cos(inc))).looking_at(Vector3(0, 0.8, 0))
		await _gravar("%s/%sjogo" % [pasta, estilo], n)
		print("GRAVOU %sjogo" % estilo)
	else:
		for e in ["-", "A", "B", "C"]:
			_cena()
			for i in 7:
				_boneco(i, (i - 3) * 2.7, e, 0 if e == "-" else 7)
			var inc := deg_to_rad(49.0)
			cam.transform = Transform3D(Basis(), Vector3(0, 26.0 * sin(inc), 26.0 * cos(inc))).looking_at(Vector3(0, 0.8, 0))
			for i in 40:
				await process_frame
			var t0 := Time.get_ticks_usec()
			for i in 120:
				await process_frame
			print("FPS %s: %.1f ms por quadro" % [e, (Time.get_ticks_usec() - t0) / 120000.0])
	quit()
