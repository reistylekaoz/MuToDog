class_name PainelDungeon
extends JanelaMU
# Painel da Dungeon das 3 etapas no canto inferior direito (15/11/2026, pedido do Murilo: "tem um painel no canto
# direito inferior avisando isso e um botão pra iniciar a DG quando o lider quiser, esse painel serve pra mostrar
# quantos monstros estão ativos no mapa"). Le o C1 FA 20 do servidor (DungeonEtapasContext, a cada segundo):
# esperando a party (contagem dos 2 min e o botao Iniciar so pro lider), jogando (etapa, chefes derrotados e monstros
# vivos; 24/11) e o fim (com a contagem até Lorencia, 24/11).
# Some 3 s depois do ultimo pacote (saiu da dungeon). Tema 3 pela JanelaMU (ESTILO_HUD.md).

signal iniciar

const LARG := 160.0
const DIF := ["Fácil", "Normal", "Difícil", "Infernal", "Hardcore"]
var d := {}
var minimapa: Minimapa
var _ultimo_ms := -100000
var _fechou_no := -1           # o X esconde ate o estado mudar


func _init() -> void:
	super("Dungeon", LARG, 92)
	visible = false


func _ajustar() -> void:
	if not is_inside_tree():
		return
	var v := get_viewport_rect().size
	_esc = minf(v.x / 640.0, v.y / 480.0)
	var w := v.x / _esc
	var h := v.y / _esc
	var barra := HudMu.altura() * v.x / 640.0 / _esc
	pos = Vector2(w - L - 6, h - barra - A - 6)
	scale = Vector2(_esc, _esc)
	size = Vector2(L, A)
	position = pos * _esc
	queue_redraw()


func atualizar(nd: Dictionary) -> void:
	var antes := int(d.get("estado", -1))
	d = nd
	_ultimo_ms = Time.get_ticks_msec()
	titulo = "Dungeon · " + DIF[clampi(int(d.get("dificuldade", 1)), 0, 4)]
	if int(d.estado) != antes:
		print("TESTE dungeon painel estado %d (lider %s, dificuldade %d)" % [d.estado, d.lider, d.dificuldade])
	if int(d.estado) != _fechou_no:
		_fechou_no = -1
		visible = true
	queue_redraw()


func fechar() -> void:
	_fechou_no = int(d.get("estado", -1))
	visible = false


func _process(_dt: float) -> void:
	if not d.is_empty() and Time.get_ticks_msec() - _ultimo_ms > 3000:
		d = {}
		visible = false
		if minimapa:
			minimapa.dungeon = []
			minimapa.nevoa_dungeon(0, PackedByteArray())


func _conteudo() -> void:
	if d.is_empty():
		return
	var w := largura_dentro()
	var e := int(d.estado)
	if e == 0:
		var s := int(d.segundos)
		texto(dentro(0, 2), "A party tem até 2 minutos pra entrar", TemaJoia.APAGADO, false, w, HORIZONTAL_ALIGNMENT_CENTER, 8)
		texto(dentro(0, 22), "%d:%02d" % [s / 60, s % 60], TemaJoia.OURO, true, w, HORIZONTAL_ALIGNMENT_CENTER, 18)
		if d.lider:
			botao("iniciar", Rect2(dentro((w - 90) / 2.0, 46), Vector2(90, 16)), "Iniciar agora")
		else:
			texto(dentro(0, 50), "O líder da party inicia", TemaJoia.APAGADO, false, w, HORIZONTAL_ALIGNMENT_CENTER, 8)
	elif e == 1:
		# 24/11: chefes em pontos sorteados do andar; o portal abre onde cai o ultimo
		var total := int(d.chefes)
		var mortos := mini(int(d.mortos), total)
		texto(dentro(0, 2), "Etapa %d de 3  ·  %d monstros" % [int(d.etapa), int(d.vivos)], TemaJoia.TITULO, false, w, HORIZONTAL_ALIGNMENT_CENTER, 9)
		texto(dentro(0, 22), "%d de %d" % [mortos, total], TemaJoia.OURO, true, w, HORIZONTAL_ALIGNMENT_CENTER, 18)
		var dica := "chefes derrotados · procure no mapa (Tab)"
		if total > 0 and mortos >= total:
			dica = "portal aberto: entre nele" if int(d.etapa) < 3 else "todos os chefes derrotados"
		texto(dentro(0, 50), dica, TemaJoia.APAGADO, false, w, HORIZONTAL_ALIGNMENT_CENTER, 8)
	else:
		# 24/11: segundos = quanto falta pra ir pra Lorencia
		var s := int(d.segundos)
		texto(dentro(0, 2), "Dungeon concluída", TemaJoia.OURO, true, w, HORIZONTAL_ALIGNMENT_CENTER, 11)
		if s > 0:
			texto(dentro(0, 20), "%d:%02d" % [s / 60, s % 60], TemaJoia.OURO, true, w, HORIZONTAL_ALIGNMENT_CENTER, 16)
			texto(dentro(0, 44), "Pegue as caixas: depois disso, Lorencia", TemaJoia.APAGADO, false, w, HORIZONTAL_ALIGNMENT_CENTER, 8)
		else:
			texto(dentro(0, 32), "Pegue as caixas antes de sair", TemaJoia.APAGADO, false, w, HORIZONTAL_ALIGNMENT_CENTER, 8)


func _apertou(nome: String) -> void:
	if nome == "iniciar":
		print("TESTE dungeon iniciar")
		iniciar.emit()
