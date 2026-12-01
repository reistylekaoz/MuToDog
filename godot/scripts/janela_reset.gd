class_name JanelaReset
extends JanelaMU
# Reset System e Grand Reset System (12/11, pedido do Murilo: "verifique a hud do f10 deles, la tem o menu de reset e
# grand reset"). No jeito do CNewUIResetSystem e CNewUIGrandResetSystem da MuDream (textos do main.exe deles:
# "Reset: %d / %d", "Need to reset", "Need Level", "Money Zen", "Reward for reset", "Points", "Make Reset", e o mesmo
# no grand reset com "Need Reset"); so com o que o nosso servidor da (sem WCoin, Goblin Point e Gens Point).
# Numeros pelo C1 FB 34 (GrandResetAction.EnviarEstadoAsync); Fazer reset manda o FB 35, Fazer grand reset o FB 36.
# O servidor confere tudo de novo e, dando certo, leva pra escolha de personagem.

signal fazer(grand: bool)

const VERDE := Color8(120, 230, 120)
const VERMELHO := Color8(255, 110, 90)

var estado := {}          # o ultimo FB 34 (cliente.gd reset_estado)
var nivel := 0            # o meu, pra pintar o que falta
var zen_meu := 0
var aba := 0              # 0 reset, 1 grand reset


func _init() -> void:
	super("Reset System", 230, 252)


func abrir(qual := -1) -> void:
	if qual >= 0:
		aba = qual
	centrar()
	visible = true
	trazer()
	print("TESTE reset janela aba %d %s" % [aba, estado])
	queue_redraw()


func definir(e: Dictionary) -> void:
	estado = e
	queue_redraw()


# o reset pode ser feito agora (nivel, limite e zen); o icone da barra usa sem o zen (avisa e abre a janela)
static func pode_reset(e: Dictionary, nv: int, zen := -1) -> bool:
	if not e.get("ligado", false) or e.resets >= e.limite or nv < e.nivel:
		return false
	return zen < 0 or zen >= e.zen


# 0 nada, 1 o reset liberou, 2 o grand reset (sem olhar o zen): o icone do lado da agenda pisca
static func pronto(e: Dictionary, nv: int) -> int:
	return 2 if pode_grand(e, nv) else (1 if pode_reset(e, nv) else 0)


static func pode_grand(e: Dictionary, nv: int, zen := -1) -> bool:
	if not e.get("ligado", false) or e.grand_limite <= 0 or e.grand >= e.grand_limite:
		return false
	if e.resets < e.grand_resets or nv < e.nivel:
		return false
	return zen < 0 or zen >= e.grand_zen


func _linha(y: float, nome: String, valor: String, ok := true, cor_ok := TemaJoia.TEXTO) -> void:
	texto(Vector2(22, y), nome, TemaJoia.APAGADO.lightened(0.35))
	texto(Vector2(22, y), valor, cor_ok if ok else VERMELHO, false, L - 44, HORIZONTAL_ALIGNMENT_RIGHT)


func _secao(y: float, t: String) -> void:
	texto(Vector2(14, y), t, TemaJoia.TITULO, true)
	TemaJoia.friso(self, Vector2(14, y + 14), Vector2(L - 14, y + 14), 0.5)


