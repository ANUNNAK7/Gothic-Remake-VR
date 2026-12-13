# Gothic Remake VR 0.3.4

[English](README.md) · [Русский](README.ru.md) · [Deutsch](README.de.md) · [Polski](README.pl.md) · [Español](README.es.md)

**Ajustes de RV, pintura e interacción**

Pulsa **R3** en el menú principal o en pausa y elige jugar de pie o sentado. Inicia la calibración automática con **A**, mira al frente y extiende los brazos a la altura de los hombros durante un segundo. Se guardará una estimación de la longitud de cada brazo. Pulsa **X** para cancelar antes de terminar. Cada modo tiene su propio ajuste de altura. Si juegas sentado, mueve la palanca derecha hacia abajo para agacharte y alcanzar el suelo. Repite el gesto para levantarte. El menú incluye métricas y perfiles gráficos.

El menú de cocina muestra ingredientes, cantidades y progreso. Conservas el control de las manos junto a la sartén y el caldero. Se han mejorado el combate cuerpo a cuerpo, las caras y los dientes y se han reducido los cálculos repetidos de colisiones. El lanzador permite comprobar actualizaciones y abrir GitHub o Discord.

Gothic Remake VR adapta la edición de Steam al visor de PC. Ves el cuerpo, las manos, las mangas y las sombras del héroe. Quest 3 con Touch Plus funciona mediante OpenXR u OpenVR (SteamVR). Los menús siguen el **idioma del texto de Gothic**: español, inglés, ruso, alemán o polaco. El doblaje se elige aparte.

Necesitas Windows x64 y Steam **Build106_CL176207**. Extrae el ZIP completo para jugadores. Para las partes de modelos, los sonidos de contacto y la corrección del viento, ejecuta primero **AssetTools/Prepare-PlayerAssets.cmd** con los archivos de tu juego. Abre **Setup.exe**, selecciona la carpeta preparada si la has creado e instala el mod. Conecta el visor y los mandos, elige el entorno de RV e inicia la partida. Después usa **GothicVR.exe** o el acceso directo instalado. [Instalación](Install.es.md)

## Primeros pasos

Abre la bolsa con **X** y apunta con el mando derecho. El rayo y la selección siguen la misma dirección. El gatillo derecho selecciona, **A** usa, **B** suelta una unidad permitida y **X** retrocede. Al reabrir los accesos rápidos se recuperan los iconos que falten. El laúd, la pipa de agua y el saco de dormir pueden sustituir otra asignación incluso con las ocho casillas ocupadas.

Agarra, lanza y atrapa objetos, guárdalos junto al pecho, trepa y nada. Bloquea golpes, tensa el arco o monta la ballesta a mano y lanza hechizos desde la palma. Saca el mapa del centro de la rueda B para dibujar o borrar. Cocina y prepara pociones desde el panel de recetas, toca el laúd y conversa. Un nombre rojo indica propiedad ajena; un testigo puede reconocer el robo en cuanto la agarras. [Controles](Controls.es.md)

## Ajustes y solución de problemas

Pulsa **Y** y haz clic en la palanca derecha. Ajusta la altura de los ojos en centímetros, centra la vista, cambia el umbral de giro del torso o restablece la calibración. Los perfiles gráficos son ajustes del juego, Optimizer, Optimizer + DLSS 58% y Optimizer + DLSS 50%. Los dos últimos requieren DLSS activo y resolución fija. Una combinación manual figura como personalizada. La resolución de SteamVR y Cheeky se controlan por separado. Compara los perfiles en la misma escena de tu PC.

Si oyes sonido sin imagen, comprueba la conexión del visor, el entorno elegido y el proveedor OpenXR activo o SteamVR. Reinicia desde el lanzador. Si se congela el cursor, abre **Insert → LuaLoader → Script UI**, reinicia el cursor del menú, espera el aviso de que está listo, cierra la interfaz y haz clic en la ventana de Gothic. Si Setup no encuentra el juego, selecciona la carpeta de Steam que contiene G1R. Para reparar archivos o sombras estéreo, sal de Gothic por completo y repite la instalación.

Mod de aficionados no oficial, creado por **Anunnak & Codex**. El código original del mod tiene licencia MIT. La publicación incluye un archivo de código fuente y los avisos de terceros. [UEVR](https://github.com/praydog/UEVR)
