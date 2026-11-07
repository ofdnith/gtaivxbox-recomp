# Aviso legal

*English version below: [English](#english).*

## Sem vínculo

Este é um projeto pessoal, independente, não oficial e **sem fins comerciais**. Não é aprovado,
patrocinado, endossado nem tem qualquer relação com a **Rockstar Games**, a **Take-Two
Interactive**, a **Microsoft** ou empresas ligadas a elas.

*Grand Theft Auto*, *GTA IV*, *Liberty City*, *Rockstar Games* e *Take-Two Interactive* são marcas
de seus respectivos donos; *Xbox* e *Xbox 360* são marcas da Microsoft. Os nomes aparecem apenas
para identificar com qual jogo as ferramentas funcionam, sem sugerir parceria ou endosso.

## O que este repositório contém

Somente material escrito para este projeto:

- scripts de build e de teste;
- patches para ferramentas de código aberto da comunidade (cada um explicado em `patches/README.md`);
- configuração, glossário de tradução escrito por nós e valores de hash SHA-1;
- leitores de formatos de arquivo, que operam apenas sobre arquivos que o usuário já possui;
- documentação.

## O que este repositório **nunca** contém

- a ISO, o XEX, arquivos RPF, a Title Update ou qualquer arquivo do jogo;
- código do jogo em qualquer forma: original, desmontado, descompilado ou recompilado;
- texturas, modelos, áudio, vídeo, shaders, fontes, textos, diálogos ou capturas de tela do jogo;
- chaves de criptografia, chaves do console ou qualquer meio de contornar proteções;
- saves, o app gerado ou instruções e links para obter cópias do jogo.

`tools/verificar_publicacao.sh` barra esses arquivos antes de qualquer publicação. `tests/golden/`
guarda apenas hashes SHA-1, que não podem ser convertidos de volta em imagens.

## Sem pirataria

O projeto **não fornece, não hospeda, não indica e não ajuda a obter** o jogo, atualizações,
chaves ou qualquer material protegido. Pedidos desse tipo em issues serão fechados. Para usar as
ferramentas, é preciso ter comprado o jogo original e copiado o **próprio** disco.

## Responsabilidade do usuário

- Você é o único responsável por verificar se copiar o seu disco e usar estas ferramentas é
  permitido pela lei do seu país e pelos termos de uso do jogo e do console.
- O app gerado contém dados do seu disco e fica só na sua máquina. Ele é **apenas para uso
  pessoal** e **não pode ser compartilhado, vendido, publicado ou distribuído** de nenhuma forma,
  assim como qualquer arquivo extraído ou gerado a partir do jogo.
- Algumas ferramentas de terceiros que o build baixa trazem, nos repositórios delas, material
  gerado a partir do jogo. Elas ficam em `third_party/`, fora do git, e nada delas é copiado para
  cá. O uso dessas ferramentas segue as licenças e responsabilidades dos seus autores
  ([THIRD_PARTY.md](THIRD_PARTY.md)).

## Sem garantia e limite de responsabilidade

O software é fornecido **"como está"**, sem garantia de qualquer tipo, expressa ou implícita,
inclusive de funcionamento, adequação a um fim ou não violação, conforme as seções 15 e 16 da
[GPL-3.0](LICENSE). Na máxima extensão permitida por lei, os autores e colaboradores **não
respondem** por nenhum dano, perda, uso indevido ou violação de direitos de terceiros decorrente
do uso, da cópia ou da distribuição destas ferramentas ou do que for gerado com elas.

## Titulares de direitos

Se você representa um titular de direitos e acredita que algo neste repositório viola esses
direitos, abra uma issue ou entre em contato pelo perfil do mantenedor no GitHub, indicando o
arquivo e o motivo. O material será revisto e removido prontamente se for o caso.

---

## English

**Not affiliated.** This is an independent, unofficial, **non-commercial** personal project. It is
not approved, sponsored, endorsed by or affiliated with **Rockstar Games**, **Take-Two
Interactive**, **Microsoft**, or any of their affiliates. *Grand Theft Auto*, *GTA IV*, *Liberty
City*, *Rockstar Games* and *Take-Two Interactive* are trademarks of their respective owners;
*Xbox* and *Xbox 360* are trademarks of Microsoft. They are mentioned only to identify which game
these tools work with.

**What this repository contains:** only material written for this project — build and test
scripts, patches to open-source community tools, configuration, a translation glossary written by
us, SHA-1 hash values, file-format readers that operate on files the user already owns, and
documentation.

**What it never contains:** game files (ISO, XEX, RPF, title updates); game code in any form
(original, disassembled, decompiled or recompiled); textures, models, audio, video, shaders,
fonts, text, dialogue or screenshots from the game; encryption or console keys, or any means of
circumventing protection; save files; the generated app; or instructions or links for obtaining
copies of the game.

**No piracy.** The project does not provide, host, link to or help obtain the game, updates,
keys or any copyrighted material. You must own an original copy and dump **your own** disc.

**User responsibility.** You alone are responsible for making sure that dumping your disc and
using these tools is lawful where you live and allowed by the game's and console's terms. The
generated app contains data from your disc, stays on your machine, is **for personal use only**,
and **must not be shared, sold, published or distributed** in any form, nor may any file
extracted or generated from the game. Third-party tools downloaded by the build are kept in
`third_party/`, outside version control, and are governed by their own licenses
([THIRD_PARTY.md](THIRD_PARTY.md)).

**No warranty; limitation of liability.** The software is provided **"as is"**, without warranty
of any kind, express or implied, as stated in sections 15 and 16 of the [GPL-3.0](LICENSE). To the
maximum extent permitted by law, the authors and contributors are **not liable** for any damages,
losses, misuse, or infringement of third-party rights arising from the use, copying or
distribution of these tools or anything produced with them.

**Rights holders** who believe something here infringes their rights may open an issue or contact
the maintainer through their GitHub profile, naming the file and the reason. The material will be
reviewed and promptly removed where appropriate.
