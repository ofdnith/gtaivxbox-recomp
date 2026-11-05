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
| `libertyrecomp/0004-inventario-hid-sem-varredura-por-segundo.patch` | **Causa dos engasgos a cada segundo.** O SDK varria todos os dispositivos HID pelo IOKit (copiando todas as propriedades) a cada 1000 ms na thread da interface, o que levava 250–300 ms no MacBook Air e congelava a imagem. Medido com o Instruments (`perfil.command`). Agora a varredura acontece quando um dispositivo entra ou sai (o SDL já avisava) e, por segurança, a cada 60 s. |
| `libertyrecomp/0005-online-desligado-por-padrao.patch` | Padrão de `gta4_multiplayer_backend` passa de `community` para `offline`: o modo online está fora do escopo, e o padrão tentava conectar a um servidor na abertura e buscava o "perfil da comunidade" a cada 5 s, falhando sempre. |
| `libertyrecomp/0006-caches-metal-menores-em-mac-8gb.patch` | **Memória no Mac de 8 GB.** O cache de texturas do renderizador Metal podia crescer até 2 GiB e o de conversões de vértice até 512 MiB; na medição de 5 min eles chegaram a ~600 MB + ~400 MB sem nunca liberar, e o swap subiu de 3,3 para 6,5 GB enquanto o FPS caía. Em Macs com até 8 GB o limite automático passa a 768 MiB (texturas) e 256 MiB (vértices); o resto é recarregado da memória do jogo quando precisa. Ajustável por `gta4_metal_texture_budget_mb` e `gta4_metal_vertex_cache_budget_mb`. |
| `libertyrecomp/0007-pasta-de-traducao.patch` | **Tradução.** Nova opção `gta4_text_override_dir`: se apontar para uma pasta com `common.rpf` e/ou `update_<idioma>.gxt`, o jogo lê esses arquivos no lugar dos instalados (mesmo mecanismo que o LibertyRecomp já usa para os ícones de botão). O `jogar.command` liga sozinho quando existe `local/traducao/saida/`. |
| `libertyrecomp/0008-contador-de-fps.patch` | **Contador de FPS.** F2 (fn+F2 no MacBook) liga/desliga um contador no canto superior esquerdo (cor verde/amarelo/vermelho), sem capturar teclado nem mouse. Conta os quadros que o jogo publica (contador novo no `Presenter`) e mostra também a taxa da tela quando ela é maior (geração de quadros do MetalFX). Opção `gta4_show_fps` para deixar sempre ligado. |
| `libertyrecomp/0009-idioma-portugues-nativo.patch` | **Português nativo, inglês preservado.** O app passa a ter a opção `gta4_language` (padrão `portugues`; também `english`, `french`, `german`, `spanish`). A tradução (embutida pelo `build.sh` em `Contents/Resources/traducao`) ocupa o lugar do **italiano**, e o app ajusta o idioma do "console" (`user_language`) antes de o jogo começar. Também corrige o SDK: `XGetLanguage` respondia sempre inglês e agora respeita `user_language`. |
| `libertyrecomp/0010-predefinicao-ultra-low.patch` | **Gráfico "Ultra Low (Mac 8 GB)".** Nova linha "Graphics Preset" no menu de vídeo do jogo (e opção `gta4_graphics_preset`). Ao reabrir, força distância de visão e de sombra do console (o LibertyRecomp vem com ×3 e ×2; a de sombra nem aparece no menu), sombras 256, reflexos originais sem AA, sem motion blur, sem shaders modernos e filtro bilinear. No Mac o FPS cai com o número de draws (CPU), não com a resolução. |

_Removido: `0003-particoes-cache-hd` (montava `cache:`/`cache1:`). Com as partições presentes mas vazias, o GTA IV tentava montar o cache do HD e parava em `XamShowDirtyDiscErrorUI` (erro de "disco sujo") na abertura. Também não era a causa dos engasgos._
