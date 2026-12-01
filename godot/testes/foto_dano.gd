extends SceneTree
# Foto dos numeros de dano e da barra de vida na cabeca (08/11) sem servidor: 3 monstros de mentira, um com o
# mouse em cima, um que acabou de levar uma rajada de golpes (normal, critico, duplo, combo, miss) e um parado.
# Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --resolution 1600x900 --script res://testes/foto_dano.gd -- <pasta>


func _init() -> void:
	var pasta: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp"
	root.size = Vector2i(1600, 900)
	var raiz := Node3D.new()
	root.add_child(raiz)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.16, 0.2, 0.14)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.6)
	raiz.add_child(env)
	var chao := MeshInstance3D.new()
	chao.mesh = PlaneMesh.new()
	chao.mesh.size = Vector2(40, 40)
	raiz.add_child(chao)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 30, 0)
	raiz.add_child(sol)
	var cam := Camera3D.new()
	raiz.add_child(cam)
	cam.transform = Transform3D(Basis(), Vector3(0, 11, 9)).looking_at(Vector3.ZERO)
	var j: Node = load("res://testes/jogo_falso.gd").new()
	root.add_child(j)
	j.eu = raiz
	j.monstros_vida = {"64": [94, 30000], "65": [84, 400000], "66": [78, 9000]}
	var ms := []
	for i in 3:
		var e := Entidade.new()
		e.id = 100 + i
		e.tipo = "monstro"
		e.nome = ["Witch Queen", "Blue Golem", "Death Rider"][i]
		e.numero = 64 + i
		raiz.add_child(e)
		e.set_process(false)
		e.position = Vector3(-4.5 + 4.5 * i, 0, 0)
		var corpo := MeshInstance3D.new()
		corpo.mesh = CapsuleMesh.new()
		corpo.mesh.height = 1.7
		corpo.position.y = 0.85
		e.add_child(corpo)
		j.entidades[e.id] = e
		ms.append(e)
	var t := TextosMU.new()
	t.jogo = j
	root.add_child(t)
	j.sobre = ms[0]
	ms[0]._destaque = true
	ms[0].dano_visto = 9000
	await process_frame
	# rajada no do meio: 6 golpes em 0,5 s
	var golpes := [[12450, 0], [33120, 3], [8830, 0], [61183, 0x42], [0, 0], [41220, 0x81]]
	for g in golpes:
		ms[1].mostrar_dano(g[0], g[1])
		await create_timer(0.09).timeout
	ms[2].mostrar_dano(2100, 0)
	await create_timer(0.12).timeout
	await _foto(pasta, "dano")
	await create_timer(0.5).timeout
	await _foto(pasta, "dano2")
	quit()


func _foto(pasta: String, nome: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [pasta, nome])
	print("foto ", nome)
