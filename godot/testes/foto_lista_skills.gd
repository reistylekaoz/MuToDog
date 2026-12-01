extends SceneTree
# Foto da lista de skills aberta no HUD dream com a area de clique de cada skill desenhada por cima (quadro verde).
# O quadro tem que cair em cima do icone (08/11/2026: os textos da barra zeravam o deslocamento e a lista saia
# _extra acima do clique). Precisa de tela (Xvfb :77).
# Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --resolution 1280x720 --script res://testes/foto_lista_skills.gd -- <arquivo.png>


class Quadros:
	extends Control
	var h: HudMu

	func _draw() -> void:
		for i in h.skills.size():
			var q: Rect2 = h._caixa_lista(i)
			# local do HUD (o clique ja tira o _extra) -> tela
			var a := h.get_global_transform() * (q.position + Vector2(0, h._extra))
			var b := h.get_global_transform() * (q.end + Vector2(0, h._extra))
			draw_rect(Rect2(a, b - a), Color(0, 1, 0), false, 2.0)


func _initialize() -> void:
	var arq: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp/lista.png"
	var fundo := ColorRect.new()
	fundo.color = Color(0.15, 0.2, 0.15)
	fundo.size = Vector2(1280, 720)
	root.add_child(fundo)
	var h := HudMu.new()
	root.add_child(h)
	h.vida = 41209; h.vida_max = 42024; h.mana = 6010; h.mana_max = 30825
	h.skills = range(1, 24)
	h.atalhos = [12, 11, 13, 10, 14, -1, -1, -1, -1, -1]
	h.skill_atual = 11
	h.lista_aberta = true
	h._ajustar()
	var q := Quadros.new()
	q.h = h
	q.size = Vector2(1280, 720)
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(q)
	for i in 10:
		await process_frame
	q.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(arq)
	print("foto ", arq, " extra ", h._extra)
	quit()
