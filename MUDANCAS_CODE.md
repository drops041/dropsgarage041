# Mudanças feitas pelo Claude Code (PC)

## 2026-12-31: versão 2026-12-31f, flutter quando solta o pé (Claude do aplicativo, nuvem)

**O que mudou no som:** carro com turbina faz o flutter também quando solta o acelerador (antes só na troca de marcha). Pedido do dono.
**Mexidos:** `ronco_motor.gd` (`_soltou_o_pe`), `testes/passos_faisca.gd`, `dados.gd` (só a versão).
**Não conferido:** de ouvido, dirigindo no PC.

## 2026-12-31: versão 2026-12-31e, botões em cima, caminhonete no chão e direção mais leve (Claude do aplicativo, nuvem)

**O que mudou na tela:** a pé, os botões (entrar, abrir tampa, pegar...) ficam na 2ª fileira de cima, sem cobrir o carro. As caminhonetes baixam até o estribo
encostar no chão e engolem a roda. O volante ficou mais leve.
**Mexidos:** `main.gd` (`_alinhar_pe`, `y_fileira`, `x_fileira`, `_aterrar`), `carro_visual.gd` (`rebaixo_max` com `estribo`, `_reb_lim`, `fundo`), `carros.json` (arcos da
hilux e da ranger, `estribo` em 6 carros), `direcao.gd` (`CURVA_G`, `CURVA_G_ALTA`), `faiscas.gd`, `historia.gd`, `garagem.gd`, `oficina.gd`, `dinamometro.gd`, `elevador_carro.gd`,
`dados.gd` (só a versão), `testes/passos_tela.gd` (novo), `testes/teste_lado.gd`.
**Não conferido:** no PC do dono (jeito de dirigir no teclado e FPS).
**Falta decidir com o dono:** tirar da tela do PC o volante e os pedais de toque; fazer os outros carros que param longe do chão (Viagem, Cliô, Canecão, Donas) encostarem também.

## 2026-12-31: versão 2026-12-31d, carro firme em alta e motor de verdade (Claude do aplicativo, nuvem)

**O que mudou na tela e no som:** o carro não roda mais em ultrapassagem e curva em alta velocidade, e o volante fica mais pesado. Som do motor novo, gravado de carro de verdade,
com câmbio de 5 marchas. Flutter só na troca de marcha, uma vez. Sem estouros soltos.
**Arquivos novos:** `scripts/direcao.gd`, `audio/motor/real/*.res` (quatro, v8, seis e diesel só no PC; eletrico no GitHub), `ferramentas/som/motor_real/`,
`testes/passos_estrada.gd`, `testes/teste_ronco.*`.
**Mexidos:** `ronco_motor.gd` (quase todo), `main.gd` (chama `direcao.passo` e `ronco.embreagem`), `burnout.gd` (não mexe mais no pneu da frente), `dados.gd` (só a versão).
**Conferido na nuvem:** roteiro `estrada`: antes 24 de 32 manobras rodavam na G5, agora 0 (e 0 de 160 em 10 carros; 0 de 120 com freada e tirada de pé no meio da curva).
Arrancada, burnout, drift, dinamômetro, porta, 13, 19 e 21 sem erro.
**O dono ouviu** a gravação do som ("melhorou bastante, já tamo no caminho") e pediu o flutter um pouco mais baixo: baixado 3 dB.
**Não conferido:** o som e o jeito de dirigir no PC do dono, e o FPS.
**Falta:** conjunto próprio pro Joaninha (motor boxer) e pra carros turbo de fábrica, se achar gravação boa.

## 2026-12-31: versão 2026-12-31c, drift com fumaça e marca (Claude do aplicativo, nuvem)

**O que mudou na tela:** andando de freio de mão puxado, a roda de trás trava, solta um rastro de fumaça e risca o asfalto. O dono escolheu ter os dois.
**Mexidos:** `scripts/burnout.gd` (`_drift`, `_fum_d`, `trava`), `main.gd` (giro da roda pra trás), `dados.gd` (só a versão), `testes/*burnout*`.
**Conferido na nuvem:** roteiro `burnout` com 5 situações de drift (só atrás fumaça, sem freio de mão não sai nada, acaba sozinha) e fotos de noite e de tarde.
**Não conferido:** FPS com a fumaça no PC.

## 2026-12-31: versão 2026-12-31b, burnout (Claude do aplicativo, nuvem)

**O que mudou na tela:** parado, freio de mão + acelerador = o carro fica no lugar queimando pneu, com fumaça na roda que puxa, borracha no asfalto e som. Volante virado
= zerinho. Soltou o freio de mão acelerando = sai patinando. Dica no tutorial.

**Arquivos novos:** `scripts/burnout.gd`, `scripts/shaders/fumaca.gdshader`, `scripts/shaders/marca_pneu.gdshader`, `imagens/efeitos/fumaca.png`, `ferramentas/fumaca.py`,
`testes/passos_burnout.gd`, `testes/teste_burnout.*`, `testes/falso_burnout.gd`.
**Mexidos:** `main.gd` (chama `queima.passo`, giro da roda por eixo, som do pneu, carro que "dormia"), `ronco_motor.gd` (parâmetro `queima`), `motor_dados.gd` (`TRACAO`),
`tutorial.gd`, `dados.gd` (só a versão).

**Conferido na nuvem:** roteiro `burnout` em 8 carros (parado não anda nem 1 cm, só o eixo certo gira, zerinho, saída, turbina, descer no meio) e fotos de noite e de tarde.
**Não conferido:** FPS com a fumaça na tela do PC e o som de verdade.

## 2026-12-31: versão 2026-12-31a, turbina em todos os carros (Claude do aplicativo, nuvem)

**Situação:** copiada pro PC em 31/12 de manhã. Está no GitHub (fase-1) junto com a 30k. Falta o dono jogar.

**O que mudou na tela:** aba MOTOR na garagem com a turbina direto; no balcão do 2º andar dá pra pegar a turbina sem passar pelo escape e pelo comando; a turbina aparece
no cofre dos 13 carros que abrem o capô; o stu-tu-tu toca também no dinamômetro.

**Arquivos novos:** `scripts/turbo_carro.gd`, `testes/passos_turbina.gd`, `testes/teste_turbina.*`, `testes/teste_aba_motor.*`.
**Mexidos:** `garagem.gd`, `segundo_andar.gd`, `carro_visual.gd` (`_por_motor`, `_conferir_turbina`, `por_preparacao`), `motor_generico.gd`, `motor_dados.gd`
(`tem_turbina`, `preco`), `ronco_motor.gd`, `dinamometro.gd`, `historia.gd`, `icone_menu.gd`, `dados.gd` (só a versão), `main.gd` (só o nome do roteiro).

**Conferido na nuvem:** `turbina` (46 carros, 58 combinações com turbina, 0 erradas; e pegar e instalar no balcão com o Chevette), `13`, `21`, `dina` sem erro; fotos dos
13 cofres abertos e 12 de capô fechado (nada fura); aba MOTOR em 4 carros.
**Não conferido:** FPS no PC, o som de verdade e o modo história jogando.

**FPS que saiu do registro do dono (30k, 30/12 às 23h, ALTO nível 3):** garagem 220 a 238. Dentro da Drops 50 a 56, abaixo da meta de 60, com 2.400 a 4.100 desenhos.
No mesmo ponto do 2º andar (658, 13, 601) de manhã eram 41 a 43 com 4.200 a 4.800 desenhos, então já era pesado antes. **Vale atacar:** o 2º andar, e as travadas
da garagem ao trocar opção (60 a 150 ms, também na 30j).

**Pra comparar arquivos:** imagem e som copiados pro PC pelo Claude do aplicativo levam uma assinatura de origem (C2PA, uns 5,7 KB a mais). O conteúdo é o mesmo
do GitHub, só o tamanho muda.

**Achado, não mexido:** a tampa do motor do `golg4` e do `golg4p4` tem um emblema de marca de verdade em relevo. Precisa sair antes de vender o jogo.

## 2026-12-30: versão 2026-12-30k, feita pelo Claude do aplicativo (nuvem), junto com a 30j do Code

