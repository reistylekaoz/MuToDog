extends SceneTree
# Dica do item fora do jogo (10/11, mercado do site): o OpenMU roda isto quando um item entra no mercado e guarda as
# linhas na oferta, assim o site mostra o item igual a caixa do jogo (DicaItem.linhas, mesmas cores).
# Uso: godot --headless --path godot -s testes/dica_cli.gd -- <12 bytes em hex> [<12 bytes> ...]
# Saida: uma linha "DICA <hex> <json>" por item, json = [{"t": texto, "c": "#rrggbb", "b": negrito}, ...]

func _initialize() -> void:
	# sem personagem: ninguem "falta" requisito (as linhas saem brancas, sem o "(lacking N)")
	DicaItem.eu = {"nivel": 99999, "forca": 99999, "agilidade": 99999, "vitalidade": 99999, "energia": 99999, "comando": 99999, "classe": -1}
	for hx in OS.get_cmdline_user_args():
		var b := hx.hex_decode()
		if b.size() < 12:
			continue
		var it: Dictionary = load("res://scripts/rede/cliente.gd").item_de(b, 0)
		var l := []
		var todas: Array = DicaItem.linhas(it)
		while not todas.is_empty() and str(todas[0].get("t", "")) == "":
			todas.pop_front()
		for x in todas:
			if not x.has("t"):
				continue
			var c: Color = x.get("cor", Color.WHITE)
			l.append({"t": String(x.t), "c": "#" + c.to_html(false), "b": bool(x.get("negrito", false))})
		print("DICA %s %s" % [hx, JSON.stringify(l)])
	quit()
