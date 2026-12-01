extends SceneTree
# Foto da HUD dream sem servidor, em cima de uma print do jogo, com zoom no pe (08/11, pra comparar a arte de
# 06/11 com a de 08/11). Precisa de tela (Xvfb :77).
# Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --resolution 1600x900 --script res://testes/foto_hud.gd -- <pasta> [dream|dream1] [fundo.png] [opcao]
# opcao: abre tambem a janela Option (a caixa "New HUD art").


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var pasta: String = a[0] if a.size() > 0 else "/tmp"
	HudMu.arte_dream = a[1] if a.size() > 1 else "dream"
	root.size = Vector2i(1600, 900)
	var fundo := TextureRect.new()
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	if a.size() > 2:
		fundo.texture = ImageTexture.create_from_image(Image.load_from_file(a[2]))
	root.add_child(fundo)
	var h := HudMu.new()
	root.add_child(h)
	await process_frame
	h.vida = 622; h.vida_max = 1000; h.mana = 1211; h.mana_max = 1500
	h.sd = 2432; h.sd_max = 3000; h.ag = 166; h.ag_max = 400
	h.exp_atual = 30; h.exp_antes = 0; h.exp_prox = 100
	h.skills = [41, 42, 43]
	h.atalhos = [41, 42, -1, -1, -1, 43, -1, -1, -1, -1]
	h.skill_atual = 41
	if a.size() > 3 and a[3] == "opcao":
		var m := MenuSistema.new()
		root.add_child(m)
		await process_frame
		m.alternar(2.0)
		m.pagina = "opcao"
		m._ajustar()
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("%s/hud-%s.png" % [pasta, HudMu.arte_dream])
	var pe := img.get_region(Rect2i(300, 900 - 200, 1000, 200))
	pe.resize(2000, 400, Image.INTERPOLATE_NEAREST)
	pe.save_png("%s/hud-%s-pe.png" % [pasta, HudMu.arte_dream])
	print("foto ok")
	quit()
