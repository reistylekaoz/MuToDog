extends SceneTree
# Foto da barra do topo pra 3 bosses grandes da rodada 30 (Red Dragon, Selupan e Kundun), cada um num estado de vida.
# Precisa de tela (Xvfb :77). Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --resolution 1280x260
#   --script res://testes/foto_rodada30_bosses.gd -- <pasta>   (sai <pasta>/barra-<boss>.png)

var saida := "/tmp"


func _init() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		saida = OS.get_cmdline_user_args()[0]
	var nomes := {}
	if FileAccess.file_exists("res://dados/monstros.json"):
		nomes = JSON.parse_string(FileAccess.get_file_as_string("res://dados/monstros.json"))

	var fundo := ColorRect.new()
	fundo.color = Color(0.09, 0.1, 0.14)
	fundo.size = Vector2(1280, 260)
	root.add_child(fundo)
	var b := BarraBoss.new()
	b.nomes_monstros = nomes
	root.add_child(b)
	for i in 3:
		await process_frame

	# numero, nome do arquivo, vida_max, vida (estado), lider
	var bosses := [
		[44, "reddragon", 15000, 9700, "test400Dk"],
		[459, "selupan", 4800000, 2400000, "testgmDk"],
		[275, "kundun", 140000, 42000, "test300Dl"],
	]
	for bo in bosses:
		b.atualizar({"id": bo[0], "numero": bo[0], "vida": bo[3], "vida_max": bo[2],
			"dano_lider": bo[2] - bo[3], "meu_dano": int((bo[2] - bo[3]) * 0.4),
			"posicao": 2, "quantos": 4, "lider": bo[4]})
		b._rastro = b.fracao()
		for i in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().get_region(Rect2i(300, 0, 680, 150)).save_png("%s/barra-%s.png" % [saida, bo[1]])
		print("FOTO barra-%s.png" % bo[1])
	quit()
