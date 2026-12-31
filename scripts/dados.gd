extends Node
## Dados do jogo (autoload "Dados"): carros, cores, rodas e a configuração salva de cada carro.

const CORES := [["Branco", "#f1f0ec"], ["Prata", "#b9bdc2"], ["Preto", "#111214"], ["Cinza Quartzo", "#58625f"],
	["Azul Petróleo", "#3b6470"], ["Azul Marinho", "#1b2a48"], ["Vermelho", "#b5121b"], ["Amarelo Drops", "#ffcf00"],
	["Verde Limão", "#76cc2a"], ["Roxo", "#5a2a88"], ["Laranja", "#e8641c"], ["Rosa", "#e45a9c"]]
## (18/12) paleta grande da pistola de pintura (as do menu antigo + as de oficina de verdade)
const CORES_TINTA := [["Branco", "#f1f0ec"], ["Branco Gelo", "#e6e8e8"], ["Branco Pérola", "#f4efe6"], ["Prata", "#b9bdc2"],
	["Cinza Platinum", "#8e9399"], ["Cinza Quartzo", "#58625f"], ["Grafite", "#3a3d42"], ["Preto", "#111214"],
	["Vermelho", "#b5121b"], ["Vermelho Ferrari", "#d40000"], ["Vinho", "#5c0f1e"], ["Laranja", "#e8641c"],
	["Amarelo Drops", "#ffcf00"], ["Amarelo Ouro", "#d9a400"], ["Verde Limão", "#76cc2a"], ["Verde Militar", "#4b5a35"],
	["Verde Água", "#3fbfa0"], ["Verde Escuro", "#15402b"], ["Azul Bebê", "#8fc3ea"], ["Azul Royal", "#1f4fd1"],
	["Azul Petróleo", "#3b6470"], ["Azul Marinho", "#1b2a48"], ["Roxo", "#5a2a88"], ["Lilás", "#a98bd6"],
	["Rosa", "#e45a9c"], ["Rosa Bebê", "#f2b6cf"], ["Pink", "#ff2f92"], ["Bege", "#cdb894"],
	["Marrom", "#5a3b25"], ["Bronze", "#8a5a2b"], ["Cobre", "#b0643a"], ["Champanhe", "#d8c59e"]]
## acabamento da tinta: [id, nome, cor do reflexo padrão]
const ACABAMENTOS_TINTA := [["metal", "Metálico"], ["brilho", "Sólido (brilho)"], ["perola", "Perolizado"],
	["camaleao", "Camaleão"], ["fosco", "Fosco"], ["cromado", "Cromado"]]
const CORES2 := [["Roxo", "#c99cf0"], ["Azul", "#6ea6ff"], ["Verde", "#5ff0b0"], ["Rosa", "#ff7ad1"], ["Dourado", "#f0c45a"], ["Ciano", "#2be7ff"],
	["Vermelho", "#ff4a4a"], ["Laranja", "#ff9a3c"], ["Prata", "#e8ecf2"], ["Pérola Rosa", "#ffc2e2"], ["Verde-Roxo", "#7dffb5"], ["Lilás", "#d8b8ff"]]
const ACABAMENTOS := [["metal", "Metálico"], ["brilho", "Brilho"], ["perola", "Pérola"], ["fosco", "Fosco"], ["camaleao", "Camaleão"], ["cromado", "Cromado"]]
const CORES_INTERIOR := [["Preto", "#1a1a1c"], ["Grafite", "#3c3e42"], ["Cinza", "#7a7d82"], ["Bege", "#cdb894"],
	["Caramelo", "#a8682f"], ["Marrom", "#5a3b25"], ["Vermelho", "#a3161d"], ["Vinho", "#561020"], ["Branco", "#ecebe6"],
	["Azul", "#22427a"], ["Roxo", "#5a2a88"], ["Rosa", "#d95b97"]]
const RODA_CROMO := "#dfe2e6"         # (19/12) cores especiais: a roda fica cromada (espelho), não pintada
const RODA_CROMO_PRETO := "#3b3d42"
const CORES_RODA := [["Cromado", RODA_CROMO], ["Cromo Preto", RODA_CROMO_PRETO], ["Prata", "#c9ccd1"], ["Grafite", "#4a4d52"], ["Preto fosco", "#16171a"], ["Branco fosco", "#f2f2ef"],
	["Dourado", "#c9a14a"], ["Bronze", "#7a5a36"], ["Roxo", "#7650cf"], ["Vermelho", "#b5121b"], ["Azul", "#2f64d8"]]
const CORES_PINCA := [["Ferro", "#6a6d71"], ["Amarela", "#f2b705"], ["Vermelha", "#c4161c"], ["Preta", "#1b1c1e"], ["Azul", "#1f5fd0"],
	["Laranja", "#e8641b"], ["Verde Limão", "#76cc2a"], ["Rosa", "#e45a9c"], ["Roxa", "#7650cf"], ["Branca", "#eeeeea"]]
const NEONS := {"off": "", "roxo": "#9b4dff", "azul": "#2b8cff", "ciano": "#2be7ff", "verde": "#3dff7a", "rosa": "#ff3bd4", "vermelho": "#ff2a3a", "amarelo": "#ffd400"}
const RODAS := [["work", "Trampo E03"], ["tsw5", "5 Raios Turbo"], ["revu", "Revolto"], ["lambo", "Touro SDC"],
	["magn", "Magnésio"], ["audi", "Argolas"], ["vwrim", "Original de Fábrica"], ["sfn", "Tramada RS"],
	["tsi", "Turbo 5"], ["m850", "Bávaro 850"], ["rod", "Rodeira R19"], ["llanta", "6 Raios"], ["sdc4", "6 Raios Côncava"], ["sdc1", "Multirraios"],
	["sdc3", "Raios Finos"], ["sdc5", "Estrela"], ["f1", "Fórmula 1"],
	["hre522", "H-Raio 522"], ["tusk", "Presa"], ["dj76", "DJ 76"], ["sv67", "Savoia 67"],
	["nc4", "Savoia NC4"], ["weds", "Kranz Bazar"], ["r557", "Rim 557"],
	["jerez", "Jerez"], ["jettagli", "Jeta GLX"], ["tiguan", "Despacito R"], ["id4", "Volt Aero"],
	["raptor", "Raptora Beadlock"], ["aco15", "Calota de Fábrica"], ["antera", "Antares 109"], ["vsxv", "Trampo VS"],
	["gota", "Gota Drops"], ["feijao", "Feijãozinho"], ["pingo", "Pingo D'Água"], ["turbina", "Turbina Drops"], ["concava", "Côncava A"], ["campo", "Campo Longo"],
	["tranca16", "Trança 16"], ["trancalm", "Trança LM"], ["rei", "Rei dos Raios"], ["vulcao", "Vulcão 37"], ["samurai", "Samurai M7"], ["mestre", "Mestre S1"],
	# (29/12) 2ª leva: ferramentas/rodas_3012.py
	["bav5", "Bávaro 5"], ["bav12", "Bávaro Aço 12"], ["bav16", "Bávaro 16"], ["bav74", "Bávaro 74"], ["bav128", "Bávaro 128"],
	["bav271", "Bávaro 271"], ["bav295", "Bávaro 295"], ["bav406", "Bávaro 406"], ["bav444", "Bávaro 444"], ["bav858", "Bávaro 858"],
	["bav862", "Bávaro 862"], ["raio527", "H-Raio 527"], ["raio201", "H-Raio 201"], ["ciber", "Ciber Raio"], ["fiosolto", "Fio Solto 01"],
	["triade", "Tríade"], ["leque", "Leque Duplo"], ["agulha14", "Agulha 14"], ["forja16", "Forjada 16"], ["apache", "Apache 4"],
	["seisdupla", "Seis Duplas"], ["rali5", "Rali 5"], ["afiada", "Afiada 5"], ["grelha", "Grelha 15"], ["colmeia", "Colmeia"], ["vazada5", "Vazada 5"],
	["catavento", "Cata-Vento"], ["folha5", "Cinco Folhas"], ["petala5", "Pétala 5"], ["discof", "Disco Fórmula"], ["tresraios", "Três Raios SL"],
	["agulha10", "Agulha 10"], ["fluxo405", "Fluxo 405"], ["raios16", "Raios 16"], ["precisa301", "Precisão 301"], ["precisa302", "Precisão 302"],
	["flor5", "Flor 5"], ["equipe2", "Equipe 02"], ["europa", "Europa"], ["clareza", "Clareza 7"], ["estrelakf", "Estrela KF"], ["vento5", "Vento 5"],
	["mira", "Mira G2"], ["renda", "Renda 28"], ["forjagt", "Forjada GT"], ["raiof4", "H-Raio F4"], ["eletra", "Eletra 14"],
	["aerodisco", "Aero Disco"], ["ventoinha", "Ventoinha"], ["furada12", "Furada 12"], ["petalac", "Pétala Curva"], ["ipsilon", "Ípsilon 5"],
	["turbo12", "Turbo 12"], ["galho5", "Galho 5"], ["vazado16", "Disco Vazado"], ["trevo", "Trevo 7"], ["malha65", "Malha 65"],
	["alemao5", "Alemão 5"], ["genese5", "Gênese 5"], ["helice7", "Hélice 7"], ["etiqueta4", "Etiqueta 4"], ["trampoxx", "Trampo XX"],
	["raposa5", "Raposa 15"], ["polar18", "Polar 18"], ["upa14", "Upa 14"], ["calotag5", "Calota G5"]]
