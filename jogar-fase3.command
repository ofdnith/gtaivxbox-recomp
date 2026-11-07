#!/bin/zsh
# Igual ao jogar.command, com a Fase 3 ligada: as chamadas Metal dos draws comuns vão para a
# thread gta4-metal-encode (patch 0017, opção gta4_metal_async_encode). Para comparar, abra o
# jogar.command no mesmo lugar do mapa e compare as linhas gta4-metal-tempo com tools/tempo_do_log.py.
exec "$(dirname "$0")/jogar.command" --gta4_metal_async_encode=true "$@"
