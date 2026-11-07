# PROGRESSO.md — diário

Formato: data · marco · o que mudou · prova · pendências · próximo passo. Decisões em uma linha.

## 2026-11-02 · M0 começado (ferramentas)

**Feito**
- Esqueleto do repositório: `CLAUDE.md`, `LEIA-ME.md`, `LEGAL.md`, `THIRD_PARTY.md`, `LICENSE`
  (GPL-3.0), `config/hashes.toml` (SHA-1 já verificados da ISO, do XEX base e da TU8),
  `build.command`, `tools/progresso.sh`, `tools/verificar_jogo.sh`, `tools/verificar_publicacao.sh`.
- `tools/setup.sh` com as três peças fixadas por commit: LibertyRecomp `1922957`, port de luisxl15
  `6c9ca0b`, rexglue-skate3 `7eb0faf`. Baixa só os submódulos usados (22 + 22, e MoltenVK no Mac).
- `tools/patches_upstream.py`: aplica os patches do próprio LibertyRecomp só nas dependências
  baixadas, conferindo SHA-256 antes e depois.
- Levantamento das bases em `docs/BASES.md`.

**Prova (Linux x86_64, nuvem)**
- `tools/setup.sh --so-baixar` (etapas 1–3: pré-requisitos, baixar, patches) passa do zero e na
  segunda execução pula tudo. 22/22 submódulos de cada SDK no commit registrado.
- `tools/verificar_publicacao.sh`: 19 arquivos, nada proibido.

**Descobertas que mudam o plano** (detalhes em `docs/BASES.md` e `docs/APRENDIZADOS.md`)
- O LibertyRecomp não usa mais XenonRecomp/plume no Mac: é um fork do SDK rexglue com Vulkan
  via MoltenVK e um backend `gta4_metal`. As duas bases agora são rexglue.
- O app do LibertyRecomp exige **macOS 26 (Tahoe) + SDK 26**. O plano dizia macOS 15.
- O LibertyRecomp traz C++ gerado do jogo no repositório dele: vira oráculo para o M2.
- O rexglue-skate3 registra um commit do imgui que não existe mais no GitHub. Decisão: usar o
  mesmo imgui do SDK do LibertyRecomp (`6d910d5`), registrado em `config/submodulos-substitutos.txt`.

**Pendente para fechar o M0**
- Etapas 4–7 do `setup.sh` (compilar os dois `rexglue`, `unit_tests` e teste de fumaça). Não
  rodaram: o ambiente de nuvem do Claude bloqueia compilar código baixado. Precisam rodar no Mac
  (`build.command`) ou com autorização do mantenedor.
- Saber a versão do macOS do Mac e a memória (8/16/24 GB).
- Registrar aqui a decisão de base com o resultado das duas compilações.

- A pasta do Mac virou clone do repositório (`origin` = GitHub). A VM do Claude não tem credencial
  do GitHub: o Claude faz commit e push pela nuvem e sincroniza a pasta com um `git bundle`; o
  mantenedor faz `git pull`/`git push` pelo Terminal do Mac.
- Tentativas de compilar fora da nuvem (VM do Mac: sem clang ≥ 18 e sem root; duplo clique no
  `build.command` pelo Finder) também foram barradas pela proteção do Claude. O primeiro build
  precisa ser disparado pelo mantenedor.

## 2026-11-02 (noite) · M0 no Mac

**Ambiente do Mac:** macOS 26.5.2, SDK 26.5, só Command Line Tools (sem Xcode), Homebrew com
cmake 4.4.5 e LLVM 23.1.4. Decisão: o macOS já é 26, então a base A (LibertyRecomp) vale sem patch
de versão.

**Feito (o Claude roda o `build.command` pelo Finder, com autorização do mantenedor)**
- Etapas 1–3 passam no Mac: 25 submódulos do LibertyRecomp + 5 do XenosRecomp + 22 do skate3;
  patches do LibertyRecomp, do port B e o nosso 0001 aplicados.
- Configuração do recompilador A passa com o preset `macos-release` (depois de quatro correções:
  spirv-cross/glslang, preset em vez do SDK solto, libc++ do Homebrew, patch 0001). A compilação
  chegou a 62% (510/813) e parou no primeiro shader Metal.

