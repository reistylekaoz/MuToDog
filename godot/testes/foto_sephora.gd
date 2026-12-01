extends SceneTree
# Foto da Sephora sozinha (Boneco.nova_sephora) em cada animacao, com luz parecida com a do jogo, pra conferir
# modelo, tamanho (do lado de uma capsula de 1,8 m) e pose. Precisa de tela (Xvfb :77).
# Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --resolution 1280x720 --script res://testes/foto_sephora.gd -- <pasta>


func _init() -> void:
	var pasta: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp"
	var raiz := Node3D.new()
	root.add_child(raiz)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.12, 0.14, 0.18)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.6, 0.7)
	raiz.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 35, 0)
	raiz.add_child(sol)
	var chao := MeshInstance3D.new()
	chao.mesh = PlaneMesh.new()
	chao.mesh.size = Vector2(24, 24)
	raiz.add_child(chao)
	var gente := MeshInstance3D.new()
	gente.mesh = CapsuleMesh.new()
	gente.mesh.height = 1.8
	gente.position = Vector3(2.2, 0.9, 0)
	raiz.add_child(gente)
	var b := Boneco.nova_sephora()
	raiz.add_child(b)
	var cam := Camera3D.new()
	raiz.add_child(cam)
	# de frente: a entidade olha pra -Z (no _init nada esta na arvore ainda, entao sem look_at)
	cam.transform = Transform3D(Basis(), Vector3(0, 6.0, -13.0)).looking_at(Vector3(0, 2.5, 0))
	for n in ["parado", "anda", "ataque", "ataque2", "furia", "morre"]:
		b.tocar(n)
		for i in 40:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/sephora-%s.png" % [pasta, n])
		print("foto ", n, " ", b.anim.current_animation if b.anim else "")
	# andar em 4 momentos (desde 07/11 e a furia sem o quadril avancar): tem que mexer e ficar no lugar
	b.tocar("anda")
	for q in 4:
		for i in 12:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/sephora-anda%d.png" % [pasta, q])
	quit()
