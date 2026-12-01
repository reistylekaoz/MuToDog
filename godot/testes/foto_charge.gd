extends SceneTree
# Quadros da animacao da Charge (skill 269 do Rage Fighter): o boneco do RF parado na acao que o jogo toca
# (jogo.gd _acao_skill) e na acao pedida, 6 quadros em fila, de lado. Precisa de tela (Xvfb :77).
# Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --resolution 600x600 --script res://testes/foto_charge.gd -- <png> [acao]
# Sem acao: a do jogo pra skill 269.


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var saida: String = args[0] if not args.is_empty() else "/tmp/charge.png"
	var raiz := Node3D.new()
	root.add_child(raiz)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.12, 0.14, 0.18)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.62, 0.7)
	raiz.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, -120, 0)
	sol.light_energy = 0.7
	raiz.add_child(sol)
	var b := Boneco.novo("classe_rf")
	raiz.add_child(b)
	b.rotation_degrees.y = 90
	var jogo = load("res://scripts/jogo.gd").new()
	var acao: String = args[1] if args.size() > 1 else jogo._acao_skill(269)
	jogo.free()
	var real := b.resolver(acao)
	print("TESTE charge acao %s (real %s)" % [acao, real])
	var cam := Camera3D.new()
	raiz.add_child(cam)
	cam.fov = 30
	cam.transform = Transform3D(Basis(), Vector3(0, 1.4, -6.0)).looking_at(Vector3(0, 0.9, 0))
	b.anim.play(real)
	var dur := b.anim.current_animation_length
	var tira := Image.create(6 * 300, 420, false, Image.FORMAT_RGBA8)
	for i in 6:
		b.anim.seek(dur * i / 6.0, true)
		b.anim.pause()
		for k in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		tira.blit_rect(img, Rect2i(150, 120, 300, 420), Vector2i(i * 300, 0))
	tira.save_png(saida)
	quit()
