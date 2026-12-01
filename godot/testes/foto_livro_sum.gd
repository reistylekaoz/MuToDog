extends SceneTree
# Summoner com o livro na mao esquerda (13/11/2026), equipada como o test1Sum (Raven Stick +15, Book of Lagle +15,
# Lilium; sem a asa, que tapa a mao). "antes" prende o modelo do livro no osso 42 como o cliente fazia ate hoje; "depois" usa o
# Boneco de agora (livro nao desenhado, anel de luz no pulso, como o MuMain). Tres poses: zona segura parada (arma nas
# costas), fora da zona parada e andando. Precisa de tela (Xvfb :77).
# Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --resolution 1280x720 --script res://testes/foto_livro_sum.gd -- antes|depois <png>

const EQUIP := {0: "5,34", 1: "5,23", 2: "7,44", 3: "8,44", 4: "9,44", 5: "10,44", 6: "11,44",
	"niveis": {0: 15, 1: 15}}


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var antes := a.size() > 0 and a[0] == "antes"
	var saida: String = a[1] if a.size() > 1 else "/tmp/livro.png"
	root.add_child(ModelosMU.new())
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
	sol.light_energy = 0.6
	raiz.add_child(sol)
	var poses := [["parado", true], ["parado", false], ["anda", false]]
	var bs: Array[Boneco] = []
	for i in poses.size():
		var b := Boneco.novo("classe_sum")
		b.feminino = true
		raiz.add_child(b)
		b.position = Vector3(-2.2 + i * 2.2, 0, 0)
		b.rotation_degrees.y = 35.0   # mao esquerda virada pra camera
		bs.append(b)
	await process_frame
	await process_frame
	for i in poses.size():
		var b := bs[i]
		var eq := EQUIP.duplicate(true)
		if antes:
			eq.erase(1)
		b.vestir(eq)
		b.tocar(poses[i][0])
	for i in 120:
		await process_frame
	for i in poses.size():
		bs[i].arma_nas_costas(poses[i][1])
		bs[i].tocar(poses[i][0])
	for i in 20:
		await process_frame
	if antes:
		# o jeito antigo: o modelo do livro preso no osso da mao esquerda (ou nas costas), _encaixe sem mudanca
		for b in bs:
			var no: Node3D = await ModelosMU.eu.instanciar("5,23")
			var at := BoneAttachment3D.new()
			b.esqueleto.add_child(at)
			at.bone_name = "osso47" if b._costas else "osso42"
			var enc := Node3D.new()
			enc.transform = Boneco._encaixe("5,23", true, false, b._costas)
			at.add_child(enc)
			enc.add_child(no)
	var cam := Camera3D.new()
	raiz.add_child(cam)
	cam.fov = 30
	cam.transform = Transform3D(Basis(), Vector3(0, 1.8, -9.0)).looking_at(Vector3(0, 1.0, 0))
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(saida)
	var z := img.get_region(Rect2i(200, 150, 880, 400))
	z.resize(1760, 800, Image.INTERPOLATE_LANCZOS)
	z.save_png(saida.get_basename() + "-zoom.png")
	print("foto ", saida)
	quit()