**O que mudou na tela:** trio goiano na aba SOM, painel com ponteiro em 21 carros, primeira pessoa dirigindo, botões SOM e CÂMERA, faísca e som quando raspa,
"stu-tu-tu" nos carros com turbina, tampa da caçamba da `saveirog5` abrindo. O carro não pula mais com a música: só o cone do sub bate. Detalhes no `LEIA-ME.txt`.

**Arquivos novos:** `scripts/trio_goiano.gd`, `painel_carro.gd`, `camera_dentro.gd`, `faiscas.gd`, `painel_camera.gd`, `portas_som.json`, `scripts/shaders/painel.gdshader`,
`imagens/painel/`, `imagens/som/`, `audio/motor/flutter_*.wav`, `audio/raspa_chao.wav`, `ferramentas/` (`painel_arte`, `estampa_som`, `medir_porta_som`, `cortar_tampa`,
`soltar_da_tampa`, `sons_faisca_turbo`), `testes/` (`fotos_dentro`, `fotos_trio`, `filme_trio`, `teste_faisca`, `teste_batida`, `passos_faisca`, `passos_dentro`).
**Mexidos:** `main.gd`, `carro_visual.gd`, `dados.gd` (canais de som), `ronco_motor.gd`, `garagem.gd`, `painel_musica.gd`, `tampao_som.gd`, `sombra_leve.gd`, `tutorial.gd` e
o canal de som em mais uns 10; `carros.json` (tampa da G5); modelos `saveirog5.glb` e `ranger.glb`, com a sombra e os vãos refeitos.

**Também entrou na 30k (noite de 30/12):** roda Feijãozinho (`feijao`), pistola de pintura nova (`modelos/pecas/pistola.glb`, `scripts/pistola_hvlp.gd` trocado inteiro,
`BICO_Y` e `EIXO_Z` novos), sub com o D do logo, cor das tábuas do trio (menu SOM) e a música do Xhakinha fora do jogo.
**Minhas músicas:** `scripts/minhas_musicas.gd` (novo), `painel_musica.gd` e `dados.gd`: o jogador põe as músicas dele em `Músicas\Drops Garage` e elas tocam no rádio.
**Músicas:** Drops Garage, Paredão da Drops, Cowbell Phonk Rush e Epic Trap Beat (`audio/musica/`), escolhidas pelo dono. O dono ouviu mais 10 e recusou todas: não procurar mais sem ele pedir.
Também recusou 2 compostas aqui no estilo dele (mega funk e deboxe): não compor mais. Ele toca as dele pelo MINHAS MÚSICAS.
**Situação da 30k:** copiada pro PC em 30/12 à noite. Foi pro GitHub em 31/12, junto com a 31a.
**No PC, apague** `audio/mega_funk.mp3` e `audio/mega_funk.mp3.import`: o Claude do aplicativo não consegue apagar arquivo aí. Nada mais usa esse arquivo.

**`sombra_leve.gd`:** a música tocando não tira mais a sombra do carro parado, porque a lataria parou de pular. Nenhum cone faz sombra.

**Conferido na nuvem:** roteiros `dentro`, `faisca`, `13`, `21`, `porta`, `polir`, `areas` e `pintura` sem erro (a pintura cobre igual com a pistola velha e a nova); `teste_batida` com placa de som virtual; fotos dos painéis e do trio.

**O que falta medir no PC:** FPS com o trio ligado e música tocando (oficina, perto do limite no elevador), dirigindo em primeira pessoa e com faísca.
O `golg2` tem volante de disco cheio, que tampa o mostrador.

## 2026-12-30: versão 2026-12-30j, travadas do passeio perto da loja

**Situação:** pronta e testada no PC. Foi pro GitHub em 31/12, junto com a 30k e a 31a.

**A causa** (medida quadro a quadro): era a loja do Drafael, em (577, 456).
- Passando de carro a menos de 60 m, o jogo montava os 35 carros do 2º e do 3º andar, que da rua nem aparecem. Eram as travadas de (583 a 632, 469).
- A 120 m dela, tirava os 35 no mesmo quadro (5.621 peças, 109 ms). Era a travada de (601 a 615, 572).
- O boneco do Drafael era refeito a cada chegada, no ponto da pior travada (170 ms).

**O que mudou:** os andares de cima só carregam com você a menos de 32 m, a pé ou com o carro parado (`_quer_cima`). Os carros saem um por vez.
O Drafael fica guardado e escondido longe da loja (no celular continua saindo da memória).

**Arquivos mexidos:** `scripts/concessionaria.gd`, `scripts/dados.gd` (só a versão), `LEIA-ME.txt`, `MUDANCAS_CODE.md`.
Cópia dos scripts da 30i e do jogo salvo em Documentos: "Drops Garage Racha - antes da 30j".

### Passeio à noite (noite molhada, 1360x768, avatar)
| | FPS | Quadros acima de 50 ms | Pior quadro |
|---|---|---|---|
| 30i Saveiro ALTO (2 voltas) | 75 e 71 | 15 e 26 | 142 e 170 ms |
| **30j Saveiro ALTO (2 voltas)** | 70 e 78 | **4 e 3** | **70 e 76 ms** |
| 30i Saveiro ULTRA 3 | 69 | 15 | 127 ms |
| **30j Saveiro ULTRA 3** | 75 | **3** | **54 ms** |
| **30j uno ALTO** | 69 | **2** | **60 ms** |

- O fps médio varia de 70 a 78 de uma volta pra outra, então não dá pra dizer que ele subiu. O que melhorou foram as travadas.

### Conferido
- Visita à loja: parando no pátio, 2º andar cheio em 3 s e 3º em 5 s. Nesses 5 s o jogo cai pra uns 45 a 48 fps, com quadros de até 128 ms, mas com o carro parado.
- Indo embora, os carros saem em até 12 s, pior quadro 46 ms. Voltando, tudo carrega de novo e o Drafael anda normalmente (foto).
- Roteiros `21` (comprar, trocar e vender na loja), `19`, `passeio` e `andar` sem erro. O jogo salvo não foi usado.

### O que falta
- Sobraram travadinhas de 50 a 76 ms, quase todas perto da Drops: (658, 577), (683, 571), (709, 534) e (708, 520). Em algumas entram uns 90 arquivos novos na hora, mas a causa não foi confirmada.
- Não testado: celular, tarde, parar no semáforo ou no trânsito bem na frente da loja (parado a menos de 32 m, os andares de cima carregam).

## 2026-12-30: versão 2026-12-30i, qualidade de perto (só `saveirog5` e `uno`)

**Aprovada pelo dono em 30/12, pelas fotos de antes e depois.** Enviada pro GitHub pelo Claude do aplicativo.

**O que mudou na tela** (só no ALTO/ULTRA do PC e só nesses dois carros; a lista é `CarroVisual.DE_PERTO`):
- **Pintura:** as lâmpadas da Drops aparecem refletidas no verniz, cada uma no lugar e no formato dela. A sonda de reflexo do salão tira a foto de 3,35 m de altura, acima
  das lâmpadas penduradas (2,5 a 3 m), e por isso elas quase não apareciam. A sonda não foi mexida, porque mudaria todos os carros: o shader calcula o reflexo de cada tubo.
- **Vidro:** claro de frente (dá pra ver banco, volante e painel), com reflexo de lado. Interior quase preto (uno) virou cinza-chumbo.
- **Vãos:** filete escuro de 3,6 mm em cima das emendas de porta, capô e tampa. Some com a porta aberta ou a peça tirada. O `.glb` não mudou.
- **Pintura pontilhada nos amassados:** corrigida. A mancha era calculada na medida interna do modelo, que na G5 não é metro. O amassado virou onda larga e as covas ficaram redondas.
- **Quadriculado na porta do uno:** corrigido. Era a "casca de laranja" do verniz calculada em blocos de 2x2 pontos da tela. Não era sombra: com mais amostras na sombra continuava igual.

