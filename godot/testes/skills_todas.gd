extends SceneTree
# Auditoria das skills de jogador (14/11/2026, entregas/mu-skills-auditoria/auditoria.md): pra toda skill de
# toda classe confere que o icone carrega com conteudo, que a acao e a do cliente (WSclient.cpp, SkillCast.cpp,
# ClassAttack.cpp do MuMain) e existe no glb da classe, e que a skill tem efeito no EfeitoSkill.criar.
# Master com botao (JanelaMaster.base) seguem a acao da base e precisam de icone.
# Uso: Godot --headless --path . -s testes/skills_todas.gd   (falhas: 0)

const CLASSES := {
	"classe_dw": [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 38, 39, 40, 45, 233, 67, 68, 69, 70, 71, 76],
	"classe_dk": [18, 19, 20, 21, 22, 23, 41, 42, 43, 44, 47, 48, 49, 232, 67, 68, 69, 70, 71, 76],
	"classe_elf": [24, 26, 27, 28, 30, 31, 32, 33, 34, 35, 36, 46, 51, 52, 77, 234, 235, 67, 68, 69, 70, 71, 76],
	"classe_mg": [1, 2, 3, 4, 5, 7, 11, 13, 17, 18, 19, 20, 21, 22, 23, 41, 47, 55, 56, 57, 73, 236, 237, 67, 68, 69, 70, 71, 76],
	"classe_dl": [18, 19, 20, 21, 22, 23, 60, 61, 62, 63, 64, 65, 66, 72, 74, 78, 238, 67, 68, 69, 70, 71, 76],
	"classe_sum": [2, 4, 7, 11, 45, 214, 215, 217, 218, 219, 221, 222, 223, 224, 225, 230, 67, 68, 69, 70, 71, 76],
	"classe_rf": [19, 260, 261, 262, 263, 264, 265, 266, 267, 268, 269, 270, 67, 68, 69, 70, 71, 76],
}

# acao do cliente (enum PLAYER_ do _enum.h) -> nome no jogo
const ESPERADO := {
	1: "magia", 2: "magia", 3: "magia", 4: "magia", 5: "magia2", 6: "teleporte", 7: "magia", 8: "magia",
	9: "magia2", 10: "fogo_inferno", 11: "magia", 12: "raio", 13: "magia2", 14: "inferno", 15: "magia", 16: "magia",
	17: "magia", 38: "magia2", 39: "magia2", 40: "nova", 45: "magia", 58: "nova_carga", 233: "magia_cheia",
	18: "defesa",                                   # PLAYER_DEFENSE1 (SkillCast.cpp)
	19: "espada_s1", 20: "espada_s2", 21: "espada_s3", 22: "espada_s4", 23: "espada_s5",
	41: "giro", 42: "furia", 43: "estocada", 44: "lua", 232: "destruicao",
	47: "impalar",                                  # PLAYER_ATTACK_SKILL_SPEAR
	48: "vitalidade",                               # PLAYER_SKILL_VITALITY
	49: "magia",                                    # Fire Breath: PLAYER_SKILL_RIDER so montado (pendente)
	24: "arco", 26: "cura", 27: "cura", 28: "cura", 30: "cura", 31: "cura", 32: "cura", 33: "cura", 34: "cura",
	35: "cura", 36: "cura", 46: "arco_alto", 51: "arco", 52: "arco", 77: "investida", 234: "recuperar", 235: "arco",
	55: "giro", 56: "golpe_2maos2b", 57: "um_corte", 73: "canhao", 236: "golpe_chama", 237: "tempestade",
	60: "golpe_dl", 61: "golpe_dl", 62: "terremoto_cavalo", 63: "teleporte_dl", 64: "magia", 65: "raio",
	66: "golpe_dl", 72: "vitalidade", 74: "golpe_dl", 78: "golpe_dl", 238: "golpe_dl",
	214: "sum_dreno", 215: "sum_corrente", 217: "sum_sono", 218: "sum_sono", 219: "sum_sono", 221: "sum_sono",
	222: "sum_sono", 223: "sum_invocar", 224: "sum_invocar", 225: "sum_invocar", 230: "sum_choque",
	260: "rf_estocada", 261: "rf_pisao", 262: "rf_giro", 263: "rf_lado_escuro", 264: "rf_rugido",
	265: "rf_chute_dragao", 266: "rf_buff1", 267: "rf_buff2", 268: "rf_buff1", 269: "lua", 270: "rf_fenix",
	67: "vitalidade", 68: "vitalidade", 69: "vitalidade", 70: "vitalidade", 71: "vitalidade",   # 68/71: REMOVAL pendente
	76: "fenrir_skill",
}
# sem efeito proprio de proposito: Defense (so a pose) e as de espada 19-23 (so o brilho da lamina, ESPADA)
# Nova Start (58) nao tem botao: o cliente manda sozinho ao segurar a Nova (40); a acao e o efeito saem pela 40
const SEM_EFEITO := [18, 19, 20, 21, 22, 23]
# pendentes conhecidos (auditoria.md): nao contam como falha, saem na lista
const PENDENTE_EFEITO := []

