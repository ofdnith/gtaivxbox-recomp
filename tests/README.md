# Testes

- `rotas/<nome>.txt` — rota de teste: botões por frame, executada sozinha e sem janela (a partir do M3).
- `golden/<nome>.json` — SHA-1 esperados das telas de cada rota. Só hashes, nunca imagens (regra 4).
- `golden/extract.json` — lista de arquivos extraídos da ISO com tamanho e SHA-1 (M1).

Rotas previstas: `boot_logos` (M3), `title_screen` (M4), `primeira_missao` (M5), `salvar` e `carregar` (M6).
