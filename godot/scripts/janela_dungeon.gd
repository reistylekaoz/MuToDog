class_name JanelaDungeon
extends JanelaMU
# Janela do portal da Dungeon das 3 etapas (NPC 913, 16/11/2026, pedido do Murilo: "vai abrir uma janela pra confirmar
# a Dungeon e a dificuldade da mesma"). Abre com o C1 FA 21 do servidor (1 = lider ou sozinho). O lider escolhe a
# dificuldade e Confirmar manda "/dungeon <dificuldade>"; quem e da party ve a janela e so entra na do lider ("/dungeon").
# Tema 3 pela JanelaMU (ESTILO_HUD.md).

signal confirmar(comando: String)

const DIF := [
	["Fácil", "Monstros 0,5x · sem Box of Necklace", "facil"],
	["Normal", "Monstros 1x · as caixas de sempre", "normal"],
	["Difícil", "Monstros 2x · 1 caixa a mais em cada boss", "dificil"],
	["Infernal", "Monstros 4x · caixa a mais e 1 brinco no boss final", "infernal"],
	["Hardcore", "Monstros 4x · morreu, saiu · golpe do boss mata · par de brincos", "hardcore"],
]
const LINHA := 26.0
const TOPO := 62.0

var lider := true
var escolha := 1


func _init() -> void:
	super("Dungeon das 3 etapas", 300, 240)
	visible = false


func abrir(e_lider: bool) -> void:
	lider = e_lider
	escolha = 1
	A = 240.0 if lider else 252.0
	centrar()
	visible = true
	trazer()
	queue_redraw()


func _conteudo() -> void:
	var w := largura_dentro()
	texto(dentro(0, 4), "Nível mínimo 300  ·  1 vez por dia  ·  party até 5  ·  1 hora", TemaJoia.TEXTO, false, w, HORIZONTAL_ALIGNMENT_CENTER, 9)
	texto(dentro(0, 20), "Prêmios: Box of Weapon, Necklace e Kundun, peça de set", TemaJoia.APAGADO, false, w, HORIZONTAL_ALIGNMENT_CENTER, 8)
	texto(dentro(0, 32), "e Rage Earring (Personal) no Infernal e no Hardcore", TemaJoia.APAGADO, false, w, HORIZONTAL_ALIGNMENT_CENTER, 8)
	TemaJoia.friso(self, dentro(10, 48), dentro(w - 10, 48), 0.6)
	for i in DIF.size():
		var r := Rect2(dentro(6, TOPO - 8 + i * LINHA), Vector2(w - 12, LINHA - 3))
		var sel := lider and i == escolha
		if sel:
			draw_rect(r, Color(TemaJoia.OURO, 0.14))
			draw_rect(r, Color(TemaJoia.OURO, 0.7), false, 1.0)
		elif lider and r.has_point(_mouse):
			draw_rect(r, Color(TemaJoia.OURO, 0.06))
		var cor_nome := TemaJoia.OURO3 if sel else (Color8(220, 90, 70) if i == 4 else TemaJoia.TEXTO)
		texto(r.position + Vector2(8, 1), DIF[i][0], cor_nome, true, 70, HORIZONTAL_ALIGNMENT_LEFT, 10)
		texto(r.position + Vector2(8, 12), DIF[i][1], TemaJoia.APAGADO, false, r.size.x - 12, HORIZONTAL_ALIGNMENT_LEFT, 8)
	var y := TOPO - 8 + DIF.size() * LINHA + 6
	if lider:
		botao("confirmar", Rect2(dentro((w - 110) / 2.0, y), Vector2(110, 18)), "Confirmar (%s)" % DIF[escolha][0])
	else:
		texto(dentro(0, y - 2), "Só o líder escolhe a dificuldade e confirma", TemaJoia.APAGADO, false, w, HORIZONTAL_ALIGNMENT_CENTER, 8)
		botao("entrar", Rect2(dentro((w - 110) / 2.0, y + 10), Vector2(110, 16)), "Entrar na do líder")


func _clique(p: Vector2, _duplo: bool) -> void:
	if not lider:
		return
	var w := largura_dentro()
	for i in DIF.size():
		if Rect2(dentro(6, TOPO - 8 + i * LINHA), Vector2(w - 12, LINHA - 3)).has_point(p):
			escolha = i
			queue_redraw()


func escolher(nome: String) -> void:
	for i in DIF.size():
		if DIF[i][2] == nome:
			escolha = i
	queue_redraw()


func _apertou(nome: String) -> void:
	if nome == "confirmar" and lider:
		print("TESTE dungeon confirmar %s" % DIF[escolha][2])
		confirmar.emit("/dungeon " + DIF[escolha][2])
		fechar()
	elif nome == "entrar":
		print("TESTE dungeon entrar")
		confirmar.emit("/dungeon")
		fechar()
