extends SceneTree
# Goblins (910) e Zoak (905), modelos do Meshy, do lado de monstro e NPC do MU (Goblin 26, Elite Goblin 33, Baz 240,
# Marlon 229), com a luz de foto da Sephora, pra comparar textura e acabamento. Precisa de tela (Xvfb :77).
# Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --resolution 1280x720 --script res://testes/foto_meshy.gd -- <png>


func _init() -> void:
	var saida: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp/meshy.png"
	var raiz := Node3D.new()
	root.add_child(raiz)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.12, 0.14, 0.18)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.58, 0.6, 0.68)
	env.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	raiz.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, -150, 0)
	sol.light_color = Color(1.0, 0.95, 0.86)
	sol.light_energy = 0.6
	raiz.add_child(sol)
	var lista := [Boneco.novo("monster20", 0.8), Boneco.novo_goblin(910), Boneco.novo("monster20_chefe", 1.2),
		Boneco.novo_goblin(912), Boneco.novo("baz"), Boneco.novo_zoak(), Boneco.novo("marlon")]
	var x := -6.0
	for b in lista:
		if b:
			raiz.add_child(b)
			b.position = Vector3(x, 0, 0)
			b.tocar("parado")
		x += 2.0
	var cam := Camera3D.new()
	raiz.add_child(cam)
	cam.fov = 26
	cam.transform = Transform3D(Basis(), Vector3(0, 2.2, -14.0)).looking_at(Vector3(0, 0.95, 0))
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(saida)
	quit()