**Arquivos mexidos:** `scripts/pintura.gdshader`, `scripts/shaders/vidro.gdshader`, `scripts/shaders/lampadas.gdshaderinc` (novo), `scripts/carro_visual.gd`, `scripts/oficina_luz.gd`,
`scripts/dados.gd` (só a versão), `ferramentas/vaos.gd` (novo), `modelos/carros/vaos/saveirog5.res` e `uno.res` (novos, podem ir pro GitHub), `LEIA-ME.txt`, `MUDANCAS_CODE.md`.
Cópia dos scripts da 30h e do jogo salvo em Documentos: "Drops Garage Racha - antes da 30i". Fotos em `Downloads\fotos-drops\antes` e `depois` (as de antes foram tiradas com uma cópia da 30h, depois que a mudança já tinha começado).

### FPS à noite (noite molhada, 1360x768, avatar): médio / pior direção
| Lugar | 30h Saveiro ALTO | **30i Saveiro ALTO** | **30i Saveiro ULTRA 3** | 30h uno ALTO | **30i uno ALTO** |
|---|---|---|---|---|---|
| Oficina a pé | 90 / 78 | 87 / 77 | 84 / 70 | 90 / 77 | 90 / 80 |
| Carro no elevador | 73 / 59 | 73 / 58 | 76 / 69 | 75 / 70 | 72 / 64 |
| Rua a pé | 92 / 71 | 90 / 69 | 92 / 73 | 93 / 62 | 97 / 76 |
| Galpão a pé | 79 / 61 | 79 / 64 | 75 / 63 | 73 / 58 | 79 / 61 |
| Passeio de carro | não medido de novo | 75, pior quadro 142 ms | 69, pior quadro 127 ms | não medido | não medido |

- As duas versões foram medidas no mesmo dia, com o editor do Godot aberto no PC. A 30h saiu mais baixa que na tabela dela; o editor aberto pode ser o motivo, mas isso não foi testado.
- **O elevador deu 58 na pior direção.** Repetido 3 vezes, alternando as versões: 30i 62, 68 e 75; 30h 64, 69 e 74. É empate, mas esse lugar anda perto do limite.
- Diferença de uns 5 fps não prova nada.

### Conferido
- Corsa fotografado na 30h e na 30i, 4 vistas na oficina e 4 na rua: oficina igual, rua com diferença de no máximo 0,6 de 255 (trânsito). Os outros carros não foram fotografados um por um.
- Porta aberta, peça tirada, amassado no máximo, piseira e cabine de pintura: olhado em foto.
- Roteiros `revisao` (saveirog5, uno, corsa), `12`, `13`, `21` e `porta` sem erro. O jogo salvo não foi usado: os testes rodaram numa cópia.

### O que falta
- As travadas do passeio perto de (604 a 633, 469) continuam.
- A tampa da caçamba da Saveiro tem vão só em parte: o resto encosta na lanterna. Sem a porta, o retrovisor e o vidro dela ficam no ar: no modelo eles não fazem parte da porta. Não foi conferido se na 30h já era assim.
- Não testado: modo história, celular, tarde (só a noite molhada).
- Pra pôr outro carro: id em `DE_PERTO`, rodar `ferramentas/vaos.gd` com ele e olhar as fotos.

## 2026-12-30: versão 2026-12-30h, oficina mais leve (medido no PC, GTX 1070)

**O que mudou:** as lâmpadas da oficina refaziam a sombra de tudo a cada quadro, porque o boneco respira e o carro parado tremia um tiquinho.
- **Carro parado no térreo, sem ninguém dirigindo:** fica preso (freeze, como no elevador) e **mantém a sombra de verdade**. Prende depois de meio segundo parado.
  Solta ao entrar no carro e ao subir o elevador da cabine. O elevador de carro e o rolo prendem e soltam por conta deles. (Macaco não existe no jogo.)
- **Com alguém no volante lá dentro, ou com a música do jogo tocando:** o carro fica sem essa sombra, só com a de contato. Com música a lataria pula no grave e a sombra
  seria refeita todo quadro (72 fps, contra 83 sem ela).
- **Boneco no térreo:** sombra macia no chão em vez da sombra das lâmpadas.
- Só prender não bastava: a conta que alisa o carro entre dois passos da física tremia no arredondamento e mexia as 144 malhas. Com o carro preso e parado ela é pulada.

**Arquivos do jogo mexidos:** `scripts/sombra_leve.gd` (novo), `scripts/main.gd` (cria a SombraLeve e `_interpolar_carro`), `scripts/pessoa.gd` (`corpo_visivel`),
`scripts/dados.gd` (só a versão), `LEIA-ME.txt`, `MUDANCAS_CODE.md`.
Cópias em Documentos: "Drops Garage Racha - antes da 30h" (scripts da 30g) e "Drops Garage Racha - copia antes de testar a 30h" (jogo salvo e scripts da 30h pela metade).

### Oficina a pé, no ALTO: comparação dos jeitos
| | fps médio | pior direção |
|---|---|---|
| 30g | 69 a 72 | 63 a 65 |
| 30h pela metade (carro sem sombra) | 82 a 89 | 64 a 77 |
| **30h (carro preso, com sombra)** | **91 a 92** | **73 a 81** |

### FPS da 30h à noite (noite molhada, 1360x768, saveirog5, avatar)
| Lugar | ALTO: médio / pior direção | ULTRA 3: médio / pior direção |
|---|---|---|
| Oficina a pé | 92 / 81 | 84 / 72 |
| Oficina, carro no alto do elevador | 80 / 75 | 76 / 69 |
| Rua a pé na frente da Drops | 101 / 81 | 98 / 74 |
| Galpão a pé | 88 / 71 | 83 / 67 |
| Passeio de carro, pela tela de carregamento | 72, pior quadro 129 ms | 71, pior quadro 167 ms |

- Medido com o limite da tela (vsync) desligado, 12 direções de câmera, 2 s cada, uma rodada por lugar. Diferença de uns 5 fps não prova nada.
- Passeio: 20 quadros acima de 50 ms no ALTO e 14 no ULTRA 3, quase todos perto de (582 a 632, 469) e (614, 572). A causa não foi procurada.
- No elevador o carro não é preso (só tem os eixos travados) e continua tremendo: é por isso que lá o fps é menor.

### Conferido
- 25 de 25: prende e solta ao descer, entrar, dirigir, trocar de carro, elevador da cabine, elevador de carro, rolo, 2º andar, rua e música. O carro não pula nem afunda ao soltar.
- Fotos antes e agora: em volta do carro a diferença média é menor que 0,3 de 255.
- Roteiros sem erro: `macaco` (1 minuto), `dina`, `andar`. `rolo` e `desce` foram cortados aos 110 s, sem erro até ali.
- O jogo salvo não foi tocado: os testes usaram uma cópia, em outra pasta.

### Conferido também pelo Claude do aplicativo (18h45, na nuvem)
- Código lido inteiro. Roteiros `13`, `21`, `roda` e `andar` terminaram sem erro. Rebaixar e trocar o aro com o carro preso não têm problema: a altura é só da lataria,
  e trocar o aro cria o carro de novo.

### O que falta
- Não testado: modo história, celular, outros carros na medição de fps.
- Carro com amassado no máximo aparece com a pintura pontilhada de preto. Apareceu na cópia de teste, também com tudo como na 30g. Não foi mexido nem investigado a fundo.

## 2026-12-30, 17h30: conferência da medição da nuvem (Claude do aplicativo)
- Nada do jogo mudou, continua 30g. Anotação da nuvem conferida e juntada no `fase-1`. O `CLAUDE.md` ganhou a parte "PC ou nuvem".
- Lateral de trás da Saveiro G5 mais branca que a porta na foto do elevador: **não é defeito.** Foto de lado, com luz igual no carro todo, deu porta 170 a 177 e lateral 168 a 175
  (de 255). Era a luz da cena.
- Falta o FPS no PC. Falta também achar a causa das sete travadinhas (30 a 71 ms) nos pontos fixos da rua, listados abaixo.

## 2026-12-30: medição da 30g na nuvem (versão do jogo 2026-12-30g) — FALTA O FPS NO PC

