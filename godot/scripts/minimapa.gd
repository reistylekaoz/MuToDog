class_name Minimapa
extends Control
# Minimapa do Tab (CNewUIMiniMap do S6): a tela inteira acima da barra escurece (85%) e
# mostra o mini_map.ozt do mapa centrado em mim, 800 pixels (na tela de 640) para os 256
# tiles, com os NPCs e portais do Minimap_WorldN.bmd. No S6 o mapa gira 45 graus (a camera
# e fixa); aqui gira com a camera, pra cima no minimapa ser pra frente na tela.
# A mais: abre com o mapa inteiro (zoom 400), os spots de monstro do OpenMU (08/11: um circulo por spot de 6, cor pelo
# nivel perto do meu, nome na dica com o mouse em cima), a roda aproxima e o
# botao direito anda ate o ponto (o caminho vai em trechos, como no clique do chao).
# Dados: ferramentas/dados_minimapa.py -> dados/minimapa.json e dados/minimapa/mapa<N>.png

signal andar(tile: Vector2i)

const ALTO := 430.0                         # a area do minimapa na tela de 640 x 480
# m_Lenth: pixels pros 256 tiles (o S6 vai de 800 a 1800); 400 e 600 a mais, pra ver os spots
const ZOOM := [400.0, 600.0, 800.0, 1000.0, 1200.0, 1400.0, 1600.0, 1800.0]

var jogo: Node                              # jogo.gd: eu, mundo, mapa_atual, meu_nivel
var _dados := {}
var _tex := {}
var _mapa_tex: Texture2D
var _mapa := -1
var _zoom := 0
var _u := 1.0                               # pixels da tela por pixel do S6
var _mouse := Vector2(-100, -100)
var _destino := Vector2i(-1, -1)
# Dungeon das 3 etapas (15/11): monstros vivos da instancia (C2 FA 22), [x, y, tipo] com 0 horda, 1 subchefe, 2 boss;
# no lugar dos spots do mapa (a instancia nao tem os spots normais)
var dungeon: Array = []
# 24/11 (dono: "uma fog no mini-mapa, que vai expandindo revelando conforme o player anda pelo mapa"): nevoa da party
# (C2 FA 24, casas de 4x4 tiles); 256 x 256 (1 pixel por tile) suavizada, alfa 1 = coberto. null fora da dungeon.
var _nevoa: ImageTexture
var _nevoa_bits := PackedByteArray()


func nevoa_dungeon(andar: int, bits: PackedByteArray) -> void:
	if andar <= 0 or bits.size() < 512:
		_nevoa = null
		_nevoa_bits = PackedByteArray()
		return
	if bits == _nevoa_bits and _nevoa:
		return
	_nevoa_bits = bits
	var img := Image.create(64, 64, false, Image.FORMAT_LA8)
	var revelados := 0
	for cy in 64:
		for cx in 64:
			var i := cy * 64 + cx
			var aberto := (bits[i >> 3] >> (i & 7)) & 1 == 1
			revelados += int(aberto)
			img.set_pixel(cx, cy, Color(0, 0, 0, 0.0 if aberto else 1.0))
	img.resize(256, 256, Image.INTERPOLATE_BILINEAR)
	_nevoa = ImageTexture.create_from_image(img)
	print("TESTE dungeon nevoa andar %d: %d casas reveladas" % [andar, revelados])
	if visible:
		queue_redraw()


func _ready() -> void:
	for n in ["mm_canto", "mm_linha", "mm_eu", "mm_portal", "mm_npc", "mm_fechar"]:
		_tex[n] = load(Inventario.PASTA + n + ".png")
	if FileAccess.file_exists("res://dados/minimapa.json"):
		_dados = JSON.parse_string(FileAccess.get_file_as_string("res://dados/minimapa.json"))
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true   # o mapa girado nao passa pra baixo da barra
	get_viewport().size_changed.connect(_ajustar)
	_ajustar()
	visible = false


func _ajustar() -> void:
	var v := get_viewport_rect().size
	var barra := HudMu.altura() * v.x / 640.0
	position = Vector2.ZERO
	size = Vector2(v.x, v.y - barra)
	_u = minf(v.x / 640.0, size.y / ALTO)
	queue_redraw()


