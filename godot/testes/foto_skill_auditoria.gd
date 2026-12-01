extends SceneTree
# Fotos da auditoria de skills (14/11/2026): o boneco da classe na acao que o jogo toca pra skill (6 quadros em
# fila, de lado) e, embaixo, o efeito do EfeitoSkill.criar em 3 momentos (0,25 s, 0,6 s e 1 s) (quem na esquerda, alvo na direita).
# Precisa de tela (Xvfb :77).
# Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --resolution 600x600 --script res://testes/foto_skill_auditoria.gd -- <png> <classe> <skill> [tempos ms, padrao 250,600,1000] [boneco] [fenrir]
# 'boneco' (14/11): quem solta e uma Entidade com o boneco da classe tocando a acao, pros efeitos que saem dos ossos (RF)


func _cena(raiz: Node3D) -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.12, 0.14, 0.18)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.62, 0.7)
	raiz.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, -120, 0)
	sol.light_energy = 0.7
	raiz.add_child(sol)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(20, 20)
	chao.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.24, 0.2)
	chao.material_override = mat
	raiz.add_child(chao)


func _quadro(tira: Image, x: int, y: int, rec: Rect2i) -> void:
	for k in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	tira.blit_rect(img, rec, Vector2i(x, y))


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var saida: String = args[0]
	var classe: String = args[1]
	var n := int(args[2])
	var raiz := Node3D.new()
	root.add_child(raiz)
	_cena(raiz)
	var b := Boneco.novo(classe)
	b.feminino = classe in ["classe_elf", "classe_sum"]
	raiz.add_child(b)
	b.rotation_degrees.y = 90
	var jogo = load("res://scripts/jogo.gd").new()
	var acao: String = jogo._acao_skill(n)
	jogo.free()
	if args.size() > 5 and args[5] == "fenrir":   # 16/11: montada no Fenrir (a Summoner troca pela acao montada)
		root.add_child(ModelosMU.new())
		current_scene = raiz   # o EfeitoMontaria (raios do Fenrir) pendura na cena atual
		await process_frame
		b.vestir({8: "13,37"})
		for i in 600:
			if b.montado():
				break
			await process_frame
		print("TESTE montada %s" % b.montado())
	var real := b.resolver(acao)
	print("TESTE %s skill %d acao %s (real %s)" % [classe, n, acao, real])
	var cam := Camera3D.new()
	raiz.add_child(cam)
	cam.fov = 30
	cam.transform = Transform3D(Basis(), Vector3(0, 1.4, -6.0)).looking_at(Vector3(0, 0.9, 0))
	if b.montado():
		cam.transform = Transform3D(Basis(), Vector3(0, 1.8, -10.5)).looking_at(Vector3(0, 1.2, 0))
	var tira := Image.create(6 * 300, 420 + 600, false, Image.FORMAT_RGBA8)
	b.anim.play(real)
	var dur := b.anim.current_animation_length
	for i in 6:
		b.anim.seek(dur * i / 6.0, true)
		b.anim.pause()
		await _quadro(tira, i * 300, 0, Rect2i(150, 120, 300, 420))
	# efeito: quem e alvo como Node3D (sem Entidade), camera mais longe
	var tempos: Array = [250, 600, 1000]
	if args.size() > 3 and args[3] != "":
		tempos = Array(args[3].split(",")).map(func(x): return int(x))
	var com_boneco := args.size() > 4 and args[4] == "boneco"
	var quem: Node3D
	if com_boneco:
		var ent := Entidade.new()
		raiz.add_child(ent)
		ent.position = Vector3(1.5, 0, 0)
		b.reparent(ent, false)
		b.position = Vector3.ZERO
		b.rotation_degrees.y = 180   # olhando pro alvo (x negativo; o boneco nasce olhando pra +x)
		ent.boneco = b
		b.anim.play(real)
		quem = ent
	else:
		b.visible = false
		quem = Node3D.new()
		raiz.add_child(quem)
		quem.position = Vector3(1.5, 0, 0)
	var alvo := Node3D.new()
	raiz.add_child(alvo)
	alvo.position = Vector3(-1.5, 0, 0)
	cam.transform = Transform3D(Basis(), Vector3(0, 4.5, -9.0)).looking_at(Vector3(0, 0.8, 0))
	EfeitoSkill.criar(raiz, n, quem, alvo)
	if n == 263:   # 15/11: os golpes do Dark Side chegam com os alvos (C1 4B); aqui logo depois do lancamento
		EfeitoSkill.dark_side_alvos(raiz, quem, [alvo])
	if n == 264:   # 17/11: o vulcao de cada alvo do Dragon Roar vem do golpe em cada um
		EfeitoSkill.dragon_roar_alvo(raiz, alvo, 1)
	if n == 215:   # 16/11: a corrente da Chain Lightning chega com os alvos (C1 BF 0A)
		EfeitoSkill.corrente(raiz, quem, [alvo])
	var t0 := Time.get_ticks_msec()
	for i in 3:
		var quando: int = tempos[i]
		while Time.get_ticks_msec() - t0 < quando:
			await process_frame
		await _quadro(tira, i * 600, 420, Rect2i(0, 0, 600, 600))
	tira.save_png(saida)
	quit()
