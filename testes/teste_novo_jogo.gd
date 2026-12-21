extends Node
## (20/12) NOVO JOGO tem que apagar a tinta borrifada/lixa dos carros da história (e não a do modo livre)
func _ready() -> void:
	var modo0: String = Dados.modo
	Dados.modo = "livre"
	print("pasta livre: ", CamadaTinta.pasta())
	Dados.modo = "historia"
	print("pasta historia: ", CamadaTinta.pasta())
	DirAccess.make_dir_recursive_absolute(CamadaTinta.pasta())
	for id in ["teste_x", "teste_x_lixa"]:
		var f := FileAccess.open(CamadaTinta._arq(id), FileAccess.WRITE)
		f.store_string("x")
		f.close()
	Dados.modo = "livre"
	DirAccess.make_dir_recursive_absolute(CamadaTinta.pasta())
	var f2 := FileAccess.open(CamadaTinta._arq("teste_x"), FileAccess.WRITE)
	f2.store_string("x")
	f2.close()
	Dados.modo = "historia"
	print("antes: historia ", FileAccess.file_exists("user://tinta/historia/teste_x.tinta"), " lixa ", FileAccess.file_exists("user://tinta/historia/teste_x_lixa.tinta"))
	CamadaTinta.apagar_historia()
	print("depois: historia ", FileAccess.file_exists("user://tinta/historia/teste_x.tinta"), " lixa ", FileAccess.file_exists("user://tinta/historia/teste_x_lixa.tinta"), " livre ficou ", FileAccess.file_exists("user://tinta/teste_x.tinta"))
	DirAccess.remove_absolute("user://tinta/teste_x.tinta")
	Dados.modo = modo0
	get_tree().quit()
