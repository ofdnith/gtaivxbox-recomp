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
