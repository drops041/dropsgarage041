class_name CamadaTinta
extends RefCounted
## (18/12) SIMULADOR DE PINTURA — a tinta que a pistola deixa na lataria.
## Uma grade 3D em volta do carro, no espaço do "corpo" do carro com as peças na posição fechada (porta aberta ou
## tirada continua sendo pintada no lugar certo). Cada célula guarda a cor da tinta (RGB, sRGB) e a espessura
## (A: 0..255 = 0..2 demãos; 1 demão = 127,5). Não depende das UVs do modelo, então funciona em qualquer carro.
## O shader da pintura (scripts/pintura.gdshader) lê a grade como textura 3D.

const CELULA := 0.035      # m: tamanho de cada célula (a tinta fica com a borda suave de ~3 cm)
const MAX_LADO := 170      # carro muito grande: a célula cresce pra grade não passar disso
const DEMAO := 127.5       # espessura de uma demão certinha, em 0..255
const TETO := 165.0        # (23/12) 1,3 demão: passou disso não engrossa mais (tinta não escorre)
const PASTA := "user://tinta/"

var origem := Vector3.ZERO         # canto mínimo da grade (espaço do corpo do carro)
var tam := Vector3.ONE             # tamanho da grade (m)
var n := Vector3i(2, 2, 2)         # células em x, y, z
var cel := CELULA
var dados := PackedByteArray()     # RGBA8, x mais rápido, depois y, depois z (uma fatia por z)
var tex: ImageTexture3D
var sujo := false                  # mudou desde a última vez que mandou pra placa de vídeo
var mudou := false                 # pintou alguma coisa desde que abriu
var cor_base := ""                 # cor do carro (cfg) quando a tinta foi feita: se o carro for pintado pelo menu, ela some
var pecas_base := {}
var _rng := RandomNumberGenerator.new()


static func nova(caixa: AABB) -> CamadaTinta:
	var c := CamadaTinta.new()
	var cx := caixa.grow(0.08)
	c.cel = maxf(CELULA, maxf(cx.size.x, maxf(cx.size.y, cx.size.z)) / MAX_LADO)
	c.n = Vector3i(maxi(2, ceili(cx.size.x / c.cel)), maxi(2, ceili(cx.size.y / c.cel)), maxi(2, ceili(cx.size.z / c.cel)))
	c.origem = cx.position
	c.tam = Vector3(c.n) * c.cel
	c.dados.resize(c.n.x * c.n.y * c.n.z * 4)   # tudo zero = sem tinta
	c._textura()
	return c


func _textura() -> void:
	tex = ImageTexture3D.new()
	tex.create(Image.FORMAT_RGBA8, n.x, n.y, n.z, false, _fatias())
	sujo = false


func _fatias() -> Array[Image]:
	var fat: Array[Image] = []
	var s := n.x * n.y * 4
	for z in n.z:
		fat.append(Image.create_from_data(n.x, n.y, false, Image.FORMAT_RGBA8, dados.slice(z * s, (z + 1) * s)))
	return fat


## manda o que mudou pra placa de vídeo (chamar umas 15 vezes por segundo no máximo)
func enviar() -> void:
	if sujo and tex:
		tex.update(_fatias())
		sujo = false