**Nenhum arquivo do jogo foi mudado.** `VERSAO_JOGO` continua 2026-12-30g. Só este arquivo foi editado.

**Atenção: esta medição NÃO tem FPS.** Foi feita num servidor da nuvem, sem placa de vídeo e sem ligação com o PC do dono. O FPS de lá não teria nada a ver
com a GTX 1070, então não foi anotado. O jogo salvo de verdade também não estava lá (fica só no PC): foi usado um salvo novo, com carro `uno`,
personagem avatar, noite molhada e ULTRA nível 3, como na medição da 30e.

### FPS: números antigos e o que falta
| Lugar | 30e (PC) | 30f (PC) | 30g (PC) |
|---|---|---|---|
| Oficina, a pé: média / pior direção | 68 / 59 | não medido | **não medido** |
| Rua, a pé na frente da Drops: média / pior direção | 85 / 77 | não medido | **não medido** |
| Galpão, a pé: média / pior direção | 83 / 71 | não medido | **não medido** |
| Passeio de carro | 54, 66 e 83 (trechos de 30 s) | 73 e 70 (volta inteira, depois da tela de carregamento) | **não medido** |

### O que deu pra comparar: trabalho pedido pra placa (30e e 30g no mesmo servidor)
Peças que a câmera precisa desenhar + peças redesenhadas pra fazer sombra. Mesmos pontos da medição antiga, média de 12 direções da câmera.

| Lugar | 30e: câmera + sombra | 30g: câmera + sombra | Total | Pior direção (total) |
|---|---|---|---|---|
| Oficina | 965 + 804 = 1769 | 887 + 362 = 1249 | -29% | 2219 -> 1834 (-17%) |
| Rua | 1162 + 288 = 1451 | 1179 + 130 = 1309 | -10% | 2865 -> 2432 (-15%) |
| Galpão | 512 + 104 = 616 | 561 + 35 = 597 | -3% (empate) | 1454 -> 1045 (-28%) |
| Passeio de carro (49 pontos) | 1530 + 284 = 1814 | 1443 + 124 = 1568 | -14% | 4025 -> 3605 (-10%) |

- **O ganho certo é nas sombras das lâmpadas da oficina: 804 -> 362 peças (-55%).** Era o que mais pesava lá na 30e (4,1 ms).
- Parede de rodas vista da oficina: 96 -> 13 peças em média, com 94 rodas (as 15 que só existem no PC não estavam lá). Triângulos na oficina: 2,10 -> 1,53 milhões.
- A parte da câmera varia uns 10% de uma rodada pra outra, por causa do trânsito. Diferença menor que isso não prova nada.
- Estes números não são os "desenhos" da tabela da 30e. Aqui não entra o que a parede tapa nem a versão simples dos modelos de longe,
  e cada sombra conta uma vez só. Servem pra comparar 30e com 30g, não pra comparar com as linhas `md` de baixo.
- No galpão, olhando pro lado da Drops, as lâmpadas de dentro da oficina ainda entram na conta (215 peças de sombra), a uns 670 m. Não foi conferido se isso custa FPS.

### Passeio: travadas de script (sem desenho, relógio de verdade, 2 voltas de cada)
Conta quadros acima de 25 ms. Sem placa, não aparece a travada de preparar efeito, que era a pior no PC.

| | 30e | 30g |
|---|---|---|
| Passando pela tela de carregamento, como o jogador: quadros acima de 25 ms | 20 e 18 | 10 e 11 |
| Desses, com carro ou lugar sendo montado | 12 e 11 | 1 e 3 |
| Abrindo a rua direto: quadros acima de 25 ms | 18 e 15 | 13 e 15 |
| Pior quadro (as 4 voltas) | 66 ms | 71 ms |

- **O que sobrou:** nas duas versões, quadros de 30 a 71 ms sempre nos mesmos lugares e quase sempre sem dono no log ("nada nosso"): perto de (697, 571), (709, 534), (708, 458),
  (658, 583), (712, 617), (713, 689) e (713, 587). O (713, 689) fica perto da travada de (713, 679) que a 30f deixou sem explicação. A causa não foi procurada.
- Conta da lógica por quadro (script): de 2 a 3 ms nos três lugares, igual nas duas versões dentro da variação.
- `SCRIPT ERROR` do jogo: nenhum nas 8 voltas.

### Cuidado antes de medir no PC
- **A 30g volta o gráfico de ULTRA pra ALTO sozinha** ao abrir um salvo de outra versão (`_resetar_carros`, no `dados.gd`), se o ajuste automático estiver ligado.
  Antes de medir, ponha ULTRA nível 3, senão a comparação com a 30e sai boa demais. Vale medir no ALTO também, que é o que o dono vai ver.
- Ao abrir um salvo de outra versão, o jogo volta os carros ao original e apaga o modo história. Faça a cópia da pasta antes.
- O teste `passeio` abre a rua direto e não passa pelo `aquecer.gd`. Pra comparar com a 30f, entre pela tela de carregamento.

### O que falta
- Medir o FPS da 30g no PC (GTX 1070), com o mesmo programa da 30e, que está só no PC, e preencher a primeira tabela.

## 2026-12-30: versão 2026-12-30g (Claude do aplicativo)
Junta a 30f feita aqui no PC (preparar os carros atrás da tela de carregamento) com o que foi feito no aplicativo na mesma hora:
- Sombras de dentro da oficina, parede de rodas vista de longe, troca de carro na garagem, carros parados montados em 4 quadros e vigia do FPS. Detalhes no LEIA-ME.txt.
- Mexido no que veio daqui: `aquecer.gd` liga `CarroVisual.de_uma_vez` (atrás da tela monta inteiro, sem dividir) e `faltam_no_terreo` usa 330 m fixos.
- Falta: medir a oficina, a rua e o galpão de novo no PC, do mesmo jeito, e comparar com a 30e.

## 2026-12-30: travadas da rua (versão do jogo 2026-12-30f)

**O que mudou:** os carros da rua perto da Drops e o térreo da loja são montados atrás da tela de carregamento, com o jogo em pausa.
Quando os efeitos ainda não estão prontos na placa, um de cada carro também passa na frente da câmera, atrás da mesma tela.

**Arquivos do jogo mexidos:** `scripts/aquecer.gd` (novo), `scripts/carregando.gd`, `scripts/concessionaria.gd`, `scripts/dados.gd` (só a versão), `LEIA-ME.txt`.
Cópia de como estavam: Documentos, pasta "Drops Garage Racha - antes da 30f".

### Medido no mesmo passeio, noite molhada, relógio de verdade
| | FPS | Quadros acima de 100 ms | Acima de 250 ms | Pior quadro dirigindo |
|---|---|---|---|---|
| Antes, memória de efeitos cheia (2 voltas) | 60 e 62 | 16 e 17 | 4 | cerca de 0,5 s |
| Antes, memória de efeitos vazia | 46 | 34 | 26 | 1,6 s |
| Depois, memória vazia | 73 | 2 | 0 | 0,11 s |
| Depois, memória cheia | 70 | 2 | 0 | 0,14 s |

- As linhas não são iguais na forma de contar: o "antes" abriu a rua direto e conta também a abertura (quadros de 3 a 21 s);
  o "depois" passou pela tela de carregamento e só conta depois que ela some. Por isso os FPS não se comparam direto. O "pior quadro dirigindo" se compara.
- Tela de carregamento na 30f: 49 s com a memória vazia; de 11 a 16 s nas outras. O tempo dela na 30e não foi medido.
- Conferido: 11 de 11 carros no térreo da loja, sem repetir; garagem e volta pra rua; modo história; o carro anda depois da pausa. Nenhum `SCRIPT ERROR`.

### A causa
Esvaziar a memória de efeitos (só na cópia de teste) trouxe de volta travadas de até 1,6 s dirigindo: a placa prepara os efeitos na hora em que o carro novo aparece.
O quadro de 4383 ms em (708, 484) não voltou em nenhuma volta, então não dá pra provar que era só isso.

