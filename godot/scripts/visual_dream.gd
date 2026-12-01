class_name VisualDream
# Visual dos mapas no jeito do MuDream (06/11/2026, pedido do Murilo: "o mapa e graficos deles estao bem
# melhores que os nossos"). Nas prints dele o dia e claro, a sombra e suave e azulada (nunca preta) e a
# camera fica mais alta e mais longe. Aqui, sem trocar textura nem modelo:
# - piso da luz pintada (uniform piso dos shaders do mapa): o preto do TerrainLight sobe pra um azul claro
# - neblina na cor da sombra e mais rala (a escura apagava o que fica longe); efeito somado nao pega
#   neblina (fog_disabled / disable_fog), senao vira quadrado azul no chao
# - chao claro (Lorencia): lajes de marmore, trilha e entalhe em pedra clara (tile(), chao_dream.py)
# - camera do jogo mais longe e um pouco mais alta (mundo.gd LONGE e INCLINA_LONGE)
# Vale nos mapas a ceu aberto (Polido.ABERTOS) e nos fechados: primeiro os de caca ate o level 100 (FECHADOS, 06/11:
# "faca nos mapas ate o level 100"), depois todo o resto (eventos, Kalima etc., 06/11: "fazer todos os outros
# mapas") com PISO_FECHADO. Navegador e PC. ?visual=classico volta o de antes.

static var ligado := true
# piso por mapa (mundo = mapa + 1); o que nao esta aqui usa PISO
const PISO := Color(0.46, 0.50, 0.60)
const PISO_MAPA := {
	3: Color(0.30, 0.34, 0.46),   # Devias: a neve ja e clara, so tira o preto
}
# fechados de caca ate o level 100 (nivel dos monstros no banco do OpenMU): sem breu, mas com sombra escura pra
# seguir parecendo masmorra; a neblina fica escura (so mais rala)
const FECHADOS := {
	2: Color(0.44, 0.43, 0.46),   # Deep Dungeon (11/11: 0.56 deixou dourado e estourado; o MuDream e pedra cinza com tocha quente)
	5: Color(0.31, 0.31, 0.40),   # Lost Tower (47 a 66)
	8: Color(0.20, 0.26, 0.34),   # Atlans (43 a 74), embaixo d'agua
	# do resto, os que nascem quase pretos (textura e luz pintada escuras) pedem piso mais alto
	10: Color(0.50, 0.52, 0.62),  # Devil Square
	32: Color(0.50, 0.48, 0.58),  # Land of Trials
	40: Color(0.50, 0.52, 0.60),  # Refinery Tower (Kanturu Event)
	43: Color(0.38, 0.36, 0.42),  # Balgass Refuge
	65: Color(0.38, 0.36, 0.42),  # Duel Arena
}
# cor da textura por mapa: [quanto tira da cor 0..1, tinta] (a luz da tocha segue quente)
const TOM := {
	2: [0.5, Color(1.0, 0.97, 0.94)],   # Deep Dungeon: a textura do S20 e amarela; no MuDream a pedra e cinza-marrom
}
# o resto dos fechados (eventos, Kalima, Balgass, Doppelganger, Imperial...)
const PISO_FECHADO := Color(0.26, 0.27, 0.34)
const NEBLINA := 0.006
const NEBLINA_FUNDO := [11]   # neblina na cor do fundo (Ambiente.CEU): a Crimson Icarus e vermelha, a azul lavava
const LONGE := 26.0
const INCLINA_LONGE := 49.0   # 09/11: era 54; o Murilo pediu a camera um pouco mais baixa


static func ler(p: Dictionary) -> void:
	ligado = str(p.get("visual", "")) != "classico"


static func vale(numero: int) -> bool:
	return ligado and numero > 0


static func piso(numero: int) -> Color:
	if not vale(numero):
		return Color(0, 0, 0)
	if numero in Polido.ABERTOS:
		return PISO_MAPA.get(numero, PISO)
	return FECHADOS.get(numero, PISO_FECHADO)


# textura do chao: a clara de dados/mundo<N>/dream/tiles/ (ferramentas/chao_dream.py) quando existe
static func tile(mundo: Node3D, i: int) -> String:
	var p: String = mundo.pasta + "dream/tiles/%d.png" % i
	if vale(mundo.numero) and ResourceLoader.exists(p):
		return p
	return mundo.pasta + "tiles/%d.png" % i


# no _ready do mundo (e de novo quando o chao e refeito no trocar_luz)
static func aplicar(mundo: Node3D) -> void:
	var c := piso(mundo.numero)
	var v := Vector3(c.r, c.g, c.b)
	var tom: Array = TOM.get(mundo.numero, [0.0, Color(1, 1, 1)]) if vale(mundo.numero) else [0.0, Color(1, 1, 1)]
	var tinta := Vector3(tom[1].r, tom[1].g, tom[1].b)
	var t := mundo.mu.get_node_or_null("Terreno") as MeshInstance3D
	if t:
		(t.material_override as ShaderMaterial).set_shader_parameter("piso", v)
		(t.material_override as ShaderMaterial).set_shader_parameter("cinza", tom[0])
		(t.material_override as ShaderMaterial).set_shader_parameter("tinta", tinta)
	for g in mundo.mu.get_children():
		if g.name.begins_with("Grama") and g is MeshInstance3D:
			((g as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("piso", v)
	for m: ShaderMaterial in mundo.materiais.values():
		m.set_shader_parameter("piso", v)
		m.set_shader_parameter("cinza", tom[0])
		m.set_shader_parameter("tinta", tinta)
	if not vale(mundo.numero):
		return
	var env: Environment = (mundo.get_node("WorldEnvironment") as WorldEnvironment).environment
	if mundo.numero in NEBLINA_FUNDO:
		env.fog_light_color = Ambiente.CEU[mundo.numero]
	elif mundo.numero in Polido.ABERTOS:
		env.fog_light_color = c.darkened(0.2)
	env.fog_density = NEBLINA
	print("TESTE visual dream mundo=%d piso=%s" % [mundo.numero, v])