**Bloqueio:** falta o compilador `metal`, que só vem com o **Xcode completo** (App Store) e, no
Xcode 26, com o componente Metal Toolchain. O `setup.sh` agora detecta isso logo na etapa 1.

**Próximo passo:** o mantenedor instala o Xcode e abre uma vez (aceitar a licença, instalar o
Metal Toolchain se oferecer); depois o Claude roda o `build.command` de novo.

## 2026-11-04 · M0 fechado

**Prova (Mac, macOS 26.5.2, Xcode 26 + Metal Toolchain, Homebrew LLVM 23):** `build.command` passou
pelas 7 etapas do `setup.sh` (log em `local/m0-resultado.txt`):
- recompilador A: `third_party/libertyrecomp/glue/rexglue-sdk-main/out/mac-arm64/rexglue`;
- recompilador B: `third_party/rexglue-skate3/out/macos-arm64/rexglue`;
- os dois respondem `--help` e listam `codegen`; `verificar_publicacao.sh` OK (24 arquivos).
- `unit_tests` do A não compilam no Mac (o preset do LibertyRecomp desliga os testes) — aceito.

**Decisão de base:** A (LibertyRecomp) é a principal. As duas compilam no Mac, mas só a A tem
backend Metal, app de Mac (preset `macos-release`) e C++ gerado para comparar. B fica como oráculo.

**Correções do caminho** (todas em `docs/APRENDIZADOS.md`): Xcode completo + Metal Toolchain;
permissão do Terminal para Documentos; patch `rexglue-gta4/0001` (imgui sem `RasterizerGamma`);
fumaça procura os binários em `<fonte>/out/`.

**Em andamento:** `tools/build.sh` (chamado pelo `build.command`): SHA-1 da ISO e da TU8 conferidos
no Mac; compilando o app do LibertyRecomp com 2 compilações por vez (Mac de 8 GB).

**Próximo passo:** abrir o `Liberty Recompiled.app`, instalar com a ISO e a TU8 e ver até onde roda.

## 2026-11-04 (noite) · App do LibertyRecomp compilado no Mac

**Prova:** `build.command` completo (setup.sh 8/8 + build.sh 4/4). `Liberty Recompiled.app` em
`local/build/darwin-arm64/lr-rexglue/LibertyRecomp/`: arm64, assinatura local válida,
14 binários conferidos pelo verificador do próprio LibertyRecomp, sem dependência fora do sistema, 244 MB.
SHA-1 da ISO e da TU8 conferidos no Mac.

**Correções desta rodada:** DXC oficial v1.9.2602 compilado do código (o 1.8 embutido dava SEGV
no SPIR-V); patch `libertyrecomp/0002` (overrides GLSL sem `-Os`); `plume/contrib/Vulkan-Headers`.

**Primeiro teste:** aberto pelo Claude, o app fechou sozinho sem abrir janela. Novo `jogar.command`
abre o app e grava a saída em `local/logs/app-*.log`.

**Próximo passo:** rodar o `jogar.command`, ler o log e seguir para o instalador (ISO + TU8).

## 2026-11-04 (noite) · Jogo rodando no Mac; engasgo resolvido

**Estado:** o GTA IV instala pelo instalador do LibertyRecomp (ISO + TU8) e roda no MacBook Air M2
(8 GB, macOS 26.5.2) com o renderizador **Metal** + MetalFX.

**Feito**
- Vulkan não iniciava (`ErrorIncompatibleDriver`): o `build.sh` grava o manifesto ICD do MoltenVK.
- Log só existe com `--diagnostics`: o `jogar.command` liga o log em nível info.
- **Engasgo de ~250 ms a cada 1 s.** Medido com o Instruments (`perfil.command`): a thread da
  interface varria todos os dispositivos HID a cada 1000 ms. Patch `libertyrecomp/0004`.
  Prova: janelas de 100 ms com a thread principal travada caíram de 71 (em 28 s) para 3 (em 64 s);
  tempo na varredura HID de 258 ms para 9 ms. O usuário confirmou que ficou liso.
