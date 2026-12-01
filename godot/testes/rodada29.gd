extends SceneTree
# Rodada 29 (13/11, pet separado da montaria): casa 239 = pet (anjo, imp e os pets de cash), casa 8 = montaria
# (Uniria, Dinorant, Dark Horse, Fenrir). Confere os slots dos itens (itens_info.json, do banco), a casa nova no
# inventario, a leitura da aparencia com os dois juntos (openmu-pet-slot.patch) e as pecas azuis das casas.
# Ao vivo: testes/rodada29_vivo.sh. Uso: Godot --headless --path . -s testes/rodada29.gd   (falhas: 0)

var falhas := 0

func ok(c: bool, t: String) -> void:
	print(("ok    " if c else "FALHA ") + t)
	if not c:
		falhas += 1

func it(g: int, n: int) -> Dictionary:
	return {"grupo": g, "numero": n, "nivel": 0}

func ap(b5: int, b10 := 0, b12 := 0, b16 := 0, b17 := 0) -> Dictionary:
	var a := PackedByteArray()
	a.resize(18)
	a.fill(0)
	a[5] = b5
	a[10] = b10
	a[12] = b12
	a[16] = b16
	a[17] = b17
	return ClienteMU.aparencia(a)

func _initialize() -> void:
	# slots vindos do banco (pet_slot_openmu.py): pet so no 239, montaria so no 8
	for n in [0, 1, 64, 65, 67, 80, 106, 123]:
		ok(ItensMU.slots(it(13, n)) == [239], "13,%d (%s) veste so na casa do pet (%s)" % [n, ItensMU.nome(it(13, n)), ItensMU.slots(it(13, n))])
	for n in [2, 3, 4, 37]:
		ok(ItensMU.slots(it(13, n)) == [8], "13,%d (%s) veste so na casa da montaria (%s)" % [n, ItensMU.nome(it(13, n)), ItensMU.slots(it(13, n))])

	# inventario: a casa nova
	ok(Inventario.PET == 239 and Inventario.EQUIP.has(239), "casa 239 no inventario")
	ok(Inventario.vestido(239) and Inventario.vestido(8) and not Inventario.vestido(240), "239 e 8 contam como vestidos")
	ok(Inventario.NOMES_SLOT[8] == "montaria" and Inventario.NOMES_SLOT[239] == "pet", "nomes: montaria e pet")
	var r8: Array = Inventario.EQUIP[8]
	var rp: Array = Inventario.EQUIP[239]
	var a8 := Rect2(r8[0], r8[1], r8[2], r8[3])
	var ap_ := Rect2(rp[0], rp[1], rp[2], rp[3])
	ok(rp[2] == 28 and rp[3] == 28, "casa do pet 28 x 28, como colar e brinco")
	ok(Rect2(0, 0, 190, 200).encloses(ap_), "casa do pet dentro da area do equipamento")
	var inv := Inventario.new()
	ok(inv._equip_em(ap_.get_center()) == 239, "clique no meio da casa do pet acha o 239")
	ok(inv._equip_em(a8.position + Vector2(10, 30)) == 8, "clique na montaria acha o 8")
	inv.free()
	for n in ["inv_montaria", "inv_pet_voa"]:
		var t := HudMu.peca_nova(n)
		ok(t != null, "peca azul %s (%s)" % [n, t.get_size() if t else "-"])

	# aparencia com os dois juntos (AppearanceSerializer com AddCompanionPet)
	var e := ap(0, 0, 0x04)
	ok(e.get(239, "") == "13,0" and e.get(8, "") == "13,37", "anjo + Fenrir: %s / %s" % [e.get(239, "-"), e.get(8, "-")])
	e = ap(1, 0, 0, 0, 0x02)
	ok(e.get(239, "") == "13,1" and e.get(8, "") == "13,2", "imp + Uniria (bit 1 do 17): %s / %s" % [e.get(239, "-"), e.get(8, "-")])
	e = ap(2)
	ok(not e.has(239) and e.get(8, "") == "13,2", "so Uniria (2 no byte 5)")
	e = ap(3)
	ok(not e.has(239) and not e.has(8), "nada nas duas casas")
	e = ap(3, 0x01, 0, 0x20)
	ok(e.get(239, "") == "13,64" and e.get(8, "") == "13,3", "Demon + Dinorant: %s / %s" % [e.get(239, "-"), e.get(8, "-")])
	e = ap(0, 0, 0x01)
	ok(e.get(239, "") == "13,0" and e.get(8, "") == "13,4", "anjo + Dark Horse")
	e = ap(1, 0, 0x04, 0x02)
	ok(e.get(239, "") == "13,1" and e.get(8, "") == "13,37" and e.get("fenrir", "") == "blue", "imp + Fenrir azul")

	# o Chaos Castle tira os dois
	var d := ChaosCastle.vestido_no_caos("classe_dk", {8: "13,37", 239: "13,0", "niveis": {}})
	ok(not d.has(8) and not d.has(239), "no Chaos Castle somem montaria e pet")
	print("falhas: %d" % falhas)
	quit(1 if falhas else 0)
