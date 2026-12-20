# Gothic Remake VR 0.3.501 · Instalação e atualização

[English](Install.md) · [Русский](Install.ru.md) · [Deutsch](Install.de.md) · [Polski](Install.pl.md) · [Español](Install.es.md) · [Français](Install.fr.md) · [Italiano](Install.it.md) · **Português (Brasil)** · [简体中文](Install.zh-CN.md) · [日本語](Install.ja.md)

**[GothicVR-0.3.501-Setup-Win64.zip](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/download/v0.3.501/GothicVR-0.3.501-Setup-Win64.zip)**

> Faça uma cópia dos seus jogos salvos. Se ao carregar só tiver mudado a versão do **GothicVRBridge**, escolha **Continue anyway** (continuar mesmo assim) para manter a atualização. Se faltarem outros mods, verifique-os antes de continuar. Salve em outro espaço.

[Controles](Controls.pt-BR.md) · [Guia do jogador](README.pt-BR.md)

Você precisa de **Gothic 1 Remake** da Steam para Windows x64, versão **Build106_CL176207**, um headset conectado ao PC e dois controles. OpenXR e OpenVR (SteamVR) reconhecem as duas mãos. Os nomes em inglês abaixo correspondem à interface em inglês.

## Atualização da versão 0.3.500

No inicializador anterior, clique em **Check for updates** e depois em **Open release 0.3.501 on GitHub**. O link abre a página de download. Faça uma cópia dos seus jogos salvos e feche Gothic por completo. Siga os passos abaixo. Você pode usar novamente os recursos preparados para a versão 0.3.500. A reinstalação mantém a calibração, o mapeamento dos controles e a opção de OpenXR ou OpenVR escolhida para Gothic.

## Instalação

1. Na primeira instalação, abra Gothic uma vez pela Steam e feche o jogo. Na biblioteca, escolha **Gerenciar → Explorar arquivos locais**. Copie o caminho da pasta que contém `G1R`.
2. Baixe [GothicVR-0.3.501-Setup-Win64.zip](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/tag/v0.3.501) e extraia **todo o ZIP** em uma pasta com permissão de gravação. Mantenha `Setup.exe`, `GothicVR.exe`, a pasta `AssetTools` e os guias juntos.
3. **Recursos opcionais.** Para incluir rostos detalhados, partes separáveis, materiais de pintura, sons de impacto das mãos e correção do vento, execute `AssetTools/Prepare-PlayerAssets.cmd`. Cole o caminho do passo 1. A ferramenta baixa e verifica as dependências e lê os arquivos da sua cópia do jogo. A pasta de saída padrão é `Documentos/GothicVR-0.3.501-Assets`. Você pode adicionar esses recursos depois, repetindo a instalação.
4. Abra `Setup.exe`, escolha o idioma na parte superior e confira a pasta do jogo. Se tiver recursos preparados, selecione a pasta de saída em **Optional assets folder**. Clique em **Install**. O instalador baixa e verifica o UEVR de praydog e extrai cinco músicas de alaúde do jogo. As falas opcionais exigem arquivos compatíveis de uma instalação local anterior.
5. Conecte o headset e os dois controles. Em **VR runtime…**, escolha **OpenXR** para usar o ambiente OpenXR ativo no PC ou **OpenVR** para usar o SteamVR. No segundo caso, abra o SteamVR antes de jogar. Salve a escolha. Ela vale a partir da próxima inicialização de Gothic. Para deixar a escolha a cargo do UEVR, selecione a configuração existente do UEVR.
6. Clique em **Play in VR**. Se Gothic mostrar a lista de mods, ative **GothicVRBridge**. Nas próximas vezes, use `GothicVR.exe` ou o atalho da versão **0.3.501**.

## Primeira partida

No menu principal, pressione o analógico direito (**R3**). Escolha **Standing** (em pé) ou **Seated** (sentado) e inicie **Auto-calibrate arms** com **A**. Olhe para a frente e abra os braços na altura dos ombros por um segundo. Com **2 · Acrobatics**, abra a roda **Y** e aperte o botão de segurar sobre a mochila no alto. **X** fecha o inventário. A pausa fica embaixo à direita na mesma roda.

Se o download do UEVR falhar, coloque o arquivo original `uevr.zip` do [UEVR nightly 01143](https://github.com/praydog/UEVR-nightly/releases/tag/nightly-01143-4ee5c6b6162dee2291fc75f9dfc57667f6d45a2d) ao lado de `Setup.exe` sem extraí-lo. Repita a instalação. O instalador confere o hash SHA-256.
