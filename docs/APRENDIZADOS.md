# Aprendizados

Armadilhas encontradas. Uma entrada por armadilha: o que acontece, por quê, o que fazer.

## 2026-11-02 · M0

- **O LibertyRecomp não é mais XenonRecomp.** Usa um fork do SDK rexglue embutido em
  `glue/rexglue-sdk-main`. Detalhes em `docs/BASES.md`.
- **Não rodar o `tools/setup_repo.py` do LibertyRecomp.** Ele baixa todos os submódulos, incluindo
  LLVM inteiro, toolchains de PS4 e Switch, DLSS e FidelityFX. O nosso `setup.sh` baixa só
  `glue/rexglue-sdk-main/thirdparty/*` (e MoltenVK no Mac) e o `tools/patches_upstream.py` aplica
  só os patches do manifesto deles que valem para o que foi baixado, conferindo SHA-256 antes e depois.
- **O repositório do LibertyRecomp traz coisas do jogo** (C++ gerado do XEX, caches de shader,
  `aes_key.bin`). Ficam só em `third_party/`. Nunca copiar, nunca citar trechos em patches.
- **O app do LibertyRecomp exige macOS 26 e SDK 26** (`std::from_chars` de ponto flutuante).
  Num macOS mais antigo o recompilador ainda pode compilar; o app não.
- **O port de luisxl15 não tem licença.** Pode ser baixado e usado localmente como oráculo; não
  dá para redistribuir nem publicar patches sobre ele.
- **`tools/progresso.sh` roda cada etapa em subprocesso:** variáveis definidas numa etapa não
  chegam na seguinte. Por isso `setup.sh` recalcula o compilador (`compilador()`) em cada etapa
  que compila.
- **Ambiente de nuvem do Claude bloqueia compilar código baixado.** O M0 tem que rodar no Mac
  (`build.command`) ou com autorização explícita do mantenedor.
- **A VM Linux do Mac não compila os SDKs rexglue:** Ubuntu 22.04 com gcc 11, sem clang ≥ 18 e
  sem root (sudo bloqueado). cmake/ninja entram por `pip install --user`, mas o compilador não.
  O build fica no macOS (Homebrew LLVM).
- **A VM não tem credencial do GitHub** (repositório privado). Commit/push saem da nuvem do Claude;
  a pasta do Mac é sincronizada com `git bundle`, e o mantenedor usa o git do próprio Mac.
- **No Mac o SDK do LibertyRecomp não configura sozinho.** Exige `spirv-cross` e `glslangValidator`
  (Homebrew), o `tools/XenosRecomp` com submódulos (dxc-bin) e a variável
  `LIBERTY_RECOMP_WORKSPACE_ROOT`, que só o projeto de cima define. Por isso no Mac o `setup.sh`
  usa o preset `macos-release` do LibertyRecomp e compila o alvo `rexglue`.
- **O `device_commit_files` pode entregar uma versão antiga se o arquivo de saída tiver o mesmo
  nome.** Para sincronizar a pasta do Mac, usar um nome de bundle novo a cada vez.
- **Homebrew LLVM 23 + libc++ do sistema não linka `std::from_chars` de ponto flutuante** no
  macOS 26.5: os cabeçalhos do LLVM 23 chamam `__from_chars_floating_point`, que a libc++ do
  sistema não exporta, e o teste `CheckMacOSToolchain.cmake` do LibertyRecomp falha. Correção:
  linkar com a libc++ do próprio Homebrew LLVM (`-L$(brew --prefix llvm)/lib/c++` + rpath).
- **O LibertyRecomp não versiona alguns `.py` que o próprio build usa** (o `.gitignore` dele tem
  `*.py`). No Mac faltou `glue/rexglue-sdk-main/tools/compile_metal_library.py` → patch 0001.
  Os outros ausentes (`check_diagnostics_gates.py`, `derive_title_profile_contract.py` etc.) só
  entram nos testes, que ficam desligados no Mac.
- **`xcrun: unable to find utility "metal"`**: o compilador Metal só existe no Xcode completo e,
  no Xcode 26, é um componente baixado à parte (Metal Toolchain). O `setup.sh` usa o Xcode via
  `DEVELOPER_DIR` quando o `xcode-select` aponta para as Command Line Tools (sem sudo) e roda
  `xcodebuild -downloadComponent MetalToolchain` se faltar.