## joga tinta numa bolinha de raio 'raio' (m) em volta de 'p' (espaço do corpo do carro).
## qtd = quanto de demão cai no centro (1.0 = uma demão inteira). Arredondamento sorteado: muita passada fina
## somada dá a espessura certa (sem isso, a passada rápida nunca juntaria tinta nenhuma).
func pintar(p: Vector3, cor: Color, qtd: float, raio: float) -> void:
	var c := (p - origem) / cel - Vector3(0.5, 0.5, 0.5)
	var r := raio / cel
	var x0 := maxi(0, floori(c.x - r))
	var x1 := mini(n.x - 1, ceili(c.x + r))
	var y0 := maxi(0, floori(c.y - r))
	var y1 := mini(n.y - 1, ceili(c.y + r))
	var z0 := maxi(0, floori(c.z - r))
	var z1 := mini(n.z - 1, ceili(c.z + r))
	if x0 > x1 or y0 > y1 or z0 > z1:
		return
	var r2 := r * r
	var cr := cor.r8
	var cg := cor.g8
	var cb := cor.b8
	var base := qtd * DEMAO
	for z in range(z0, z1 + 1):
		var dz := (z - c.z) * (z - c.z)
		for y in range(y0, y1 + 1):
			var dzy := dz + (y - c.y) * (y - c.y)
			if dzy > r2:
				continue
			var linha := (z * n.y + y) * n.x
			for x in range(x0, x1 + 1):
				var d2 := dzy + (x - c.x) * (x - c.x)
				if d2 > r2:
					continue
				var add := base * (1.0 - d2 / r2)
				var i := (linha + x) * 4
				var a := dados[i + 3]
				# passou de uma demão: engrossa bem mais devagar e para no teto (a cor nova ainda cobre a antiga)
				if a > DEMAO:
					add *= 0.3
				if a >= TETO:
					var tc := minf(1.0, add / 40.0)
					dados[i] = int(lerpf(dados[i], cr, tc) + _rng.randf())
					dados[i + 1] = int(lerpf(dados[i + 1], cg, tc) + _rng.randf())
					dados[i + 2] = int(lerpf(dados[i + 2], cb, tc) + _rng.randf())
					continue
				var soma := minf(TETO + 1.0, a + add)
				var ganho := int(soma - a + _rng.randf())   # sorteio: 0,3 vira 1 em 30% das vezes
				if ganho <= 0:
					continue
				var t := float(ganho) / float(a + ganho)       # tinta nova se mistura com a que já estava
				dados[i] = int(lerpf(dados[i], cr, t) + _rng.randf() - 0.5 + 0.5)
				dados[i + 1] = int(lerpf(dados[i + 1], cg, t) + _rng.randf() - 0.5 + 0.5)
				dados[i + 2] = int(lerpf(dados[i + 2], cb, t) + _rng.randf() - 0.5 + 0.5)
				dados[i + 3] = mini(255, a + ganho)
	sujo = true
	mudou = true


## espessura (em demãos) e cor da tinta na célula mais perto de 'p'
func ler(p: Vector3) -> Array:
	var c := (p - origem) / cel
	var x := clampi(int(c.x), 0, n.x - 1)
	var y := clampi(int(c.y), 0, n.y - 1)
	var z := clampi(int(c.z), 0, n.z - 1)
	var i := ((z * n.y + y) * n.x + x) * 4
	return [dados[i + 3] / DEMAO, Color8(dados[i], dados[i + 1], dados[i + 2])]


func vazia() -> bool:
	for i in range(3, dados.size(), 4):
		if dados[i] > 0:
			return false
	return true


func limpar() -> void:
	dados.fill(0)
	sujo = true
	mudou = true


# ---------------------------------------------------------------- guardar no disco (um arquivo por carro)
## (20/12) a história guarda a tinta numa pasta própria: o NOVO JOGO apaga ela inteira
## e a pintura do modo livre não vaza pra história (nem o contrário)
static func pasta() -> String:
	return PASTA + "historia/" if Dados.modo == "historia" else PASTA


static func _arq(id: String) -> String:
	return pasta() + id + ".tinta"


## apaga toda a tinta/lixa guardada da história (NOVO JOGO)
static func apagar_historia() -> void:
	var p := PASTA + "historia/"
	var dir := DirAccess.open(p)
	if dir == null:
		return
	for arq in dir.get_files():
		DirAccess.remove_absolute(p + arq)


func salvar(id: String) -> void:
	DirAccess.make_dir_recursive_absolute(pasta())
	var f := FileAccess.open(_arq(id), FileAccess.WRITE)
	if f == null:
		return
	f.store_var({"v": 1, "o": origem, "c": cel, "n": n, "len": dados.size(),
		"d": dados.compress(FileAccess.COMPRESSION_ZSTD), "cor": cor_base, "pecas": pecas_base})
	mudou = false


static func carregar(id: String) -> CamadaTinta:
	if not FileAccess.file_exists(_arq(id)):
		return null
	var f := FileAccess.open(_arq(id), FileAccess.READ)
	if f == null:
		return null
	var v = f.get_var()
	if not (v is Dictionary) or int(v.get("v", 0)) != 1:
		return null
	var c := CamadaTinta.new()
	c.origem = v["o"]
	c.cel = float(v["c"])
	c.n = v["n"]
	c.tam = Vector3(c.n) * c.cel
	c.dados = (v["d"] as PackedByteArray).decompress(int(v["len"]), FileAccess.COMPRESSION_ZSTD)
	if c.dados.size() != c.n.x * c.n.y * c.n.z * 4:
		return null
	c.cor_base = str(v.get("cor", ""))
	c.pecas_base = v.get("pecas", {})
	c._textura()
	return c


static func apagar(id: String) -> void:
	if FileAccess.file_exists(_arq(id)):
		DirAccess.remove_absolute(_arq(id))
