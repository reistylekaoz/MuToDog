extends SceneTree
# Hitbox do mouse (13/11): o raio da camera contra o cilindro folgado do AlvoMouse (SelectCharacter do
# cliente), a escolha do mais no meio do clique, a prioridade monstro > jogador > NPC e o contorno
# (Contorno.aplicar poe e tira o material_overlay, devolvendo o brilho do item que estava la).
# Uso: $G --headless --path . --script res://testes/mouse_alvo.gd

var falhas := 0
# camera do jogo: de cima e de lado, uns 14 m do alvo
const CAM := Vector3(0, 10, 10)


func ok(c: bool, t: String) -> void:
	print(("ok    " if c else "FALHA ") + t)
	if not c:
		falhas += 1


# raio da camera ate o ponto p
func raio(p: Vector3) -> Array:
	var o: Vector3 = p + CAM
	return [o, (p - o).normalized()]


func pega(p: Vector3, lista: Array):
	var r := raio(p)
	return AlvoMouse.escolher(r[0], r[1], lista)


func _init() -> void:
	var pe := Vector3(100, 2, -100)
	var um := [{"e": "goblin", "pe": pe, "altura": 1.9, "tipo": "monstro"}]
	# antes: meia largura 0,45 x altura / 2 = 0,43 m na tela, so do pe a cabeca
	ok(pega(pe + Vector3(0, 1.0, 0), um) == "goblin", "no peito acerta")
	ok(pega(pe + Vector3(0.55, 1.0, 0), um) == "goblin", "0,55 m do lado acerta (antes 0,43 era o limite)")
	ok(pega(pe + Vector3(-0.55, 0.4, 0), um) == "goblin", "0,55 m do outro lado, na perna, acerta")
	ok(pega(pe + Vector3(0, 0, 0.5), um) == "goblin", "no chao 0,5 m na frente do pe acerta")
	ok(pega(pe + Vector3(0, 2.15, 0), um) == "goblin", "um palmo acima da cabeca acerta")
	ok(pega(pe + Vector3(0.9, 1.0, 0), um) == null, "0,9 m do lado nao acerta")
	ok(pega(pe + Vector3(0, 0, 1.2), um) == null, "1,2 m na frente do pe (chao) nao acerta: anda")
	ok(pega(pe + Vector3(0, 3.0, 0), um) == null, "bem acima da cabeca nao acerta")
	var r := raio(pe + Vector3(0.0, 1.0, 0))
	var s0 := AlvoMouse.acerto(r[0], r[1], pe, 1.9)
	r = raio(pe + Vector3(0.5, 1.0, 0))
	var s1 := AlvoMouse.acerto(r[0], r[1], pe, 1.9)
	ok(s0 >= 0.0 and s0 < 0.05 and s1 > 0.7 and s1 <= 1.0, "nota: 0 no centro (%.2f), perto de 1 na borda (%.2f)" % [s0, s1])
	ok(is_equal_approx(AlvoMouse.raio(1.9), 0.608), "raio do boneco de 1,9: %.3f" % AlvoMouse.raio(1.9))

	# dois monstros a 1 m: ganha o mais perto do clique, nao o primeiro da lista
	var b := pe + Vector3(1.0, 0, 0)
	var dois := [{"e": "a", "pe": pe, "altura": 1.9, "tipo": "monstro"}, {"e": "b", "pe": b, "altura": 1.9, "tipo": "monstro"}]
	ok(pega(pe + Vector3(0.3, 1.0, 0), dois) == "a", "entre dois, 0,3 do A: A")
	ok(pega(pe + Vector3(0.7, 1.0, 0), dois) == "b", "entre dois, 0,3 do B: B")
	dois.reverse()
	ok(pega(pe + Vector3(0.3, 1.0, 0), dois) == "a", "ordem da lista nao importa")
	# um atras do outro na linha do raio: o mais perto do meio; mesmo meio, o mais perto da camera
	var atras := pe - CAM.normalized() * 1.0
	var fila := [{"e": "longe", "pe": atras, "altura": 1.9, "tipo": "monstro"}, {"e": "perto", "pe": pe, "altura": 1.9, "tipo": "monstro"}]
	r = raio(pe + Vector3(0, 0.0, 0))
	ok(AlvoMouse.escolher(r[0], r[1], fila) == "perto", "na mesma linha ganha o mais perto da camera")

	# prioridade do cliente (sem Alt): monstro, jogador, NPC
	var mix := [{"e": "npc", "pe": pe, "altura": 1.9, "tipo": "npc"}, {"e": "mob", "pe": b, "altura": 1.9, "tipo": "monstro"}]
	ok(pega(pe + Vector3(0.45, 1.0, 0), mix) == "mob", "NPC e monstro sob o mouse: monstro (SelectCharacter(KIND_MONSTER) primeiro)")
	ok(pega(pe + Vector3(-0.2, 1.0, 0), mix) == "npc", "so o NPC sob o mouse: NPC")
	mix.append({"e": "jog", "pe": pe + Vector3(0.5, 0, 0), "altura": 1.9, "tipo": "jogador"})
	ok(pega(pe + Vector3(0.1, 1.0, 0), mix) == "jog", "jogador antes do NPC")

	# boss grande (Sephora, 9 m): raio cresce com a altura
	var boss := [{"e": "boss", "pe": pe, "altura": 9.0, "tipo": "monstro"}]
	ok(pega(pe + Vector3(2.5, 4.0, 0), boss) == "boss", "boss de 9 m: 2,5 m do lado acerta (raio %.2f)" % AlvoMouse.raio(9.0))
	ok(pega(pe + Vector3(3.5, 4.0, 0), boss) == null, "boss de 9 m: 3,5 m do lado nao")

	# contorno: poe nas malhas todas, guarda o brilho do item e devolve
	var no := Node3D.new()
	var corpo := MeshInstance3D.new()
	corpo.mesh = BoxMesh.new()
	no.add_child(corpo)
	var arma := MeshInstance3D.new()
	arma.mesh = BoxMesh.new()
	var brilho := StandardMaterial3D.new()
	arma.material_overlay = brilho
	no.add_child(arma)
	var efeito := MeshInstance3D.new()
	efeito.mesh = QuadMesh.new()
	efeito.material_override = StandardMaterial3D.new()
	no.add_child(efeito)
	Contorno.aplicar(no, Contorno.NPC, 1.9)
	var m := corpo.material_overlay as ShaderMaterial
	ok(m != null and m.shader == Contorno.MARCA and m.next_pass.shader == Contorno.SHADER and m.next_pass.next_pass.shader == Contorno.SHADER,
		"corpo: marca no stencil e as duas cascas")
	var cd: Color = m.next_pass.next_pass.get_shader_parameter("cor") if m else Color()
	ok(cd.g > 0.9 and cd.r < 0.5 and cd.a > 0.8, "NPC verde por dentro %s" % cd)
	var ma := arma.material_overlay as ShaderMaterial
	ok(ma != null and ma.next_pass.next_pass.next_pass == brilho, "arma: brilho do item vai depois do contorno")
	ok(efeito.material_overlay == null, "efeito (material_override) fica de fora")
	Contorno.aplicar(no, null, 1.9)
	ok(corpo.material_overlay == null and arma.material_overlay == brilho, "tirou: corpo limpo, arma com o brilho de volta")
	Contorno.aplicar(no, Contorno.MONSTRO, 1.9)
	var novo := StandardMaterial3D.new()
	arma.material_overlay = novo   # trocou o item com o mouse em cima
	Contorno.aplicar(no, null, 1.9)
	ok(arma.material_overlay == novo, "item trocado com o mouse em cima: fica o brilho novo")
	ok(Contorno.cor_de("monstro") == Contorno.MONSTRO and Contorno.cor_de("jogador") == Contorno.MONSTRO and Contorno.cor_de("guarda") == Contorno.NPC, "cores por tipo")
	no.free()
	print("falhas: %d" % falhas)
	quit(1 if falhas else 0)
