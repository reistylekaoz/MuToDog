extends SceneTree
# Login de verdade no OpenMU ORIGINAL (../servidor-original.sh) pelo tunel do launcher do MuMain:
# cliente -> socket Unix do tunel (MU_TUNEL_UNIX do OpenMU-MuMain) -> wss /ws/<porta> -> sockmu/<porta>.
# Rodar: bash testes/original_tunel.sh   (sai 0 quando entra no jogo)

var cli: ClienteMU


func _init() -> void:
	cli = ClienteMU.new()
	root.add_child.call_deferred(cli)
	cli.servidores.connect(func(l):
		print("TESTE servidores: ", l)
		cli.pedir_servidor(l[0].id))
	cli.personagens.connect(func(l):
		print("TESTE personagens: ", l.map(func(p): return p.nome))
		if l.is_empty():
			quit(1)
		else:
			cli.escolher(l[0].nome))
	cli.entrou.connect(func(info):
		print("TESTE entrou em %d,%d mapa %d" % [info.x, info.y, info.mapa])
		quit(0))
	cli.estado_mudou.connect(func(e, t):
		print("TESTE estado %s %s" % [e, t])
		if e.begins_with("erro"):
			quit(1))
	cli.entrar("test0", "test0")
	cli.conectar.call_deferred("127.127.127.127", int(OS.get_environment("MU_PORTA")) if OS.get_environment("MU_PORTA") != "" else 44505)
