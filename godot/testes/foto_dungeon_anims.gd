extends SceneTree
# Dungeon das 3 etapas (16/11): quadros das acoes da Rainha Larva, Matriarca Aranha e Cao Infernal Alfa com o
# esqueleto e as acoes do original do MU (ferramentas/dungeon_bosses/transferir_anim.py). Uma foto por monstro
# (<pasta>/anim_<id>.png): original em cima, novo embaixo; colunas parado, anda, ataque e morre (no meio da acao).
# Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --resolution 1600x700 --script res://testes/foto_dungeon_anims.gd -- <pasta>
const PARES := {916: 12, 917: 13, 918: 60}   # 918: Bloody Wolf (quatro patas)
const ACOES := ["parado", "anda", "ataque", "morre"]


func _init() -> void:
	var pasta: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp"
	root.size = Vector2i(1600, 700)
	var raiz := Node3D.new()
	root.add_child(raiz)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.12, 0.14, 0.18)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.58, 0.6, 0.68)
	raiz.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, -150, 0)
	sol.light_energy = 0.6
	raiz.add_child(sol)
	var cam := Camera3D.new()
	raiz.add_child(cam)
	cam.fov = 30
	for n in PARES:
		var bs: Array = []
		var alto := 1.0
		for linha in 2:
			for c in ACOES.size():
				var b := Boneco.do_npc(PARES[n] if linha == 0 else n)
				raiz.add_child(b)
				alto = maxf(alto, b.altura)
				bs.append([b, c, linha])
		var passo := alto * 1.5
		for e in bs:
			var b: Boneco = e[0]
			b.position = Vector3(-(e[1] - 1.5) * passo, (1 - e[2]) * alto * 1.25, 0)
			b.rotation_degrees.y = 35
			b.tocar(ACOES[e[1]])
		for i in 3:
			await process_frame
		for e in bs:
			var b: Boneco = e[0]
			if b.anim and b.anim.current_animation != "":
				b.anim.seek(b.anim.current_animation_length * 0.5, true)
				b.anim.pause()
		var meio := Vector3(0, alto * 1.1, 0)
		cam.transform = Transform3D(Basis(), meio + Vector3(0, alto * 0.6, -(passo * 4.2))).looking_at(meio)
		for i in 10:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/anim_%d.png" % [pasta, n])
		print("TESTE quadros %d" % n)
		for e in bs:
			e[0].queue_free()
		await process_frame
	quit()
