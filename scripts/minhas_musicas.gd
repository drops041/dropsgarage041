extends RefCounted
## (30/12) MINHAS MÚSICAS: o jogador põe as músicas dele numa pasta do computador e elas entram no rádio do jogo.
## O jogo só lê o arquivo que já está no PC de quem joga: nenhuma música de artista vai junto com o jogo.
## Pasta: Músicas\Drops Garage (o botão PASTA do painel do som abre ela). Aceita mp3, ogg e wav, e pastas dentro dela.
const TIPOS := ["mp3", "ogg", "wav"]
const MAIOR := 200 * 1024 * 1024          # arquivo maior que isso fica de fora: ia inteiro pra memória
const TETO := 500


static func vale() -> bool:
	return OS.has_feature("pc")


static func pasta() -> String:
	if OS.has_environment("DROPS_MUSICAS"):       # testes
		return OS.get_environment("DROPS_MUSICAS")
	var m := OS.get_system_dir(OS.SYSTEM_DIR_MUSIC)
	return (m if m != "" else OS.get_user_data_dir()).path_join("Drops Garage")


## [[caminho, nome], ...] em ordem alfabética
static func listar() -> Array:
	var r := []
	if vale():
		_olhar(pasta(), r, 0)
		r.sort_custom(func(a, b): return str(a[1]).naturalnocasecmp_to(str(b[1])) < 0)
	return r


static func _olhar(d: String, r: Array, fundo: int) -> void:
	if not DirAccess.dir_exists_absolute(d):
		return
	for f in DirAccess.get_files_at(d):
		if r.size() >= TETO:
			return
		if f.get_extension().to_lower() in TIPOS:
			r.append([d.path_join(f), f.get_basename().replace("_", " ").strip_edges()])
	if fundo < 2:
		for s in DirAccess.get_directories_at(d):
			_olhar(d.path_join(s), r, fundo + 1)


## lê o arquivo (roda fora do quadro do jogo, pra não travar). null = não deu pra ler
static func ler(arq: String) -> AudioStream:
	var f := FileAccess.open(arq, FileAccess.READ)
	if f == null or f.get_length() < 1000 or f.get_length() > MAIOR:
		return null
	f.close()
	var st: AudioStream
	match arq.get_extension().to_lower():
		"mp3": st = AudioStreamMP3.load_from_file(arq)
		"ogg": st = AudioStreamOggVorbis.load_from_file(arq)
		"wav": st = AudioStreamWAV.load_from_file(arq)
	return st if st and st.get_length() > 1.0 else null


## abre a pasta no Windows, criando se ainda não existir
static func abrir_pasta() -> void:
	var p := pasta()
	DirAccess.make_dir_recursive_absolute(p)
	var aviso := p.path_join("COLOQUE SUAS MUSICAS AQUI.txt")
	if not FileAccess.file_exists(aviso):
		var f := FileAccess.open(aviso, FileAccess.WRITE)
		if f:
			f.store_string("Coloque aqui as músicas que você quer ouvir no Drops Garage Racha (mp3, ogg ou wav).\r\nPode separar em pastas. Depois é só voltar pro jogo: elas aparecem no botão SOM.\r\n")
	OS.shell_open(p)