- Patch `libertyrecomp/0005`: online desligado por padrão (o padrão buscava um perfil online a cada 5 s).
- Patch 0003 (partições de cache) **removido**: causava erro de "disco sujo" na abertura.
- `perfil.command`: grava 5 min com Instruments (CPU, temperatura, travadas, Metal, GPU) e métricas do
  Mac a cada 2 s (CPU/memória do jogo, pressão de memória, swap, GPU, limite térmico).

**Pendente**
- Medição de 5 min completa (a primeira parou no erro do patch 0003).
- Investigar `XThread2340B`: ~33% de um núcleo na gravação de 90 s (trabalho real ou espera ativa?).
- Rotas de teste automáticas (M3+) para travar regressões de desempenho e de imagem.

**Próximo passo:** rodar o `perfil.command` de 5 min e analisar as métricas.

## 2026-11-04 (madrugada) · Otimização de memória + tradução PT-BR (preparada)

**Medição de 5 min (`perfil.command`)**: o trace do Instruments não foi salvo, mas o log do runtime
e as métricas do sistema bastaram.
- FPS renderizado (`gta4-metal: frame=`): ~30 no menu, 19–28 no começo do jogo, **8–15 depois de
  5 min** (com geração de quadros MetalFX ligada, a tela mostra o dobro).
- Swap de 3,3 → 6,5 GB; memória livre mínima 24%; GPU média 62% (não é o gargalo); sem limite térmico.
- Caches Metal sem nunca liberar: texturas 597 MB (limite 2 GiB), conversões de vértice 406 MB
  (limite 512 MiB), 0 evicções. A queda de FPS acompanha o crescimento do swap.
- 572 esperas de compilação de pipeline na primeira vez que cada shader aparece (o macOS guarda o
  resultado; nas próximas aberturas deve sumir).

**Feito**
- Patch `libertyrecomp/0006`: caches Metal limitados a 768 MiB (texturas) e 256 MiB (vértices) em
  Macs de até 8 GB, com opções para ajustar e uma linha `gta4-metal-memory` no log.
- `perfil.command`: PID do jogo certo (antes pegava o `xctrace`) e sem os instrumentos que impediam
  salvar o trace.
- Tradução: ferramentas nossas para ler a ISO (`tools/extract_iso.py`, XDVDFS), os pacotes RPF2
  (`tools/rpf.py`, com troca de arquivo e índice recifrado), a TU (`tools/stfs.py`) e os textos GXT
  (`tools/gxt.py`). Prova no Mac: os 5 GXT do disco e o da TU8 regravam **byte a byte idênticos**; um
  `common.rpf` com o `american.gxt` trocado lê de volta igual. 33.959 textos únicos para traduzir.
- `tools/traduzir.py` + `traduzir.command`: Argos Translate en→pt_BR offline (CTranslate2), glossário
  `config/glossario-ptbr.tsv`, códigos `~…~` protegidos, cache retomável, ã/õ → â/ô (a fonte não tem).
- Patch `libertyrecomp/0007`: `gta4_text_override_dir` faz o jogo ler o `common.rpf` traduzido sem
  mexer no jogo instalado; `jogar.command`/`perfil.command` ligam sozinhos.

**Pendente**
- Rodar o `build.command` (patches 0006/0007) e o `traduzir.command` no Mac (o modelo só baixa de lá).
- Medir de novo 5 min com o 0006 e comparar swap e FPS.
- Ver a tradução no jogo; revisar `local/traducao/revisar.tsv`; editar `fonts.xtd` para ter ã/õ.
- Telas com texto desenhado em textura (carregamento, logos) continuam em inglês; vozes também.

**Próximo passo:** build → traduzir → jogar → perfil.

## 2026-11-05 · Build com 0006/0007 e tradução completa

**Prova (Mac)**
- `build.command` passou com os patches 0006 e 0007 (app assinado, arm64).
- Log ao abrir: `gta4-metal-memory: texture-budget=805306368 vertex-cache-budget=268435456
  physical=8589934592` e `Text override: game:\common.rpf -> local/traducao/saida/common.rpf`
  (e o `update:\text\american.gxt` da TU8). O jogo abre e roda a abertura normalmente.
- `traduzir.command`: 33.959 textos únicos traduzidos em ~15 min no M2 (~45/s); 33.771 strings do
  disco + 64 da TU8 em português; 28 marcadas para revisão (`local/traducao/revisar.tsv`).
