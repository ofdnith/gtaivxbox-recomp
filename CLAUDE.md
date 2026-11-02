# CLAUDE.md — instruções para a IA

## Missão
Transformar o disco de GTA IV (Xbox 360) do mantenedor num `GTA IV.app` nativo para o MacBook Air
M2, por recompilação estática, sem emulação de CPU. Uso pessoal e não comercial. Modelo: o
projeto ndspkblack (github.com/ofdnith/ndspkblack). Marcos M0–M7 no plano
(https://claude.ai/artifact/FjPw7RaWLqVEuBK4grxsrn): trabalhe sempre no primeiro marco ainda não
provado. No início de cada sessão leia `LEIA-ME.md`, `PROGRESSO.md`, `docs/BASES.md` e
`docs/APRENDIZADOS.md`.

## Regras inegociáveis
1. **Nada do jogo no git.** Nada de ISO, XEX, RPF, shaders extraídos, áudio, saves, capturas de
   tela, código gerado a partir do XEX ou chaves. Antes de qualquer commit: `git status` e
   `tools/verificar_publicacao.sh`.
2. **Terceiros fixados por commit**, baixados pelo `tools/setup.sh` em `third_party/` e modificados
   só por patches numerados em `patches/`.
3. **Só o dump verificado.** `tools/verificar_jogo.sh` confere os SHA-1 de `config/hashes.toml`.
4. **Prova antes de "funciona":** rota de teste que joga sozinha e compara hashes de tela (só
   hashes, nunca imagens).
5. **Um comando faz tudo:** `build.command`, com progresso e tempo por etapa (`tools/progresso.sh`).
6. Armadilha descoberta → uma entrada em `docs/APRENDIZADOS.md`.

## Como trabalhar
- Português do Brasil. Direto: o que funcionou, o que falhou e por quê.
- Perguntar antes de apagar ou sobrescrever arquivos fora de `local/` e `third_party/`.
- Ao fechar uma etapa: atualizar `PROGRESSO.md` (o que mudou, prova, pendências, próximo passo).
- Bom o bastante vence perfeito: a pergunta é sempre se aquilo faz o jogo chegar mais longe.

## Ambiente
- `device_bash` = VM Linux aarch64 dentro do Mac (fraca, chamadas de até 3 min, nada sobrevive em
  segundo plano). Serve para arquivos, scripts e testes rápidos; builds grandes vão para o Mac.
- macOS de verdade (Xcode, Metal) só pelo Terminal do Mac: `build.command`.
- Pasta do projeto no Mac: `/Users/quevin/Documents/gtaiv-recomp`. Repositório:
  `github.com/ofdnith/gtaivxbox-recomp` (privado).

## Jogo
ISO USA, Title ID 545407F2, Media ID 6AC07221, TU8 da mesma prensagem. Hashes em
`config/hashes.toml`. Arquivos em `jogo/` (ignorada pelo git). Nunca altere esses arquivos.
