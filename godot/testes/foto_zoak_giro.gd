extends SceneTree
# Zoak virado pra baixo-esquerda e baixo-direita da tela (jogo._zoak_virar, 12/11) com a camera do jogo (giro 45,
# inclinacao 45), pra conferir o sentido (ZOAK_ANIM=conversa pra outra animacao). Precisa de tela (Xvfb :77).
# Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --resolution 1280x720 --script res://testes/foto_zoak_giro.gd -- <png>


func _init() -> void:
	var saida: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp/zoak.png"
	var raiz := Node3D.new()
	root.add_child(raiz)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_color = Color(0.12, 0.14, 0.18)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	raiz.add_child(env)
	var chao := MeshInstance3D.new()
	chao.mesh = PlaneMesh.new()
	chao.mesh.size = Vector2(20, 20)
	raiz.add_child(chao)
	var cam := Camera3D.new()
	raiz.add_child(cam)
	var giro := 45.0
	var dir := Vector3(0, 0, 1).rotated(Vector3.RIGHT, -deg_to_rad(45.0)).rotated(Vector3.UP, deg_to_rad(giro))
	# no _init nada esta na arvore ainda: sem look_at nem global_basis
	cam.transform = Transform3D(Basis(), dir * 9.0 + Vector3(0, 1, 0)).looking_at(Vector3(0, 1, 0))
	cam.fov = 40
	var direita := Vector2(cam.transform.basis.x.x, cam.transform.basis.x.z).normalized()
	var baixo := Vector2(cam.transform.basis.z.x, cam.transform.basis.z.z).normalized()
	var tela_dir := Vector3(direita.x, 0, direita.y)
	var zoaks := []
	for lado in [-1.0, 1.0]:
		var e := Node3D.new()
		raiz.add_child(e)
		e.position = tela_dir * 1.6 * lado
		var b := Boneco.novo_zoak()
		e.add_child(b)
		b.tocar(OS.get_environment("ZOAK_ANIM") if OS.get_environment("ZOAK_ANIM") != "" else "parado")
		zoaks.append([b, lado, rad_to_deg(atan2(-(baixo + direita * lado).x, -(baixo + direita * lado).y))])
		var f: Vector2 = baixo + direita * lado
		e.rotation.y = atan2(-f.x, -f.y)
		# seta no chao pra onde ele deveria olhar
		var seta := MeshInstance3D.new()
		seta.mesh = BoxMesh.new()
		seta.mesh.size = Vector3(0.08, 0.02, 1.2)
		e.add_child(seta)
		seta.position = Vector3(0, 0.02, -0.9)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1, 0.2, 0.2)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		seta.material_override = mat
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(saida)
	# frente medida pelos ossos (ombros e cabeca) contra a seta: a diferenca tem que ficar perto de 0
	for z in zoaks:
		var sk: Skeleton3D = z[0].esqueleto
		var p := func(n: String) -> Vector3:
			return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(n)).origin
		var f := Vector3.UP.cross(p.call("RightShoulder") - p.call("LeftShoulder"))
		var hf: Vector3 = sk.global_transform.basis * sk.get_bone_global_pose(sk.find_bone("Head")).basis * Vector3(0, 0, 1)
		print("lado %+d: seta %.0f, ombros %+.0f, cabeca %+.0f (graus de diferenca)" % [z[1], z[2],
			wrapf(rad_to_deg(atan2(-f.x, -f.z)) - z[2], -180, 180), wrapf(rad_to_deg(atan2(-hf.x, -hf.z)) - z[2], -180, 180)])
	quit()
