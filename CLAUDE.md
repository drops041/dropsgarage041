# Drops Garage Racha

Jogo 3D de carro rebaixado e oficina de funilaria/pintura, em **Godot 4.8** (GDScript, Forward+), só pra PC por enquanto.
O dono do projeto tem uma oficina de verdade, a Drops Garage, em Curitiba (CIC). A cidade do jogo é o bairro dele.
Versão deste arquivo: 2026-12-31f. A versão do jogo está em `VERSAO_JOGO`, no `scripts/dados.gd`.

## Como falar com o dono
- Português do Brasil, simples e direto. Ele não é programador: diga o que mudou na tela, não no código. Se ele precisar fazer algo, passo a passo.
- Não concorde só por concordar. Se um pedido piora o jogo, diga por quê e proponha o melhor jeito, pra decidirem juntos.
- O que precisar baixar (grátis e com licença que permita), pode baixar sem perguntar.
- Antes de dar uma parte por pronta, tire fotos do jogo e mostre pra ele.
- Diga a verdade sobre o que não foi testado. "Passou no teste" só depois de rodar.

## Regras do jogo (o dono já decidiu)
- Foco: carros e mecânica, qualidade antes de coisa nova. Cenário vem depois.
- **Não mudar a frente da Saveiro G5** (id `saveirog5`): é o carro dele e o principal do jogo.
- Não mudar o formato das 4 lâmpadas penduradas da oficina.
- A noite molhada é a hora padrão; a tarde fica como opção no botão HORA.
- Nome de carro e de roda sempre inventado, sem emblema nem marca de verdade. Placa de comércio só com o tipo ("Panificadora").
- Não repetir roda na parede da loja.
- Música: só com autorização pra jogo vendido. Nada tirado do YouTube. O dono ouve antes de entrar.
- No modo livre dá pra escolher carro novo ou "piseira" (batido, pra reformar).
- Meta: 60 fps no PC dele (GTX 1070, tela 1360x768), sem engasgo. Leve sempre ganha de bonito que trava.
- Com a música, só o cone do sub se mexe. O carro não pula.
- No PC, botão não fica em cima do carro: os de quem está a pé vão na 2ª fileira de cima, embaixo do FOTO (`_alinhar_pe` no `main.gd`).
- Caminhonete (`estribo` na ficha) baixa até o estribo encostar no chão.
- Fumaça na roda só no burnout e no drift de freio de mão. Em curva e arrancada normal não: ele pediu pra tirar.
- Flutter ("stu-tu-tu") na TROCA DE MARCHA e quando SOLTA O ACELERADOR com a turbina cheia, uma vez só cada (nunca dois seguidos, nunca em toquinho no pedal). Nada de estouro solto na rua.
- O agente que caça bugs sozinho está guardado: só fazer quando ele pedir.

## Toda vez que mudar o jogo
1. Suba a letra ou a data de `VERSAO_JOGO` em `scripts/dados.gd`. Isso reseta o jogo de propósito, pra testar com os carros originais.
2. Escreva uma seção curta no `LEIA-ME.txt` (as mais novas ficam em cima) dizendo o que mudou e como mexer.
3. Anote no `MUDANCAS_CODE.md` (crie se não existir): data, versão, arquivos mexidos e o que falta.
4. Peça pra ele fechar e abrir o jogo de novo.

## Esta pasta e o GitHub
- No PC, esta pasta veio do ZIP do GitHub (`drops041/dropsgarage041`, ramo `fase-1`) e **não é um repositório git**. Não rode `git init` nem envie nada sem ele pedir.
- O dono também trabalha com o Claude no aplicativo (celular). É esse Claude que envia pro GitHub e escreve nesta pasta.
  Só um dos dois mexe por vez. O `MUDANCAS_CODE.md` serve pra um saber o que o outro fez.
- **O repositório é PÚBLICO.** Nunca escreva senha, chave ou dado pessoal em arquivo do projeto. A chave de assinatura do Android fica fora daqui.
- Só existem nesta pasta, não estão no GitHub (a licença não deixa publicar o arquivo solto): as 15 rodas `bav*`, `raio527`, `raio201`, `ciber`
  e `fiosolto`, os motores `audio/motor/real/quatro.res`, `v8.res`, `seis.res` e `diesel.res`, mais `longe_pc.res`, em `modelos/rodas/` (com o ícone em `modelos/rodas/icones/`) e `modelos/carros/suspensao/ar.glb`. **Não apague.**
- Não apague a pasta `.godot` à toa: importar tudo de novo demora.
- `project.godot`: mude só a linha necessária, nunca troque o arquivo inteiro.