# abre no mapa de agora; sem mini_map no cliente S6 nao abre (m_bSuccess)
func alternar(mapa: int) -> bool:
	if visible:
		visible = false
		return true
	if _mapa != mapa:
		_mapa = mapa
		var p := "res://dados/minimapa/mapa%d.png" % mapa
		_mapa_tex = load(p) if ResourceLoader.exists(p) else null
		_destino = Vector2i(-1, -1)
	if _mapa_tex == null:
		return false
	visible = true
	queue_redraw()
	return true


func _process(_d: float) -> void:
	if visible:
		if _destino.x >= 0 and jogo and jogo.eu and jogo.eu.tile == _destino:
			_destino = Vector2i(-1, -1)
		queue_redraw()


# tile -> tela: a imagem tem a coluna no Y do tile e a linha no X (como no Render do
# S6: Tx sai do PositionY, Ty do PositionX); gira com a camera
func _base() -> Transform2D:
	var k: float = ZOOM[_zoom] / 256.0 * _u
	var cam := get_viewport().get_camera_3d()
	var frente := Vector2(0, -1)
	var direita := Vector2(1, 0)
	if cam:
		var f := -cam.global_transform.basis.z
		var r := cam.global_transform.basis.x
		frente = Vector2(f.x, f.z).normalized() if Vector2(f.x, f.z).length() > 0.01 else Vector2(0, -1)
		direita = Vector2(r.x, r.z).normalized()
	# tile x+1 = (1, 0, 0) no Godot; tile y+1 = (0, 0, -1) (mundo.no_tile)
	var tx: Vector2 = Vector2(direita.dot(Vector2(1, 0)), -frente.dot(Vector2(1, 0))) * k
	var ty: Vector2 = Vector2(direita.dot(Vector2(0, -1)), -frente.dot(Vector2(0, -1))) * k
	var eu_t := Vector2(jogo.eu.tile) + Vector2(0.5, 0.5) if jogo and jogo.eu else Vector2(128, 128)
	var centro := size / 2.0
	return Transform2D(tx, ty, centro - tx * eu_t.x - ty * eu_t.y)


func _cor_nivel(nivel: int) -> Color:
	var meu: int = jogo.meu_nivel if jogo else 1
	if nivel > meu + 10:
		return Color(1, 0.3, 0.25)
	if nivel > meu - 5:
		return Color(1, 0.85, 0.3)
	return Color(0.45, 1, 0.45)


