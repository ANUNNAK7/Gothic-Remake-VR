# Gothic Remake VR 0.3.4 · Instalación

[English](Install.md) · [Русский](Install.ru.md) · [Deutsch](Install.de.md) · [Polski](Install.pl.md) · [Español](Install.es.md)

Esta versión sucede a la **0.3.374**. Extrae todo el ZIP y vuelve a ejecutar **AssetTools/Prepare-PlayerAssets.cmd** con tu instalación de Steam Build106. Selecciona la nueva carpeta en **Setup.exe**. Haz una copia de las partidas antes de actualizar.

1. Instala Gothic 1 Remake desde Steam en Windows x64, **Build106_CL176207**. Abre el juego una vez y ciérralo. En Steam, **Administrar → Ver archivos locales** abre la carpeta que contiene **G1R**.

2. Extrae el archivo completo **GothicVR-0.3.4-Setup-Win64.zip** en una carpeta con permiso de escritura. Mantén juntos **Setup.exe**, **GothicVR.exe**, **AssetTools/** y las guías.

3. Para preparar las partes separables de los modelos, los materiales, la corrección del viento y los sonidos de contacto de las palmas, ejecuta primero **AssetTools/Prepare-PlayerAssets.cmd**. Selecciona tu instalación del juego. La herramienta lee sus archivos y descarga las versiones previstas de sus herramientas y dependencias. Conserva la carpeta de resultados indicada al final. Puedes añadir estos recursos más tarde repitiendo la instalación.

4. Abre **Setup.exe**. Elige el idioma arriba, comprueba la ruta del juego e indica la carpeta de resultados en el campo de recursos opcionales. Pulsa **Instalar**. El instalador verifica la descarga oficial de UEVR de praydog y extrae cinco piezas de laúd de los archivos del juego. Las voces opcionales necesitan archivos compatibles de una instalación local anterior. La reinstalación conserva la calibración y las asignaciones de los mandos.

5. Conecta el visor y los dos mandos. En **Modo de RV…**, elige **OpenXR** (el proveedor activo del PC) u **OpenVR (SteamVR)** y guarda. Para OpenVR, inicia SteamVR. La elección se aplica al siguiente inicio de Gothic y se conserva al reinstalar. La opción de usar la selección existente de UEVR devuelve el control a UEVR. También puedes abrir el selector desde Inicio.

6. Pulsa **Jugar en RV**. Después usa **GothicVR.exe** o el acceso directo GothicVR. Si Gothic muestra su lista de mods, activa **GothicVRBridge**. Carga una partida, abre la bolsa con **X**, apunta a un objeto y selecciónalo con el gatillo derecho. Cierra con **X**. Pulsa **Y** y haz clic en la palanca derecha para ajustar la altura de los ojos y centrar la vista.

Si falla la descarga de UEVR, coloca el **uevr.zip** original de la versión oficial indicada junto a Setup.exe y repite la instalación. El instalador comprueba su SHA-256. [UEVR nightly 01143](https://github.com/praydog/UEVR-nightly/releases/tag/nightly-01143-4ee5c6b6162dee2291fc75f9dfc57667f6d45a2d)

[Controles](Controls.es.md) · [README](README.es.md)

Anunnak & Codex
