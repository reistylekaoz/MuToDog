extends SceneTree
# Foto da capa (16/11, Cape of Overrule do RF com as fitas duras): boneco parado e girado, camera do jogo e de costas.
# Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --resolution 900x700 --script res://testes/foto_capa.gd -- \
#        <saida.png> [classe_rf] [12,50] [giro]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var saida: String = a[0] if a.size() > 0 else "/tmp/capa.png"
	var b := Boneco.novo(a[1] if a.size() > 1 else "classe_rf")
	root.add_child(ModelosMU.new())
	root.add_child(b)
	b.rotation_degrees.y = float(a[3]) if a.size() > 3 else 30.0
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-50, 30, 0)
	root.add_child(luz)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color(0.35, 0.35, 0.38)
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color(0.7, 0.7, 0.7)
	root.add_child(amb)
	var cam := Camera3D.new()
	root.add_child(cam)
	b.tocar("parado")
	await process_frame
	b.vestir({7: a[2] if a.size() > 2 else "12,50"})
	for i in 240:
		await process_frame
	# de cima e de lado, no angulo do jogo (49 graus), e de costas
	var imgs := []
	for p in [Vector3(2.2, 2.6, 2.2), Vector3(0.0, 1.6, 3.2)]:
		cam.look_at_from_position(p, Vector3(0, 1.0, 0))
		for i in 3:
			await process_frame
		imgs.append(root.get_viewport().get_texture().get_image())
	var w: int = imgs[0].get_width()
	var h: int = imgs[0].get_height()
	var final := Image.create(w * 2, h, false, imgs[0].get_format())
	final.blit_rect(imgs[0], Rect2i(0, 0, w, h), Vector2i(0, 0))
	final.blit_rect(imgs[1], Rect2i(0, 0, w, h), Vector2i(w, 0))
	final.save_png(saida)
	print("TESTE foto ", saida)
	quit()