func _draw() -> void:
	if _mapa_tex == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.85))
	var t := _base()
	var f := get_theme_default_font()
	# a imagem: pixel (u, v) = tile (v / 2, u / 2), entao eixo u da imagem = tile y
	draw_set_transform_matrix(Transform2D(t.y / 2.0, t.x / 2.0, t.origin))
	draw_texture_rect(_mapa_tex, Rect2(0, 0, 512, 512), false)
	if _nevoa:
		# imagem da nevoa: pixel (u, v) = tile (u, v)
		draw_set_transform_matrix(Transform2D(t.x, t.y, t.origin))
		draw_texture_rect(_nevoa, Rect2(0, 0, 256, 256), false, Color(0.02, 0.02, 0.035, 0.96))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var m: Dictionary = _dados.get(str(_mapa), {})
	var dica := ""
	var dica_em := Vector2.ZERO
	# spots (08/11, pedido do Murilo: o mapa com os nomes todos ficava bagunçado): um circulo por spot na cor do
	# nivel, sem texto; com o mouse em cima ele acende e a dica diz o monstro, o nivel e quantos tem
	var sob := -1
	var spots: Array = m.get("spots", []) if dungeon.is_empty() else []
	for i in spots.size():
		var cr := _circulo(t, spots[i])
		if cr[0].distance_to(_mouse) <= cr[1] + 2.0 * _u:
			sob = i
	for i in spots.size():
		var s = spots[i]
		var cr := _circulo(t, s)
		var cor := _cor_nivel(s[4][-1][1])
		var aceso := i == sob
		draw_circle(cr[0], cr[1], Color(cor, 0.32 if aceso else 0.16))
		draw_arc(cr[0], cr[1], 0, TAU, 32, Color(0, 0, 0, 0.7), 2.6 * _u, true)
		draw_arc(cr[0], cr[1], 0, TAU, 32, Color(cor.lightened(0.3) if aceso else cor, 1.0 if aceso else 0.85), (1.6 if aceso else 1.1) * _u, true)
		draw_circle(cr[0], 1.3 * _u, Color(cor, 0.9))
	if sob >= 0:
		var linhas := []
		for mo in spots[sob][4]:
			linhas.append("%s · nível %d · %d monstros" % mo)
		dica = "\n".join(linhas)
		dica_em = _circulo(t, spots[sob])[0] - Vector2(0, _circulo(t, spots[sob])[1] - 6.0 * _u)
	# NPCs e portais (30, virados pelo giro do bmd). Desde 12/11 cada NPC com o icone do que ele faz (IconesNpc, os
	# mesmos de cima da cabeca; o Zoak com o estado da missao), 24 px; NPC que o bmd nao tem (os nossos) entra pelo
	# que esta no mapa agora
	var marca := ""
	if jogo and jogo.get("janela_quests_main"):
		marca = jogo.janela_quests_main.marca_mapa(_mapa)
	var npcs := []
	for mk in m.get("marcas", []):
		if mk[0] == 1:
			npcs.append([mk[1], mk[2], mk[4], -1])
			continue
		var c := t * Vector2(mk[1] + 0.5, mk[2] + 0.5)
		var lado := 30.0 * _u
		draw_set_transform(c, deg_to_rad(-float(mk[3])) + t.x.angle())
		draw_texture_rect(_tex.mm_portal, Rect2(-lado / 2, -lado / 2, lado, lado), false)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		if c.distance_to(_mouse) < lado / 2.0:
			dica = mk[4]
			dica_em = c
	if jogo and jogo.get("entidades") != null and jogo.mapa_atual == _mapa:
		for e in jogo.entidades.values():
			if is_instance_valid(e) and e is Entidade and e.icone_npc() != "":
				var ja := false
				for n in npcs:
					if absi(n[0] - e.tile.x) <= 3 and absi(n[1] - e.tile.y) <= 3:
						ja = true
						break
				if not ja:
					npcs.append([e.tile.x, e.tile.y, e.nome, e.numero])
	for n in npcs:
		var c := t * Vector2(n[0] + 0.5, n[1] + 0.5)
		var tp := IconesNpc.tipo(n[2], n[3])
		var tex := IconesNpc.textura(IconesNpc.icone(tp, marca)) if tp != "" else null
		var lado := (24.0 if tex else 15.0) * _u
		draw_texture_rect(tex if tex else _tex.mm_npc, Rect2(c - Vector2(lado, lado) / 2, Vector2(lado, lado)), false)
		if c.distance_to(_mouse) < lado / 2.0:
			dica = n[2]
			dica_em = c
	for d in dungeon:
		var c := t * Vector2(d[0] + 0.5, d[1] + 0.5)
		var tp := clampi(int(d[2]), 0, 3)
		var r: float = [2.2, 3.4, 4.8, 5.2][tp] * _u
		var cor: Color = [Color8(230, 60, 60), Color8(255, 150, 40), Color8(200, 90, 255), Color8(90, 255, 140)][tp]
		if tp == 3:
			# portal pro andar seguinte (24/11): anel verde pulsando
			var pulso := 1.0 + 0.25 * sin(Time.get_ticks_msec() / 250.0)
			draw_arc(c, r * pulso + 1.0 * _u, 0, TAU, 28, Color(0, 0, 0, 0.8), 3.4 * _u, true)
			draw_arc(c, r * pulso, 0, TAU, 28, cor, 2.0 * _u, true)
			draw_circle(c, 1.8 * _u, cor)
			if c.distance_to(_mouse) < r + 3.0 * _u:
				dica = "Portal pro próximo andar"
				dica_em = c
			continue
		draw_circle(c, r + 1.0 * _u, Color(0, 0, 0, 0.8))
		draw_circle(c, r, cor)
		if tp > 0:
			draw_arc(c, r + 2.5 * _u, 0, TAU, 20, Color(cor, 0.8), 1.2 * _u, true)
			if c.distance_to(_mouse) < r + 3.0 * _u:
				dica = "Boss da etapa" if tp == 2 else "Subchefe"
				dica_em = c
	# para onde estou indo
	if _destino.x >= 0:
		var d := t * (Vector2(_destino) + Vector2(0.5, 0.5))
		draw_line(size / 2.0, d, Color(1, 0.9, 0.4, 0.5), 1.5)
		draw_circle(d, 4.0 * _u, Color(1, 0.9, 0.4))
		draw_arc(d, 7.0 * _u, 0, TAU, 20, Color(1, 0.9, 0.4, 0.6), 1.5)
	var eu_l := 12.0 * _u
	draw_texture_rect(_tex.mm_eu, Rect2(size / 2.0 - Vector2(eu_l, eu_l) / 2.0, Vector2(eu_l, eu_l)), false)
	_moldura()
	var fechar := _rect_fechar()
	var linha := 1 if fechar.has_point(_mouse) else 0
	draw_texture_rect_region(_tex.mm_fechar, fechar, Rect2(0, 29 * linha, 36, 29))
	var ajuda := "Botao direito: andar ate la · roda: zoom · Tab ou Esc: fechar"
	var ta := int(9 * _u)
	draw_string_outline(f, Vector2(0, size.y - 12 * _u), ajuda, HORIZONTAL_ALIGNMENT_CENTER, size.x, ta, 3, Color(0, 0, 0, 0.9))
	draw_string(f, Vector2(0, size.y - 12 * _u), ajuda, HORIZONTAL_ALIGNMENT_CENTER, size.x, ta, Color(0.85, 0.85, 0.9))
	if dica != "":
		_dica(f, dica, dica_em)


