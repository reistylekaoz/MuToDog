extends SceneTree
# Contorno do mouse em cima (13/11): NPC verde, monstro e jogador vermelho, antes e depois, com a camera
# do jogo (de cima, uns 40 graus). Precisa de tela (Xvfb :77).
# Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --resolution 1280x720 --script res://testes/foto_contorno.gd -- <pasta> [dist]

var saida := "/tmp"
var dist := 11.0


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	if a.size() > 1:
		dist = float(a[1])
	var raiz := Node3D.new()
	root.add_child(raiz)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.45, 0.47, 0.4)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.58, 0.6, 0.68)
	env.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	raiz.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, -150, 0)
	sol.light_color = Color(1.0, 0.95, 0.86)
	sol.light_energy = 0.6
	raiz.add_child(sol)
	var chao := MeshInstance3D.new()
	chao.mesh = PlaneMesh.new()
	chao.mesh.size = Vector2(40, 40)
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color(0.62, 0.58, 0.45)
	chao.mesh.material = mc
	raiz.add_child(chao)
	var npc := Boneco.novo("harold")
	var npc2 := Boneco.novo("baz")
	var mob := Boneco.novo("monster01")
	var mob2 := Boneco.novo("esqueleto1")
	var jog := Boneco.da_classe(0)
	var lista := [[npc, "npc"], [npc2, "npc"], [mob, "monstro"], [mob2, "monstro"], [jog, "jogador"]]
	var x := -4.0
	for p in lista:
		var b: Boneco = p[0]
		if b:
			raiz.add_child(b)
			b.position = Vector3(x, 0, 0)
			b.tocar("parado")
		x += 2.0
	var cam := Camera3D.new()
	raiz.add_child(cam)
	cam.fov = 30
	cam.transform = Transform3D(Basis(), Vector3(0, dist * 0.65, -dist * 0.76)).looking_at(Vector3(0, 0.9, 0))
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(saida + "/antes.png")
	var t0 := Time.get_ticks_usec()
	for p in lista:
		if p[0]:
			Contorno.aplicar(p[0], Contorno.cor_de(p[1]), p[0].altura)
	print("aplicar 5 bonecos: %d us" % (Time.get_ticks_usec() - t0))
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(saida + "/depois.png")
	quit()