## (22/12) VERSÃO DO JOGO: a cada atualização muda esse texto e, na primeira vez que abre, os carros voltam ao
## original (modo livre e história). Fica: personagem, roupa, gráficos, música, recordes, dicas e cores salvas.
## A regra é sempre começar o teste com os carros como vieram.
const VERSAO_JOGO := "2026-12-31a"
var resetou_versao := false   # a garagem mostra o aviso uma vez
const ARQUIVO := "user://garagem.json"
const ARQUIVO_HISTORIA := "user://historia.json"   # (modo história) carros, dinheiro e progresso separados do modo livre

## ---------------------------------------------------------------- MODO HISTÓRIA: economia combinada (20/11)
## Custo das peças pro jogador (o que ele gasta pra fazer o serviço):
##   suspensão a ar R$ 5 mil · som R$ 8 mil
##   rodas: até aro 16 R$ 1 mil · aro 17 a 22 R$ 6 mil · aro 23 pra cima R$ 10 mil
##   pintura: R$ 8 mil (carro pequeno) até R$ 25 mil (carro grande)
## O cliente (o Drafael, dono da Drafael Motors) paga as peças x 1,5 na hora em que você aceita o serviço:
## você compra as peças e fica com o que sobra (o lucro).
## Começo: serviços baratos; vai aumentando aos poucos (nem lento nem rápido demais).
## O MODO LIVRE continua igual (tudo liberado, pra quem quer jogo rápido).
const HISTORIA_DINHEIRO_INICIAL := 20000
const HISTORIA_JURO := 1.5
const CUSTO_SUSPENSAO := 5000
const CUSTO_SOM := 8000
const CUSTO_PINTURA := [8000, 25000]
const CUSTO_LAVAR := 300
const CUSTO_LIXAR := 800
const CUSTO_DESAMASSAR := 1500
const CUSTO_POLIR := 600         # (23/12) massa de polir e boina: a pintura só fica lisa depois do polimento
## preparação do motor (por carro, cfg "motor" 0..3): [nome, preço, força x, velocidade x]
const MOTOR := [["Original", 0, 1.0, 1.0], ["Estágio 1 · filtro, escape e remap", 3000, 1.10, 1.04],
	["Estágio 2 · comando e cabeçote", 8000, 1.25, 1.09], ["Estágio 3 · turbo", 20000, 1.5, 1.18]]
## clandestinas (arrancada de 500 m na Av. Juscelino): [rival, carro do rival, tempo do rival (s), prêmio]
## (medido no teste 18 com os carros do começo: original ~16,3 s · estágio 1 ~15,4 · estágio 2 ~14,4 · estágio 3 ~13,1)
## a 1ª é fácil; a 2ª precisa do estágio 1, a 3ª do estágio 2, a 4ª do estágio 3
const CLANDESTINAS := [["Zé da Quebrada", "golg2", 21.0, 1000], ["Japa do G5", "golg5", 16.0, 2000],
	["Bigode da G6", "saveiro", 14.95, 4000], ["Tchê do Golfo", "golfgti", 13.75, 8000]]
const PECA_FRACAO := 0.25        # serviço numa peça só (porta, capô...) custa 1/4 do carro todo
const PINTURA_PECA_FRACAO := 0.2


## pintura do carro todo: R$ 8 mil (carro pequeno) até R$ 25 mil (picape grande), pelo entre-eixos
static func custo_pintura(d: Dictionary) -> int:
	var eixos := float(d.get("axF", 1.3)) - float(d.get("axR", -1.3))
	var k := clampf((eixos - 2.6) / (3.6 - 2.6), 0.0, 1.0)   # até ~2,6 m (G3, Donas, Cliô...) = R$ 8 mil
	return int(round(lerpf(CUSTO_PINTURA[0], CUSTO_PINTURA[1], k) / 500.0) * 500)


## custo de um serviço da cabine ("s" lavar, "f" lixar, "a" desamassar)
static func custo_servico(chave: String, so_peca := false) -> int:
	var c: int = {"s": CUSTO_LAVAR, "f": CUSTO_LIXAR, "a": CUSTO_DESAMASSAR, "d": CUSTO_DESAMASSAR, "p": CUSTO_POLIR}.get(chave, 0)
	return int(round(c * (PECA_FRACAO if so_peca else 1.0)))


static func custo_roda(aro: int) -> int:
	if aro >= 23:
		return 10000
	if aro >= 17:
		return 6000
	return 1000

var carros: Array = []
var idx := 0                 # carro escolhido
var personagem := "protagonista"   # quem anda a pé
const AVATAR := "res://modelos/personagens/avaturn/drops_anims.res"   # (19/12) avatar do dono: só vale com as animações prontas
var visual := {}   # (fase 2) roupa, cabelo e pele do protagonista (ver Pessoa.VISUAL_PADRAO)
var configs := {}            # id do carro -> configuração
var dinheiro := 1000000
var recordes := {}
var modo := "livre"          # "livre" (tudo liberado, como sempre foi) ou "historia"
var reforma := OS.has_environment("DROPS_TESTE") or so_oficina()   # modo livre: true = PISEIRA (carro chega batido pra reformar), false = CARRO NOVO. Escolhe na garagem, aba PINTURA
var historia := {}           # (modo história) {"etapa", "garagem": [ids dos carros que você tem], "nivel", "xp"}
var _livre := {}             # guarda o modo livre enquanto joga a história
var _voltar_historia := false


const MUSICAS := [["res://audio/drops-garage.mp3", "Drops Garage"], ["res://audio/musica/paredao_da_drops.mp3", "Paredão da Drops"],
	["res://audio/musica/cowbell_phonk_rush.mp3", "Cowbell Phonk Rush"], ["res://audio/musica/epic_trap_beat.mp3", "Epic Trap Beat"]]
const SOM_FESTA := "res://audio/musica/paredao_da_drops.mp3"        # o que toca no galpão, no barracão e na oficina
var musica: AudioStreamPlayer
var faixa := 0
var musica_ligada := true       # (22/12) PARAR desliga TODA música: a do jogo e as caixas de som (fica salvo)
var _caixas: Array = []          # caixas de som do cenário: [AudioStreamPlayer3D, volume original em dB]
var volume_musica := 0.8        # 0..1, só a música
var volume_efeitos := 0.8       # (30/12) raspada, pneu, porta, ferramentas (80% = como sempre foi)
var volume_motor := 0.8         # (30/12) ronco, partida e turbo
var primeira_pessoa := false    # (30/12) câmera escolhida no botão CÂMERA (a pé e dirigindo)
var tutorial_feito := false     # (v36) dicas da primeira vez já vistas
var dicas := {}                  # (v37) dicas da oficina já mostradas (elevador, rodas)
var sala_garagem := "nova"   # (v41) "nova": oficina com textura (pneus, bancada vermelha); "antiga": a sala escura de antes
var hora := "molhada"           # (30/12) "molhada" (padrão: o dono prefere a noite), "noite" ou "tarde" (scripts/hora.gd)
var graficos := "alto"          # (v33) "alto": resolução cheia, antiserrilhado, sombra dos carros; "leve": o modo antigo do celular
var nivel_ultra := 0         # (22/12) o vigia do FPS sobe isso até o jogo rodar liso: 0 cheio, 1/2 imagem menor, 3 sem luz global
var nivel_depois := -1       # (29/12) nível mais alto que cabe, mas que só entra quando a cidade carregar
var _fps_ruim := 0
var _cena_fps: Node
var _t_fps := -12.0          # espera a cena carregar antes de medir
var _espectro: AudioEffectSpectrumAnalyzerInstance
var grave := 0.0          # 0..1, batida do grave da música (pro carro pular e o neon piscar)
var _sem_sinal := 0.0
var _t := 0.0