## Primeiro de tudo: você está no PC ou na nuvem?
Confira antes de começar (Windows com a GTX 1070 = PC; Linux sem placa de vídeo = nuvem) e **diga ao dono na primeira frase da resposta**.
- **No PC:** pode tudo que está aqui: medir FPS, tirar foto de verdade, usar o jogo salvo dele (com cópia).
- **Na nuvem:** não existe FPS, nem o jogo salvo, nem as rodas que só ficam no PC. Se a tarefa for medir FPS ou olhar o jogo no PC, avise logo e pare:
  ele precisa abrir a conversa do Code no aplicativo do computador. Serve pra mexer em código, contar peças e rodar os roteiros sem tela.
  O trabalho sai num ramo separado (`claude/...`): diga o nome do ramo no final, que o Claude do aplicativo confere e junta no `fase-1`.

## Rodar o jogo (PowerShell, dentro desta pasta)
```powershell
$godot = "$env:USERPROFILE\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe"
& $godot --path .                        # abre o jogo (cena cenas/garagem.tscn)
& $godot --headless --path . --import    # depois de pôr imagem, modelo ou shader novo
```
- Registro da partida: `$env:APPDATA\Godot\app_userdata\Drops Garage Racha\logs\godot.log`. Procure `desempenho:` (fps, pior quadro, desenhos),
  `engasgo de` e `SCRIPT ERROR`.
- Se ele estiver com o jogo aberto, não feche. Peça pra ele fechar.

## Testes
- **Os testes gravam no mesmo lugar que o jogo dele.** Antes de rodar, copie a pasta `$env:APPDATA\Godot\app_userdata\Drops Garage Racha`
  pra outro lugar e devolva depois.
- Se faltar arquivo em `testes` ou `ferramentas`: `Expand-Archive -Force testes_e_ferramentas.zip .` (o zip está só na pasta do PC).
- Roteiro automático (joga sozinho e escreve o resultado):
```powershell
$env:DROPS_TESTE = "hora"; $env:DROPS_PERSONAGEM = "avatar"
& $godot --headless --path . cenas/main.tscn
Remove-Item Env:DROPS_TESTE, Env:DROPS_PERSONAGEM
```
  Roteiros: `hora roda porta luz revisao macaco dina andar rolo guia passeio chao chapa desce ladeira afunda turbina burnout estrada tela` (`testes/passos_*.gd`) e
  `12 13 19 21 posto banco polir areas nivel` (dentro do código). `revisao` aceita `DROPS_SO=saveirog5,corsa` pra olhar só alguns carros.
  Certo é terminar sem `SCRIPT ERROR`. Se passar de 10 minutos, pare e leia o que saiu.
- Fotos (sem `--headless`): `DROPS_FOTO` é o caminho com `%s`, por exemplo `C:/temp/%s.png`.
  `testes/teste_luz_perto.tscn` farol e lanterna de perto (`DROPS_SO`, `DROPS_DIST`, `DROPS_ACESO=1`); `teste_rua.tscn` rua (`DROPS_VISTAS`, `DROPS_CARRO`);
  `teste_galpao.tscn` encontro; `teste_burnout.tscn` burnout (`DROPS_BO` no lugar de `DROPS_FOTO`, rodar com `--fixed-fps 12`); `teste_portas.tscn`, `teste_freio.tscn`, `teste_lado.tscn`. Leia o começo do `.gd` pra ver as opções.
- Depois de testar, apague todas as variáveis `DROPS_*`: com elas ligadas o jogo muda de comportamento.

