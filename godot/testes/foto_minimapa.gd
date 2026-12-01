extends SceneTree
# Foto do minimapa (Tab) com os circulos dos spots de 6 e a dica de um deles (08/11), sem servidor.
# Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --resolution 1600x900 --script res://testes/foto_minimapa.gd -- <pasta> [mapa]


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var pasta: String = a[0] if a.size() > 0 else "/tmp"
	var mapa := int(a[1]) if a.size() > 1 else 33
	root.size = Vector2i(1600, 900)
	var j: Node = load("res://testes/jogo_falso.gd").new()
	root.add_child(j)
	var eu := Entidade.new()
	eu.tile = Vector2i(128, 128)
	j.eu = eu
	var mm := Minimapa.new()
	mm.jogo = j
	root.add_child(mm)
	await process_frame
	mm.alternar(mapa)
	var t := mm._base()
	var spots: Array = mm._dados[str(mapa)].spots
	var c: Array = mm._circulo(t, spots[spots.size() / 2])
	mm._mouse = c[0]
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/minimapa%d.png" % [pasta, mapa])
	print("foto ok ", spots.size(), " spots")
	quit()