func _conteudo() -> void:
	var meio := L / 2
	botao("aba0", Rect2(12, TITULO + 6, meio - 15, 18), "Reset")
	botao("aba1", Rect2(meio + 3, TITULO + 6, meio - 15, 18), "Grand Reset")
	draw_rect(Rect2(12 + aba * (meio - 12), TITULO + 25, meio - 15, 2), TemaJoia.OURO3)
	var e := estado
	var y := TITULO + 34
	if not e.get("ligado", false):
		texto(Vector2(14, y + 30), "O reset esta desligado neste servidor.", TemaJoia.TEXTO, false, L - 28, HORIZONTAL_ALIGNMENT_CENTER)
		botao("fechar", Rect2((L - 60) / 2, A - 26, 60, 18), "Fechar")
		return
	draw_texture_rect(load("res://icones/hud/%s.png" % ("grand_reset" if aba == 1 else "reset")), Rect2(L - 44, y, 28, 28), false)
	if aba == 0:
		texto(Vector2(14, y + 6), "Reset:  %d / %d" % [e.resets, e.limite], Color.WHITE, true, -1, HORIZONTAL_ALIGNMENT_LEFT, 12)
		y += 30
		if e.resets >= e.limite:
			texto(Vector2(14, y + 20), "Voce chegou no maximo de resets.", TemaJoia.OURO3, false, L - 28, HORIZONTAL_ALIGNMENT_CENTER)
			if e.grand < e.grand_limite:
				texto(Vector2(14, y + 34), "Agora e o grand reset (aba ao lado).", TemaJoia.TEXTO, false, L - 28, HORIZONTAL_ALIGNMENT_CENTER)
		else:
			_secao(y, "Para o reset")
			_linha(y + 20, "Nivel", "%d / %d" % [mini(nivel, e.nivel), e.nivel], nivel >= e.nivel, VERDE)
			_linha(y + 34, "Zen", BarraBoss.milhar(e.zen), zen_meu >= e.zen, VERDE)
			_secao(y + 56, "Premio do reset")
			_linha(y + 76, "Pontos", BarraBoss.milhar(e.pontos), true, TemaJoia.OURO3)
			texto(Vector2(14, y + 92), "Os status voltam pra base e o nivel pro 10.", TemaJoia.APAGADO.lightened(0.2), false, L - 28, HORIZONTAL_ALIGNMENT_CENTER, 8)
		botao("fazer", Rect2((L - 110) / 2, A - 50, 110, 20), "Fazer reset", pode_reset(e, nivel, zen_meu))
	else:
		texto(Vector2(14, y + 6), "Grand Reset:  %d / %d" % [e.grand, e.grand_limite], Color.WHITE, true, -1, HORIZONTAL_ALIGNMENT_LEFT, 12)
		y += 30
		if e.grand >= e.grand_limite:
			texto(Vector2(14, y + 20), "Voce chegou no maximo de grand resets.", TemaJoia.OURO3, false, L - 28, HORIZONTAL_ALIGNMENT_CENTER)
		else:
			_secao(y, "Para o grand reset")
			_linha(y + 20, "Nivel", "%d / %d" % [mini(nivel, e.nivel), e.nivel], nivel >= e.nivel, VERDE)
			_linha(y + 34, "Resets", "%d / %d" % [mini(e.resets, e.grand_resets), e.grand_resets], e.resets >= e.grand_resets, VERDE)
			_linha(y + 48, "Zen", BarraBoss.milhar(e.grand_zen), zen_meu >= e.grand_zen, VERDE)
			_secao(y + 68, "Premio do grand reset")
			_linha(y + 88, "Pontos pra sempre", BarraBoss.milhar(e.grand_pontos), true, TemaJoia.OURO3)
			texto(Vector2(14, y + 104), "Os resets voltam pra 0.", TemaJoia.APAGADO.lightened(0.2), false, L - 28, HORIZONTAL_ALIGNMENT_CENTER, 8)
		botao("fazer", Rect2((L - 110) / 2, A - 50, 110, 20), "Fazer grand reset", pode_grand(e, nivel, zen_meu))
	botao("fechar", Rect2((L - 60) / 2, A - 26, 60, 18), "Fechar")


func _apertou(nome: String) -> void:
	match nome:
		"aba0", "aba1":
			aba = int(nome.substr(3))
			queue_redraw()
		"fazer":
			print("TESTE reset fazer %s" % ("grand" if aba == 1 else "reset"))
			fazer.emit(aba == 1)
			fechar()
		"fechar":
			fechar()
