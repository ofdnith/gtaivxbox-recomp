# Componentes de terceiros

Nada abaixo é copiado para este repositório. O `tools/setup.sh` baixa cada um em `third_party/`
(fora do git), no commit fixado, e aplica os patches de `patches/`.

| Componente | Commit fixado | Licença | Uso |
|---|---|---|---|
| [LibertyRecomp](https://github.com/OZORDI/LibertyRecomp) | `1922957d9f5a09acf0af12b918c43a910b3a13a5` | GPL-3.0 (`COPYING`) | Base A: app, runtime e patches do GTA IV |
| SDK rexglue embutido no LibertyRecomp (`glue/rexglue-sdk-main`, fork do [rexglue-sdk](https://github.com/rexglue/rexglue-sdk)) | o mesmo | BSD-3-Clause, com partes do Xenia (BSD-3-Clause) — [texto](LICENSES/rexglue-BSD-3-Clause.txt) | Recompilador PPC → C++ e runtime (Vulkan/MoltenVK + backend `gta4_metal`) |
| Submódulos do SDK (`glue/rexglue-sdk-main/thirdparty/*`: fmt, spdlog, SDL3, glslang, SPIRV-Tools, FFmpeg, libmspack, …) | os commits que o LibertyRecomp registra | cada um a sua | Dependências do SDK |
| MoltenVK e SPIRV-Cross (só no Mac) | os commits que o LibertyRecomp registra | Apache-2.0 | Vulkan sobre Metal |
| [GTA-IV-RECOMP-XBOX-360](https://github.com/luisxl15/GTA-IV-RECOMP-XBOX-360) (luisxl15) | `6c9ca0b10299b36cb75f587cdaba3751914ec693` | **sem arquivo de licença** — só baixado e usado localmente, nunca redistribuído nem modificado | Base B: manifesto, config de funções e patch do SDK |
| [DirectXShaderCompiler](https://github.com/microsoft/DirectXShaderCompiler) (só no Mac) | `21d28f727ad395b59394815ef76012e432f7e4e5` (tag v1.9.2602) | University of Illinois/NCSA (LLVM) | `libdxcompiler.dylib` com SPIR-V para os shaders do app; o DXC 1.8 embutido no XenosRecomp trava |
| [rexglue-skate3](https://github.com/mchughalex/rexglue-skate3) (branch `skate3-sdk-clean`) | `7eb0faf7787f5e01333c228b8e3f03c32f7295ea` | BSD-3-Clause | SDK da base B |

Pendências de licença (M0): conferir a licença de cada submódulo efetivamente compilado e listar
aqui as que exigem aviso no app (M7).

**Atenção:** o repositório do LibertyRecomp contém C++ gerado a partir do XEX do jogo
(`glue/rexglue-sdk-main/gta4-recomp/generated/`), caches de shader e um `aes_key.bin`. Esses
arquivos ficam só em `third_party/` e não são copiados nem citados em patches.