## (22/12) vigia do FPS: 6 segundos seguidos abaixo da meta baixa um degrau (e guarda, pra próxima vez já abrir liso).
## (29/12, "rodando a 60 fps tá ótimo") a meta no PC é 60: com folga grande (placa e processador abaixo de 9 ms por quadro
## durante 15 s) ele SOBE um degrau, e não volta pro degrau que já pesou nesta sessão
var graf_auto := true        # false = a pessoa escolheu o ALTO na mão: o vigia não mexe
var _teto_vigia := -1        # menor nível que já se mostrou pesado (não sobe mais até ele)
var _folga := 0
var _ms_vigia := [0.0, 0.0, 0]
## a cidade vai carregar: hora de usar o nível que estava anotado
func usar_nivel_anotado() -> void:
	if nivel_depois >= 0:
		graficos = "ultra"
		nivel_ultra = nivel_depois
		nivel_depois = -1


func _vigiar_fps(dt: float) -> void:
	var pc_auto := not celular() and graficos == "alto" and graf_auto and forward() and Graficos.placa_forte()
	if not (grafico_ultra() or pc_auto or (celular() and grafico_alto())) or OS.has_environment("DROPS_TESTE") or DisplayServer.get_name() == "headless":
		return
	var vpr := get_viewport().get_viewport_rid()
	_ms_vigia[0] += RenderingServer.viewport_get_measured_render_time_gpu(vpr)
	_ms_vigia[1] += RenderingServer.viewport_get_measured_render_time_cpu(vpr) + RenderingServer.get_frame_setup_time_cpu() + (Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0
	_ms_vigia[2] += 1
	if get_tree().current_scene != _cena_fps:   # tela nova: espera carregar antes de medir
		_cena_fps = get_tree().current_scene
		_t_fps = -12.0
		_fps_ruim = 0
	_t_fps += dt
	if _t_fps < 1.0:
		return
	_t_fps = 0.0
	var placa: float = _ms_vigia[0] / maxf(_ms_vigia[2], 1.0)
	var proc: float = _ms_vigia[1] / maxf(_ms_vigia[2], 1.0)
	var fps := Engine.get_frames_per_second()
	_ms_vigia = [0.0, 0.0, 0]
	if not DisplayServer.window_is_focused():
		_fps_ruim = 0
		_folga = 0
		return
	_fps_ruim = _fps_ruim + 1 if fps < (27.0 if celular() else 55.0) else 0   # celular: a meta é 30
	# (30/12, 30f) olhava só a placa: com ela folgada e o PROCESSADOR no limite (54 a 64 fps à noite) ele subia pro ULTRA e pesava
	# mais. Agora precisa sobrar nos dois: 85 fps soltos, ou a tela presa na taxa dela com o quadro pronto bem antes
	var hz := DisplayServer.screen_get_refresh_rate()
	var presa := DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED and hz > 0.0 and absf(fps - hz) < 2.5 and proc < 9.0
	_folga = _folga + 1 if not celular() and placa > 0.1 and placa < 9.0 and (fps > 85.0 or presa) else 0
	var agora := 4 if graficos == "alto" else nivel_ultra       # 0 = tudo ligado ... 3, e 4 = o ALTO
	# (29/12) só sobe NA RUA: na garagem (um carro numa sala) sempre sobra placa, ele subia pro máximo lá dentro e a rua
	# abria pesada, caindo de degrau em degrau
	if _folga >= 15 and agora > 0 and agora - 1 > _teto_vigia and _cena_fps and _cena_fps.scene_file_path.ends_with("main.tscn"):
		_folga = 0
		_t_fps = -8.0
		if agora >= 3:
			# (29/12) subir do 3 pro 2 liga a luz global, e a placa refaz o efeito de tudo que está na cena (1.258 de uma vez no PC
			# do dono, andando na rua). Então fica anotado, e só vale na próxima vez que a cidade carregar
			if nivel_depois != agora - 1:
				nivel_depois = agora - 1
				print("vigia do FPS: sobrando placa (%.1f ms, %d fps) -> ultra nível %d quando a cidade carregar de novo" % [placa, fps, nivel_depois])
				salvar()
			return
		graficos = "ultra"
		nivel_ultra = agora - 1
		print("vigia do FPS: sobrando placa (%.1f ms, %d fps) -> ultra nível %d" % [placa, fps, nivel_ultra])
		salvar()
		var c2 := get_tree().current_scene
		if c2 and c2.has_method("aplicar_graficos"):
			c2.aplicar_graficos()
		return
	if _fps_ruim < 6 or pc_auto:
		return
	_fps_ruim = 0
	_t_fps = -6.0
	_teto_vigia = maxi(_teto_vigia, agora)
	nivel_depois = -1
	if nivel_ultra < 3:
		nivel_ultra += 1
	else:
		graficos = "leve" if celular() else "alto"
	print("vigia do FPS: ", Engine.get_frames_per_second(), " -> ", graficos, " nível ", nivel_ultra)
	salvar()
	var cena := get_tree().current_scene
	if cena and cena.has_method("aplicar_graficos"):
		cena.aplicar_graficos()


## (24/12) caderneta do desempenho: de 30 em 30 segundos anota no log do jogo como ele rodou e onde a câmera estava.
## É o que mostra, no PC de verdade, qual lugar pesa (pasta logs do Godot; não manda nada pra internet)
var _an := {"t": 0.0, "q": 0, "pior": 0.0, "eng": 0, "gpu": 0.0, "cpu": 0.0, "cena": ""}
func _anotar_desempenho(dt: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var cena := get_tree().current_scene
	var nome := cena.scene_file_path.get_file().get_basename() if cena else ""
	var vp := get_viewport().get_viewport_rid()
	if nome != _an.cena or not (DisplayServer.window_is_focused() or OS.has_environment("DROPS_TESTE")):       # tela nova ou jogo minimizado: começa a conta de novo
		RenderingServer.viewport_set_measure_render_time(vp, true)
		_an = {"t": -8.0, "q": 0, "pior": 0.0, "eng": 0, "gpu": 0.0, "cpu": 0.0, "cena": nome}
		return
	_an.t += dt
	if _an.t < 0.0:
		return
	_an.q += 1
	Medidor.quadro(dt, "%s %s" % [nome, _voce_em()])
	_an.pior = maxf(_an.pior, dt)
	if dt > 0.05:
		_an.eng += 1       # engasgo: quadro de mais de 50 ms
	_an.gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	_an.cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
	if _an.t < 30.0:
		return
	var q := float(_an.q)
	var c := get_viewport().get_camera_3d()
	var linha := "desempenho: %s %s | fps %.0f, pior quadro %.0f ms, engasgos %d | placa %.1f ms, processador %.1f ms | desenhos %d, triângulos %.2f mi, vídeo %.0f MB | %s nível %d | tela %d" % [
		nome, c.global_position.round() if c else "", q / _an.t, _an.pior * 1000.0, _an.eng, _an.gpu / q, _an.cpu / q,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6, graficos, nivel_ultra, DisplayServer.window_get_size().y]
	print(linha)
	_an_linhas.append(linha)
	if _an_linhas.size() > 40:
		_an_linhas.remove_at(0)
	_an = {"t": 0.0, "q": 0, "pior": 0.0, "eng": 0, "gpu": 0.0, "cpu": 0.0, "cena": nome}


## (28/12) CELULAR: o que mandar pro Claude depois do teste (botão COPIAR RELATÓRIO no painel da música). Só sai do
## aparelho se a pessoa colar em algum lugar
func _voce_em() -> String:
	var c := get_viewport().get_camera_3d()
	return str(Vector3i(c.global_position.round())) if c else ""


var _an_linhas: Array[String] = []
func relatorio() -> String:
	var mem := OS.get_memory_info()
	var t := "DROPS GARAGE RACHA %s\n%s · %s %s · %s\ntela %s · memória %.1f GB, livre %.1f GB · gráfico %s nível %d\n" % [VERSAO_JOGO, OS.get_model_name(), OS.get_name(), OS.get_version(),
		RenderingServer.get_video_adapter_name(), DisplayServer.window_get_size(), float(mem.get("physical", 0)) / 1e9, float(mem.get("available", 0)) / 1e9, graficos, nivel_ultra]
	t += "\n".join(_an_linhas)
	# se da última vez fechou sozinho, o fim do log de lá mostra onde
	var logs := Array(DirAccess.get_files_at("user://logs")).filter(func(a: String): return a != "godot.log")
	logs.sort()
	if not logs.is_empty():
		var ult := FileAccess.get_file_as_string("user://logs/" + str(logs[-1]))
		t += "\n\nVEZ ANTERIOR:\n" + ult.right(1800)
	return t


var _g_pico := -60.0      # grave mais forte e mais fraco de agora há pouco (dB)
var _g_vale := -60.0


func _process(dt: float) -> void:
	_vigiar_fps(dt)
	_anotar_desempenho(dt)
	var g := 0.0
	if musica and musica.playing and _espectro:
		var e := _espectro.get_magnitude_for_frequency_range(30.0, 110.0).length()
		# (30k) a batida é medida contra o próprio grave da música nos últimos instantes: som muito cheio também faz o sub bater, e não ficar parado em cima
		var db := linear_to_db(maxf(e, 0.00001))
		_g_pico = maxf(db, _g_pico - 12.0 * dt)
		_g_vale = minf(db, _g_vale + 30.0 * dt)
		g = clampf((db - _g_vale) / maxf(_g_pico - _g_vale, 4.0), 0.0, 1.0)
		g = g * g * clampf((db + 42.0) / 14.0, 0.0, 1.0)
		# sem placa de som o medidor não lê nada: faz a batida no tempo da música (~95 bpm)
		_sem_sinal = 0.0 if e > 0.0001 else _sem_sinal + dt
		if _sem_sinal > 0.5:      # por garantia: se o canal foi remontado, pega o medidor de novo
			_espectro = AudioServer.get_bus_effect_instance(AudioServer.get_bus_index("Musica"), 0) as AudioEffectSpectrumAnalyzerInstance
		_t += dt
		if _sem_sinal > 2.0:
			var b := fposmod(_t * 95.0 / 60.0, 1.0)
			g = clampf(1.0 - b * 3.0, 0.0, 1.0)
	grave = lerpf(grave, g, clampf(dt * (32.0 if g > grave else 15.0), 0.0, 1.0))


## música das caixas do galpão, do barracão e da oficina: uma cópia que repete sozinha (a do rádio não pode repetir, senão não passa de faixa)
var _festa: AudioStream
func som_festa() -> AudioStream:
	if _festa == null:
		_festa = (load(SOM_FESTA) as AudioStream).duplicate()
		if _festa is AudioStreamMP3:
			(_festa as AudioStreamMP3).loop = true
	return _festa


## as do jogo e, depois, as que o jogador pôs na pasta dele (scripts/minhas_musicas.gd)
const MINHAS := preload("res://scripts/minhas_musicas.gd")
var minhas: Array = []
var _pedido := 0                # cada troca de música é um pedido; se trocar de novo antes de ler o arquivo, o velho é ignorado
var _falhas := 0


func lista_musicas() -> Array:
	return MUSICAS + minhas


## olha a pasta de novo (ao abrir o painel do som). A que está tocando continua, mesmo mudando de lugar na lista
func achar_minhas() -> void:
	var agora: String = lista_musicas()[faixa][0]
	minhas = MINHAS.listar()
	var l := lista_musicas()
	for i in l.size():
		if l[i][0] == agora:
			faixa = i
			return
	faixa = 0
	_carregar_faixa(musica.playing)


func _carregar_faixa(tocar := false) -> void:
	_pedido += 1
	musica.stop()
	musica.stream = null
	var arq: String = lista_musicas()[faixa][0]
	var n := _pedido
	WorkerThreadPool.add_task(func():        # lê em segundo plano: na hora travava até 330 ms
		var st: AudioStream = null
		if not arq.begins_with("res://"):
			st = MINHAS.ler(arq)
		elif ResourceLoader.exists(arq):
			st = load(arq)
		_pronta.call_deferred(st, n, tocar))


func _pronta(st: AudioStream, n: int, tocar: bool) -> void:
	if n != _pedido:
		return
	if st == null and tocar and _falhas < lista_musicas().size():      # arquivo estragado: pula pra próxima
		_falhas += 1
		proxima_musica()
		return
	_falhas = 0
	if st and "loop" in st:
		st.set("loop", false)
	musica.stream = st
	aplicar_volume()
	if tocar and st and musica_ligada:
		musica.play()
	_ajustar_caixas()


func aplicar_volume() -> void:
	musica.volume_db = linear_to_db(maxf(volume_musica, 0.001)) - 6.0
	_ajustar_caixas()


func mudar_volume(v: float) -> void:
	volume_musica = clampf(v, 0.0, 1.0)
	aplicar_volume()
	salvar()


## (30/12) canais de som: todo efeito toca no "Efeitos" e tudo do motor passa pelo "VolMotor". 80% = 0 dB, igual à música
static func criar_canais() -> void:
	for c: String in ["Efeitos", "VolMotor", "Musica"]:
		if AudioServer.get_bus_index(c) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, c)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")


## (30/12) carro com som instalado toca mais cheio: paredão puxa o grave; trio goiano puxa o grave e o brilho do 6x9 e do tweeter
var _eq_som: AudioEffectEQ10
var _som_eq := "off"
func timbre_do_som(som: String) -> void:
	if som == _som_eq or _eq_som == null:
		return
	_som_eq = som
	var db: Array = [3.0, 4.5, 3.0, 0.5, -1.0, 0.0, 1.0, 2.0, 3.0, 2.5] if som == "trio" else [2.5, 3.5, 2.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	for i in 10:
		_eq_som.set_band_gain_db(i, db[i])
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Musica"), 1, som != "off")


func volume_de(qual: String) -> float:
	return {"musica": volume_musica, "efeitos": volume_efeitos, "motor": volume_motor}[qual]


## muda na hora; quem chama salva quando solta a barra (gravar o arquivo a cada tiquinho engasgava)
func mudar_volume_de(qual: String, v: float) -> void:
	v = clampf(v, 0.0, 1.0)
	match qual:
		"musica":
			volume_musica = v
			aplicar_volume()
		"efeitos": volume_efeitos = v
		"motor": volume_motor = v
	aplicar_canais()


func aplicar_canais() -> void:
	criar_canais()
	for par in [["Efeitos", volume_efeitos], ["VolMotor", volume_motor]]:
		var i := AudioServer.get_bus_index(par[0])
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(par[1], 0.0001) / 0.8))
		AudioServer.set_bus_mute(i, par[1] <= 0.0)


