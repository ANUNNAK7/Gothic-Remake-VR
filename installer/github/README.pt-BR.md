# Gothic Remake VR 0.3.501 · Guia do jogador

[English](README.md) · [Русский](README.ru.md) · [Deutsch](README.de.md) · [Polski](README.pl.md) · [Español](README.es.md) · [Français](README.fr.md) · [Italiano](README.it.md) · **Português (Brasil)** · [简体中文](README.zh-CN.md) · [日本語](README.ja.md)

**[Baixar para Windows](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/download/v0.3.501/GothicVR-0.3.501-Setup-Win64.zip)** · [Código-fonte](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/download/v0.3.501/GothicVR-0.3.501-Source.zip) · [Discord](https://discord.gg/gy4ZkfgCB) · [YouTube](https://www.youtube.com/@nibiruplanet/videos)

[Instalação](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/installer/release-guides/Install.pt-BR.md) · [Controles](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/installer/release-guides/Controls.pt-BR.md)

Explore **Gothic 1 Remake** em primeira pessoa com o corpo, os braços e as sombras do herói. Erga a espada para bloquear um golpe, puxe a corda do arco com as mãos ou aponte para um item na mochila. Você também pode escalar, nadar, cozinhar, tocar alaúde, fazer anotações nos livros e pintar no cavalete.

[Baixar a versão para Windows](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/tag/v0.3.501) · [Discord da comunidade](https://discord.gg/gy4ZkfgCB)

Você precisa de **Windows x64**, da edição da Steam **Build106_CL176207**, de um headset conectado ao PC e de dois controles. O guia usa o Quest com controles Touch Plus em **OpenXR** ou **OpenVR (SteamVR)**. Há documentação em dez idiomas. Os menus do mod acompanham o idioma do texto de Gothic e oferecem inglês, russo, alemão, polonês e espanhol. A dublagem é independente. O guia usa os nomes das opções da interface em inglês.

**0.3.501** · Abrir os menus radiais **B** e **Y** ou alternar entre eles não interrompe mais a caminhada, a corrida ou o sprint.

## Controles e mecânicas de jogo

- **Dois esquemas de controle.** Em **2 · Acrobatics**, o padrão, a mochila, a pausa e o mapa ficam na roda do pulso esquerdo. **B** continua com os itens e as armas à direita. Durante a exploração, **X** saca ou guarda a arma. Nos menus, **X** volta à tela anterior. Escolha **1 · Classic** para voltar aos comandos anteriores.
- **Movimento.** A inclinação do analógico esquerdo distingue melhor a caminhada da corrida. Dois impulsos até o fim ativam a corrida rápida. Depois de aprender acrobacia, incline o analógico e aperte duas vezes o botão de segurar esquerdo para dar uma cambalhota. Ao pegar um item ou saquear, mantenha o analógico inclinado para continuar andando.
- **Combate.** As lâminas recuam quando se chocam. Espadachins experientes revidam mais rápido e a guarda alta pode deixar as pernas expostas. Ao mirar com o arco, os ombros seguem as mãos e o cotovelo direito se dobra com mais naturalidade na troca de alvo.
- **Comida.** Basta levar a comida da mesa à boca uma vez. A mão mantém a posição com mais firmeza e há menos travamentos na primeira mordida.

## Como começar

1. Se você tem a versão 0.3.500, clique em **Check for updates** e abra o link do GitHub. Feche o jogo, baixe e extraia `GothicVR-0.3.501-Setup-Win64.zip` e execute `Setup.exe`. Você pode reutilizar os recursos da versão 0.3.500 ou prepará-los com `AssetTools/Prepare-PlayerAssets.cmd` a partir da sua cópia do jogo.
2. Conecte os dois controles, escolha o ambiente de VR e clique em **Play in VR**. Se aparecer a lista de mods, ative **GothicVRBridge**. Depois, use `GothicVR.exe` ou o atalho da versão 0.3.501.
3. No menu principal, pressione o analógico direito (**R3**) para abrir **VR Settings**. Escolha **Standing** (em pé) ou **Seated** (sentado). Inicie **Auto-calibrate arms** com **A**, olhe para a frente e abra os braços na altura dos ombros por um segundo. **X** volta à tela anterior.
4. Na partida, aperte **Y**. Aproxime uma mão livre da mochila no alto e aperte o botão lateral dessa mão. Aponte com a direita e selecione com o gatilho direito. **A** usa o item, **B** solta uma unidade se o jogo permitir e **X** fecha o inventário. Para salvar ou carregar, selecione o ícone embaixo à direita na roda **Y**. O mapa fica embaixo à esquerda.

## Imagem e conforto

O perfil **Optimizer** mantém a escala de renderização. Os perfis **Optimizer + DLSS 58%** e **50%** exigem DLSS ativo e resolução fixa. Quanto menor a escala, menor a nitidez. **VD / OFXR · 45 FPS** adapta a escala à carga. Compare os perfis no mesmo lugar com **Performance metrics**. **Game settings** restaura as configurações de Gothic.

Para manter o horizonte estável durante a cambalhota, desative **Roll camera (experimental)**. O limite de giro do tronco vai de 30° a 85°. Se ouvir som sem imagem, confira o ambiente OpenXR ativo ou abra o SteamVR, de acordo com o modo escolhido, e reinicie pelo inicializador. Se o ponteiro travar, siga as instruções no fim do [guia de controles](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/installer/release-guides/Controls.pt-BR.md).

Mod não oficial criado por **Anunnak & Codex**. O código original do mod usa a licença MIT. O arquivo do código-fonte inclui os avisos de terceiros. [UEVR de praydog](https://github.com/praydog/UEVR).

![Facing an opponent with a sword on a forest road](https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/01-Melee.png)

<p>
  <a href="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/02-Magic.png"><img src="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/02-Magic.png" width="49%" alt="Casting a blue spell from the palm of the hand" /></a>
  <a href="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/03-Lute.png"><img src="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/03-Lute.png" width="49%" alt="Playing the lute in camp" /></a>
</p>

<p>
  <a href="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/04-Bow.png"><img src="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/04-Bow.png" width="49%" alt="Drawing a bow on a wooden bridge at night" /></a>
  <a href="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/05-Old-Camp.png"><img src="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/05-Old-Camp.png" width="49%" alt="The gates of the Old Camp" /></a>
</p>

[MIT](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/COPYING) · [Third-party notices](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/THIRD_PARTY.md) · [Development](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/DEVELOPMENT.md)

Anunnak & Codex
