# GTA IV (Xbox 360) → app nativo para macOS

> **Aviso:** projeto pessoal, não oficial e sem fins comerciais, **sem qualquer vínculo com a
> Rockstar Games, a Take-Two Interactive ou a Microsoft**. Este repositório **não contém nenhuma
> parte do jogo** e não ajuda a obtê-lo. Para usar, você precisa do seu próprio disco original.
> Leia o [aviso legal completo](LEGAL.md) antes de usar.
>
> *Unofficial, non-commercial personal project, not affiliated with Rockstar Games, Take-Two
> Interactive or Microsoft. This repository contains no game files or game code. See
> [LEGAL.md](LEGAL.md#english).*

Ferramentas para transformar uma cópia **que você possui** do GTA IV de Xbox 360 num app nativo
para Mac com Apple Silicon, por **recompilação estática** (o código PowerPC do jogo vira código
ARM64 nativo) e renderização em **Metal**, sem emulação de CPU.

O repositório guarda só o que foi escrito para o projeto: scripts de build, patches para
ferramentas abertas da comunidade, configuração, ferramentas de tradução e documentação. Tudo o que
vem do jogo é lido do seu disco, na sua máquina, e nunca entra no git.

## Situação

| Área | Estado |
|---|---|
| Build no Mac | `build.command` compila tudo, com progresso e tempo por etapa |
| Jogo | Instala a partir da ISO + Title Update 8 e roda com o renderizador Metal |
| Desempenho (MacBook Air M2, 8 GB) | Predefinição **Low** a 30 FPS travados; **Ultra Low** chega a 50–60 FPS |
| Tradução PT-BR | Menus, legendas e missões em português, gerada localmente a partir do seu disco |
| Rotas de teste automáticas | Planejadas (marcos M3+) |

Diário detalhado em [PROGRESSO.md](PROGRESSO.md); plano por marcos em [PLANO.md](PLANO.md).

## Requisitos

- Mac com Apple Silicon (testado num MacBook Air M2 com 8 GB) e **macOS 26** ou mais novo.
- **Xcode** completo (o compilador de shaders Metal não vem nas Command Line Tools) e
  [Homebrew](https://brew.sh); o `build.command` instala o resto.
- ~30 GB livres: ferramentas (~4 GB), build e logs (~5 GB), sua ISO (~7,5 GB) e o jogo instalado.
- **Seu disco original** do GTA IV (Xbox 360, versão USA) copiado por você, e a Title Update 8
  da mesma prensagem. O build confere os SHA-1 de [`config/hashes.toml`](config/hashes.toml) e
  recusa qualquer outro arquivo.

## Uso

1. Copie a ISO e a Title Update 8 do seu console para a pasta `jogo/`.
2. Dê duplo clique em **`build.command`**: ele baixa as ferramentas fixadas por commit, aplica os
   patches, confere o seu disco e compila o app (`local/build/.../Liberty Recompiled.app`).
3. Dê duplo clique em **`jogar.command`** para abrir o jogo com log em `local/logs/`.
4. Opcional: **`traduzir.command`** gera a tradução PT-BR offline a partir dos textos do seu disco.

### Predefinições gráficas

No menu do jogo, em **Display → páginas avançadas → Graphics Preset**. Escolher uma predefinição
muda as outras opções na hora; mexer à mão em qualquer uma passa para *Custom*. Use **Save** para
gravar; resolução, sombras e reflexos só mudam depois de reabrir o jogo.

| Predefinição | Limite de FPS | Distância de visão | Para quê |
|---|---|---|---|
| Ultra Low (60 FPS) | 60 | 1,0 | O máximo de FPS |
| **Low (30 FPS)** | 30 | 1,4 | **Padrão no MacBook Air**: 30 estáveis, menos calor |
| Medium (30 FPS) | 30 | 1,6 | Macs mais fortes |
| High (30 FPS) | 30 | 2,2 | Macs com Pro/Max |

No Mac o gargalo é a CPU: o FPS cai com o número de objetos desenhados, não com a resolução.
Detalhes em [`patches/README.md`](patches/README.md) e [`docs/APRENDIZADOS.md`](docs/APRENDIZADOS.md).

### Atalhos

| Comando | O quê |
|---|---|
| `build.command` | Instala, baixa, aplica patches e compila |
| `jogar.command` | Abre o jogo e grava o log |
| `jogar-fase3.command` | Igual, forçando a codificação Metal em thread separada |
| `perfil.command` | Grava 5 min com o Instruments (CPU, temperatura, GPU) para análise |
| `traduzir.command` | Gera a tradução PT-BR offline |
| fn+F2 no jogo | Contador de FPS |

## Como funciona

```
seu disco (ISO + TU8) ──► verificação de SHA-1 ──► instalador do LibertyRecomp
                                                        │
ferramentas fixadas por commit (third_party/) ──► patches deste repositório (patches/)
                                                        │
                                          Liberty Recompiled.app (ARM64 + Metal), só na sua máquina
```

A base é o [LibertyRecomp](https://github.com/OZORDI/LibertyRecomp) (GPL-3.0) com o SDK rexglue
(BSD-3-Clause). Este repositório não copia essas ferramentas: o `tools/setup.sh` baixa cada uma no
commit fixado e aplica as mudanças numeradas de `patches/`. Lista completa em
[THIRD_PARTY.md](THIRD_PARTY.md).

## Estrutura

| Caminho | O quê |
|---|---|
| `build.command`, `jogar.command`, `perfil.command`, `traduzir.command` | Pontos de entrada no Mac |
| `tools/setup.sh`, `tools/build.sh` | Baixa as bases por commit, aplica patches, compila |
| `tools/verificar_jogo.sh` | Confere os SHA-1 do seu disco |
| `tools/verificar_publicacao.sh` | Barra qualquer arquivo do jogo antes de publicar |
| `tools/extract_iso.py`, `rpf.py`, `stfs.py`, `gxt.py` | Leitores de formatos usados pela tradução (operam só nos seus arquivos) |
| `tools/traduzir.py`, `config/glossario-ptbr.tsv` | Tradução automática offline e glossário escrito por nós |
| `tools/tempo_do_log.py` | Resumo de desempenho a partir do log |
| `patches/` | Nossas mudanças nas ferramentas de terceiros, numeradas e explicadas |
| `config/hashes.toml` | SHA-1 aceitos (só hashes) |
| `docs/` | Bases, aprendizados e armadilhas |
| `jogo/`, `local/`, `third_party/` | Seu jogo, arquivos gerados e ferramentas baixadas — **fora do git** |

## Contribuições

Patches e correções são bem-vindos, desde que **não incluam nada do jogo**: arquivos, código
desmontado ou recompilado, textos, imagens, áudio, chaves ou links para cópias. Rode
`tools/verificar_publicacao.sh` antes de abrir um pull request.

## Licença

Código e documentação deste repositório: [GPL-3.0](LICENSE), como o LibertyRecomp. Componentes
de terceiros mantêm as licenças deles ([THIRD_PARTY.md](THIRD_PARTY.md)). A licença não se aplica
ao jogo nem a nada gerado a partir dele, que continuam pertencendo aos seus donos.

*Grand Theft Auto, GTA IV, Rockstar Games e Take-Two Interactive são marcas de seus respectivos
donos. Xbox e Xbox 360 são marcas da Microsoft. São citadas apenas para identificar com qual jogo
estas ferramentas funcionam.*
