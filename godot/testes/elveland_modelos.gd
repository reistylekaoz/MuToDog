extends SceneTree
# Modelos dos monstros de Elveland (13/11): o enum MONSTER_MODEL_ do MuMain trocava 419/420/421 (borboleta, coelho
# medonho e lobisomem). Confere, pelo nome da textura que o conversor guarda no material do .glb, que cada numero
# usa o modelo certo, e que todos os monstros mapeados em Boneco.NPCS tem o .glb.
# Tambem a Charge do RF (269): toca "lua" (PLAYER_ATTACK_RUSH), nao o "magia".
# Uso: Godot --headless --path . -s testes/elveland_modelos.gd   (falhas: 0)

var falhas := 0

func ok(c: bool, t: String) -> void:
	print(("ok    " if c else "FALHA ") + t)
	if not c:
		falhas += 1


func materiais(arquivo: String) -> String:
	var f := FileAccess.open(arquivo, FileAccess.READ)
	if f == null:
		return ""
	f.seek(12)
	var n := f.get_32()
	f.seek(20)
	var j = JSON.parse_string(f.get_buffer(n).get_string_from_utf8())
	var nomes: Array = []
	for m in j.get("materials", []):
		nomes.append(str(m.get("name", "")).to_lower())
	return " ".join(nomes)


func _initialize() -> void:
	# numero do monstro: [nome, arquivo, pedaco do nome da textura do original S6]
	var esperado := {
		418: ["Strange Rabbit", "monster129", "strangehare"],
		419: ["Polluted Butterfly", "monster132", "wing"],
		420: ["Hideous Rabbit", "monster130", "strangerabbit_body"],
		421: ["Werewolf", "monster131", "werewolf"],
		422: ["Cursed Lich", "monster133", "curse_rich"],
		423: ["Totem Golem", "monster134", "totemgolem_body"],
		424: ["Grizzly", "monster135", "woosi01"],
		425: ["Captain Grizzly", "monster136", "woosidezang01"]}
	for n in esperado:
		var e: Array = esperado[n]
		var m: Array = Boneco.NPCS.get(n, [""])
		ok(m[0] == e[1], "%d %s usa %s (esta %s)" % [n, e[0], e[1], m[0]])
		var mats := materiais(Boneco.PASTA + str(m[0]) + ".glb")
		ok(mats.contains(e[2]), "%d %s: textura %s no glb (%s)" % [n, e[0], e[2], mats])
	# nenhum outro monstro aponta pra um modelo de Elveland
	for n in Boneco.NPCS:
		var arq: String = Boneco.NPCS[n][0]
		if n < 418 or n > 425:
			ok(not (arq in ["monster129", "monster130", "monster131", "monster132"]), "%d nao usa modelo de Elveland (%s)" % [n, arq])
	var faltam: Array = []
	for n in Boneco.NPCS:
		var arq: String = Boneco.NPCS[n][0]
		if not FileAccess.file_exists(Boneco.PASTA + arq + ".glb"):
			faltam.append("%d:%s" % [n, arq])
	ok(faltam.is_empty(), "todo modelo de Boneco.NPCS tem .glb (faltam %s)" % [faltam])
	# Charge do RF (269): PLAYER_ATTACK_RUSH = "lua" no player.bmd (antes caia no "magia"), e o RF tem a acao
	var jogo = load("res://scripts/jogo.gd").new()
	ok(jogo._acao_skill(269) == "lua", "Charge 269 toca lua (PLAYER_ATTACK_RUSH), esta %s" % jogo._acao_skill(269))
	jogo.free()
	var rf := Boneco.novo("classe_rf")
	ok(rf != null and rf.tem("lua"), "classe_rf tem a acao lua")
	if rf:
		rf.free()
	print("falhas: %d" % falhas)
	quit(1 if falhas else 0)