## troca de música (passo 1 = próxima, -1 = anterior); se estava tocando continua tocando
func proxima_musica(passo := 1) -> void:
	faixa = posmod(faixa + passo, lista_musicas().size())
	musica_ligada = true
	_carregar_faixa(true)
	salvar()


func nome_musica() -> String:
	return lista_musicas()[faixa][1]


## painelzinho da música (fica em scripts/painel_musica.gd)
func painel_musica(completo := false) -> PanelContainer:
	return PainelMusica.new(completo)


func tocar_musica(sim: bool) -> void:
	musica_ligada = sim
	if sim and not musica.playing:
		if musica.stream:
			musica.play()
		else:
			_carregar_faixa(true)
	elif not sim:
		musica.stop()
	_ajustar_caixas()
	salvar()


## (22/12) caixas de som do cenário (oficina, encontro, barracão): antes elas não obedeciam o PARAR nem o volume
func caixa_de_som(som: AudioStreamPlayer3D) -> void:
	_caixas.append([som, som.volume_db])
	som.play()
	_ajustar_caixas()


func _ajustar_caixas() -> void:
	_caixas = _caixas.filter(func(c): return is_instance_valid(c[0]))
	for c in _caixas:
		(c[0] as AudioStreamPlayer3D).stream_paused = not musica_ligada or volume_musica <= 0.0
		(c[0] as AudioStreamPlayer3D).volume_db = float(c[1]) + volume_db_extra()


## quanto a barra de volume muda (0 dB no padrão de 80%)
func volume_db_extra() -> float:
	return linear_to_db(maxf(volume_musica, 0.0001) / 0.8)


## tem alguma música tocando agora (do jogo ou das caixas)?
func som_ligado() -> bool:
	if musica.playing:
		return true
	return musica_ligada and _caixas.any(func(c): return is_instance_valid(c[0]) and (c[0] as AudioStreamPlayer3D).is_inside_tree())


## Tela cheia no PC: o jogo já abre em tela cheia (project.godot, window/size/mode=3).
## F11 ou Alt+Enter alterna entre tela cheia e janela. No celular não faz nada (lá é sempre tela cheia).
func _input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_F11 or (k.keycode == KEY_ENTER and k.alt_pressed):
		var modo := DisplayServer.window_get_mode()
		if modo == DisplayServer.WINDOW_MODE_FULLSCREEN or modo == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		get_viewport().set_input_as_handled()