# centro e raio do spot na tela: o spot de 6 (5 x 5 tiles) da um circulo de 3,5 tiles; area grande (mapa de evento)
# fica com o circulo que cabe nela. Nunca menor que 6 px da tela de 640 pra dar pra passar o mouse.
func _circulo(t: Transform2D, s: Array) -> Array:
	var c := t * Vector2((s[0] + s[2] + 1) / 2.0, (s[1] + s[3] + 1) / 2.0)
	var tiles := maxf(3.5, minf(s[2] - s[0] + 1, s[3] - s[1] + 1) / 2.0)
	return [c, maxf(tiles * t.x.length(), 6.0 * _u)]


func _rect_fechar() -> Rect2:
	return Rect2(size.x - 40 * _u, 8 * _u, 30 * _u, 25 * _u)


# cantos e linhas do mini_map_ui (35 de canto, 6 de linha)
func _moldura() -> void:
	var c := 35.0 * _u
	var l := 6.0 * _u
	var lin: Texture2D = _tex.mm_linha
	draw_texture_rect(lin, Rect2(0, 0, size.x, l), true)
	draw_texture_rect(lin, Rect2(0, size.y - l, size.x, l), true)
	draw_set_transform(Vector2(l, 0), PI / 2)
	draw_texture_rect(lin, Rect2(0, 0, size.y, l), true)
	draw_set_transform(Vector2(size.x, 0), PI / 2)
	draw_texture_rect(lin, Rect2(0, 0, size.y, l), true)
	for k in 4:
		var x := 0.0 if k % 2 == 0 else size.x
		var y := 0.0 if k < 2 else size.y
		draw_set_transform(Vector2(x, y), 0, Vector2(1 if k % 2 == 0 else -1, 1 if k < 2 else -1))
		draw_texture_rect(_tex.mm_canto, Rect2(0, 0, c, c), false)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _dica(f: Font, txt: String, em: Vector2) -> void:
	var tam := int(9 * _u)
	var linhas := txt.split("\n")
	var w := 0.0
	for li in linhas:
		w = maxf(w, f.get_string_size(li, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x)
	var h := linhas.size() * tam * 1.3
	var r := Rect2(em - Vector2(w / 2 + 4, h + 12 * _u), Vector2(w + 8, h + 4))
	draw_rect(r, Color(0, 0, 0, 0.7))
	for i in linhas.size():
		draw_string(f, r.position + Vector2(4, tam * (1.1 + 1.3 * i)), linhas[i], HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color.WHITE)


# tela -> tile (o contrario do _base)
func tile_em(tela: Vector2) -> Vector2i:
	var p := _base().affine_inverse() * tela
	return Vector2i(floori(p.x), floori(p.y))


func ir_para(tile: Vector2i) -> void:
	_destino = tile
	andar.emit(tile)


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		_mouse = ev.position
	elif ev is InputEventMouseButton and ev.pressed:
		_mouse = ev.position
		if ev.button_index == MOUSE_BUTTON_LEFT and _rect_fechar().has_point(ev.position):
			visible = false
		elif ev.button_index == MOUSE_BUTTON_RIGHT:
			var t := tile_em(ev.position)
			if t.x >= 0 and t.y >= 0 and t.x < 256 and t.y < 256:
				ir_para(t)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = mini(_zoom + 1, ZOOM.size() - 1)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = maxi(_zoom - 1, 0)
	accept_event()
	queue_redraw()