- **O imgui do rexglue-skate3 tinha um patch local nunca publicado** (`ImFontConfig::RasterizerGamma`).
  Com o imgui público, `src/ui/imgui_drawer.cpp` não compila → patch `rexglue-gta4/0001`.
- **O SDK grava os executáveis em `<fonte>/out/<preset>/`** (ex.: `third_party/libertyrecomp/
  glue/rexglue-sdk-main/out/mac-arm64/rexglue`), não na pasta de build. O teste de fumaça procura lá.
- **Não editar o `setup.sh`/`build.command` enquanto o build roda**: o bash e o zsh leem o script
  durante a execução; mudar o arquivo no meio pode quebrar a execução. Sincronizar só entre rodadas.
- **O app do LibertyRecomp precisa do submódulo `thirdparty/plume`** (só por causa de
  `plume/contrib/Vulkan-Headers`, usado pelo MoltenVK), mesmo sem usar o plume em si.
- **O DXC 1.8 do XenosRecomp (`dxc-bin`) dá SEGV ao gerar SPIR-V dos shaders Bink** no Mac. O
  próprio CMake do LibertyRecomp avisa e procura um `libdxcompiler` mais novo em `/opt/homebrew/lib`,
  mas não há DXC no Homebrew nem binário oficial para macOS. O `setup.sh` compila o DXC oficial
  (v1.9.2602) e passa `-DGTA4_NATIVE_DXC_LIBRARY_PATH`. O `build.sh` testa um shader Bink antes.
- **O clang do Xcode 26 recusa o DXC** (`StringRef.h` especializa `std::is_nothrow_constructible`,
  agora erro `-Winvalid-specialization`). Compilar com `-Wno-invalid-specialization`.
- **`native color output: incompatible-shared-address-member`** ao montar os overrides Metal: o
  glslang do Homebrew com `-Os` remove membros não usados do bloco `push_constant` (ficou com 2 em
  vez de 3 `uint64_t`), e o tradutor do LibertyRecomp espera o 3º. Patch `libertyrecomp/0002` tira o `-Os`.
- **O app do LibertyRecomp não grava log nenhum por padrão**: os `REXLOG_*` só funcionam com
  `--diagnostics` (categoria `logging`). O `jogar.command` passa `--diagnostics
  --diagnostics_categories=logging --log_file=local/logs/rex-<data>.log --log_level=debug`.
- **`Failed to create a Vulkan instance: ErrorIncompatibleDriver`**: o app leva `libMoltenVK.dylib`,
  mas o `MoltenVK_icd.json` só é copiado de um Vulkan SDK/Homebrew `molten-vk`. O `build.sh` grava o
  manifesto em `Contents/Resources/vulkan/share/vulkan/icd.d/` e reassina o pacote.
- **Engasgo a cada segundo no Mac**: o log mostrava `ResolvePath(cache:\) failed - device not found`.
  O LibertyRecomp não monta as partições de cache do HD do Xbox, que o GTA IV usa no streaming do
  mapa. Patch `libertyrecomp/0003` monta `cache:`/`cache1:` em pastas reais.
- **`--perf_log_csv` não faz nada no LibertyRecomp**: a opção existe no SDK, mas ninguém chama
  `SetCsvLogPath`/`WriteCsvFrame`. E a categoria `native-profiler` faz amostragem profunda de memória a
  cada 1000 ms, o que pode causar engasgo; não ligar sem necessidade.
- **Engasgo de 250–300 ms a cada segundo = `PhysicalDeviceInventory::Refresh`** (SDK rexglue): a cada
  1000 ms a thread da interface varria todos os dispositivos HID com `IORegistryEntryCreateCFProperties`.
  Achado com `perfil.command` (Instruments/Time Profiler) + análise por janelas de 100 ms da thread
  principal. Patch `libertyrecomp/0004` (intervalo de 60 s; troca de dispositivo já marca para atualizar).
  A partição de cache (patch 0003) não era a causa.
- **Não montar `cache:`/`cache1:` no LibertyRecomp (patch 0003 removido).** Com as partições
  presentes mas vazias, o GTA IV tenta montar o cache do HD e para em `XamShowDirtyDiscErrorUI`
  ("disco sujo") logo depois do menu. Sem partição, o jogo segue sem cache e roda normalmente.
- **Processos presos do jogo**: uma gravação interrompida pode deixar o `Liberty Recompiled`
  aberto sem janela. Ele precisa ser fechado com ⌥⌘Esc antes de abrir de novo.

## 2026-11-04 · Otimização e tradução

