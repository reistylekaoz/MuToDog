extends SceneTree
# Foto da lista de skills do test1Sum (Summoner, 13/11/2026): as 16 skills aprendidas no banco do OpenMU
# mais a 76 (Plasma Storm, do Horn of Fenrir). Antes de f5d17be 214, 215, 217, 218 e 219 saiam pretas.
# Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --resolution 1280x720 --script res://testes/foto_skills_sum.gd -- <arquivo.png>

const SKILLS := [2, 4, 7, 11, 45, 214, 215, 217, 218, 219, 221, 222, 223, 224, 225, 230, 76]


func _initialize() -> void:
	var arq: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp/sum.png"
	root.size = Vector2i(1280, 720)
	var fundo := ColorRect.new()
	fundo.color = Color(0.16, 0.2, 0.17)
	fundo.size = Vector2(1280, 720)
	root.add_child(fundo)
	var h := HudMu.new()
	root.add_child(h)
	h.vida = 65535; h.vida_max = 65535; h.mana = 60466; h.mana_max = 60466
	h.exp_atual = 30; h.exp_antes = 0; h.exp_prox = 100
	h.skills = SKILLS.duplicate()
	h.atalhos = [214, 215, 219, 218, 217, 225, 224, 223, 230, 76]
	h.skill_atual = 214
	h.lista_aberta = true
	h._ajustar()
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(arq)
	var pe := img.get_region(Rect2i(0, 720 - 300, 1280, 300))
	pe.resize(2560, 600, Image.INTERPOLATE_LANCZOS)
	pe.save_png(arq.get_basename() + "-zoom.png")
	print("foto ", arq)
	quit()