var falhas := 0
var pendentes: Array = []


func ok(c: bool, t: String) -> void:
	if not c:
		print("FALHA " + t)
		falhas += 1


func _brilho(h: HudMu, n: int) -> float:
	var ic: Array = h.icone_skill(n)
	var t: Texture2D = ic[0]
	if t == null:
		return -1.0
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
	return soma / maxf(1.0, reg.get_width() * reg.get_height())


# numeros com efeito no match do EfeitoSkill.criar (lido da fonte, pra nao ficar uma lista a parte)
func _com_efeito() -> Dictionary:
	var src := FileAccess.get_file_as_string("res://scripts/efeito_skill.gd")
	var ini := src.find("static func criar(")
	var fim := src.find("\n\t\t_:", ini)
	var d := {}
	var re := RegEx.new()
	re.compile("(?m)^\\t\\t([0-9][0-9, ]*):\\s*(\\S+)")
	for m in re.search_all(src.substr(ini, fim - ini)):
		for k in m.get_string(1).split(","):
			d[int(k.strip_edges())] = m.get_string(2)
	return d


func _initialize() -> void:
	var h := HudMu.new()
	root.add_child(h)
	await process_frame
	var jogo = load("res://scripts/jogo.gd").new()
	var efeito := _com_efeito()
	var total := 0
	for c in CLASSES:
		var b := Boneco.novo(c)
		ok(b != null, "%s carrega" % c)
		if b == null:
			continue
		b.feminino = c in ["classe_elf", "classe_sum"]
		for n in CLASSES[c]:
			total += 1
			var nome: String = h.nome_skill(n).get_slice("  ", 0)
			var br := _brilho(h, n)
			ok(br >= 0.08, "%s %d %s: icone vazio (brilho %.3f)" % [c, n, nome, br])
			var a: String = jogo._acao_skill(n)
			ok(a == ESPERADO.get(n, "?") or n in [266, 267, 268] and a in ["rf_buff1", "rf_buff2"], "%s %d %s: acao %s, o cliente toca %s" % [c, n, nome, a, ESPERADO.get(n, "?")])
			ok(b.tem(a), "%s %d %s: acao %s nao existe no glb" % [c, n, nome, a])
			if b.tem(a):
				ok(a in Boneco.NAO_REPETE, "%s: %s nao esta no NAO_REPETE" % [c, a])
				ok(Boneco.VELOCIDADE["jogador"].has(a), "%s: %s sem PlaySpeed" % [c, a])
			if b.feminino and a in ["magia", "magia2"]:
				ok(b.resolver(a) == "cura", "%s %d: mulher solta magia com a cura (ELF1), esta %s" % [c, n, b.resolver(a)])
			if n in PENDENTE_EFEITO:
				pendentes.append("%d %s (efeito)" % [n, nome])
			elif n not in SEM_EFEITO:
				ok(efeito.has(n), "%s %d %s: sem efeito no EfeitoSkill.criar" % [c, n, nome])
		b.free()
	# master com botao: icone proprio e a acao da base
	var d := ItensMU._json("res://dados/master.json")
	var masters := 0
	for k in d.get("skills", {}):
		var m := int(k)
		var base := JanelaMaster.base(m)
		if base == m:
			continue
		masters += 1
		ok(_brilho(h, m) >= 0.08, "master %d: icone vazio" % m)
		# buffs do RF (266-268) sorteiam rf_buff1 ou rf_buff2 como o SkillCast.cpp (17/11)
		var am: String = jogo._acao_skill(m)
		ok(am == ESPERADO.get(base, "?") or base in [266, 267, 268] and am in ["rf_buff1", "rf_buff2"], "master %d (base %d): acao %s" % [m, base, am])
	print("skills de classe: %d, master: %d" % [total, masters])
	print("pendentes: %s" % ", ".join(pendentes))
	jogo.free()
	print("falhas: %d" % falhas)
	quit(1 if falhas else 0)
