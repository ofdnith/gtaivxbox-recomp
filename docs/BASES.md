# As duas bases (M0)

Levantamento feito em 2026-11-02 lendo os repositórios nos commits fixados no `tools/setup.sh`.

## O que mudou em relação ao plano

O plano descrevia o LibertyRecomp como "linhagem XenonRecomp + XenosRecomp + plume". **Isso já não
vale.** No commit fixado, o próprio README diz que o runtime e o recompilador vêm de um fork do
**SDK rexglue**, embutido em `glue/rexglue-sdk-main`. O XenonRecomp foi removido. Ou seja, as duas
bases agora são o mesmo tipo de ferramenta (rexglue), em forks diferentes:

| | A — LibertyRecomp | B — port de luisxl15 |
|---|---|---|
| SDK | fork do rexglue embutido no repositório (`glue/rexglue-sdk-main`) | `mchughalex/rexglue-skate3` + um patch de duas cvars |
| Renderização no Mac | Vulkan via MoltenVK (com patches próprios) + um backend `gta4_metal` no SDK | sem build para Mac; só Windows/D3D12 testado |
| Build no Mac | preset `macos-release` (Homebrew LLVM, sem vcpkg) | não existe |
| macOS mínimo | **macOS 26 (Tahoe) e SDK 26** — `std::from_chars` de ponto flutuante; o README avisa que Sequoia não é suportado | — |
| C++ gerado do jogo | **já vem no repositório** (`gta4-recomp/generated/`, 171 MB) e caches de shader | gerado localmente por `rexglue codegen gta4_manifest.toml` |
| Estado declarado | alfa, "não é para uso público" | inicializa, renderiza e chega à jogatina; colisão do mapa não carrega |
| Licença | GPL-3.0; SDK BSD-3-Clause | sem arquivo de licença; SDK BSD-3-Clause |
| Tamanho | 1,8 GB só o commit, sem submódulos; dezenas de submódulos (LLVM, PS4, Switch, DLSS…) | 416 KB + SDK |

## Consequências

- **Plume e XenosRecomp saíram do caminho do Mac.** No macOS o `CMakeLists.txt` do LibertyRecomp
  monta "o consumidor rexglue puro" (`LIBERTY_RECOMP_GRAINE_MAC`) e só usa `glue/` + MoltenVK.
  O `setup.sh` baixa só esses submódulos.
- **M2 ganha um oráculo de graça:** o C++ que geramos do nosso `default.xex` pode ser comparado
  com o `generated/` do LibertyRecomp. Se bater, o nosso XEX + TU8 é o mesmo que eles usaram.
  O nosso build continua gerando o código a partir do nosso disco (regra 3); o deles nunca é
  copiado para cá.
- **O alvo de macOS 15 do plano não é atingível com a base A sem patch.** Duas saídas: atualizar o
  Mac para o macOS 26, ou um patch nosso que troque o `from_chars` de ponto flutuante (trabalho
  incerto; o README pede para não "fingir" suporte a versões antigas).

## Critério de decisão

A decisão fica registrada no `PROGRESSO.md` quando o `setup.sh` rodar nas duas bases. Até lá, a
recomendação continua sendo **A como base principal e B como oráculo**: A é a única com build de
Mac e backend Metal; B serve para comparar comportamento (ex.: colisão, `phBound`).
