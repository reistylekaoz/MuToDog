extends SceneTree
# Subchefes e bosses da Dungeon das 3 etapas (15/11, Boneco.DG) ao lado do monstro original do Deep Dungeon em que a arte
# se inspirou, com a luz de foto da Sephora: uma foto por modelo (<pasta>/<id>.png, original a esquerda, o novo a direita,
# tocando "parado"). Precisa de tela (Xvfb :77).
# Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --resolution 800x600 --script res://testes/foto_dungeon_modelos.gd -- <pasta>

const PARES := {913: 240, 914: 17, 915: 11, 916: 12, 917: 13, 918: 5, 919: 15, 920: 9, 921: 8, 922: 10, 923: 18}


func _init() -> void:
	var pasta: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp"
	root.size = Vector2i(1200, 900)   # rodada 3: fotos maiores e close do novo (<id>_close.png)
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
	var cam := Camera3D.new()
	raiz.add_child(cam)
	cam.fov = 30
	var so := OS.get_environment("SO")
	for n in PARES:
		if so != "" and str(n) != so:
			continue
		var orig := Boneco.do_npc(PARES[n])
		var novo := Boneco.do_npc(n)
		var alto := 2.0
		var x := -1.4
		# a camera olha de -Z: o primeiro da lista sai a direita; o original fica a esquerda
		for b in [novo, orig]:
			if b == null:
				print("TESTE sem modelo ", n)
				continue
			raiz.add_child(b)
			b.position = Vector3(x, 0, 0)
			b.tocar("parado")
			alto = maxf(alto, b.altura)
			x += 1.4 + alto * 0.55
		var meio := (x - 1.4 - alto * 0.55 + -1.4) / 2.0
		var dist := alto * 2.6 + 2.0
		cam.transform = Transform3D(Basis(), Vector3(meio, alto * 0.75, -dist)).looking_at(Vector3(meio, alto * 0.45, 0))
		for i in 25:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%d.png" % [pasta, n])
		print("TESTE foto %d (altura %.1f)" % [n, alto])
		if novo:
			var h: float = novo.altura
			cam.transform = Transform3D(Basis(), Vector3(-1.4 + h * 0.35, h * 0.8, -(h * 1.9 + 1.2))).looking_at(Vector3(-1.4, h * 0.5, 0))
			if orig:
				orig.visible = false
			for i in 10:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%d_close.png" % [pasta, n])
		for b in [orig, novo]:
			if b:
				b.queue_free()
		await process_frame
	quit()
