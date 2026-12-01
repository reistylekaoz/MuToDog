extends SceneTree
# Foto dos monstros de Elveland (418 a 425) pelo Boneco.do_npc, um do lado do outro, com o numero embaixo,
# pra conferir o modelo de cada um (13/11: 419/420/421 estavam trocados). Precisa de tela (Xvfb :77).
# Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --resolution 1600x600 --script res://testes/foto_elveland.gd -- <png> [numeros...]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var saida: String = args[0] if not args.is_empty() else "/tmp/elveland.png"
	var nums: Array = []
	for i in range(1, args.size()):
		nums.append(int(args[i]))
	if nums.is_empty():
		nums = [418, 419, 420, 421, 422, 423, 424, 425]
	var raiz := Node3D.new()
	root.add_child(raiz)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.12, 0.14, 0.18)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.62, 0.7)
	env.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	raiz.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, -150, 0)
	sol.light_color = Color(1.0, 0.95, 0.86)
	sol.light_energy = 0.6
	raiz.add_child(sol)
	var passo := 2.4
	var x := (nums.size() - 1) * passo / 2.0
	for n in nums:
		var b := Boneco.do_npc(n)
		if b:
			raiz.add_child(b)
			b.position = Vector3(x, 0, 0)
			b.tocar("parado")
		var l := Label3D.new()
		l.text = str(n)
		l.font_size = 64
		l.pixel_size = 0.006
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position = Vector3(x, -0.35, 0)
		raiz.add_child(l)
		x -= passo
	var cam := Camera3D.new()
	raiz.add_child(cam)
	cam.fov = 30
	cam.transform = Transform3D(Basis(), Vector3(0, 2.6, -nums.size() * 2.3 - 2.0)).looking_at(Vector3(0, 0.9, 0))
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(saida)
	quit()