### O que falta
- Duas travadinhas de cerca de 0,1 s: uma perto da loja, em (686 a 691, 470), e outra em (713, 679), que gasta o tempo em script e não foi identificada.
- Não testado: celular, gráfico leve, outros carros além do `uno`, partida longa, bairro longe da Drops.
- Sombras de dentro da oficina: medidas, não mexidas.

## 2026-12-30: só medição do FPS da noite (versão do jogo 2026-12-30e)

**Nenhum arquivo do jogo foi mudado.** `VERSAO_JOGO` continua 2026-12-30e.
O `testes_e_ferramentas.zip` foi aberto na pasta: 248 arquivos novos e 15 trocados, só em `testes/` e `ferramentas/`.

Como foi medido: GTX 1070, i7-4770, tela 1360x768, com janela, noite molhada, gráfico ULTRA nível 3, carro `uno`, personagem avatar.
Os testes rodaram com uma cópia do jogo salvo. O jogo salvo de verdade não foi tocado (conferido arquivo por arquivo).

### Resultado
| Lugar | FPS | Pior direção da câmera |
|---|---|---|
| Rua, andando (passeio) | 54, 66 e 83 em três trechos de 30 s | não medido |
| Rua, a pé na frente da Drops | 85 | 77 |
| Oficina, a pé | 68 | 59 |
| Galpão, a pé | 83 | 71 |

`SCRIPT ERROR`: nenhum.

### O que pesa
- **Oficina** (pior direção, olhando a parede de rodas): as sombras de todas as lâmpadas juntas custam 4,1 ms (58 -> 76 fps). A sombra dos postes sozinha custa 0,3 ms,
  então o peso é das 5 luzes com sombra de dentro da Drops (3 no salão e 2 em `LuzCabine`).
  Também pesam os móveis e rodas (3,7 ms) e o carro do jogador (2,6 ms).
- **Postes (`Hora.Postes`)**: luz e sombra custam de 0 a 0,8 ms nos três lugares. Baixar isso quase não ajuda.
- **Rua andando**: o problema é engasgo quando o carro chega perto de uma parte nova do bairro. O pior foi um quadro de 4383 ms
  perto de (708, 484), enquanto carregavam o bloco_7_6 e carros da loja. A causa exata não foi confirmada.
- **Conta do trânsito e do encontro** (`role.gd`): 2,7 ms na rua e 2,8 ms no galpão, no processador.

### Cuidado ao ler os números
- A linha `desempenho:` não conta inteiro um quadro muito longo. O quadro de 4383 ms não aparece nela (mostra 149 ms), então o 54 do primeiro trecho está otimista.
- O "sem X ganha" varia cerca de 1 ms (às vezes 2) de uma medida pra outra. Ganho menor que isso não prova nada.
- No galpão a janela do jogo não estava em foco durante a volta da câmera.
- O teste `peso` mostra desenhos e triângulos, não FPS, e não passa no galpão. A oficina, a rua parada e o galpão foram medidos com um programa à parte, fora desta pasta.

### O que falta
- Decidir se alivia as sombras de dentro da oficina e o carregamento do bairro.

