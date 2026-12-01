extends SceneTree
# campos de numero do MU Helper (09/11): o LineEdit nascia com 68 x 30 (fonte padrao) e o numero saia da caixa de 20
func _init() -> void:
	HudMu.estilo = "dream"
	TemaJoia.paleta(true)
	var h := JanelaHelper.new()
	h.helper = MuHelper.new()
	h.skills_de = func(): return []
	h.info_de = func(_n): return ["", 0, 0]
	h.icone_de = func(_n): return [null, Rect2()]
	h.classe_de = func(): return 1
	root.add_child(h.helper)
	root.add_child(h)
	await process_frame
	h._campo_em("longe", Rect2(140, 137, 20, 15))
	await process_frame
	var e: LineEdit = h._campos.longe
	var ok := e.size == Vector2(18, 15) and e.position == Vector2(141, 137)
	print(("  ok    " if ok else "  FALHA ") + "campo do Helper cabe na caixa: ", e.position, " ", e.size)
	print("falhas: ", 0 if ok else 1)
	quit()
