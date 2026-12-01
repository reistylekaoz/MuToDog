class_name IconesNpc
# Icone de cada NPC (12/11, pedido do Murilo, no jeito da MuDream): em cima da cabeca, com o nome sempre a mostra, e
# no minimapa. O tipo sai do nome (vale pro nome do monstros.json e pro do Minimap_WorldN.bmd, que as vezes muda);
# quem da missao (Zoak) mostra o estado: "!" pra pegar, V apagado em andamento, V aceso pra entregar.
# Os desenhos: ferramentas/icones/icones_npc.py -> icones/npc/<tipo>.png

# [pedacos do nome em minusculo, tipo]: o primeiro que bater vale
const REGRAS := [
	[["zoak"], "quest"],
	[["guardiao da dungeon"], "evento"],
	[["guild"], "guilda"],
	[["gens"], "gens"],
	[["vault", "safety guardian", "storage"], "bau"],
	[["chaos goblin", "chaos card", "osbourne", "lahap", "seed ", "jerridon", "elphis"], "caos"],
	[["potion", "barmaid", "supplier", "silvia"], "pocao"],
	[["weapons", "blacksmith", "craftsman", "zienna", "bolo", "rhea"], "armas"],
	[["mage", "wizard", "izabel", "marce", "lala", "priest", "sevina", "sebina", "devin", "oracle"], "magia"],
	[["elf soldier", "phantom soldier", "skill soldier", "leo the helper"], "buff"],
	[["charon", "archangel", "arch.", "gatekeeper", "titus", "mirage", "werewolf", "quarrel", "quarel", "lugard",
		"illusion", "jerint", "david", "gateway"], "evento"],
	[["merchant", "goods", "moss", "thompson", "christine", "julia", "market", "jeweler", "delgado", "firecracker",
		"fireworks", "leina", "natasha", "alex"], "loja"],
	[["guard"], "guarda"],
]
# numeros que sao objeto do mapa e nao gente (portao de Kalima, altares do Crywolf, coroa e alavancas do castelo,
# arvore e bonecos de evento): ficam como antes, sem icone e com o nome so com o mouse em cima
const OBJETOS := [[152, 158], [204, 222], [451, 451], [467, 477]]

static var _tex := {}


static func tipo(nome: String, numero := -1) -> String:
	for o in OBJETOS:
		if numero >= o[0] and numero <= o[1]:
			return ""
	var n := nome.to_lower()
	for r in REGRAS:
		for p: String in r[0]:
			if n.contains(p):
				return r[1]
	return "conversa"


static func textura(t: String) -> Texture2D:
	if t == "":
		return null
	if not _tex.has(t):
		var c := "res://icones/npc/%s.png" % t
		_tex[t] = load(c) if ResourceLoader.exists(c) else null
	return _tex[t]


# o icone que vale agora: quem da missao troca pelo estado da missao do mapa (marca de JanelaQuestsMain)
static func icone(t: String, marca_quest: String) -> String:
	if t == "quest":
		return marca_quest if marca_quest != "" else "conversa"
	return t
