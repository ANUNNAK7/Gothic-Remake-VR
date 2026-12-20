# Gothic Remake VR 0.3.501 · Instalación y actualización

[English](Install.md) · [Русский](Install.ru.md) · [Deutsch](Install.de.md) · [Polski](Install.pl.md) · **Español** · [Français](Install.fr.md) · [Italiano](Install.it.md) · [Português (Brasil)](Install.pt-BR.md) · [简体中文](Install.zh-CN.md) · [日本語](Install.ja.md)

**[GothicVR-0.3.501-Setup-Win64.zip](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/download/v0.3.501/GothicVR-0.3.501-Setup-Win64.zip)**

> Haz una copia de las partidas. Si al cargar solo ha cambiado la versión de **GothicVRBridge**, elige **Continue anyway** (continuar de todos modos) para conservar la actualización. Si faltan otros mods, revísalos primero. Guarda en una ranura nueva.

[Controles](Controls.es.md) · [Guía del jugador](README.es.md)

Para **Gothic 1 Remake** de Steam en Windows x64, versión **Build106_CL176207**, con visor de RV para PC y dos mandos. OpenXR y OpenVR (SteamVR) admiten ambas manos.

## Si ya tienes la versión 0.3.500

En el lanzador anterior pulsa **Buscar actualizaciones** y haz clic en **Abrir la versión 0.3.501 en GitHub**. El enlace abre la página de descarga. Conserva una copia de tus partidas, cierra Gothic por completo y sigue los pasos siguientes. Puedes volver a seleccionar los recursos preparados para 0.3.500. Se conservan la calibración, las asignaciones de los mandos y el entorno de RV elegido para Gothic.

## Instalación

1. Si es tu primera instalación, abre Gothic una vez en Steam y ciérralo. En la biblioteca, selecciona **Administrar → Ver archivos locales**. Copia la ruta de la carpeta que contiene `G1R`.
2. Descarga [GothicVR-0.3.501-Setup-Win64.zip](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/tag/v0.3.501) y extrae **todo el ZIP** en una carpeta con permiso de escritura. Mantén juntos `Setup.exe`, `GothicVR.exe`, `AssetTools` y las guías.
3. **Recursos opcionales.** Si quieres preparar rostros detallados, partes separables, materiales de pintura, sonidos de impacto de las manos y la corrección del viento, ejecuta `AssetTools/Prepare-PlayerAssets.cmd`. Pega la ruta del paso 1. La herramienta descarga sus dependencias, las verifica y lee tu instalación. La carpeta de resultados predeterminada es `Documentos/GothicVR-0.3.501-Assets`. Puedes añadirla más adelante repitiendo la instalación.
4. Abre `Setup.exe`, elige el idioma arriba, comprueba la carpeta del juego y, si corresponde, señala la carpeta de resultados en **Carpeta de recursos opcionales**. Pulsa **Instalar**. El instalador descarga y verifica UEVR de praydog y extrae cinco piezas de laúd de tu juego. Las voces opcionales requieren archivos locales compatibles de una instalación anterior.
5. Conecta el visor y los dos mandos. En **Modo de RV…** elige **OpenXR** para usar el proveedor activo del PC u **OpenVR** para usar SteamVR. En el segundo caso inicia SteamVR antes de jugar. Guarda la selección. Se aplica al siguiente inicio de Gothic. Para delegar la elección en UEVR, selecciona su configuración existente.
6. Pulsa **Jugar en RV**. Si aparece una lista de mods, activa **GothicVRBridge**. A partir de ahora usa `GothicVR.exe` o el acceso directo de la versión **0.3.501**.

## Primera partida

En el menú principal pulsa **R3** (presiona el stick derecho), selecciona **De pie** o **Sentado** y activa **Autocalibrar brazos** con **A**. Mira al frente y extiende los brazos a los lados a la altura de los hombros durante un segundo. Con **2 · Acrobacia**, pulsa **Y** y aprieta el agarre sobre la bolsa de arriba. **X** cierra el inventario. La pausa está abajo a la derecha de la rueda Y.

Si la descarga de UEVR falla, coloca el archivo original `uevr.zip` de [UEVR nightly 01143](https://github.com/praydog/UEVR-nightly/releases/tag/nightly-01143-4ee5c6b6162dee2291fc75f9dfc57667f6d45a2d) junto a `Setup.exe`, sin descomprimirlo. Repite la instalación. El instalador comprueba el SHA-256.