### Linhas do teste `passeio` (DROPS_TESTE=passeio, DROPS_HORA=molhada, 128 s)
```
pa 120 (667.0, 0.0, 571.0) 10 s, pior quadro 34 ms, ultra 3
pa 240 (695.0, 0.0, 571.0) 12 s, pior quadro 28 ms, ultra 3
pa 360 (709.0, 0.0, 557.0) 14 s, pior quadro 26 ms, ultra 3
pa 480 (709.0, 0.0, 529.0) 16 s, pior quadro 36 ms, ultra 3
pa 600 (708.0, 0.0, 501.0) 18 s, pior quadro 36 ms, ultra 3
engasgo de 142 ms em main (708, 8, 494): carro da loja f147 45 ms | shaders novos 88
engasgo de 133 ms em main (708, 8, 491): pedaço de bloco_7_6 (faltam 16) 3 ms, pedaço de bloco_7_6 (faltam 15) 3 ms
engasgo de 83 ms em main (708, 8, 489): pedaço de bloco_7_6 (faltam 14) 3 ms, pedaço de bloco_7_6 (faltam 13) 3 ms, carro da loja uno 14 ms | shaders novos 4
engasgo de 51 ms em main (708, 8, 488): pedaço de bloco_7_6 (faltam 11) 3 ms | shaders novos 4
engasgo de 149 ms em main (708, 8, 488): pedaço de bloco_7_6 (faltam 10) 3 ms, pedaço de bloco_7_6 (faltam 9) 3 ms, lugar tiguan+lambo 45 ms | shaders novos 27
engasgo de 100 ms em main (708, 8, 485): pedaço de bloco_7_6 (faltam 8) 3 ms, pedaço de bloco_7_6 (faltam 7) 2 ms, carro da loja corsa 6 ms
engasgo de 146 ms em main (708, 8, 484): pedaço de bloco_7_6 (faltam 6) 3 ms, lugar golfgti+sfn 30 ms | shaders novos 35
pa 720 (708.0, 0.0, 473.0) 25 s, pior quadro 4383 ms, ultra 3
engasgo de 104 ms em main (708, 8, 482): nada nosso | shaders novos 14
engasgo de 67 ms em main (708, 8, 480): lugar jetta+m850 15 ms, carro da loja golg2 6 ms | shaders novos 14
engasgo de 67 ms em main (708, 8, 480): pedaço de bloco_6_5 (faltam 23) 3 ms, pedaço de bloco_6_5 (faltam 22) 3 ms | shaders novos 14
engasgo de 100 ms em main (708, 8, 479): pedaço de bloco_6_5 (faltam 21) 3 ms, pedaço de bloco_6_5 (faltam 20) 3 ms, lugar clio+jerez 32 ms | shaders novos 7
engasgo de 50 ms em main (708, 8, 477): pedaço de bloco_6_5 (faltam 18) 3 ms
engasgo de 133 ms em main (708, 8, 477): pedaço de bloco_6_5 (faltam 17) 3 ms, pedaço de bloco_6_5 (faltam 16) 3 ms, lugar golg5+calotag5 12 ms, carro da loja astrag 25 ms | shaders novos 21
engasgo de 67 ms em main (708, 8, 475): pedaço de bloco_6_5 (faltam 15) 3 ms, pedaço de bloco_6_5 (faltam 14) 3 ms
engasgo de 141 ms em main (708, 8, 473): pedaço de bloco_6_5 (faltam 9) 3 ms, pedaço de bloco_6_5 (faltam 8) 2 ms, lugar golg5+calotag5 11 ms, carro da loja logan 45 ms | shaders novos 29
engasgo de 71 ms em main (708, 8, 471): pedaço de bloco_6_5 (faltam 7) 2 ms
engasgo de 59 ms em main (708, 8, 469): pedaço de bloco_5_5 (faltam 23) 3 ms, pedaço de bloco_5_5 (faltam 22) 3 ms, carro da loja clio 25 ms
pa 840 (708.0, 0.0, 445.0) 27 s, pior quadro 175 ms, ultra 3
pa 960 (708.0, 0.0, 417.0) 29 s, pior quadro 27 ms, ultra 3
engasgo de 60 ms em main (708, 8, 399): carro da loja golg4 31 ms | shaders novos 7
pa 1080 (708.0, 0.0, 389.0) 31 s, pior quadro 82 ms, ultra 3
engasgo de 64 ms em main (708, 8, 398): nada nosso
engasgo de 120 ms em main (708, 8, 378): nada nosso | shaders novos 18
engasgo de 109 ms em main (708, 8, 376): carro da loja voyage 5 ms
engasgo de 63 ms em main (708, 8, 374): lugar saveiro+m850 21 ms
pa 1200 (709.0, 0.0, 361.0) 33 s, pior quadro 137 ms, ultra 3
engasgo de 98 ms em main (709, 8, 360): lugar sandero+jerez 90 ms | shaders novos 11
engasgo de 59 ms em main (709, 8, 358): lugar saveirog5+m850 39 ms | shaders novos 7
engasgo de 71 ms em main (709, 8, 348): nada nosso | shaders novos 7
engasgo de 104 ms em main (709, 8, 347): lugar saveirorobust+work 22 ms | shaders novos 7
pa 1320 (709.0, 0.0, 333.0) 35 s, pior quadro 111 ms, ultra 3
engasgo de 99 ms em main (708, 8, 335): lugar santacruz+hre522 96 ms | shaders novos 4
engasgo de 53 ms em main (709, 8, 331): nada nosso
engasgo de 57 ms em main (709, 8, 329): lugar f150+raptor 19 ms | shaders novos 7
pa 1440 (709.0, 0.0, 355.0) 37 s, pior quadro 117 ms, ultra 3
engasgo de 61 ms em main (709, 8, 366): nada nosso | shaders novos 7
pa 1560 (709.0, 0.0, 383.0) 39 s, pior quadro 70 ms, ultra 3
engasgo de 56 ms em main (709, 8, 374): nada nosso | shaders novos 7
pa 1680 (709.0, 0.0, 411.0) 41 s, pior quadro 37 ms, ultra 3
pa 1800 (709.0, 0.0, 439.0) 43 s, pior quadro 27 ms, ultra 3
pa 1920 (709.0, 0.0, 467.0) 45 s, pior quadro 31 ms, ultra 3
pa 2040 (685.0, 0.0, 470.0) 47 s, pior quadro 56 ms, ultra 3
engasgo de 73 ms em main (677, 8, 470): nada nosso | shaders novos 7
engasgo de 53 ms em main (674, 8, 470): nada nosso | shaders novos 7
engasgo de 100 ms em main (670, 8, 469): nada nosso | shaders novos 14
engasgo de 133 ms em main (668, 8, 469): nada nosso | shaders novos 7
pa 2160 (657.0, 0.0, 469.0) 49 s, pior quadro 103 ms, ultra 3
engasgo de 72 ms em main (666, 8, 469): nada nosso
engasgo de 104 ms em main (665, 8, 469): nada nosso
engasgo de 124 ms em main (664, 8, 469): nada nosso | shaders novos 14
engasgo de 129 ms em main (662, 8, 469): nada nosso | shaders novos 7
engasgo de 121 ms em main (660, 8, 469): carro da loja monaro 59 ms | shaders novos 12
engasgo de 83 ms em main (658, 8, 469): nada nosso
engasgo de 69 ms em main (657, 8, 469): nada nosso
engasgo de 94 ms em main (656, 8, 469): carro da loja saveirorobust 25 ms
engasgo de 77 ms em main (655, 8, 469): nada nosso
engasgo de 64 ms em main (654, 8, 469): nada nosso
engasgo de 50 ms em main (653, 8, 469): nada nosso
engasgo de 63 ms em main (652, 8, 469): nada nosso
engasgo de 58 ms em main (651, 8, 469): nada nosso
engasgo de 56 ms em main (651, 8, 469): nada nosso
pa 2280 (629.0, 0.0, 468.0) 51 s, pior quadro 164 ms, ultra 3
engasgo de 149 ms em main (638, 8, 469): nada nosso
desempenho: main (638.0, 8.0, 469.0) | fps 54, pior quadro 149 ms, engasgos 50 | placa 6.9 ms, processador 6.4 ms | desenhos 3232, triângulos 2.91 mi, vídeo 2716 MB | ultra nível 3 | tela 768
engasgo de 130 ms em main (635, 8, 469): carro da loja e36 7 ms | shaders novos 7
engasgo de 77 ms em main (633, 8, 469): nada nosso
engasgo de 60 ms em main (632, 8, 469): nada nosso
engasgo de 55 ms em main (632, 8, 469): carro da loja jetta 11 ms
engasgo de 74 ms em main (612, 8, 468): carro da loja rs6 10 ms | shaders novos 7
pa 2400 (601.0, 0.0, 468.0) 53 s, pior quadro 178 ms, ultra 3
pa 2520 (577.0, 0.0, 465.0) 55 s, pior quadro 32 ms, ultra 3
pa 2640 (593.0, 0.0, 468.0) 57 s, pior quadro 32 ms, ultra 3
pa 2760 (599.0, 0.0, 489.0) 59 s, pior quadro 27 ms, ultra 3
engasgo de 50 ms em main (598, 9, 501): nada nosso
pa 2880 (597.0, 0.0, 517.0) 61 s, pior quadro 46 ms, ultra 3
pa 3000 (597.0, 0.0, 545.0) 63 s, pior quadro 40 ms, ultra 3
pa 3120 (598.0, 0.0, 572.0) 65 s, pior quadro 33 ms, ultra 3
pa 3240 (626.0, 0.0, 572.0) 67 s, pior quadro 31 ms, ultra 3
pa 3360 (654.0, 0.0, 571.0) 69 s, pior quadro 39 ms, ultra 3
engasgo de 54 ms em main (658, 9, 574): nada nosso
engasgo de 56 ms em main (658, 9, 578): pedaço de bloco_6_9 (faltam 11) 3 ms, pedaço de bloco_6_9 (faltam 10) 3 ms
pa 3480 (658.0, 0.0, 585.0) 71 s, pior quadro 68 ms, ultra 3
pa 3600 (672.0, 0.0, 571.0) 73 s, pior quadro 41 ms, ultra 3
pa 3720 (700.0, 0.0, 571.0) 75 s, pior quadro 43 ms, ultra 3
pa 3840 (711.0, 0.0, 589.0) 77 s, pior quadro 27 ms, ultra 3
pa 3960 (712.0, 0.0, 617.0) 79 s, pior quadro 29 ms, ultra 3
pa 4080 (713.0, 0.0, 645.0) 81 s, pior quadro 32 ms, ultra 3
desempenho: main (713.0, 9.0, 638.0) | fps 66, pior quadro 130 ms, engasgos 8 | placa 6.7 ms, processador 5.7 ms | desenhos 903, triângulos 0.99 mi, vídeo 2801 MB | ultra nível 3 | tela 768
pa 4200 (713.0, 0.0, 673.0) 83 s, pior quadro 32 ms, ultra 3
engasgo de 93 ms em main (713, 10, 671): nada nosso
engasgo de 53 ms em main (713, 10, 673): nada nosso
pa 4320 (713.0, 0.0, 701.0) 85 s, pior quadro 93 ms, ultra 3
pa 4440 (713.0, 0.0, 729.0) 87 s, pior quadro 21 ms, ultra 3
pa 4560 (713.0, 0.0, 757.0) 89 s, pior quadro 23 ms, ultra 3
pa 4680 (713.0, 0.0, 785.0) 91 s, pior quadro 49 ms, ultra 3
pa 4800 (713.0, 0.0, 787.0) 93 s, pior quadro 29 ms, ultra 3
pa 4920 (713.0, 0.0, 759.0) 95 s, pior quadro 27 ms, ultra 3
pa 5040 (713.0, 0.0, 731.0) 97 s, pior quadro 27 ms, ultra 3
pa 5160 (713.0, 0.0, 703.0) 99 s, pior quadro 26 ms, ultra 3
pa 5280 (713.0, 0.0, 675.0) 101 s, pior quadro 29 ms, ultra 3
pa 5400 (713.0, 0.0, 647.0) 103 s, pior quadro 27 ms, ultra 3
pa 5520 (713.0, 0.0, 619.0) 105 s, pior quadro 28 ms, ultra 3
pa 5640 (713.0, 0.0, 591.0) 107 s, pior quadro 28 ms, ultra 3
pa 5760 (705.0, 0.0, 571.0) 109 s, pior quadro 46 ms, ultra 3
pa 5880 (677.0, 0.0, 571.0) 111 s, pior quadro 35 ms, ultra 3
desempenho: main (684.0, 9.0, 571.0) | fps 83, pior quadro 93 ms, engasgos 2 | placa 6.2 ms, processador 4.6 ms | desenhos 2300, triângulos 2.43 mi, vídeo 2561 MB | ultra nível 3 | tela 768
pa 6000 (658.0, 0.0, 580.0) 113 s, pior quadro 32 ms, ultra 3
pa fim
```

