extends SceneTree
# Excellent Bonus Options (ExcellentBonus.cs do servidor) sem servidor: a conta da semente contra a tabela que o
# teste do servidor grava (ferramentas/bonus_excelente_teste -> testes/bonus_excelente_servidor.json), a leitura dos
# bytes do item, a caixa do item e os status na janela C.
# Uso: $G --headless --script res://testes/bonus_excelente.gd   (termina com "falhas: 0")

var falhas := 0


func confere(nome: String, ok: bool, detalhe := "") -> void:
	print("  %s %s %s" % ["ok   " if ok else "FALHA", nome, detalhe])
	if not ok:
		falhas += 1


func _init() -> void:
	# 1) a mesma conta do servidor
	var tab: Array = JSON.parse_string(FileAccess.get_file_as_string("res://testes/bonus_excelente_servidor.json"))
	var erradas := []
	for c in tab:
		var meu := DicaItem.bonus_da_semente(int(c.semente), c.dobro, c.dl)
		var dele := []
		for x in c.linhas:
			dele.append([int(x[0]), int(x[1]), int(x[2])])
		if meu != dele:
			erradas.append("%d %s %s: %s x %s" % [c.semente, c.dobro, c.dl, meu, dele])
	confere("%d sementes iguais ao servidor" % tab.size(), tab.size() == 256 and erradas.is_empty(), str(erradas.slice(0, 3)))

	# 2) os bytes que o servidor mandou no teste dele (semente 1, tier 3 da Kundun, linha 1 com tier 2)
	var p := PackedByteArray([0, 0x48, 50, 0x01, 0, 0x80, 0, 0xFF, 0x63, 0xFF, 0xFA, 0x01])
	var it := ClienteMU.item_de(p, 0)
	confere("semente 1 e tier 3 da Kundun", it.bonus == 1 and it.tier == 3, "%s %s" % [it.bonus, it.tier])
	confere("tier da linha 1 = 2 (os bits da semente nao entram)", it.tiers.size() == 6 and it.tiers[0] == 2 and it.tiers[1] == 0, str(it.tiers))
	var velho := ClienteMU.item_de(PackedByteArray([0, 0x48, 50, 0x01, 0, 0x80, 0, 0xFF, 0xFF, 0xFF, 0xFF, 0xE4]), 0)
	confere("sem semente: Kundun 0xE4 como antes", velho.bonus == -1 and velho.tier == 4 and velho.tiers == [])

	# 3) a caixa: armadura excelente (x1, sem DL) e arma (x2)
	var arm := {"grupo": 8, "numero": 29, "nivel": 0, "sorte": false, "skill": false, "exc": 1, "opcao": 0, "anc": 0,
		"durabilidade": 30, "bonus": 1, "tiers": [2, 0, 0, 0, 0, 0]}
	var l := DicaItem.linhas(arm).map(func(x): return x.t)
	print("  caixa: %s" % [l.slice(l.find("Excellent Bonus Options"))])
	confere("caixa da armadura", "Excellent Bonus Options" in l and "Increases All Stats +13" in l and "Increases Agility +98" in l)
	var sem := arm.duplicate()
	sem.exc = 0
	confere("nao excelente: sem as linhas", "Excellent Bonus Options" not in DicaItem.linhas(sem).map(func(x): return x.t))
	var anel := arm.duplicate()
	anel.grupo = 13
	anel.numero = 8
	confere("anel: sem as linhas", DicaItem.bonus_excelente(anel).is_empty())
	var espada := arm.duplicate()
	espada.grupo = 0
	espada.numero = 19
	var be := DicaItem.bonus_excelente(espada)
	confere("espada vale o dobro", be.size() == 2 and be == DicaItem.bonus_da_semente(1, true, true), str(be))

	# 4) janela C: os status dos itens vestidos (o que esta na mochila nao conta)
	var j := JanelaPersonagem.new()
	j.eu = {"classe": 4, "forca": 100, "agilidade": 50, "vitalidade": 40, "energia": 30, "comando": 0}
	var inv := {3: arm, 20: espada}
	j.equip = inv
	confere("janela C: forca 100+13, agilidade 50+13+98", j.st("forca") == 113 and j.st("agilidade") == 161 and j.st("vitalidade") == 53,
		"%d %d %d" % [j.st("forca"), j.st("agilidade"), j.st("vitalidade")])
	var bota := {"grupo": 11, "numero": 5, "nivel": 14, "exc": 0, "durabilidade": 30}
	inv[6] = bota
	confere("bota +14: +200 em tudo", j.st("energia") == 30 + 13 + 200, str(j.st("energia")))
	j.free()
	print("falhas: %d" % falhas)
	quit(1 if falhas else 0)
