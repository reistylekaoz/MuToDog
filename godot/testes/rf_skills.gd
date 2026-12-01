extends SceneTree
# Skills do Rage Fighter (14/11): cada uma toca a acao do player.bmd que o cliente S6 usa (CMonkSystem::SetRageSkillAni
# no MuMain), e a acao existe no classe_rf.glb com os quadros que o player.bmd tem. Antes caiam no "magia".
# Uso: Godot --headless --path . -s testes/rf_skills.gd   (falhas: 0)

# skill -> [acao no jogo, indice no player.bmd (enum PLAYER_ do MuMain, sem YDG_ADD_SKILL_RIDING_ANIMATIONS)]
const ESPERADO := {
	260: ["rf_estocada", 247],      # Killing Blow: PLAYER_SKILL_THRUST
	261: ["rf_pisao", 248],         # Beast Uppercut: PLAYER_SKILL_STAMP
	262: ["rf_giro", 249],          # Chain Drive: PLAYER_SKILL_GIANTSWING
	263: ["rf_lado_escuro", 250],   # Dark Side: PLAYER_SKILL_DARKSIDE_READY
	264: ["rf_rugido", 253],        # Dragon Roar: PLAYER_SKILL_DRAGONLORE
	265: ["rf_chute_dragao", 252],  # Dragon Slasher (AT_SKILL_DRAGON_KICK): PLAYER_SKILL_DRAGONKICK
	266: ["rf_buff1", 255],         # os 3 buffs sorteiam PLAYER_SKILL_ATT_UP_OURFORCES (rf_buff1, 255)
	267: ["rf_buff2", 256],         # ou PLAYER_SKILL_HP_UP_OURFORCES (rf_buff2, 256), como o SkillCast.cpp (17/11)
	268: ["rf_buff1", 255],
	269: ["lua", 137],              # Charge: PLAYER_ATTACK_RUSH
	270: ["rf_fenix", 254],         # Phoenix Shot: PLAYER_SKILL_PHOENIX_SHOT
}
# quadros de cada acao no player.bmd do S6 1.04d (conversor acoes Player/player.bmd)
const QUADROS := {247: 12, 248: 10, 249: 15, 250: 13, 252: 10, 253: 10, 254: 10, 255: 13, 256: 12, 137: 7}

var falhas := 0

func ok(c: bool, t: String) -> void:
	print(("ok    " if c else "FALHA ") + t)
	if not c:
		falhas += 1


func _init() -> void:
	var jogo = load("res://scripts/jogo.gd").new()
	var rf := Boneco.novo("classe_rf")
	ok(rf != null, "classe_rf carrega")
	var info: Dictionary = Boneco.info().get("classe_rf", {})
	for n in ESPERADO:
		var acao: String = ESPERADO[n][0]
		var idx: int = ESPERADO[n][1]
		var a: String = jogo._acao_skill(n)
		if n in [266, 267, 268] and a in ["rf_buff1", "rf_buff2"]:
			acao = a
			idx = 255 if a == "rf_buff1" else 256
		ok(a == acao, "skill %d toca %s (esta %s)" % [n, acao, a])
		# master (Killing Blow Str 551 etc.) cai na base pelo JanelaMaster.base
		ok(rf != null and rf.tem(a), "classe_rf tem a acao %s" % a)
		if rf and rf.tem(a):
			ok(rf.resolver(a) == a, "%s nao vira outra acao (vira %s)" % [a, rf.resolver(a)])
			ok(a in Boneco.NAO_REPETE, "%s nao repete" % a)
			var q := int(rf.anim.get_animation(a).length)   # 1 s por quadro (o ultimo volta pro primeiro)
			ok(q == QUADROS[idx], "%s tem %d quadros (acao %d do player.bmd tem %d)" % [a, q, idx, QUADROS[idx]])
		var i = info.get(a, {})
		ok(i is Dictionary and int(i.get("a", -1)) == idx, "personagens.json: %s e a acao %d (esta %s)" % [a, idx, i.get("a", "?") if i is Dictionary else i])
		ok(Boneco.VELOCIDADE["jogador"].has(a), "%s tem PlaySpeed" % a)
	# master das skills de golpe caem na mesma acao (AT_SKILL_*_STR do enum: 551 Killing Blow, 552 Beast Uppercut)
	for m in [[551, 260], [552, 261], [554, 260], [555, 261], [558, 262], [559, 263], [560, 264]]:
		if JanelaMaster.base(m[0]) == m[1]:
			ok(jogo._acao_skill(m[0]) == ESPERADO[m[1]][0], "master %d toca a acao da %d" % [m[0], m[1]])
	# as outras classes nao ganharam as acoes do RF (so o classe_rf carrega o peso)
	var dk := Boneco.novo("classe_dk")
	ok(dk != null and not dk.tem("rf_estocada"), "classe_dk sem acao do RF")
	if dk:
		dk.free()
	if rf:
		rf.free()
	jogo.free()
	print("falhas: %d" % falhas)
	quit(1 if falhas else 0)
