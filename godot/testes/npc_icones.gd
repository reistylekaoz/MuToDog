extends SceneTree
# Icones dos NPCs (12/11): o tipo de cada um pelo nome, objetos do mapa sem icone, os 3 estados do Zoak e as texturas.
# Uso: Godot --headless --path . -s testes/npc_icones.gd   (falhas: 0)

var falhas := 0

func ok(c: bool, t: String) -> void:
	print(("ok    " if c else "FALHA ") + t)
	if not c:
		falhas += 1

func _initialize() -> void:
	var casos := {"Potion Girl Amy": "pocao", "Hanzo The Blacksmith": "armas", "Baz The Vault Keeper": "bau",
		"Safety Guardian": "bau", "Chaos Goblin": "caos", "Charon": "evento", "Messenger of Archangel": "evento",
		"Guild Master": "guilda", "Gens Vanert Steward": "gens", "Elf Soldier": "buff", "Shadow Phantom Soldier": "buff",
		"Izabel The Wizard": "magia", "Wandering Merchant Martin": "loja", "Guardsman": "guarda", "Crossbow Guard": "guarda", "Zoak": "quest",
		"Pet Trainer": "conversa", "Golden Archer": "conversa", "GameMaster": "conversa"}
	for n in casos:
		ok(IconesNpc.tipo(n) == casos[n], "%s -> %s (%s)" % [n, casos[n], IconesNpc.tipo(n)])
	ok(IconesNpc.tipo("Crown Switch1", 217) == "" and IconesNpc.tipo("Gate to Kalima 1 of {0}", 152) == "", "objetos do mapa sem icone")
	# todo NPC do monstros.json e do minimapa tem textura (menos os objetos)
	var m = JSON.parse_string(FileAccess.get_file_as_string("res://dados/monstros.json"))
	var sem := []
	for k in m:
		if int(m[k][1]) == 1:
			var t := IconesNpc.tipo(m[k][0], int(k))
			if t != "" and IconesNpc.textura(IconesNpc.icone(t, "quest_nova")) == null:
				sem.append(m[k][0])
	ok(sem.is_empty(), "todo NPC com textura %s" % [sem])
	var tipos := {}
	for k in m:
		if int(m[k][1]) == 1 and IconesNpc.tipo(m[k][0], int(k)) != "":
			tipos[IconesNpc.tipo(m[k][0], int(k))] = tipos.get(IconesNpc.tipo(m[k][0], int(k)), 0) + 1
	print("tipos: %s" % tipos)

	var j := JanelaQuestsMain.new()
	root.add_child(j)
	ok(j.marca_mapa(0) == "quest_nova", "Lorencia sem estado: ! pra pegar")
	var q := j.quest(1, 1)
	j.definir([{"cadeia": 1, "ativa": 1, "feitas": 0, "mortes": 3}])
	ok(j.marca_mapa(0) == "quest_andando", "em andamento: V apagado")
	j.definir([{"cadeia": 1, "ativa": 1, "feitas": 0, "mortes": int(q.quantidade)}])
	ok(j.marca_mapa(0) == "quest_pronta", "pronta: V aceso")
	j.definir([{"cadeia": 1, "ativa": 0, "feitas": j.cadeias[1].quests.size(), "mortes": 0}])
	ok(j.marca_mapa(0) == "", "tudo feito: sem sinal")
	ok(IconesNpc.icone("quest", "") == "conversa" and IconesNpc.icone("loja", "quest_nova") == "loja", "so quem da missao troca de icone")
	ok(j.marca_mapa(999) == "", "mapa sem Zoak")
	print("falhas: %d" % falhas)
	quit(1 if falhas else 0)