- Correções na primeira rodada: espaços sumindo (saída do modelo), frases puladas (agora divide por
  frase), `<br/>` preservado, nomes de músicas do ZiT! mantidos em inglês.

**Pendente**
- Conferir os textos dentro do jogo (menus, legendas, missões) e anotar o que ficou ruim.
- Medir 5 min com o `perfil.command` para ver o efeito do 0006 no swap e no FPS.
- Fonte com ã/õ (`fonts.xtd`).

## 2026-11-05 (manhã) · Revisão da tradução + contador de FPS

**Feito**
- Revisão: detectores automáticos (códigos perdidos, texto encurtado, repetições, sem tradução) e
  revisão manual de ~3 mil textos visíveis: 1.122 objetivos de missão/avisos com cores e ~1.900
  menus, estatísticas, roupas, mensagens e manchetes. Ruas, bairros, carros, rádios e toques ficam em
  inglês. Tudo em `local/traducao/correcoes.json` (fora do git), aplicado por cima do cache do Argos.
- Patch `libertyrecomp/0008`: contador de FPS em F2 (fn+F2), verde/amarelo/vermelho, sem capturar
  entrada. Primeira versão não compilou (`Window::presenter()` é protegido); corrigida.

**Prova (Mac)**: `build.command` passou com 0001–0008 (app arm64 assinado). `common.rpf` traduzido
regerado com as correções.

**Pendente**
- Ver o contador e as correções dentro do jogo (a tela do Mac bloqueou antes do teste).
- Diálogos (~23 mil falas) continuam só com o Argos; revisar por amostragem se o usuário apontar.

## 2026-11-05 (manhã) · Português nativo + Ultra Low

- Patch 0009: app abre em português (slot do italiano, tradução embutida no app); inglês preservado
  (`gta4_language`). Prova: log `Language: portugues (user_language=6)` e override do `common.rpf`.
- Diagnóstico de desempenho (logs de 04:29 e 04:33): FPS limitado pela CPU — 63 FPS com ~2.300
  draws, 18–24 com 5.000–8.000, igual em qualquer resolução.
- Patch 0010: "Graphics Preset → Ultra Low (Mac 8 GB)" no menu de vídeo. `build.command` OK (0001–0010).
- Pendente: medir o Ultra Low; legendas (conferir opção "Legendas" no menu de áudio/tela); otimizar o
  custo por draw no renderizador Metal (perfil focado numa cena pesada).

## 2026-11-06 (noite) · Otimização de desempenho, Fases 1 e 2