func _ready() -> void:
	ajustar_msaa(get_tree().root)
	if placa_sem_msaa():
		print("placa ", RenderingServer.get_video_adapter_name(), ": sem MSAA (evita quadrados pretos)")
	# símbolos (♫ ▲ ▼ ◎) também no navegador/celular: fonte reserva com esses desenhos
	var reserva := load("res://fontes/DejaVuSans.ttf") as Font
	var base := ThemeDB.fallback_font
	if reserva and base:
		var lista: Array[Font] = base.fallbacks.duplicate()
		lista.append(reserva)
		base.fallbacks = lista
	criar_canais()
	musica = AudioStreamPlayer.new()
	musica.bus = &"Musica"
	add_child(musica)
	musica.finished.connect(func(): proxima_musica())   # acabou a música: toca a próxima
	var lim := AudioEffectHardLimiter.new()   # (23/12) motor + pneu + música juntos passavam do teto e estalavam
	lim.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, lim)
	# (30/12) o medidor fica só na música: antes ouvia o som todo e o motor também mexia os falantes
	var bm := AudioServer.get_bus_index("Musica")
	var ef := AudioEffectSpectrumAnalyzer.new()
	ef.buffer_length = 0.1
	AudioServer.add_bus_effect(bm, ef)
	_eq_som = AudioEffectEQ10.new()
	AudioServer.add_bus_effect(bm, _eq_som)
	AudioServer.set_bus_effect_enabled(bm, 1, false)
	# pegar o medidor só depois de pôr todos os efeitos: cada efeito novo recria os outros e o antigo passa a ler zero
	_espectro = AudioServer.get_bus_effect_instance(bm, 0) as AudioEffectSpectrumAnalyzerInstance
	carros = JSON.parse_string(FileAccess.get_file_as_string("res://carros.json"))
	if so_oficina():   # (19/12) pré-teste da oficina: só os 3 carros escolhidos
		carros = carros.filter(func(c): return str(c["id"]) in CARROS_OFICINA)
		carros.sort_custom(func(a, b): return CARROS_OFICINA.find(str(a["id"])) < CARROS_OFICINA.find(str(b["id"])))
	for i in carros.size():
		if carros[i]["id"] == "saveiro":
			idx = i
	minhas = MINHAS.listar()
	if FileAccess.file_exists(ARQUIVO):
		var salvo = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
		if salvo is Dictionary and str(salvo.get("versao", "")) != VERSAO_JOGO and not OS.has_environment("DROPS_TESTE"):
			_resetar_carros(salvo)
		if salvo is Dictionary:
			configs = salvo.get("configs", {})
			idx = clampi(int(salvo.get("idx", idx)), 0, carros.size() - 1)
			var cid := str(salvo.get("carro", ""))   # salva pelo nome do carro (tirar/pôr carro não troca o carro do jogador)
			for i in carros.size():
				if carros[i]["id"] == cid:
					idx = i
			personagem = str(salvo.get("personagem", personagem))
			if not salvo.has("v44"):   # v44: a G5 Cross (o carro principal) entra selecionada uma vez
				for i in carros.size():
					if carros[i]["id"] == "saveirog5":
						idx = i
			if not salvo.has("v43"):
				personagem = "protagonista"   # v43: protagonista novo (sem bug de animação) vira o padrão uma vez
			if not salvo.has("v45") and ResourceLoader.exists(AVATAR):
				personagem = "avatar"   # (19/12) v45: o avatar do dono (Avaturn) vira o padrão uma vez
			if not salvo.has("v47") and ResourceLoader.exists(AVATAR):
				personagem = "avatar"   # (23/12) v47: devolve o boneco do dono, que a aba VOCÊ trocava sem querer
			visual = salvo.get("visual", {}) if salvo.get("visual", {}) is Dictionary else {}
			if not salvo.has("v48"):          # (24/12) v48: a roupa principal virou a TODA PRETA (troca uma vez só)
				for k in ["dr_moletom", "dr_detalhe", "dr_calca", "dr_tenis"]:
					visual.erase(k)
			dinheiro = maxi(1000000, int(salvo.get("dinheiro", 1000000)))
			recordes = salvo.get("recordes", {})
			volume_musica = clampf(float(salvo.get("volume_musica", 0.8)), 0.0, 1.0)
			volume_efeitos = clampf(float(salvo.get("volume_efeitos", 0.8)), 0.0, 1.0)
			volume_motor = clampf(float(salvo.get("volume_motor", 0.8)), 0.0, 1.0)
			aplicar_canais()
			primeira_pessoa = bool(salvo.get("primeira_pessoa", false))
			musica_ligada = bool(salvo.get("musica_ligada", true))
			graficos = str(salvo.get("graficos", "alto"))
			hora = str(salvo.get("hora", "molhada")) if Hora.NOMES.has(str(salvo.get("hora", "molhada"))) else "molhada"
			nivel_ultra = clampi(int(salvo.get("nivel_ultra", 0)), 0, 3)
			if not salvo.has("v46") and Graficos.placa_forte():
				graficos = "ultra"   # (22/12) v46: placa boa (GTX 1060 pra cima) passa pro ULTRA uma vez; dá pra trocar no painel
			graf_auto = bool(salvo.get("graf_auto", true))
			if str(salvo.get("versao", "")) == VERSAO_JOGO:      # (30/12) nível que já pesou nesta versão: não tenta de novo toda vez que abre
				_teto_vigia = int(salvo.get("teto_vigia", -1))
			if not salvo.has("v49") and Graficos.placa_forte():
				graficos = "ultra"   # (29/12) v49: o jogo ficou bem mais leve; recomeça do meio e o vigia acha o ponto dos 60 fps
				nivel_ultra = 2
				graf_auto = true
			if not salvo.has("v50") and graficos == "ultra":
				nivel_ultra = 2      # (29/12) começar do cheio fazia o gráfico trocar de nível três vezes logo na saída (cada troca dá um engasgo)
			if salvo.has("v51") and not OS.has_environment("DROPS_TESTE") and not so_oficina():      # (29/12) antes era sempre batido; agora o padrão é o carro novo
				reforma = bool(salvo.get("reforma", false))
			sala_garagem = str(salvo.get("sala_garagem", "nova"))
			tutorial_feito = bool(salvo.get("tutorial", false))
			dicas = salvo.get("dicas", {}) if salvo.get("dicas", {}) is Dictionary else {}
			faixa = clampi(int(salvo.get("faixa", 0)), 0, lista_musicas().size() - 1)
			if str(salvo.get("modo", "livre")) == "historia" and not OS.has_environment("DROPS_TESTE") and not OS.has_environment("DROPS_LIVRE"):
				_voltar_historia = true   # fechou o jogo no modo história: volta nele
	if not FileAccess.file_exists(ARQUIVO) and Graficos.placa_forte():
		graficos = "ultra"
	if not FileAccess.file_exists(ARQUIVO) and ResourceLoader.exists(AVATAR):
		personagem = "avatar"
	if OS.has_environment("DROPS_HORA"):     # testes: tarde, noite ou molhada
		hora = OS.get_environment("DROPS_HORA")
	if OS.has_environment("DROPS_VISUAL"):   # testes: visual do protagonista em JSON
		visual = JSON.parse_string(OS.get_environment("DROPS_VISUAL"))
	if OS.has_environment("DROPS_PERSONAGEM"):
		personagem = OS.get_environment("DROPS_PERSONAGEM")
	if OS.has_environment("DROPS_CARRO"):   # testes: abre direto num carro
		for i in carros.size():
			if carros[i]["id"] == OS.get_environment("DROPS_CARRO"):
				idx = i
	if demo():
		_voltar_historia = false   # demo: só o modo livre, num carro que veio no pacote
		if not carro_pronto(str(carros[idx]["id"])):
			for i in carros.size():
				if carro_pronto(str(carros[i]["id"])):
					idx = i
					break
	if _voltar_historia:
		entrar_historia()
	_carregar_faixa()