- **O cache de texturas Metal do LibertyRecomp cresce sem liberar até 2 GiB** (`min(2 GiB,
  recommendedMaxWorkingSetSize/2)`), e o de conversões de vértice até 512 MiB. Num Mac de 8 GB isso
  chegou a ~1 GB em 8 min (zero evicções) e o swap dobrou. Patch `libertyrecomp/0006` limita a
  768/256 MiB em Macs de até 8 GB.
- **O FPS real fica no log**: `gta4-metal: frame=N` sai a cada 300 quadros; FPS = Δframe/Δtempo.
  Com a geração de quadros do MetalFX ligada, a tela mostra o dobro do que o jogo renderiza.
- **A thread `XThread2340B` é a de renderização do jogo**: o renderizador Metal roda dentro dela
  (`Renderer::Submit/Draw`). Não é espera ativa.
- **Os padrões gráficos do LibertyRecomp são acima do console**: reflexos em 1080p, distância de
  sombra ×2 e mapa de sombra 512 (cache de 4096²). No MacBook Air vale baixar no menu.
- **No `perfil.command`, `pgrep -f "MacOS/Liberty Recompiled"` acha o próprio `xctrace`** (o caminho
  está na linha de comando dele) e as métricas do jogo saem zeradas. Usar `ps -axo pid=,comm=`.
  `pgrep -x` também falha: o nome do processo no macOS é cortado em 16 caracteres.
- **Instrumentos "Metal Application" e "GPU" no `xctrace` de 5 min**: o trace não chegou a ser salvo.
- **Os textos do GTA IV ficam em `common.rpf` → `text/american.gxt`** (8 bits, Latin-1, 524
  tabelas, ~57 mil strings, ~34 mil únicas). A TU8 traz um `text/american.gxt` extra de tabela única
  (cabeçalho + TKEY, sem TABL). O índice do RPF2 é AES-256-ECB em 16 passadas; a chave é lida em
  tempo de execução do arquivo local do LibertyRecomp e nunca entra no repositório.
- **A fonte do jogo não tem ã/õ** (`common/data/fonts.dat`, seção `[MAP]`: tem á â à é ê í ó ô ú
  ç ü). Na v1 da tradução ã→â e õ→ô; para ter o til é preciso editar a textura `fonts.xtd`.
- **STFS da TU8**: com cabeçalho 0xAD0E o bloco 0 fica em 0xC000 (espaçamento sem deslocamento),
  ao contrário de uma das regras publicadas. `tools/stfs.py` testa os dois e valida o índice.
- **As sandboxes do Claude (nuvem e VM do Mac) não alcançam `argos-net.com`** nem o Hugging Face:
  o modelo de tradução tem de ser baixado no próprio Mac (`traduzir.command`).
- **Modelo Argos com CTranslate2 direto: não usar `sp.decode` na saída.** O vocabulário de saída não
  é o do SentencePiece de entrada; `sp.decode` deixa "▁" no texto e as palavras saem coladas
  ("Erroaoler o DVD"). Juntar os tokens e trocar "▁" por espaço.
- **O modelo pula frases quando recebe várias juntas** ("…to apologize. I used you." → só a primeira).
  `tools/traduzir.py` divide sempre por frase, por `~n~` e por `<br/>`.
- **Velocidade da tradução:** ~45 textos/s no M2 (todos os 34 mil em ~15 min); ~8/s na VM.
- **O overlay de debug do SDK (F3) não mostra FPS no LibertyRecomp**: ninguém chama
  `SetGuestFrameStats`, e ele captura a entrada do jogo. O patch 0008 faz um contador próprio (F2).
- **Revisão da tradução**: nomes de ruas, bairros, carros e rádios ficam em inglês (o Argos traduzia
  "Infernus" → "Inferno", "Iron St" → "St de Ferro"). Objetivos de missão com cores (`~r~…~s~`) e menus
  foram revisados à mão (~3 mil textos) em `local/traducao/correcoes.json`, que vence o cache do modelo.
  O Argos também perdia o "$" de preços ("Camisa~1~").
- **`XGetLanguage` do SDK rexglue sempre responde inglês** (TODO antigo: "pull from xex header"), mesmo
  com `user_language` configurado; só o `XCONFIG_USER_LANGUAGE` respeitava a opção. Patch 0009.
- **Para ter português sem perder o inglês**, a tradução ocupa o slot do italiano (`text/italian.gxt`,
  montado a partir das chaves do `american.gxt`); o app escolhe o slot via `user_language` (6 = italiano).
