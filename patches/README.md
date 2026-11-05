# Patches

Toda mudança em ferramenta de terceiros vive aqui, numerada, e é aplicada pelo
`tools/setup.sh` (regra 2). Nunca edite `third_party/` à mão.

| Pasta | Aplicado em | Licença do patch |
|---|---|---|
| `libertyrecomp/` | `third_party/libertyrecomp` (raiz do repositório dele) | GPL-3.0, como o LibertyRecomp; arquivos do SDK rexglue embutido seguem a BSD-3-Clause |
| `rexglue-gta4/` | `third_party/rexglue-skate3` | BSD-3-Clause, como o rexglue |

Nome: `NNNN-descricao-curta.patch`, gerado com `git -C third_party/<repo> diff > patches/<pasta>/NNNN-….patch`.
O `setup.sh` aplica em ordem e pula o que já estiver aplicado.

Patches que não são nossos (aplicados mas não guardados aqui):
- os do próprio LibertyRecomp (`cmake/dependency-patches/`), via `tools/patches_upstream.py`;
- `docs/rexglue-sdk-gta4.patch` do port de luisxl15, aplicado no rexglue-skate3.

## Nossos patches

| Patch | Por quê |
|---|---|
| `libertyrecomp/0001-compile-metal-library-ausente.patch` | O CMake do SDK chama `tools/compile_metal_library.py`, mas o `.gitignore` do LibertyRecomp (`*.py`) deixou o arquivo fora do repositório. Script reescrito por nós: compila um `.metal` com `xcrun metal`/`metallib` e gera o cabeçalho com o array de bytes. |
| `rexglue-gta4/0001-sem-rasterizergamma-imgui.patch` | O rexglue-skate3 registra um commit do imgui que nunca foi publicado e que tinha um campo próprio (`RasterizerGamma`, ajuste de gama das fontes da interface). Com o imgui público (`6d910d5`, ver `config/submodulos-substitutos.txt`) o campo não existe; o patch tira as duas linhas. Só muda a nitidez do texto da interface do SDK. |
| `libertyrecomp/0002-glsl-sem-Os-push-constants.patch` | O `glslangValidator` do Homebrew, com `-Os`, apaga o 3º campo `uint64_t` (não usado) do bloco de push constants dos overrides GLSL; o tradutor Metal do LibertyRecomp reaproveita esse campo e falha (`incompatible-shared-address-member`). Sem `-Os` o bloco fica inteiro; o compilador Metal otimiza depois. |
| `libertyrecomp/0003-particoes-cache-hd.patch` | O runtime deixa `cache:`/`cache1:` sem dispositivo (`ResolvePath(cache:\) failed - device not found`), e o GTA IV fica sem o cache de HD onde guarda o mapa em streaming. O patch monta as duas partições em pastas graváveis (`<cache_root>/hdd/cache0` e `cache1`). Opção `--hdd_cache_partitions` (ligada por padrão). Escrito por nós; a ideia é a mesma do port de luisxl15, que não tem licença, então o código dele não foi usado. |
| `libertyrecomp/0004-inventario-hid-sem-varredura-por-segundo.patch` | **Causa dos engasgos a cada segundo.** O SDK varria todos os dispositivos HID pelo IOKit (copiando todas as propriedades) a cada 1000 ms na thread da interface, o que levava 250–300 ms no MacBook Air e congelava a imagem. Medido com o Instruments (`perfil.command`). Agora a varredura acontece quando um dispositivo entra ou sai (o SDL já avisava) e, por segurança, a cada 60 s. |
| `libertyrecomp/0005-online-desligado-por-padrao.patch` | Padrão de `gta4_multiplayer_backend` passa de `community` para `offline`: o modo online está fora do escopo, e o padrão tentava conectar a um servidor na abertura e buscava o "perfil da comunidade" a cada 5 s, falhando sempre. |
