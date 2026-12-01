extends SceneTree
# Foto dos golpes especiais da Sephora (GolpeBoss) sem servidor: cada tipo no meio do aviso e logo depois do
# impacto, com a Sephora no meio e 3 capsulas de 1,8 m fazendo de jogador. Precisa de tela (Xvfb :77).
# Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --resolution 1280x720 --script res://testes/foto_golpe.gd -- <pasta>
# Tiles: a Sephora no (100,100); o mundo de mentira nao tem relevo (GolpeBoss cai no chao 0).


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
	var c := Vector3(100.5, 0, -100.5)
	var chao := MeshInstance3D.new()
	chao.mesh = PlaneMesh.new()
	chao.mesh.size = Vector2(40, 40)
	chao.position = c
	raiz.add_child(chao)
	for p in [Vector2(104, 102), Vector2(96, 103), Vector2(101, 95)]:
		var gente := MeshInstance3D.new()
		gente.mesh = CapsuleMesh.new()
		gente.mesh.height = 1.8
		gente.position = Vector3(p.x + 0.5, 0.9, -(p.y + 0.5))
		raiz.add_child(gente)
	var b := Boneco.nova_sephora()
	b.position = c
	raiz.add_child(b)
	var cam := Camera3D.new()
	raiz.add_child(cam)
	cam.transform = Transform3D(Basis(), c + Vector3(0, 17, -19)).looking_at(c)
	var golpes := {
		1: [3.0, [[104, 102, 0, 3, false], [96, 103, 0, 3, false], [101, 95, 0, 3, false]]],
		2: [3.5, [[100, 100, 3, 9, false]]],
		3: [4.0, [[100, 100, 0, 10, false], [106, 103, 0, 2, true], [95, 97, 0, 2, true]]],
	}
	for tipo: int in golpes:
		var g := GolpeBoss.aviso(raiz, raiz, b, 900, tipo, golpes[tipo][0], golpes[tipo][1])
		await _espera(golpes[tipo][0] * 0.6)
		await _foto(pasta, "golpe%d-aviso" % tipo)
		await _espera(golpes[tipo][0] * 0.4 - 0.15)
		if tipo == 1:
			await _foto(pasta, "golpe1-meteoro")   # o meteoro sai do ceu 0,35 s antes
		await _espera(0.2)
		GolpeBoss.impacto(raiz, 900)
		await _espera(0.25)
		await _foto(pasta, "golpe%d-impacto" % tipo)
		await _espera(3.5)
		print("golpe ", tipo, " ok ", is_instance_valid(g))
	quit()


func _espera(s: float) -> void:
	await create_timer(s).timeout


func _foto(pasta: String, nome: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [pasta, nome])
	print("foto ", nome)
