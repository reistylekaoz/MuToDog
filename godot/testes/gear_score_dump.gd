extends SceneTree
# Escreve o Base Score que o cliente calcula pra cada item com score (user://gear_score_cliente.json), pro
# ferramentas/gear_score_confere.py comparar com o banco do servidor.
# Uso: $G --headless --script res://testes/gear_score_dump.gd


func _init() -> void:
	DicaItem._carregar()
	var r := {}
	for k: String in ItensMU._json("res://dados/itens.json"):
		var it := {"grupo": int(k.get_slice(",", 0)), "numero": int(k.get_slice(",", 1)), "nivel": 0, "exc": 0, "opcao": 0, "anc": 0}
		var gs := DicaItem.gear_score(it)
		if not gs.is_empty():
			r[k] = gs[0]
	var f := FileAccess.open("user://gear_score_cliente.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(r))
	print("GS %d itens em %s" % [r.size(), ProjectSettings.globalize_path("user://gear_score_cliente.json")])
	quit()
