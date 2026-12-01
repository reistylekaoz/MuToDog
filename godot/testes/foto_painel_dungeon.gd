extends SceneTree
# Foto da HUD da Dungeon das 3 etapas (15/11): o painel do canto inferior direito nos 3 estados (esperando com o botao
# Iniciar do lider, esperando como membro, jogando com os monstros vivos, fim), a barra do boss sem disputa e o
# minimapa (Tab) do Deep Dungeon com os monstros da instancia (C2 FA 22). Tema 3 como o jogo.
# Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --resolution 1280x720 --script res://testes/foto_painel_dungeon.gd -- <pasta>


func _init() -> void:
	var pasta: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp"
	root.size = Vector2i(1280, 720)
	HudMu.estilo = "dream"
	HudMu.tema = 3
	TemaJoia.paleta(true)
	TemaJoia.paleta_tema(3)
	JanelaMU.paleta(true)
	var t := Theme.new()
	t.default_font_size = 17
	JanelaMU.tema_mu(t)
	t.default_font = HudMu.fonte_tema(2)
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.theme = t
	var fundo := ColorRect.new()
	fundo.color = Color(0.16, 0.15, 0.13)
	fundo.size = Vector2(1280, 720)
	root.add_child(fundo)
	root.add_child(raiz)
	var mm := Minimapa.new()
	raiz.add_child(mm)
	var b := BarraBoss.new()
	raiz.add_child(b)
	var p := PainelDungeon.new()
	p.minimapa = mm
	raiz.add_child(p)
	for i in 3:
		await process_frame
	var estados := [
		["espera-lider", {"estado": 0, "segundos": 97, "vivos": 0, "etapa": 0, "mortos": 0, "chefes": 0, "lider": true}],
		["espera-membro", {"estado": 0, "segundos": 41, "vivos": 0, "etapa": 0, "mortos": 0, "chefes": 0, "lider": false}],
		["jogando", {"estado": 1, "segundos": 0, "vivos": 73, "etapa": 2, "mortos": 1, "chefes": 3, "lider": true}],
		["fim", {"estado": 2, "segundos": 0, "vivos": 0, "etapa": 3, "mortos": 4, "chefes": 4, "lider": true}],
	]
	for e in estados:
		p.atualizar(e[1])
		if e[0] == "jogando":
			b.atualizar({"id": 7, "numero": 914, "vida": 13400000, "vida_max": 20000000, "dano_lider": 0, "meu_dano": 0,
				"posicao": 0, "quantos": 2, "lider": ""})
			b._rastro = b.fracao()
		for i in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/dungeon-%s.png" % [pasta, e[0]])
	# minimapa: hordas pelo braco, 2 subchefes e o boss no fim
	var pts := []
	for i in 40:
		pts.append([100 - (i % 8), 125 + (i / 8), 0])
	for i in 30:
		pts.append([72 + (i % 6), 134 + (i / 6), 0])
	pts.append([98, 126, 1])
	pts.append([101, 128, 1])
	pts.append([40, 150, 2])
	mm.dungeon = pts
	mm.alternar(1)
	p.atualizar(estados[2][1])
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/dungeon-minimapa.png" % pasta)
	print("TESTE fotos em ", pasta)
	quit()
