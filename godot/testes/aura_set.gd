extends SceneTree
# Confere sem tela o efeito do set completo e do ancient: nivel do set (CheckFullSet), set ancient
# inteiro, bits de excelente e ancient na aparencia (C2 12), camadas do BrilhoMU e o AuraSet ligando.
# Uso: $G --headless --script res://testes/aura_set.gd   (termina com "falhas: 0")

var falhas := 0


func igual(nome: String, tem, quer) -> void:
	if tem != quer:
		falhas += 1
		print("FALHA %s: %s (queria %s)" % [nome, tem, quer])
	else:
		print("ok %s: %s" % [nome, tem])


func item(g: int, n: int, anc: int) -> Dictionary:
	return {"grupo": g, "numero": n, "nivel": 0, "exc": 0, "anc": anc, "opcao": 0}


func _init() -> void:
	# CheckFullSet
	var dk := {2: "7,29", 3: "8,29", 4: "9,29", 5: "10,29", 6: "11,29"}
	igual("DK +11 inteiro", Boneco.nivel_do_set(dk, {2: 11, 3: 11, 4: 11, 5: 11, 6: 11}, "classe_dk"), 11)
	igual("menor nivel manda", Boneco.nivel_do_set(dk, {2: 13, 3: 11, 4: 15, 5: 13, 6: 13}, "classe_dk"), 11)
	igual("uma peca +8", Boneco.nivel_do_set(dk, {2: 13, 3: 8, 4: 15, 5: 13, 6: 13}, "classe_dk"), 0)
	var misturado := dk.duplicate()
	misturado[4] = "9,30"
	igual("peca de outro set", Boneco.nivel_do_set(misturado, {2: 11, 3: 11, 4: 11, 5: 11, 6: 11}, "classe_dk"), 0)
	var sem_elmo := dk.duplicate()
	sem_elmo.erase(2)
	var nv := {3: 13, 4: 13, 5: 13, 6: 13}
	igual("DK sem elmo", Boneco.nivel_do_set(sem_elmo, nv, "classe_dk"), 0)
	igual("DL sem elmo", Boneco.nivel_do_set(sem_elmo, nv, "classe_dl"), 13)
	igual("MG sem elmo", Boneco.nivel_do_set(sem_elmo, nv, "classe_mg"), 13)
	var sem_luva := dk.duplicate()
	sem_luva.erase(5)
	igual("RF sem luva", Boneco.nivel_do_set(sem_luva, {2: 10, 3: 10, 4: 10, 6: 10}, "classe_rf"), 10)

	# set ancient inteiro: Anonymous's (6,0 no 1o set; 7,5 9,5 11,5 no 2o)
	var anon := [item(6, 0, 1), item(7, 5, 2), item(9, 5, 2), item(11, 5, 2)]
	igual("Anonymous inteiro", DicaItem.ancient_completo(anon), true)
	igual("Anonymous sem escudo", DicaItem.ancient_completo(anon.slice(1)), false)
	igual("peca ancient", DicaItem.e_ancient(item(7, 5, 2)), true)
	igual("peca comum", DicaItem.e_ancient(item(7, 5, 0)), false)

	# aparencia: DK com elmo e armadura 29 excelentes, bota ancient, set ancient inteiro
	var a := PackedByteArray()
	a.resize(18)
	a.fill(0)
	a[0] = 1 << 5
	a[1] = 0xFF
	a[2] = 0xFF
	a[12] = 0xF0
	a[13] = 0xF0
	a[10] = 0x80 | 0x40 | 0x01   # 0x01 = Dinorant, nao e excelente
	a[11] = 0x08 | 0x01
	var e: Dictionary = ClienteMU.aparencia(a)
	igual("exc elmo", e.exc.get(2, false), true)
	igual("exc armadura", e.exc.get(3, false), true)
	igual("exc calca", e.exc.get(4, false), false)
	igual("anc bota", e.anc.get(6, false), true)
	igual("ancient inteiro", e.anc_completo, true)

	# BrilhoMU: ancient vai no next_pass do brilho do nivel; excelente vira copia da malha
	var pai := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	pai.add_child(mi)
	BrilhoMU.aplicar(pai, "8,29", 11, false, true)
	var ov := mi.material_overlay as ShaderMaterial
	igual("ancient no next_pass", ov != null and ov.next_pass != null and ov.next_pass.shader.resource_path.ends_with("brilho_ancient.gdshader"), true)
	BrilhoMU.aplicar(pai, "8,29", 0, false, true)
	igual("ancient sem nivel", (mi.material_overlay as ShaderMaterial).shader.resource_path.ends_with("brilho_ancient.gdshader"), true)
	BrilhoMU.aplicar(pai, "8,29", 11, true, true)
	igual("excelente ganha do ancient", (mi.material_overlay as ShaderMaterial).next_pass, null)
	igual("copia do excelente", pai.get_child_count(), 2)
	BrilhoMU.aplicar(pai, "8,29", 11, true, false)
	igual("copia nao duplica", pai.get_child_count(), 2)
	BrilhoMU.aplicar(pai, "8,29", 11, false, false)
	await process_frame
	igual("copia sai", pai.get_child_count(), 1)
	igual("asa nao brilha excelente", BrilhoMU.excelente_brilha("12,0"), false)
	pai.free()

	# AuraSet liga e desliga pelo vestir
	root.add_child(ModelosMU.new())
	var mundo := Node3D.new()
	root.add_child(mundo)
	var b := Boneco.novo("classe_dk")
	mundo.add_child(b)
	var eq := dk.duplicate()
	eq["niveis"] = {2: 13, 3: 13, 4: 13, 5: 13, 6: 13}
	b.vestir(eq)
	igual("aura ligou", b._aura != null, true)
	igual("aura nivel", b._aura.nivel if b._aura else 0, 13)
	for i in 120:
		await process_frame
	var pecas := 0
	for c in mundo.get_children():
		if c is EfeitoMU:
			pecas += (c as EfeitoMU).pecas.size()
	print("pecas no ar: %d" % pecas)
	igual("tem pecas no ar", pecas > 6, true)
	eq["niveis"] = {2: 13, 3: 8, 4: 13, 5: 13, 6: 13}
	b.vestir(eq)
	igual("aura desligou", b._aura, null)
	eq["anc_completo"] = true
	b.vestir(eq)
	igual("aura do ancient", b._aura != null and b._aura.ancient_completo and b._aura.nivel == 0, true)

	print("falhas: %d" % falhas)
	quit(1 if falhas else 0)
