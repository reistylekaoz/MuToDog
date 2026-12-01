extends SceneTree
# Foto da barra do boss (BarraBoss) com vidas de mentira: 10X cheia, 10X pela metade, 7X, 2X, a ultima e eu na lideranca.
# Precisa de tela (Xvfb :77). Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --resolution 1280x720
#   --script res://testes/foto_barra_boss.gd -- <pasta>   (sai <pasta>/barra-<vida>.png)


func _init() -> void:
	var pasta: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp"
	var fundo := ColorRect.new()
	fundo.color = Color(0.1, 0.12, 0.16)
	fundo.size = Vector2(1280, 720)
	root.add_child(fundo)
	var b := BarraBoss.new()
	root.add_child(b)
	var vmax := 150000000
	for i in 3:
		await process_frame
	for v in [150000000, 142500000, 97000000, 22000000, 6000000]:
		b.atualizar({"id": 1, "numero": 900, "vida": v, "vida_max": vmax, "dano_lider": vmax - v, "meu_dano": 1234567,
			"posicao": 1 if v == 6000000 else 2, "quantos": 3, "lider": "test400Dl"})
		b._rastro = b.fracao()
		for i in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().get_region(Rect2i(300, 0, 680, 150)).save_png("%s/barra-%d.png" % [pasta, v])
	quit()
