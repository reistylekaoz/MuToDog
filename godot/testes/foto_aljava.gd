extends SceneTree
# Aljava T5 (4,30, 14/11) no jogo: Elf com a aljava de costas, de lado e de 3/4, e uma com as Arrows (4,15) pra
# comparar tamanho. Fotos <saida>_{arrows_costas,costas,lado,tres_quartos}.png. Precisa de tela (Xvfb :77).
# Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --resolution 1280x720 --script res://testes/foto_aljava.gd -- /tmp/aljava


func _init() -> void:
	var saida: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp/aljava"
	root.add_child(ModelosMU.new())
	var raiz := Node3D.new()
	root.add_child(raiz)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.1, 0.11, 0.14)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.58, 0.6, 0.68)
	env.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	raiz.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, -150, 0)
	sol.light_color = Color(1.0, 0.95, 0.86)
	sol.light_energy = 0.7
	raiz.add_child(sol)
	# uma Elf por foto, perto: Arrows de costas pra comparar, aljava de costas, de lado e de 3/4
	var b := Boneco.novo("classe_elf")
	raiz.add_child(b)
	b.tocar("parado")
	var cam := Camera3D.new()
	raiz.add_child(cam)
	cam.fov = 12
	cam.transform = Transform3D(Basis(), Vector3(0, 1.8, -6.5)).looking_at(Vector3(0, 1.35, 0))
	for k in ["4,15", "4,30"]:   # baixa os dois modelos antes das fotos
		b.vestir({0: k})
		for i in 20:
			await process_frame
	for e in [["4,15", 180.0, "arrows_costas"], ["4,30", 180.0, "costas"], ["4,30", 90.0, "lado"], ["4,30", 135.0, "tres_quartos"]]:
		b.vestir({0: e[0]})
		b.rotation_degrees.y = e[1]
		for i in 40:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(saida + "_" + e[2] + ".png")
	quit()
