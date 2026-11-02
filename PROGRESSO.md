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

**Próximo passo:** o mantenedor dá duplo clique em `build.command` no Mac; o Claude lê os logs em
`local/logs/` e fecha o M0.
