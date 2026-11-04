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