## Onde fica cada coisa
| Lugar | O que é |
|---|---|
| `scripts/dados.gd` | Autoload `Dados`: versão, carros, cores, dinheiro, salvar/carregar, vigia do FPS |
| `scripts/main.gd` | Cidade, dirigir, a pé, trânsito, testes. Arquivo de 5.600 linhas: procure antes de ler |
| `scripts/carro_visual.gd` | Monta o carro: pintura, vidro, luzes, rodas, altura |
| `scripts/oficina.gd`, `pintura_mao.gd`, `camada_tinta.gd`, `servico_rapido.gd`, `desmontagem.gd` | Oficina a pé, pistola, lixa, polimento, tirar peça |
| `scripts/garagem.gd` | Garagem com menu |
| `scripts/luzes_carro.gd`, `suspensao_carro.gd`, `acessorios.gd` | Farol/seta/barra, freio e bolsa de ar, aerofólio |
| `scripts/hora.gd`, `graficos.gd`, `leveza.gd` | Noite e chuva, qualidade gráfica, o que deixa leve |
| `scripts/sombra_leve.gd` | Dentro da oficina: prende o carro parado e troca a sombra do boneco por uma mancha macia, pra não refazer sombra todo quadro |
| `scripts/carregando.gd`, `aquecer.gd` | Tela de carregamento; prepara os carros atrás dela pra não travar na rua |
| `scripts/trio_goiano.gd`, `tampao_som.gd` | Som na caçamba, no porta-malas e nas portas; cor das tábuas em `Dados.SOM_TABUAS` |
| `scripts/minhas_musicas.gd`, `painel_musica.gd` | Rádio; o jogador põe as músicas dele em `Músicas\Drops Garage` |
| `scripts/pistola_hvlp.gd` | Pistola de pintura (modelo do dono, `modelos/pecas/pistola.glb`) |
| `scripts/turbo_carro.gd`, `motor_generico.gd`, `motor_dados.gd` | Turbina e motor no cofre; potência e preço de cada preparação |
| `scripts/painel_carro.gd` | Mostrador, rádio e saída de ar dos carros que vieram com o painel vazio |
| `scripts/camera_dentro.gd`, `faiscas.gd` | Primeira pessoa dirigindo; faísca e som quando raspa |
| `scripts/direcao.gd` | Volante, aderência dos pneus e ajuda pra não rodar em alta. `CURVA_G` / `CURVA_G_ALTA` = quanto o carro vira na cidade e em alta |
| `scripts/ronco_motor.gd` | Som do motor: gravação de verdade por tipo de motor (4 cilindros, V8, 6 cilindros, diesel) + câmbio de 5 marchas |
| `scripts/burnout.gd` | Burnout (freio de mão + acelerador parado) e drift: fumaça, marca de pneu, zerinho e saída patinando; tração em `MotorDados.TRACAO` |
| `scripts/historia*.gd`, `clandestina.gd` | Modo história e arrancada |
| `mapa_cic/` | Mapa do bairro em blocos |
| `carros.json` | Ficha de cada carro: medidas, arcos, luzes, preço (46 carros) |
| `ferramentas/` | Programas em Python que preparam modelos. `importar_carro.py` traz carro novo |
| `LEIA-ME.txt` | Diário técnico completo. É enorme: busque pela palavra, não leia inteiro |
| `IDEIAS.txt`, `LICENCAS.txt` | Ideias combinadas; origem e licença de cada modelo |

## Cuidados técnicos
- Material do carro é reconhecido pelo começo do nome: `PAINT__ GLASS__ TAIL__ LUZ__ CROMO__ LENTE__ PNEU__ ARO__ INTERIOR__`. Nome errado vira plástico fosco.
- Farol e lanterna desenhados: `ferramentas/lentes.py` + `imagens/luzes/`. Nesses `.import`, `fix_alpha_border` fica desligado. Pra mudar só o desenho use `--so-desenho`.
- Não troque de shader durante o jogo (dá engasgo): mude valores, como a noite faz com os globais `noite` e `molhado`.
- À noite, só carro e gente fazem sombra dos postes. Ligar sombra em tudo derrubou o jogo pra 36 fps.
- Roda nova na loja: rode `ferramentas/rodas_longe.gd`, senão ela não aparece na parede vista de longe.
- Todas as rodas do carro têm o mesmo tamanho. Se uma parecer maior, o problema é a carroceria torta (`nivel` no `carros.json`).

## Modelo novo
- Baixe só `.glb`, `.gltf`, `.fbx`, `.obj` ou `.blend`. Nada executável, nada de site desconhecido, nenhum plugin de Godot de terceiros.
- Confira a licença antes. Uso não comercial (NC), "editorial" e modelo tirado de outro jogo não entram. Anote no `LICENCAS.txt`.
- Modelo do CGTrader só depois que o repositório for privado.

## O que falta (na ordem)
1. Gráfico dos carros de perto: feito em `saveirog5` e `uno` (30i). Falta levar pros outros carros, poucos por vez, com foto de antes e depois, sem cair de 60 fps
   (a tabela está no `MUDANCAS_CODE.md`). Medir a 31a no PC antes.
   O limite é o processador (i7-4770), não a placa: menos pedidos de desenho e menos conta por quadro. Falta também a travada do passeio perto de (582 a 632, 469) e (614, 572).
2. Carros novos do Sketchfab que ele escolheu: Peugeot 206, 207 e 308 (com para-choque, farol e saia trocáveis), Punto, Uno Turbo, C10, Equinox, Cruze, Virtus, Monza, S5.
3. Saveiro G4 Surf (corpo da G3 com frente do G4) e Caravan (ver foto antes). Santana e Omega se achar modelo bom.
4. Peças de modificação: motores, volantes e bancos.
5. Gráfico: efeito de câmera/modo foto e pessoas.
6. Arrancada com troca de marcha. Trocar o Lexo NX, porque a licença não deixa vender.