### Linhas do teste `peso` (DROPS_TESTE=peso, DROPS_HORA=molhada, 35 s)
```
engasgo de 147 ms em main (659, 8, 605): nada nosso | shaders novos 369
engasgo de 123 ms em main (659, 8, 591): nada nosso | shaders novos 191
ps salao            desenhos  2538  triangulos   3.14 M  script 1711.63 ms  fisica  7.57 ms  video  2467 MB  nos 16163  blocos 13
engasgo de 63 ms em main (659, 8, 591): nada nosso
ps salao_pra_rua    desenhos  3063  triangulos   3.81 M  script 19.23 ms  fisica  8.16 ms  video  2467 MB  nos 16163  blocos 13
ps segundo_andar    desenhos  2501  triangulos   2.77 M  script 19.23 ms  fisica  8.16 ms  video  2471 MB  nos 16163  blocos 13
ps andar_janela     desenhos  2572  triangulos   3.01 M  script 36.43 ms  fisica  7.71 ms  video  2471 MB  nos 16163  blocos 13
engasgo de 133 ms em main (659, 8, 569): nada nosso | shaders novos 160
engasgo de 83 ms em main (659, 8, 569): nada nosso
ps rua_portao       desenhos  2723  triangulos   2.92 M  script 49.33 ms  fisica  7.37 ms  video  2471 MB  nos 16163  blocos 13
ps rua_comprida     desenhos   491  triangulos   0.92 M  script 49.33 ms  fisica  7.37 ms  video  2471 MB  nos 16163  blocos 13
ps rua_outro_lado   desenhos   722  triangulos   1.03 M  script 49.33 ms  fisica  7.37 ms  video  2471 MB  nos 16163  blocos 13
```