- **No MacBook Air o FPS é limitado pela CPU, não pela GPU**: no log, 63 FPS com ~2.300 draws e 18–24 FPS
  com 5.000–8.000 draws, em qualquer resolução. O custo é por draw no thread de renderização do jogo
  (`Renderer::State::Draw`: comparação/cópia de buffers, hash de constantes, chamadas Objective-C), sem
  um ponto único quente. O que mais multiplica draws: `gta4_draw_distance_scale` (padrão 3,0) e
  `gta4_shadow_distance_scale` (padrão 2,0, fora do menu) → patch 0010.

## 2026-11-06 · Desempenho

- **Onde vai a thread de renderização (perfil de 05/11, 65.918 amostras):** 63% em
  `Gta4MetalGraphicsSystem::SubmitTitleCommand` (50% só em `Renderer::State::Draw`), ~37% no renderizador
  do jogo recompilado. Folhas: 31,6% código do jogo, 28% plugin Metal, 10,8% `memcmp`/`memmove`,
  10,1% ARC do Objective-C, 8,6% driver AGX. `std::array<id<…>>` destruídos a cada draw: ~3%.
- **Folhas de sistema dentro do `Draw` (Metal, objc, libc) = 26% da thread.** É o teto do que a Fase 3
  (codificar em outra thread) pode tirar; a leitura da memória do jogo não sai da thread.
- **Os `.trace` exportados guardam os símbolos do jogo** (`sub_8…`, `__imp__…`): não é preciso dSYM para
  ver as rotinas. `local/analise/pilhas.py` agrega pilhas por thread a partir do `tabela-time-profile.xml`.
- **Patches empilhados no mesmo trecho:** depois de aplicar o 0011 (dentro do bloco criado pelo 0010),
  `git apply --reverse --check` do 0010 falha e o `setup.sh` tentaria reaplicar. Agora há um registro por
  SHA-1 em `third_party/libertyrecomp/.patches-aplicados`.
- **`setup.sh` compila o `librexruntime`** (alvo `rexglue`); o `build.sh` só refaz o alvo `LibertyRecomp`.
  Mudança no SDK fora do plugin Metal entra pelo `setup.sh`, que o `build.command` já roda antes.
- **Tela bloqueada no Mac:** o Finder deixa tirar captura, mas recusa cliques e teclas. Abrir o jogo de
  noite sem o usuário não funciona; o teste de fumaça fica para quando a tela estiver desbloqueada.
- **Seleção no Finder pelo controle remoto:** clicar numa linha muda só a seleção de acessibilidade;
  `Arquivo → Abrir` age sobre a seleção real. Usar setas (↑/↓) para mover a seleção real.
- **Git na VM do Mac sem permissão de exclusão** deixa `.git/*.lock` e trava os comandos seguintes. Sem
  essa permissão, não commitar pela VM.

## 2026-11-07 · Menu e Fase 3

- **Predefinição aplicada no `OnPreSetup` vem depois de `Loaded config: native.toml`:** forçar
  valores ali apaga as escolhas salvas no menu. Guardar qual predefinição já foi aplicada
  (`gta4_graphics_preset_applied`) e só aplicar quando muda.
- **Máscara de constantes sujas do Xenos:** VS na palavra 0, PS na palavra 1 (bits 63..8); cada bit
  = 4 registradores = 64 bytes, numerados do bit mais significativo. Documentado em
  `gta4_native/graphics_system.cpp` (`kVertexConstantDirtySpans`).
- **Fase 3 com uma vaga só:** como toda entrada do `Renderer` espera o trabalhador, nunca há dois
  draws pendentes e não é preciso fila. A entrega precisa ser por espera girando: ~3.000 draws por
  quadro × ~5 µs de condition variable comeriam o ganho todo.
- **Finder pelo controle remoto, de novo:** a seleção real só muda com ↑/↓; clicar só muda a de
  acessibilidade.
- **`SaveConfig` grava só opções registradas e diferentes do padrão.** Opções de plugins carregados
  depois (o Metal) ficam pendentes até o registro: gravar no `OnPreSetup` apagaria do `native.toml` o
  que o plugin ainda não leu. Gravar no `OnPostSetup`.
- **Padrão novo não alcança quem já tem `native.toml`:** valores salvos vencem o padrão do código.
  Para mudar o padrão de uma máquina existente é preciso migração com versão (`gta4_graphics_defaults_version`).