**Diagnóstico** (perfil de 05/11 + código; relatório: https://claude.ai/artifact/2hVbhYCPmaH4XyhYX6hpo4):
o FPS é limitado por um núcleo. A thread de renderização (`XThread9313`) passa de 80% de um núcleo
jogando; 63% dela é a tradução para Metal (`SubmitTitleCommand`), ~37% é o renderizador do próprio jogo.
O FPS cai com os draws (~6,7 µs por draw), não com a resolução. O último log (05/11) não tinha a
Ultra Low ativa e usava TAA da MetalFX + geração de quadros.

**Feito** (`build.command` OK às 22:11, app arm64 assinado; as quatro mudanças conferidas dentro do app)
- Patch 0011: Ultra Low v2, **agora padrão**. Densidades 1,25 → 1,0, streaming 1,5 → 1,0, FXAA, sem
  geração de quadros.
- Patch 0012: linha `gta4-opcoes-graficas` ao abrir; linha `gta4-metal-tempo` a cada 60 quadros (FPS,
  pior quadro, draws, passes, ms de submit/draw/encode, µs por draw). `tools/tempo_do_log.py` resume.
- Patch 0013: QoS `user-interactive` na gravação do quadro e na `Main XThread` (núcleos P).
- Patch 0014: arrays do `Draw` sem retain/release por objeto; `draw_keepalive` segura o que pode sair do
  cache no meio do draw.
- `tools/setup.sh`: registra os patches aplicados em `third_party/libertyrecomp/.patches-aplicados`
  (o 0011 mexe no mesmo bloco do 0010 e quebrava a checagem reversa).

**Não testado ainda:** a tela do Mac bloqueou antes do teste de fumaça; o jogo com estes patches ainda
não foi aberto. Nada commitado: na VM do Mac o git não consegue apagar os próprios `.lock` sem permissão
de exclusão (ver APRENDIZADOS).

**Adiado com motivo**
- `-mcpu=apple-m2`/ThinLTO: recompila o código gerado inteiro para ganho estimado de 0–2%.
- Fase 3 (codificação Metal em outra thread): só depois de medir `encode-ms`. Se for menos de ~25% do
  quadro, não compensa.

**Teste de amanhã (≈10 min)**
1. Abrir o `jogar.command`. No menu, conferir **Graphics Preset = Ultra Low** e **Save**.
2. Carregar um save, andar 2 min parado numa rua cheia e 2 min dirigindo; fn+F2 mostra o FPS.
3. Dizer se a imagem tem algo quebrado (textura errada, piscando, preta). O 0014 é o patch que pode
   causar isso; se acontecer, o Claude remove o 0014 e recompila.
4. Fechar com ⌘Q. O Claude roda `python3 tools/tempo_do_log.py local/logs/rex-<data>.log` e decide a
  Fase 3 pelo `encode-ms`.

## 2026-11-07 (manhã) · Teste das Fases 1–2, menu de predefinições e Fase 3

**Teste do usuário (06:38, Ultra Low v2, 1440p de saída):** mediana de **54 FPS** (antes ~33), pior janela
30, **3,4 µs por draw** (antes 6,7). `encode-ms` = 14% do quadro: abaixo do mínimo de 25% para a Fase 3.
O usuário escolheu fazer as duas coisas: primeiro os 8,4 ms de preparo, depois a Fase 3.

**Causa do "menu avançado não muda nada":** a predefinição era reaplicada a cada abertura, depois de
ler o `native.toml`, e sobrescrevia o que se escolhia no menu. Além disso, várias opções (resolução,
sombras, reflexos) só valem ao reabrir.

**Feito** (`build.command` OK, compilou de primeira; jogo aberto nos dois modos, imagem idêntica)
- Patch 0015: predefinições Ultra Low / Low / Medium / High / Custom; aplicam na hora; mexer à mão
  vira Custom; abertura não sobrescreve mais.
- Patch 0016: comparação de constantes só nos grupos sujos, cvar fora do laço por draw, vértices sem
  ARC, memo de depth-stencil; contador `group-hits` no log.
- Patch 0017: Fase 3 atrás de `gta4_metal_async_encode` (desligada; menu "Async Metal Encode";
  `jogar-fase3.command` liga).
- Prova (mesma cena, apartamento, 627 draws, vsync 60): síncrono submit 3,09 ms/quadro; Fase 3
  2,80 ms (−9%), 0 draws síncronos, 0 erros novos.

**Pendente**
- Medir 0016 + Fase 3 numa rua cheia (o apartamento é leve e o vsync segura 60).
- `Resolve source has no produced content` (65–75 por sessão) desde o build de 06/11; não aparecia em
  05/11. Imagem sem defeito visível; investigar se vem do FXAA/Ultra Low ou do 0014.

## 2026-11-07 (manhã) · Avaliação no jogo e padrão do MacBook Air

**Sessões do usuário (08:59 e 09:03, 0016 + Fase 3):** com a mesma Ultra Low, 2,33 µs por draw (antes
3,44), FPS dos 10% piores momentos 45,6 (antes 39,7), cenas de 3.500–4.500 draws 51,9 FPS (antes 45).
Com distância 2,0, ~4.800 draws e 41 FPS; depois o custo por draw subiu sozinho até 3,9 µs e o FPS caiu
para 28: quase certamente o Air reduzindo a velocidade por calor (não medido; o `jogar.command` não
grava temperatura). Fase 3: 71 milhões de draws codificados na thread, 0 no caminho síncrono, sem falha.

**Feito:** patch 0018, padrão Low (30 FPS) com Fase 3; Ultra Low a 60 FPS; migração única das
configurações salvas. `build.command` OK.

**Pendente:** abrir o jogo e conferir no log `Graphics defaults v1` e `native.toml gravado`; medir
20 min com o `perfil.command` (temperatura).