## navegador/celular: o WebGL não aguenta muitos objetos na cena (acima de ~1000 a tela fica vazia).
## Junta todas as malhas paradas de um grupo numa malha só por material (com 'celula' > 0 separa por pedaços do mapa).
static func juntar(raiz: Node3D, celula := 0.0, tirar_escondidos := false) -> void:
	var inv := raiz.global_transform.affine_inverse()
	var pedacos := {}       # célula -> {material -> SurfaceTool}
	var tirar: Array[MeshInstance3D] = []
	for n in raiz.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if tirar_escondidos and not m.is_visible_in_tree():
			m.queue_free()   # escondido também conta no limite: some de vez
			continue
		if not (m.mesh is ArrayMesh) or not m.is_visible_in_tree() or m.skin != null:
			continue
		if m.visibility_range_end > 0.0:
			continue
		var t := inv * m.global_transform
		var chave := Vector2i.ZERO
		if celula > 0.0:
			var c := (m.global_transform * m.get_aabb()).get_center()
			chave = Vector2i(floori(c.x / celula), floori(c.z / celula))
		if not pedacos.has(chave):
			pedacos[chave] = {}
		var mats: Dictionary = pedacos[chave]
		var ok := true
		for i in m.mesh.get_surface_count():
			if m.mesh.surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES:
				ok = false
		if not ok:
			continue
		for i in m.mesh.get_surface_count():
			var mat := m.get_active_material(i)
			if not mats.has(mat):
				mats[mat] = SurfaceTool.new()
			(mats[mat] as SurfaceTool).append_from(m.mesh, i, t)
		tirar.append(m)
	for chave in pedacos:
		var mats: Dictionary = pedacos[chave]
		var malha := ArrayMesh.new()
		for mat in mats:
			if malha.get_surface_count() >= 250:
				_por(raiz, malha)
				malha = ArrayMesh.new()
			var st := mats[mat] as SurfaceTool
			st.commit(malha)
			malha.surface_set_material(malha.get_surface_count() - 1, mat)
		_por(raiz, malha)
	for m in tirar:
		m.queue_free()


static func _por(raiz: Node3D, malha: ArrayMesh) -> void:
	if malha.get_surface_count() == 0:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.name = "junto"
	raiz.add_child(mi)

## celular/navegador: versão leve (sem sombra, malhas juntas, menos trânsito)
static func leve() -> bool:
	return OS.has_feature("web") or celular() or OS.has_environment("DROPS_LEVE")


## (28/12) iPhone ou Android. DROPS_CELULAR=1 finge no PC, pra conferir os botões de dedo e o gráfico de lá
static func celular() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_ios") or OS.has_feature("web_android") or OS.has_environment("DROPS_CELULAR")


## luz global, luz rebatida e reflexo na tela só existem no Forward+ (o do PC); no celular é o Mobile
static func forward() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"


## no celular não tem tecla: tira o "(E)", "(M)"... dos botões e dos avisos
static func sem_tecla(t: String) -> String:
	if not celular():
		return t
	t = t.replace("ESC pra terminar", "toque em TERMINAR").replace("(T mostra)", "(ONDE FALTA mostra)").replace("  ·  H: teclas", "").replace(" (V volta)", "").replace(" (V troca)", "")
	t = t.replace("Aperte 1 ou 2, ou clique  ·  ESC: agora não", "Toque num dos dois")
	t = t.replace("aperta B (ou E) pra colocar", "toca em COLOCAR").replace("aperta B", "toca em PEGAR BANCO").replace("aperta E", "toca no botão amarelo").replace("aperta G", "toca em SUBIR")
	t = t.replace("A pé: E no botão amarelo do poste", "A pé: toca no botão amarelo perto do poste").replace(" (ou T dentro do carro)", "").replace("aperte Z pra desfazer", "toque em DESFAZ pra desfazer")
	return RegEx.create_from_string("\\s*\\((E|F|G|T|M|B|N|V|Z|C|ESC)\\)").sub(t, "", true)


## gráfico caprichado (padrão a partir da v33, inclusive no celular): dá pra voltar pro leve no painel da música
## (21/11) placas AMD Polaris (RX 460-590, ex.: RX 580) desenham QUADRADOS PRETOS no Forward+ quando o
## antisserrilhado MSAA está ligado junto com o SSAO (sombra de contato do cenário). Nelas o jogo usa FXAA.
static func placa_sem_msaa() -> bool:
	if OS.has_environment("DROPS_SEM_MSAA"):
		return true
	var nome := RenderingServer.get_video_adapter_name().to_lower()
	var re := RegEx.create_from_string("rx\\s*(4[5-9]0|5[4-9]0)\\b|polaris|rx\\s*vega|radeon\\s*\\(tm\\)\\s*rx\\s*(4|5)\\d0")
	return re.search(nome) != null


## põe o antisserrilhado certo pra placa (chamado no começo e quando muda o gráfico)
static func ajustar_msaa(vp: Viewport) -> void:
	if placa_sem_msaa():
		vp.msaa_3d = Viewport.MSAA_DISABLED
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA


## (18/12) ULTRA: luz que rebate nas paredes/chão (GI), reflexo de verdade, sombra do sol na cidade e névoa
## com volume — o que tira a cara de "jogo chapado". Pede placa de vídeo de PC (GTX 1060 / RX 580 pra cima).
static func grafico_ultra() -> bool:
	if not grafico_alto():
		return false
	var d = Engine.get_main_loop().root.get_node_or_null("/root/Dados") if Engine.get_main_loop() else null
	return d != null and str(d.graficos) == "ultra"


static func grafico_alto() -> bool:
	if OS.has_feature("web") or OS.has_environment("DROPS_LEVE"):
		return false
	var d = Engine.get_main_loop().root.get_node_or_null("/root/Dados") if Engine.get_main_loop() else null
	return d == null or str(d.graficos) != "leve"


## versão do navegador: usa o modelo mais leve (_web.scn) quando ele existe
## as rodas que têm modelo nesta cópia do jogo (a que faltar some da parede e do menu, em vez de dar erro)
static var _rodas: Array = []
static func rodas() -> Array:
	if _rodas.is_empty():
		_rodas = RODAS.filter(func(r): return ResourceLoader.exists(modelo("res://modelos/rodas/%s.glb" % r[0])))
		if OS.has_environment("DROPS_RODAS_MAX"):      # testes: foto da oficina com pouca memória
			_rodas = _rodas.slice(0, int(OS.get_environment("DROPS_RODAS_MAX")))
	return _rodas


static func modelo(arq: String) -> String:
	var w := arq.replace(".glb", "_web.scn")
	return w if ResourceLoader.exists(w) else arq


func carro() -> Dictionary:
	return carros[idx]


## configuração do carro (padrão do carro + o que o jogador mudou)
func cfg(i: int = -1) -> Dictionary:
	var d: Dictionary = carros[idx if i < 0 else i]
	var c: Dictionary = d["padrao"].duplicate()
	c["rebaixo"] = float(d["padrao"].get("rebaixo", 10.0))   # cm abaixo da altura original (0 = original); carro que já vem baixo começa no 0
	c["flanco"] = minf(float(c.get("flanco", 5.5)), 5.5)   # pneu fininho de fábrica (o jogador muda na garagem)
	c.merge(configs.get(d["id"], {}), true)
	if not c.has("recuo"):
		c["recuo"] = 0.0
	if not c.has("rebaixo_tras"):
		c["rebaixo_tras"] = c["rebaixo"]   # traseira acompanha a dianteira até você mexer nela
	if not c.has("tala_tras"):
		c["tala_tras"] = c["tala"]
	if not c.has("recuo_tras"):
		c["recuo_tras"] = c["recuo"]
	return c


func mudar(chave: String, valor) -> void:
	var id: String = carro()["id"]
	if not configs.has(id):
		configs[id] = {}
	for par in [["rebaixo", "rebaixo_tras"], ["tala", "tala_tras"], ["recuo", "recuo_tras"]]:
		if chave == par[0] and not configs[id].has(par[1]):
			configs[id][par[1]] = cfg()[par[1]]   # mexer na dianteira não leva a traseira junto
	configs[id][chave] = valor
	if chave in ["cor", "cor2", "acabamento", "cores_pecas"]:
		configs[id].erase("polido")   # (23/12) pintou de novo: o polimento antigo não vale mais
		configs[id].erase("fosca")
	if chave == "roda":
		configs[id].erase("rodas")   # escolheu o jogo inteiro (loja da garagem): some o "roda por roda" do elevador
	salvar()


func original() -> void:
	configs.erase(carro()["id"])
	salvar()


