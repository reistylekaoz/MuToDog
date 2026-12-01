extends SceneTree
# Confere os icones de skill do test1Sum (Summoner, 13/11/2026): pra cada skill diz de onde vem o icone
# (avulso ou folha) e o brilho medio da celula; celula preta (brilho < 0,08) conta como falha.
# Uso: $G --headless --path . --script res://testes/icones_sum.gd

const SKILLS := [2, 4, 7, 11, 45, 214, 215, 217, 218, 219, 221, 222, 223, 224, 225, 230, 76]


func _initialize() -> void:
	var h := HudMu.new()
	root.add_child(h)
	await process_frame
	var falhas := 0
	for n in SKILLS:
		var ic: Array = h.icone_skill(n)
		var t: Texture2D = ic[0]
		var r: Rect2 = ic[1]
		var img := t.get_image()
		if img.is_compressed():
			img.decompress()
		var esc := img.get_width() / float(t.get_width())
		var reg := img.get_region(Rect2i(r.position * esc, r.size * esc))
		var soma := 0.0
		for y in reg.get_height():
			for x in reg.get_width():
				var c := reg.get_pixel(x, y)
				soma += c.get_luminance() * c.a
		var b := soma / (reg.get_width() * reg.get_height())
		var ok := b >= 0.08
		if not ok:
			falhas += 1
		print("%4d %-22s %-40s %s brilho %.3f %s" % [n, h.nome_skill(n).get_slice("  ", 0), t.resource_path.get_file(), r, b, "" if ok else "FALHA"])
	print("falhas: %d" % falhas)
	quit()