### Linhas da medição a pé: oficina, rua e galpão (474 s)
```
md versao 2026-12-30e grafico ultra nivel 3 hora molhada modo livre tela (1360, 768) vsync 1 carro uno
md --- oficina: a pe true
md OFICINA                            fps  67.7  quadro  14.8 ms  99% abaixo de  18.8 ms  pior  21.2 ms  placa  11.4  processador   6.7  fisica  4.3  desenhos  2203  tri  2.94 M
md    fps em cada direcao: [72, 75, 76, 76, 69, 63, 61, 59, 60, 65, 70, 67]  janela em foco true  pessoa em (659.0, 7.0, 593.0)
md oficina, pior direcao              fps  58.6  quadro  17.1 ms  99% abaixo de  21.7 ms  pior  22.1 ms  placa  13.9  processador   7.9  fisica  5.0  desenhos  2720  tri  3.77 M
md oficina: luzes ligadas 66, com sombra 8
md    sombra: MapaCIC/DropsGarage/@OmniLight3D@23 OmniLight3D
md    sombra: MapaCIC/DropsGarage/@OmniLight3D@27 OmniLight3D
md    sombra: MapaCIC/DropsGarage/@OmniLight3D@28 OmniLight3D
md    sombra: MapaCIC/DropsGarage/LuzCabine/@SpotLight3D@76 SpotLight3D
md    sombra: MapaCIC/DropsGarage/LuzCabine/@SpotLight3D@77 SpotLight3D
md    sombra: MapaCIC/PostesNoite/@SpotLight3D@875 SpotLight3D
md    sombra: MapaCIC/PostesNoite/@SpotLight3D@876 SpotLight3D
md    sombra: MapaCIC/PostesNoite/@SpotLight3D@877 SpotLight3D
md    sem sombra dos postes                ganha   0.3 ms ( 58 ->  59 fps)  placa  +0.0  processador  -0.2  desenhos   +17
md    sem luz dos postes (inteira)         ganha   0.8 ms ( 56 ->  58 fps)  placa  -0.1  processador  -0.3  desenhos    -7
md    sem sombra de todas as luzes         ganha   4.1 ms ( 58 ->  76 fps)  placa  -3.2  processador  -2.8  desenhos -1504
md    sem todas as lampadas                ganha   6.5 ms ( 47 ->  69 fps)  placa  -6.3  processador  -4.1  desenhos -1497
md    sem sombra de contato (SSAO)         ganha  -1.3 ms ( 48 ->  45 fps)  placa  -0.1  processador  +0.5  desenhos    +7
md    sem luz rebatida (SSIL)              ganha   0.4 ms ( 59 ->  61 fps)  placa  -0.6  processador  -0.2  desenhos   -29
md    sem brilho (glow)                    ganha   0.1 ms ( 60 ->  60 fps)  placa  -0.3  processador  +0.1  desenhos   -46
md    sem reflexo na tela (SSR)            ganha   0.1 ms ( 58 ->  58 fps)  placa  -0.6  processador  +0.3  desenhos   +30
md    sem borda lisa (MSAA+SMAA)           ganha  -0.0 ms ( 58 ->  58 fps)  placa  -1.9  processador  +0.1  desenhos   -18
md    sem imagem 3D na metade              ganha  -0.8 ms ( 57 ->  55 fps)  placa  -7.3  processador  +0.4  desenhos   +11
md    sem carros parados (52)              ganha  -0.5 ms ( 58 ->  56 fps)  placa  -0.2  processador  -0.1  desenhos  -126
md    sem transito (16)                    ganha  -0.5 ms ( 57 ->  55 fps)  placa  +0.1  processador  +0.1  desenhos   +26
md    sem pessoas (13)                     ganha   0.4 ms ( 60 ->  61 fps)  placa  -0.5  processador  -0.5  desenhos  -137
md    sem seu carro                        ganha   2.6 ms ( 60 ->  71 fps)  placa  -1.1  processador  -1.9  desenhos  -525
md    sem blocos da cidade                 ganha   1.0 ms ( 59 ->  63 fps)  placa  -0.4  processador  -0.8  desenhos  -370
md    sem predio da Drops                  ganha   6.0 ms ( 59 ->  91 fps)  placa  -8.1  processador  -3.5  desenhos -1387
md    sem oficina (moveis e rodas)         ganha   3.7 ms ( 62 ->  80 fps)  placa  -4.0  processador  -2.5  desenhos  -814
md    sem loja de carros                   ganha  -0.2 ms ( 61 ->  60 fps)  placa  -0.0  processador  -0.0  desenhos    -2
md    sem barracao                         ganha  -0.7 ms ( 61 ->  59 fps)  placa  -0.1  processador  +0.2  desenhos    +0
md    sem botoes e minimapa                ganha   1.0 ms ( 61 ->  64 fps)  placa  -0.0  processador  -0.1  desenhos   -17
md    sem conta do transito e encontro     ganha   0.9 ms ( 61 ->  65 fps)  placa  +0.2  processador  -0.1  desenhos    -1
md --- rua: a pe true
md RUA                                fps  84.8  quadro  11.8 ms  99% abaixo de  21.8 ms  pior  28.9 ms  placa   7.3  processador   4.2  fisica  4.8  desenhos   813  tri  1.30 M
md    fps em cada direcao: [83, 87, 96, 99, 92, 97, 84, 80, 80, 79, 63, 77]  janela em foco true  pessoa em (658.0, 7.0, 572.0)
md rua, pior direcao                  fps  77.4  quadro  12.9 ms  99% abaixo de  16.3 ms  pior  16.9 ms  placa   8.0  processador   4.9  fisica  4.3  desenhos  1198  tri  1.77 M
md rua: luzes ligadas 72, com sombra 8
md    sombra: MapaCIC/DropsGarage/@OmniLight3D@23 OmniLight3D
md    sombra: MapaCIC/DropsGarage/@OmniLight3D@27 OmniLight3D
md    sombra: MapaCIC/DropsGarage/@OmniLight3D@28 OmniLight3D
md    sombra: MapaCIC/DropsGarage/LuzCabine/@SpotLight3D@76 SpotLight3D
md    sombra: MapaCIC/DropsGarage/LuzCabine/@SpotLight3D@77 SpotLight3D
md    sombra: MapaCIC/PostesNoite/@SpotLight3D@872 SpotLight3D
md    sombra: MapaCIC/PostesNoite/@SpotLight3D@875 SpotLight3D
md    sombra: MapaCIC/PostesNoite/@SpotLight3D@876 SpotLight3D
md    sem sombra dos postes                ganha   0.4 ms ( 82 ->  84 fps)  placa  -0.4  processador  -0.3  desenhos   -62
md    sem luz dos postes (inteira)         ganha   0.1 ms ( 78 ->  78 fps)  placa  -0.8  processador  -0.1  desenhos   -14
md    sem sombra de todas as luzes         ganha   1.3 ms ( 72 ->  79 fps)  placa  -0.5  processador  -0.7  desenhos  -203
md    sem todas as lampadas                ganha   2.2 ms ( 68 ->  80 fps)  placa  -2.1  processador  -1.7  desenhos  -382
md    sem sombra de contato (SSAO)         ganha   0.7 ms ( 66 ->  69 fps)  placa  -0.2  processador  -0.2  desenhos   -53
md    sem luz rebatida (SSIL)              ganha  -0.2 ms ( 71 ->  70 fps)  placa  -0.5  processador  +0.0  desenhos    -1
md    sem brilho (glow)                    ganha  -0.3 ms ( 66 ->  65 fps)  placa  -0.3  processador  +0.3  desenhos   +85
md    sem reflexo na tela (SSR)            ganha  -0.7 ms ( 70 ->  67 fps)  placa  -0.5  processador  +0.4  desenhos  +126
md    sem borda lisa (MSAA+SMAA)           ganha   0.2 ms ( 72 ->  73 fps)  placa  -0.9  processador  -0.0  desenhos    -2
md    sem imagem 3D na metade              ganha   0.1 ms ( 67 ->  67 fps)  placa  -4.0  processador  +0.0  desenhos   +86
md    sem carros parados (52)              ganha   1.1 ms ( 71 ->  78 fps)  placa  -0.1  processador  -0.7  desenhos  -148
md    sem transito (16)                    ganha  -1.3 ms ( 70 ->  65 fps)  placa  +0.0  processador  +0.4  desenhos   -14
md    sem pessoas (24)                     ganha   0.0 ms ( 71 ->  71 fps)  placa  -0.2  processador  -0.1  desenhos   -18
md    sem seu carro                        ganha   0.9 ms ( 71 ->  76 fps)  placa  -0.4  processador  -0.6  desenhos  -272
md    sem blocos da cidade                 ganha   1.7 ms ( 63 ->  70 fps)  placa  -1.9  processador  -0.9  desenhos  -257
md    sem predio da Drops                  ganha  -0.4 ms ( 66 ->  64 fps)  placa  -0.7  processador  -0.2  desenhos   -60
md    sem oficina (moveis e rodas)         ganha   3.4 ms ( 67 ->  87 fps)  placa  -0.6  processador  -1.6  desenhos  -473
md    sem loja de carros                   ganha  -2.1 ms ( 70 ->  61 fps)  placa  +0.0  processador  +0.7  desenhos   -17
md    sem barracao                         ganha  -0.7 ms ( 69 ->  66 fps)  placa  -0.1  processador  +0.5  desenhos   +23
md    sem botoes e minimapa                ganha   1.3 ms ( 68 ->  74 fps)  placa  -0.0  processador  -0.1  desenhos   -65
md    sem conta do transito e encontro     ganha   2.7 ms ( 67 ->  82 fps)  placa  +0.0  processador  -0.3  desenhos   +13
md --- galpao: a pe true
md GALPAO                             fps  83.4  quadro  12.0 ms  99% abaixo de  16.3 ms  pior  21.7 ms  placa   6.5  processador   4.0  fisica  4.7  desenhos   689  tri  0.97 M
md    fps em cada direcao: [88, 82, 83, 76, 70, 71, 79, 94, 93, 92, 87, 86]  janela em foco false  pessoa em (1114.0, 7.0, 107.0)
md galpao, pior direcao               fps  70.5  quadro  14.2 ms  99% abaixo de  16.6 ms  pior  19.8 ms  placa   6.8  processador   5.1  fisica  4.5  desenhos  1190  tri  1.16 M
md galpao: luzes ligadas 64, com sombra 8
md    sombra: MapaCIC/DropsGarage/@OmniLight3D@23 OmniLight3D
md    sombra: MapaCIC/DropsGarage/@OmniLight3D@27 OmniLight3D
md    sombra: MapaCIC/DropsGarage/@OmniLight3D@28 OmniLight3D
md    sombra: MapaCIC/DropsGarage/LuzCabine/@SpotLight3D@76 SpotLight3D
md    sombra: MapaCIC/DropsGarage/LuzCabine/@SpotLight3D@77 SpotLight3D
md    sombra: MapaCIC/PostesNoite/@SpotLight3D@875 SpotLight3D
md    sombra: MapaCIC/PostesNoite/@SpotLight3D@876 SpotLight3D
md    sombra: MapaCIC/PostesNoite/@SpotLight3D@877 SpotLight3D
md    sem sombra dos postes                ganha  -0.3 ms ( 69 ->  68 fps)  placa  -0.1  processador  +0.2  desenhos   +50
md    sem luz dos postes (inteira)         ganha   0.8 ms ( 66 ->  69 fps)  placa  -0.3  processador  -0.3  desenhos    +0
md    sem sombra de todas as luzes         ganha   0.0 ms ( 69 ->  69 fps)  placa  -0.0  processador  +0.0  desenhos    -2
md    sem todas as lampadas                ganha   1.0 ms ( 71 ->  77 fps)  placa  -1.6  processador  -0.7  desenhos   +35
md    sem sombra de contato (SSAO)         ganha   0.6 ms ( 70 ->  73 fps)  placa  -0.2  processador  -0.0  desenhos   -12
md    sem luz rebatida (SSIL)              ganha  -0.1 ms ( 74 ->  73 fps)  placa  -0.5  processador  -0.1  desenhos    +3
md    sem brilho (glow)                    ganha   0.1 ms ( 72 ->  72 fps)  placa  -0.3  processador  +0.0  desenhos    +0
md    sem reflexo na tela (SSR)            ganha   0.3 ms ( 72 ->  73 fps)  placa  -0.6  processador  -0.1  desenhos    -6
md    sem borda lisa (MSAA+SMAA)           ganha   0.6 ms ( 70 ->  73 fps)  placa  -0.6  processador  -0.2  desenhos    +6
md    sem imagem 3D na metade              ganha   0.0 ms ( 66 ->  67 fps)  placa  -3.6  processador  -0.1  desenhos   -35
md    sem carros parados (50)              ganha   0.3 ms ( 71 ->  73 fps)  placa  -0.2  processador  -0.2  desenhos   -78
md    sem transito (16)                    ganha   0.4 ms ( 70 ->  72 fps)  placa  -0.0  processador  -0.2  desenhos   -47
md    sem pessoas (33)                     ganha   0.7 ms ( 70 ->  74 fps)  placa  -0.5  processador  -0.5  desenhos  -128
md    sem seu carro                        ganha   2.3 ms ( 68 ->  81 fps)  placa  -0.5  processador  -1.1  desenhos  -244
md    sem blocos da cidade                 ganha   1.2 ms ( 67 ->  73 fps)  placa  -0.8  processador  -0.5  desenhos  -218
md    sem predio da Drops                  ganha   0.3 ms ( 67 ->  69 fps)  placa  +0.0  processador  -0.1  desenhos   -16
md    sem oficina (moveis e rodas)         ganha   1.6 ms ( 68 ->  76 fps)  placa  -0.0  processador  -0.6  desenhos  -156
md    sem loja de carros                   ganha  -0.3 ms ( 70 ->  68 fps)  placa  -0.0  processador  -0.1  desenhos    +0
md    sem barracao                         ganha  -0.2 ms ( 69 ->  68 fps)  placa  +0.0  processador  +0.0  desenhos   +19
md    sem botoes e minimapa                ganha   0.8 ms ( 70 ->  74 fps)  placa  -0.1  processador  +0.0  desenhos   -65
md    sem conta do transito e encontro     ganha   2.8 ms ( 70 ->  87 fps)  placa  +0.1  processador  -0.3  desenhos    -6
md fim
```
