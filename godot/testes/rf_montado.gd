extends SceneTree
# Rage Fighter montado (17/11, o Murilo: "ao atacar usando uma montaria, o RF pode simplesmente sumir com a montaria
# [...] e ela volta sozinha quando fica 3 seg fora de combate"): golpe ou skill guarda a montaria (some, montado()
# falso, luta a pe), cada golpe renova os 3 s, andar nao conta, e depois de 3 s sem atacar ela volta. Outras classes
# seguem montadas. A montaria de mentira (um Node3D) fica no lugar do modelo, que no -s nao carrega.
# Uso: Godot --headless --path . -s testes/rf_montado.gd   (falhas: 0)

var falhas := 0

func ok(c: bool, t: String) -> void:
	print(("ok    " if c else "FALHA ") + t)
	if not c:
		falhas += 1


func _montado(modelo: String) -> Boneco:
	var b := Boneco.novo(modelo)
	root.add_child(b)
	var m := Boneco.new()
	b.add_child(m)
	b.montaria = m
	b._jeito_montaria = "fenrir"
	b._equip[8] = "13,37"
	return b


func _passa(b: Boneco, seg: float) -> void:
	var t := 0.0
	while t < seg:
		b._process(0.1)
		t += 0.1


func _initialize() -> void:
	var rf := _montado("classe_rf")
	ok(rf.montado() and rf.montaria.visible, "RF no Fenrir: montado")
	rf.tocar("anda")
	ok(rf.montado(), "andar nao guarda a montaria")
	rf.tocar("rf_estocada")
	ok(not rf.montado() and not rf.montaria.visible, "Killing Blow: a montaria some e luta a pe")
	ok(rf.acao == "rf_estocada", "toca a acao a pe (esta %s)" % rf.acao)
	_passa(rf, 2.0)
	ok(rf.montaria_guardada(), "2 s depois: segue guardada")
	rf.tocar("ataque")
	_passa(rf, 2.0)
	ok(rf.montaria_guardada(), "golpe comum renova: 2 s depois do golpe, segue guardada")
	_passa(rf, 1.2)
	ok(rf.montado() and rf.montaria.visible, "3 s sem atacar: a montaria volta")
	rf.tocar("rf_lado_escuro")
	ok(not rf.montado(), "Dark Side tambem guarda")
	rf.vestir({})
	ok(not rf.montaria_guardada(), "tirou o chifre: nada guardado")
	var dk := _montado("classe_dk")
	dk.tocar("ataque")
	ok(dk.montado() and dk.montaria.visible, "DK no Fenrir ataca montado (so o RF guarda)")
	rf.free()
	dk.free()
	print("falhas: %d" % falhas)
	quit(1 if falhas else 0)
