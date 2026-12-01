extends SceneTree
# Confere a caixa de informacao do item (DicaItem) sem tela: linhas e numeros contra as contas do cliente S6.
# Uso: $G --headless --script res://testes/dica.gd   (termina com "falhas: 0")

var falhas := 0


func item(g: int, n: int, extra := {}) -> Dictionary:
	var it := {"grupo": g, "numero": n, "nivel": 0, "sorte": false, "skill": false, "exc": 0, "opcao": 0,
		"anc": 0, "durabilidade": 0}
	it.merge(extra, true)
	return it


func confere(nome: String, it: Dictionary, esperado: Array) -> void:
	var l := DicaItem.linhas(it)
	var textos := []
	for x in l:
		textos.append(x.t)
	print("--- %s" % nome)
	for x in l:
		print("  %s%s" % [x.t, "  [fundo vermelho]" if x.has("fundo") else ""])
	for e in esperado:
		if e not in textos:
			falhas += 1
			print("  FALHA: faltou \"%s\"" % e)


func _init() -> void:
	DicaItem.eu = {"nivel": 50, "classe": 4, "forca": 100, "agilidade": 30, "vitalidade": 25, "energia": 20,
		"comando": 0}   # Dark Knight nivel 50
	confere("Kris +0", item(0, 0, {"durabilidade": 20}), ["Kris", "One-Handed Damage: 6 ~ 11", "Attack speed: 50",
		"Durability: [20/20]", "Strength Requirement: 27", "Agility Requirement: 27"])
	# +9 com skill, sorte e opcao +12, excelente: dano + 2% e velocidade
	var sd := item(0, 16, {"nivel": 9, "skill": true, "sorte": true, "opcao": 3, "exc": 0x0C, "durabilidade": 120})
	# dano: 82 + 27 (+9) + 82*25/82+5 = 30 -> 139 ~ 147; forca: 20 + 160*(82+25+27)*3/100 = 663 (+12 da opcao)
	confere("Excellent Sword of Destruction +9", sd, ["Excellent Sword of Destruction +9",
		"One-Handed Damage: 139 ~ 147", "Strength Requirement: 675", "(lacking 575)", "Cyclone Cutting skill (Mana:9)",
		"Luck (success rate of Jewel of Soul +25%)", "Luck (critical damage rate +5%)", "Additional Dmg +12",
		"Increase Damage +7%", "Increase Attacking(Wizardry)speed +25"])
	confere("Skull Staff +3 (Dark Knight nao usa)", item(5, 0, {"nivel": 3, "durabilidade": 23}),
		["Can be equipped by Dark Wizard", "Wizardry Dmg 13% rise"])
	confere("Cape of Emperor +0", item(12, 40, {"durabilidade": 220}), ["Defense: 45", "Increase 39% of Damage",
		"Absorb 24% of Damage", "Durability: [220/220]", "Minimum Level Requirement: 400", "(lacking 350)",
		"Can be equipped by Lord Emperor"])
	confere("Wings of Dragon +11 HP e opcao de dano", item(12, 5, {"nivel": 11, "exc": 0x21, "opcao": 2, "durabilidade": 200}),
		["Increase 43% of Damage", "Absorb 47% of Damage", "Additional Dmg +8", "HP +130 increased"])
	confere("Dragon Armor +0 excelente", item(8, 1, {"exc": 0x21, "durabilidade": 83}), [
		"Increases acquisition rate of Zen after hunting monsters +15%", "Increase Max HP +3%"])
	# tiers (ExcellentTiers): o bit 0 da defesa e o zen, o 1 a taxa de defesa; o nome pega a cor do melhor tier
	# 16/11: itens que nao estavam no Item.bmd do S6 (ferramentas/dica_itens_novos.py): a caixa saia so com o score
	confere("Phoenix Soul Armor excelente", item(8, 73, {"exc": 0x21, "durabilidade": 88}), [
		"Increases acquisition rate of Zen after hunting monsters +15%", "Increase Max HP +3%"])
	confere("Phoenix Soul Star +15 excelente", item(0, 35, {"nivel": 15, "exc": 0x0C, "durabilidade": 98}), [
		"One-Handed Damage: 213 ~ 219", "Increase Attacking(Wizardry)speed +25"])
	confere("Dragon Armor so zen", item(8, 1, {"exc": 0x01, "durabilidade": 83}), [
		"Increases acquisition rate of Zen after hunting monsters +15%"])
	var tiers := item(8, 1, {"exc": 0x03, "durabilidade": 83, "tiers": [1, 5, 0, 0, 0, 0]})
	confere("Dragon Armor Comum + Lendario", tiers, ["Increases acquisition rate of Zen after hunting monsters +5%",
		"Defense success rate +5%"])
	confere("Espada Lendaria dano por nivel e excelente", item(0, 16, {"exc": 0x30, "durabilidade": 120,
		"tiers": [0, 0, 0, 0, 5, 2]}), ["Increase Damage +level/10", "Excellent Damage rate +6%"])
	confere("Wings of Dragon +11 Comum", item(12, 5, {"nivel": 11, "exc": 0x05, "durabilidade": 200,
		"tiers": [1, 0, 4, 0, 0, 0]}), ["HP +80 increased", "Ignor opponent's defensive power by 4%"])
	confere("Wings of Storm Lendaria", item(12, 36, {"exc": 0x01, "durabilidade": 200, "tiers": [5, 0, 0, 0, 0, 0]}),
		["Ignor opponent's defensive power by 5%"])
	var cores := {}
	for x in DicaItem.linhas(tiers):
		cores[x.t] = x.get("cor")
	for par in [["Increases acquisition rate of Zen after hunting monsters +5%", 1], ["Defense success rate +5%", 5]]:
		if cores.get(par[0]) != DicaItem.COR_TIER[par[1]]:
			falhas += 1
			print("  FALHA: cor do tier %d em \"%s\"" % [par[1], par[0]])
	var nome_cor = DicaItem.linhas(tiers).filter(func(x): return x.t.ends_with("Dragon Armor"))
	if nome_cor.is_empty() or nome_cor[0].cor != DicaItem.COR_TIER[5]:
		falhas += 1
		print("  FALHA: nome devia ter a cor do Lendario")
	confere("Ring of Ice", item(13, 8, {"durabilidade": 50}), ["Ice Resistance: 1", "Durability: [50/50]"])
	confere("Jewel of Bless", item(14, 13, {"durabilidade": 1}), ["Jewel of Bless",
		"It is used to increase your item level up to 6"])
	confere("Large Healing Potion x3", item(14, 3, {"durabilidade": 3}), ["Number of items: 3"])

	# set ancient: Dragon Helm do set 11 (discriminador 1) com bonus +5; vestido com mais uma peca do set
	var elmo := item(7, 1, {"anc": 0x05, "durabilidade": 68})
	var nome_set: String = DicaItem._extra.sets["11"].nome
	DicaItem.equipados = [elmo, item(10, 1, {"anc": 0x01})]
	confere("Ancient %s Dragon Helm" % nome_set, elmo, ["%s Dragon Helm" % nome_set, "Increase stamina +5",
		"Set Item option info"])
	var linhas := DicaItem.linhas(elmo)
	var acesas := linhas.filter(func(x): return x.has("cor") and x.cor == DicaItem.AZUL and x.t.begins_with("Increase"))
	if acesas.size() < 2:   # o bonus +5 e a 1a opcao do set (2 pecas)
		falhas += 1
		print("  FALHA: com 2 pecas vestidas a 1a opcao do set devia acender (%d azuis)" % acesas.size())
	DicaItem.equipados = []
	# harmony: opcao 2 (Max. attack increase) nivel 5 na espada +9; opcao 380; sockets
	var b := PackedByteArray([0, 0, 0, 0, 0, 0, 0x25, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF])
	confere("Harmony", item(0, 16, {"nivel": 9, "durabilidade": 120, "bytes": b}), ["Max. attack increase +8"])
	b = PackedByteArray([0, 0, 0, 0, 0, 0x08, 0, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF])
	confere("Opcao 380", item(0, 22, {"durabilidade": 120, "bytes": b}), ["Additional Damage +200",
		"Attack sucess rate increase +10"])
	b = PackedByteArray([0, 0, 0, 0, 0, 0, 0xFF, 102, 0xFE, 1, 0xFF, 0xFF])
	confere("Sockets", item(0, 26, {"durabilidade": 120, "bytes": b}), ["Socket Item option info",
		"Socket 1: Fire(Maximum attack/Wizardry increase +35)", "Socket 2: No item application",
		"Socket 3: Fire(Attack speed increase +7)"])
	# preco de venda: um terco da compra; gasta, perde ate 60%
	var kris := item(0, 0, {"durabilidade": 20})
	var compra := ItensMU.preco(kris)
	var cheia := ItensMU.preco_venda(kris)
	kris.durabilidade = 10
	var gasta := ItensMU.preco_venda(kris)
	print("--- Kris: compra %d, venda %d, venda gasta pela metade %d" % [compra, cheia, gasta])
	if absi(cheia - compra / 3) > compra / 100 + 10 or gasta >= cheia:
		falhas += 1
		print("  FALHA: preco de venda")
	# +13, +14 e +15 (ItemLevelBonus.cs): um a mais por nivel, em vermelho, com o nivel na frente
	confere("Gloves +13", item(10, 5, {"nivel": 13}), ["+13 Max HP +600"])
	confere("Boots +14", item(11, 5, {"nivel": 14}), ["+13 Defense +300", "+14 All stats +200"])
	confere("Pants +15", item(9, 5, {"nivel": 15}), ["+13 Excellent damage rate +4%", "+14 Double damage rate +1%", "+15 Ignore defense rate +1%"])
	confere("Armor +15", item(8, 5, {"nivel": 15}), ["+13 Attack speed +40", "+14 Critical damage rate +5%", "+15 Damage reduction +2%"])
	confere("Helm +15", item(7, 5, {"nivel": 15}), ["+15 Max SD +8%"])
	confere("Shield +15", item(6, 2, {"nivel": 15}), ["+13 Critical damage resistance +10%", "+14 Excellent damage resistance +10%", "+15 Return damage rate +2%"])
	confere("Sword +15", item(0, 1, {"nivel": 15}), ["+13 Excellent damage rate +5%", "+14 Ignore defense rate +3%", "+15 Damage +8%"])
	confere("Book +13", item(5, 21, {"nivel": 13}), ["+13 Excellent damage rate +5%"])
	confere("Quiver +14", item(4, 7, {"nivel": 14}), ["+14 Ignore defense rate +3%"])
	confere("Earring +15", item(12, 449, {"nivel": 15}), ["+13 Defense +300", "+14 Excellent damage rate +3%", "+15 Damage reduction +3%"])
	confere("Ring +15", item(13, 8, {"nivel": 15}), ["+13 Max HP +300", "+14 Defense +300", "+15 Damage reduction +2%"])
	confere("Pendant +15", item(13, 12, {"nivel": 15}), ["+13 Excellent damage rate +2%", "+14 Ignore defense rate +1%", "+15 Double damage rate +1%"])
	confere("Wings +15", item(12, 36, {"nivel": 15}), ["+13 Max HP +500", "+14 Damage +4%", "+15 PvP damage +500"])
	confere("Cape +13", item(13, 30, {"nivel": 13}), ["+13 Max HP +500"])
	for x in [item(10, 5, {"nivel": 12}), item(13, 0, {"nivel": 15}), item(14, 13)]:
		if not DicaItem.bonus_nivel(x).is_empty():
			falhas += 1
			print("  FALHA: bonus em %s +%d" % [ItensMU.nome(x), x.nivel])
	if DicaItem.bonus_nivel(item(8, 5, {"nivel": 15}))[2].cor != DicaItem.VERMELHO:
		falhas += 1
		print("  FALHA: o bonus nao saiu vermelho")
	# joias da casa: Luck (azul), Skill (amarela), Excellent (verde) e Corruption (roxo escuro), nome amarelo
	confere("Jewel of Luck", item(14, 152, {"durabilidade": 1}), ["Jewel of Luck", "50% chance to add Luck to an item without it"])
	confere("Jewel of Skill", item(14, 153, {"durabilidade": 1}), ["Jewel of Skill", "50% chance to add the skill to a weapon without it"])
	confere("Jewel of Excellent", item(14, 156, {"durabilidade": 1}), ["Jewel of Excellent", "Adds one excellent option to an excellent item, up to 4"])
	confere("Jewel of Corruption", item(14, 157, {"durabilidade": 1}), ["Jewel of Corruption", "Rolls all excellent options of an excellent item again"])
	for n in [151, 152, 153, 156, 157]:
		var nome: Array = DicaItem.linhas(item(14, n)).filter(func(x): return x.t == ItensMU.nome(item(14, n)))
		if nome.is_empty() or nome[0].cor != DicaItem.AMARELO or "14,%d" % n not in ItensMU.JOIAS_ALVO:
			falhas += 1
			print("  FALHA: 14,%d sem nome amarelo ou fora das joias que vao em cima do item" % n)
	# gear score: [base, grade]
	for c in [
		["Divine Sword +9, 2 Lendario, luck, skill, +12", item(0, 19, {"nivel": 9, "exc": 0x03, "tiers": [5, 5], "sorte": true, "skill": true, "opcao": 3}), [225, 225 + 27 + 90 + 15 + 10 + 15]],
		["Divine Sword +0 limpa", item(0, 19), [225, 225]],
		["excelente sem tier = Raro", item(0, 19, {"exc": 0x01}), [225, 245]],
		["Volcano Armor +0", item(8, 32), [215, 215]],
		["Ring of Ice +15, vida 2 %", item(13, 8, {"nivel": 15, "opcao": 2}), [40, 150]],
		["Wing of Storm +13", item(12, 36, {"nivel": 13}), [300, 365]],
		["Rage Earring (Right)", item(12, 457), [89, 89]],
		["Divine Staff (magia)", item(5, 10), [159, 159]],
		["Jewel of Bless", item(14, 13), []],
	]:
		var gs := DicaItem.gear_score(c[1])
		if gs != c[2]:
			falhas += 1
			print("  FALHA: gear score de %s = %s (esperado %s)" % [c[0], gs, c[2]])
	confere("score na caixa", item(0, 19, {"nivel": 9, "exc": 0x03, "tiers": [5, 5], "sorte": true, "skill": true, "opcao": 3}),
		["Base Score: 225", "Grade Score: 382"])
	# base que so a tabela do servidor acerta (dados/gear_score_base.json): Cape of Lord, Book of Samut
	for c in [[13, 30, 150], [5, 21, 46]]:
		var gs := DicaItem.gear_score(item(c[0], c[1]))
		if gs.is_empty() or gs[0] != c[2]:
			falhas += 1
			print("  FALHA: base de %d,%d = %s (esperado %d, da tabela)" % [c[0], c[1], gs, c[2]])
	# soma do vestido: espada 382 + armadura 215 + anel 150; anel quebrado e item da mochila nao contam
	var vestido := {0: item(0, 19, {"nivel": 9, "exc": 0x03, "tiers": [5, 5], "sorte": true, "skill": true, "opcao": 3, "durabilidade": 50}),
		3: item(8, 32, {"durabilidade": 50}), 10: item(13, 8, {"nivel": 15, "opcao": 2, "durabilidade": 50}),
		11: item(13, 8, {"nivel": 15}), 20: item(0, 19, {"durabilidade": 50})}
	if DicaItem.gear_score_total(vestido) != 747:
		falhas += 1
		print("  FALHA: gear score total = %d (esperado 747)" % DicaItem.gear_score_total(vestido))
	# a caixa do buff com o numero do print do Murilo
	var tb := DicaItem.linhas_bonus_gs(1760).map(func(x): return x.t)
	print("--- buff 1760: %s" % [tb])
	for e in ["Gear Score: 1760", "Defense Increase: +17.60%", "Damage Increase: +17.60%", "Excellent Damage: +2640",
			"Maximum Life: +7040", "Coefficient: 0.10"]:
		if e not in tb:
			falhas += 1
			print("  FALHA: buff sem \"%s\"" % e)
	# defesa que a janela C soma: luva +15 = 500, bota +13 = 300, elmo +14 = 500, brinco +15 = 300, anel +14 = 300
	for c in [[10, 5, 15, 500], [11, 5, 13, 300], [7, 5, 14, 500], [12, 449, 15, 300], [13, 8, 14, 300], [8, 5, 15, 0], [10, 5, 12, 0]]:
		var dn := DicaItem.defesa_nivel(item(c[0], c[1], {"nivel": c[2]}))
		if dn != c[3]:
			falhas += 1
			print("  FALHA: defesa do bonus %d,%d +%d = %d (esperado %d)" % [c[0], c[1], c[2], dn, c[3]])
	print("falhas: %d" % falhas)
	quit(1 if falhas else 0)
