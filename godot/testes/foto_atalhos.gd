extends SceneTree
# Foto da grade do F10 (JanelaAtalhos) com o mouse em cima de um item. Precisa de tela (Xvfb):
# DISPLAY=:77 $G --rendering-driver opengl3 --path . --script res://testes/foto_atalhos.gd -- <saida.png> [item]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	root.size = Vector2i(1280, 720)
	var fundo := ColorRect.new()
	fundo.color = Color8(30, 34, 40)
	fundo.size = Vector2(1280, 720)
	root.add_child(fundo)
	var j := JanelaAtalhos.new()
	root.add_child(j)
	j.abrir()
	if args.size() > 1:
		j._sob = int(args[1])
	for i in 10:
		await process_frame
	j.queue_redraw()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0])
	print("TESTE foto %s" % args[0])
	quit()
