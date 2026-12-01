extends SceneTree
# Foto rapida dos icones dos modelos do Meshy (joias da casa e Dragon Spirit) com a mesma luz do scripts/icones.gd,
# sem refazer o atlas inteiro (9 min). Precisa de tela (Xvfb :77).
# Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --script res://testes/icones_casa.gd -- <saida.png>

const MODELOS := ["cintilante", "sorte", "habilidade", "excelente", "corrompida"]


func _initialize() -> void:
	var saida: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp/icones_casa.png"
	var Icones = load("res://scripts/icones.gd")
	var vp := SubViewport.new()
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.size = Vector2i(160, 160)
	root.add_child(vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	Icones._luz(vp)
	await process_frame
	var atlas := Image.create(160 * MODELOS.size(), 160, false, Image.FORMAT_RGBA8)
	atlas.fill(Color(0.08, 0.08, 0.1))
	for i in MODELOS.size():
		var no: Node3D = load("res://dados/itens/%s.glb" % MODELOS[i]).instantiate()
		vp.add_child(no)
		Icones._menos_metal(no)
		var caixa := AABB()
		var primeira := true
		for m: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
			var a := m.global_transform * m.get_aabb()
			caixa = a if primeira else caixa.merge(a)
			primeira = false
		cam.position = Vector3(caixa.get_center().x, caixa.get_center().y, caixa.end.z + 1000.0)
		cam.far = caixa.size.z + 3000.0
		cam.size = maxf(caixa.size.x, caixa.size.y) * 1.08
		for f in 3:
			await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		atlas.blend_rect(img, Rect2i(0, 0, 160, 160), Vector2i(160 * i, 0))
		no.free()
	atlas.save_png(saida)
	print("foto ok ", saida)
	quit()
