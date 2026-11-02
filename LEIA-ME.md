# GTA IV (Xbox 360) → app nativo para macOS

Recompilação estática do **meu próprio** disco de GTA IV de Xbox 360 para um `GTA IV.app` nativo
no Apple Silicon, sem emulação de CPU. Uso pessoal, não comercial. Este repositório não contém
nada do jogo: só scripts, patches, configuração e documentação. Veja [LEGAL.md](LEGAL.md).

## Uso
1. Coloque a ISO e a Title Update 8 em `jogo/` (veja `config/hashes.toml`).
2. Duplo clique em `build.command`.

Hoje o build cobre o **M0**: baixa as bases fixadas, aplica os patches, compila os dois
recompiladores e roda o teste de fumaça.

## Mapa
| Caminho | O quê |
|---|---|
| `build.command` | Tudo, com progresso e tempo por etapa |
| `tools/setup.sh` | M0: baixa as bases por commit, aplica patches, compila e testa os recompiladores |
| `tools/patches_upstream.py` | Aplica os patches do próprio LibertyRecomp só nas dependências usadas |
| `tools/verificar_jogo.sh` | Confere os SHA-1 da ISO e da TU8 |
| `tools/verificar_publicacao.sh` | Barra qualquer coisa do jogo antes de publicar |
| `tools/progresso.sh` | Barra de progresso e logs em `local/logs/` |
| `config/hashes.toml` | SHA-1 aceitos |
| `patches/` | Nossas mudanças nas ferramentas de terceiros |
| `docs/BASES.md` | As duas bases e a comparação do M0 |
| `docs/APRENDIZADOS.md` | Armadilhas |
| `PROGRESSO.md` | Diário |
| `jogo/`, `local/`, `third_party/` | Jogo, gerados e ferramentas baixadas (fora do git) |