func salvar() -> void:
	# o arquivo de sempre guarda o MODO LIVRE (no modo história, o que estava guardado em _livre)
	var lv := _livre if modo == "historia" else {"idx": idx, "configs": configs, "dinheiro": dinheiro}
	var f := FileAccess.open(ARQUIVO, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"versao": VERSAO_JOGO, "v31": true, "v43": true, "v44": true, "v45": true, "v46": true, "v47": true, "v48": true, "v49": true, "v50": true, "v51": true, "graf_auto": graf_auto, "teto_vigia": _teto_vigia, "nivel_ultra": nivel_depois if nivel_depois >= 0 else nivel_ultra, "visual": visual, "idx": lv["idx"], "carro": carros[lv["idx"]]["id"], "personagem": personagem, "configs": lv["configs"], "dinheiro": lv["dinheiro"], "recordes": recordes, "volume_musica": volume_musica, "volume_efeitos": volume_efeitos, "volume_motor": volume_motor, "primeira_pessoa": primeira_pessoa, "musica_ligada": musica_ligada, "faixa": faixa, "graficos": "ultra" if nivel_depois >= 0 else graficos, "sala_garagem": sala_garagem, "hora": hora, "tutorial": tutorial_feito, "dicas": dicas, "modo": modo, "reforma": reforma}))
	if modo == "historia":
		var h := FileAccess.open(ARQUIVO_HISTORIA, FileAccess.WRITE)
		if h:
			h.store_string(JSON.stringify({"idx": idx, "carro": carros[idx]["id"], "configs": configs, "dinheiro": dinheiro, "historia": historia}))


# ---------------------------------------------------------------- modo história
func entrar_historia() -> void:
	if modo == "historia":
		return
	_livre = {"idx": idx, "configs": configs.duplicate(true), "dinheiro": dinheiro}
	modo = "historia"
	configs = {}
	dinheiro = HISTORIA_DINHEIRO_INICIAL
	historia = {"etapa": "abertura", "garagem": [], "nivel": 1, "xp": 0}
	if FileAccess.file_exists(ARQUIVO_HISTORIA):
		var s = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO_HISTORIA))
		if s is Dictionary:
			configs = s.get("configs", {}) if s.get("configs", {}) is Dictionary else {}
			dinheiro = int(s.get("dinheiro", dinheiro))
			if s.get("historia", {}) is Dictionary:
				historia.merge(s["historia"], true)
			_ir_para(str(s.get("carro", "")))
	if not tem_carro(carros[idx]["id"]) and not (historia["garagem"] as Array).is_empty():
		_ir_para(str(historia["garagem"][0]))
	salvar()


func sair_historia() -> void:
	if modo != "historia":
		return
	salvar()
	modo = "livre"
	idx = int(_livre.get("idx", idx))
	configs = _livre.get("configs", {})
	dinheiro = int(_livre.get("dinheiro", 1000000))
	_livre = {}
	salvar()


## versão nova do jogo: todos os carros voltam ao original (livre e história), sem apagar as preferências
func _resetar_carros(salvo: Dictionary) -> void:
	print("Versão nova (", salvo.get("versao", "sem versão"), " -> ", VERSAO_JOGO, "): carros voltam ao original")
	salvo["configs"] = {}
	salvo.erase("carro")
	salvo.erase("idx")
	salvo.erase("v44")   # entra de novo na G5 Cross, o carro principal
	if bool(salvo.get("graf_auto", true)) and str(salvo.get("graficos", "alto")) == "ultra" and not celular():
		salvo["graficos"] = "alto"      # (30f) recomeça do ALTO: o vigia só sobe se sobrar placa E processador
	if salvo.get("modo", "livre") == "historia":
		salvo["modo"] = "livre"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQUIVO_HISTORIA))
	_apagar_pasta("user://tinta/")   # tinta borrifada e lixa de todos os carros (os dois modos)
	resetou_versao = true


static func _apagar_pasta(p: String) -> void:
	var d := DirAccess.open(p)
	if d == null:
		return
	for sub in d.get_directories():
		_apagar_pasta(p + sub + "/")
	for arq in d.get_files():
		DirAccess.remove_absolute(p + arq)


## começa a história do zero (apaga o progresso da história; o modo livre não muda)
func zerar_historia() -> void:
	configs = {}
	CamadaTinta.apagar_historia()   # (20/12) tinta borrifada e lixa dos carros também (antes ficava a pintura velha)
	dinheiro = HISTORIA_DINHEIRO_INICIAL
	historia = {"etapa": "abertura", "garagem": [], "nivel": 1, "xp": 0}
	salvar()


## (demo do navegador: só a oficina e alguns carros, pra mostrar pros amigos)
static func demo() -> bool:
	return OS.has_feature("demo") or OS.has_environment("DROPS_DEMO") or so_oficina()


## (19/12) PRÉ-TESTE DA OFICINA (link do navegador): só a Drops Garage, sem a cidade, com 3 carros pra reformar
const CARROS_OFICINA := ["saveirog5", "astrag", "saveirog3"]

static func so_oficina() -> bool:
	return OS.has_feature("oficina") or OS.has_environment("DROPS_OFICINA")


# ---------------------------------------------------------------- demo do navegador: carros baixados na hora
## Na demo cada carro vem num pacote separado (carros/<id>.pck, em pedaços de texto base64: .000.txt, .001.txt...),
## listado em carros/lista.json ({"id": nº de pedaços}). Baixa só quando você escolhe o carro.
signal carro_baixado(id: String, ok: bool)
var _lista_pacotes := {}
var _baixando := ""
var _http: HTTPRequest
var _fila: Array = []          # pedaços que faltam baixar do carro atual
var _progresso := 0.0


func carro_pronto(id: String) -> bool:
	return not demo() or ResourceLoader.exists("res://modelos/carros/%s.glb" % id)


func progresso_download() -> float:
	if _http and _baixando != "" and _http.get_body_size() > 0:
		var lv = _lista_pacotes.get(_baixando, 1)
		var n := float((lv as Array).size() if lv is Array else lv)
		var feito := n - float(_fila.size()) - 1.0
		return clampf((feito + float(_http.get_downloaded_bytes()) / float(_http.get_body_size())) / n, 0.0, 1.0)
	return _progresso


func _base_url() -> String:
	if OS.has_feature("web"):
		return str(JavaScriptBridge.eval("location.href.replace(/[#?].*$/, '').replace(/[^/]*$/, '')"))
	return OS.get_environment("DROPS_DEMO_URL")


func baixar_carro(id: String) -> void:
	if carro_pronto(id) or _baixando == id:
		return
	if _baixando != "":
		_http.cancel_request()
	if _http == null:
		_http = HTTPRequest.new()
		_http.use_threads = false
		_http.download_chunk_size = 4 * 1024 * 1024   # 4 MB por quadro (o padrão de 64 KB deixava o download lento)
		add_child(_http)
		_http.request_completed.connect(_pedaco_chegou)
	_baixando = id
	_progresso = 0.0
	DirAccess.make_dir_recursive_absolute("user://carros")
	var f := FileAccess.open("user://carros/%s.pck" % id, FileAccess.WRITE)
	if f:
		f.close()
	if _lista_pacotes.is_empty():
		_fila = ["lista"]
	else:
		_montar_fila(id)
	_proximo_pedaco()


func _montar_fila(id: String) -> void:
	_fila = []
	var v = _lista_pacotes.get(id, 0)
	if v is Array:   # endereço de cada pedaço (ex.: "/_blob/..." quando fica guardado como anexo do link)
		_fila = (v as Array).duplicate()
		return
	for k in int(v):
		_fila.append("carros/%s.pck.%03d.txt" % [id, k])


func _proximo_pedaco() -> void:
	if _fila.is_empty():
		var ok := ProjectSettings.load_resource_pack("user://carros/%s.pck" % _baixando)
		print("demo: pacote ", _baixando, " carregado=", ok, " existe=", carro_pronto(_baixando))
		var id := _baixando
		_baixando = ""
		carro_baixado.emit(id, ok and carro_pronto(id))
		return
	var nome: String = _fila[0]
	var url := _base_url() + ("carros/lista.json" if nome == "lista" else nome)
	if nome.begins_with("/") and OS.has_feature("web"):
		url = str(JavaScriptBridge.eval("location.origin")) + nome
	print("demo: baixando ", url)
	if _http.request(url) != OK:
		_falhou()


func _pedaco_chegou(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	print("demo: pedaço ", _fila[0] if not _fila.is_empty() else "?", " result=", result, " code=", code, " bytes=", body.size())
	if result != HTTPRequest.RESULT_SUCCESS or code >= 400:
		_falhou()
		return
	var nome: String = _fila.pop_front()
	if nome == "lista":
		var j = JSON.parse_string(body.get_string_from_utf8())
		_lista_pacotes = j if j is Dictionary else {}
		if not _lista_pacotes.has(_baixando):
			_falhou()
			return
		_montar_fila(_baixando)
	else:
		var f := FileAccess.open("user://carros/%s.pck" % _baixando, FileAccess.READ_WRITE)
		if f == null:
			_falhou()
			return
		f.seek_end()
		f.store_buffer(Marshalls.base64_to_raw(body.get_string_from_ascii()))   # pedaço em texto (base64)
		f.close()
		var lv = _lista_pacotes.get(_baixando, 1)
		_progresso = 1.0 - float(_fila.size()) / maxf(1.0, float((lv as Array).size() if lv is Array else lv))
	_proximo_pedaco.call_deferred()   # (o HTTPRequest ainda está fechando o pedido anterior)


func _falhou() -> void:
	var id := _baixando
	_baixando = ""
	_fila = []
	carro_baixado.emit(id, false)


func tem_carro(id: String) -> bool:
	if demo() and id == "lexusnx":   # licença não comercial: fora do link compartilhado
		return false
	if modo != "historia":
		return true
	if (historia.get("garagem", []) as Array).has(id):
		return true
	var sv: Dictionary = historia.get("servico", {})
	return str(sv.get("carro", "")) == id and str(sv.get("estado", "")) in ["fazendo", "pronto"]


## (modo história) paga uma peça/serviço; no modo livre é tudo de graça. false = não tem dinheiro
# ---------------------------------------------------------------- (23/12) NÍVEL E EXPERIÊNCIA (modo história)
signal xp_ganho(qtd: int, motivo: String)
signal nivel_subiu(nivel: int, premio: int)
## XP somado pra chegar em cada nível (1, 2, 3...). Um carro feito inteiro na mão dá uns 290: nível 5 depois de uns
## 3 carros, nível 10 depois de uns 13. Do 10 pra cima, +900 cada
const XP_NIVEL := [0, 120, 300, 550, 850, 1250, 1700, 2250, 2900, 3700]
## quanta casca de laranja a pintura sai, por nível (1 = cascuda, 0 = lisinha da pistola)
const PELE_NIVEL := [1.0, 0.93, 0.86, 0.79, 0.5, 0.43, 0.36, 0.29, 0.22, 0.0]


func nivel() -> int:
	return maxi(1, int(historia.get("nivel", 1)))


func xp_do_nivel(n: int) -> int:
	if n <= XP_NIVEL.size():
		return XP_NIVEL[n - 1]
	return XP_NIVEL[-1] + 900 * (n - XP_NIVEL.size())


## [quanto já fez dentro do nível, quanto precisa]
func xp_faixa() -> Array:
	var a := xp_do_nivel(nivel())
	return [maxi(0, int(historia.get("xp", 0)) - a), xp_do_nivel(nivel() + 1) - a]


func xp_fracao() -> float:
	var f := xp_faixa()
	return clampf(float(f[0]) / float(f[1]), 0.0, 1.0)


## passou de nível: ganha R$ 100 no primeiro, R$ 200 no segundo, R$ 300 no terceiro...
func ganhar_xp(qtd: int, motivo := "") -> void:
	if modo != "historia" or qtd <= 0:
		return
	historia["xp"] = int(historia.get("xp", 0)) + qtd
	xp_ganho.emit(qtd, motivo)
	while int(historia["xp"]) >= xp_do_nivel(nivel() + 1):
		historia["nivel"] = nivel() + 1
		var premio := 100 * (nivel() - 1)
		dinheiro += premio
		nivel_subiu.emit(nivel(), premio)
	salvar()


## casca de laranja que a tinta sai da sua pistola. Modo livre (sem nível): pintor do meio do caminho
func pele_do_pintor() -> float:
	if modo != "historia":
		return 0.5
	return PELE_NIVEL[mini(nivel(), PELE_NIVEL.size()) - 1]


## quanto mais lisa a pintura saiu, mais rápido o polimento
func vel_polir(pele: float) -> float:
	return 1.0 / (0.3 + 0.7 * clampf(pele, 0.0, 1.0))


func novidade_do_nivel(n: int) -> String:
	match n:
		5: return "Sua pintura já sai bem mais lisa e o polimento ficou mais rápido!"
		10: return "Sua pintura sai LISINHA da pistola: nem precisa mais polir!"
	return "Sua mão tá melhorando: a pintura sai um pouco mais lisa" if n < 10 else ""


func pagar(valor: int) -> bool:
	if modo != "historia" or valor <= 0:
		return true
	if dinheiro < valor:
		return false
	dinheiro -= valor
	salvar()
	return true


func indice_de(id: String) -> int:
	for i in carros.size():
		if carros[i]["id"] == id:
			return i
	return -1


## carros que aparecem na loja do Drops (por enquanto: os 5 do começo)
func a_venda() -> Array:
	var out := []
	for i in carros.size():
		if carros[i].get("inicial", false):
			out.append(i)
	return out


## (modo história) quanto o Drafael paga no seu carro usado: 70% do preço de tabela + 40% do que você
## gastou nele (peças pagas na garagem/oficina ficam anotadas em historia["investido"])
const REVENDA := 0.7
const REVENDA_PECAS := 0.4
func valor_revenda(id: String) -> int:
	var i := indice_de(id)
	if i < 0:
		return 0
	var base := int(carros[i].get("preco", 0)) * REVENDA
	var pecas := float((historia.get("investido", {}) as Dictionary).get(id, 0)) * REVENDA_PECAS
	return int(round((base + pecas) / 100.0) * 100)


## anota quanto foi gasto em peças num carro (entra no valor de revenda)
func investir(id: String, valor: int) -> void:
	if modo != "historia":
		return
	var inv: Dictionary = historia.get("investido", {})
	inv[id] = int(inv.get(id, 0)) + valor
	historia["investido"] = inv


## vende um carro seu pro Drafael (não dá pra ficar sem carro nenhum)
func vender(id: String) -> bool:
	var g: Array = historia.get("garagem", [])
	if modo != "historia" or not g.has(id) or g.size() <= 1:
		return false
	dinheiro += valor_revenda(id)
	g.erase(id)
	configs.erase(id)
	(historia.get("investido", {}) as Dictionary).erase(id)
	if str(carros[idx]["id"]) == id:
		_ir_para(str(g[0]))
	salvar()
	return true


## põe de volta uma configuração guardada (desfazer as mudanças não pagas da garagem)
func restaurar_cfg(id: String, antes: Dictionary) -> void:
	configs[id] = antes.duplicate(true)
	salvar()


func comprar(i: int) -> bool:
	var preco := int(carros[i].get("preco", 0))
	if modo != "historia" or dinheiro < preco or tem_carro(carros[i]["id"]):
		return false
	dinheiro -= preco
	(historia["garagem"] as Array).append(carros[i]["id"])
	idx = i
	if historia.get("etapa", "") == "abertura":
		historia["etapa"] = "primeiro_carro"
	salvar()
	return true


## índices dos carros que dá pra escolher agora (história: só os seus)
func escolhiveis() -> Array:
	var out := []
	for i in carros.size():
		if tem_carro(carros[i]["id"]):
			out.append(i)
	return out


## troca pro próximo carro (passo 1) ou o anterior (-1); no modo história só passa pelos seus
func proximo_carro(passo := 1) -> void:
	var lista := escolhiveis()
	if lista.is_empty():
		return
	var k := lista.find(idx)
	idx = lista[posmod((k if k >= 0 else 0) + (passo if k >= 0 else 0), lista.size())]
	salvar()


func _ir_para(id: String) -> void:
	for i in carros.size():
		if carros[i]["id"] == id:
			idx = i


func ganhar(valor: int) -> void:
	dinheiro += valor
	salvar()


static func reais(v: int) -> String:
	var s := str(absi(v))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return "R$ " + s + out


## (30/12) cor das tábuas do trio goiano. Desenho em ferramentas/estampa_som.py
const SOM_TABUAS := [["fogo", "Fogo"], ["azul", "Azul neon"], ["verde", "Verde limão"], ["rosa", "Roxo e rosa"], ["drops", "Amarelo Drops"],
	["preto", "Preto liso"], ["branco", "Branco liso"], ["mdf", "MDF cru"]]


func opcoes_som(d: Dictionary) -> Array:
	var o := [["off", "Só o rádio"], ["trio", "Trio goiano"]]
	if d.get("picape", false) or d.get("bed") != null:
		o.append(["deitado", "Paredão deitado"])
		o.append(["on", "Paredão em pé"])
		if d.get("tampao", false):
			o.append(["tampao", "Tampão com alto-falantes"])
	else:
		o.append(["on", "Caixa no porta-malas"])
	return o
