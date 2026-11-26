# Jardín de Navidad

Proyecto para Godot 4.7 con renderer Compatibility. La escena principal es `res://scenes/jardin.tscn`. Incluye las etapas 1 a 3. Los hallazgos duran toda la partida, incluso al pausar o abrir otros paneles. El progreso (recuerdos abiertos, cupones canjeados y gatos encontrados) se guarda en `user://guardado.json` y se conserva al cerrar la aplicación. Para empezar de cero, pulsa **Nueva partida** y confirma. Cancelar conserva los hallazgos.

## Probar en PC

1. Extrae el ZIP completo en una carpeta nueva.
2. En el gestor de Godot, selecciona **Importar** y abre el `project.godot` de esa carpeta. Espera a que termine la importación de imágenes y audio.
3. Pulsa **F5** y elige **Nueva partida** y confirma, o elige **Continuar** si ya tienes progreso. Usa WASD, flechas, un clic en el terreno o arrastra el joystick. En pantalla táctil puedes tocar el suelo o arrastrar la palanca con un dedo.
4. Acércate al sobre junto a la casita. Aparecerá **Abrir · Carta**. Pulsa **E** o toca el botón. Continúa hasta la banca del lago para ver la foto. La canción está en el claro del extremo noreste y el cupón en el sendero al sur. El enlace de ejemplo abre una búsqueda de la canción en Spotify en la aplicación que gestione HTTPS.
5. En la orilla oeste, toca el camino al otro lado del puente. La protagonista busca una ruta libre. Puedes interrumpirla con el teclado o joystick.
6. Camina de un lado a otro por las matas, por ejemplo cerca de la casita. Sigue caminando después de cada encuentro para descubrir a los otros dos gatos. Puedes acariciarlos al encontrarlos o volver a verlos desde **Álbum → Gatitos**. **Pausa** y **Esc** detienen el paseo.

## Personalizar el regalo

Abre `data/contenido.json` en un editor de texto UTF-8. Godot vuelve a leerlo al comenzar una partida. El archivo contiene los textos de interfaz y del regalo, los nombres, las descripciones, la URL de la canción y las referencias a los recursos.

| Entrada | Qué cambiar |
| --- | --- |
| `objetos` | Una entrada por recuerdo. Conserva un `id` único. Los tipos disponibles son `carta`, `foto`, `cancion` y `cupon`. Cambia `titulo`, `texto`, `icono` y `pos` en píxeles del mundo. |
| `imagen` de la foto | Copia tu propia foto PNG o JPG dentro de `assets/detalles/` y apunta a ella con una ruta como `res://assets/detalles/nuestra_foto.jpg`. La postal incluida es una ilustración de la casita. |
| `url` de la canción | Pega el enlace HTTPS directo de la canción que quieras compartir. La apertura ocurre al pulsar el botón. |
| `gatos` | Cambia los tres nombres, sus descripciones o las imágenes. Cada gato necesita su propio `id`. |
| `pasto` | Una fila por parche, con esquina superior izquierda X, Y, ancho y alto, en píxeles del mapa. Colócalo sobre terreno transitable. |
| `encuentros` | `paso_px` es la distancia por tirada y debe ser positiva. Las probabilidades se expresan entre 0 y 1. Con los ajustes iniciales hay una tirada cada 12 px, comienza en 7 %, sube 5 puntos por fallo y el paso 7 garantiza un gato. Salir del pasto conserva el avance acumulado. |
| `maullido` | La muestra incluida es un maullido sintetizado. Puedes sustituir la ruta por un WAV u OGG, por ejemplo una grabación de tus gatos. |

Los textos, la postal, los nombres de los gatos y el enlace son ejemplos personalizables. Los marcadores del mapa usan los iconos indicados en cada ficha. Si amplías o reduces el terreno, ajusta también los límites de la cámara y las dimensiones de la cuadrícula de navegación.

## Etapa 1 · Mapa, controles y cámara

**Escena jardin.tscn.** Ábrela en **2D** para ver el mapa que ya está pintado. Su raíz es `Jardin` (Node2D, `scripts/jardin.gd`). Los siguientes hijos forman el escenario.

| Nodo | Propiedades y montaje en el editor |
| --- | --- |
| `Terreno` | TileMapLayer con TileSet de 16 × 16, usando `assets/suelo.png`. El mapa de 48 × 36 casillas y sus datos del atlas vienen serializados en la escena. |
| `Obstaculos` | StaticBody2D en capa 1. Sus CollisionShape2D rectangulares dibujan límites y orillas dejando libre la franja del puente. Activa **Depurar → Formas de colisión visibles** para inspeccionarlas durante el juego. |
| `Pradera` | Node2D entre terreno y personajes. Recibe las instancias dinámicas de los parches. |
| `Elementos` | Node2D con **Y Sort Enabled**. Contiene los objetos de decoración, los troncos con sus colisiones, la casa, la banca, la protagonista y los marcadores. Los 29 árboles usan el material de hojas verdes y dos AnimatedSprite2D para árbol y destellos. |
| `Elementos/Ella` | CharacterBody2D en modo flotante, capa 2 y máscara 1. Adjunta `scripts/protagonista.gd`. Posición inicial (137, 320). |
| `Ella/Arte` | AnimatedSprite2D. En SpriteFrames, añade `abajo`, `izquierda`, `derecha` y `arriba`. Divide la hoja en tres columnas y cuatro filas, en ese orden. Para caminar usa las columnas 0, 1, 2, 1 a 7 fps. Posición (0, −19), escala (0.12, 0.12). |
| `Ella/Pies` | CollisionShape2D con rectángulo de 11 × 6 en (0, −3). La navegación consulta el mundo físico con una huella ligeramente mayor para dejar margen a los lados. |
| `Ella/Camara` | Camera2D, zoom (2.5, 2.5), límites (0, 0) a (768, 576), suavizado activo a 9. |

**Escena joystick.tscn.** Crea un Control llamado `Joystick`, anclado abajo a la izquierda, de 128 × 128. Adjunta `scripts/joystick.gd` y pon Mouse Filter en Ignore. El control dibuja la base y la palanca, captura el índice del dedo que empezó dentro y lo suelta al levantarlo. Su señal `cambio` entrega un Vector2 entre centro y borde.

**Escena interfaz.tscn.** La raíz es `Interfaz` (CanvasLayer, `scripts/interfaz.gd`), con Process Mode en **Always** para recibir entradas durante la pausa. `Pantalla` es un Control a rectángulo completo, con el tema incluido en la escena. La jerarquía de controles es:

```text
Interfaz
├── Pantalla
│   ├── HUD
│   │   ├── Mapa                     Control a rectángulo completo
│   │   ├── Joystick                 instancia de joystick.tscn
│   │   ├── Album / Pausa            botones en las esquinas superiores
│   │   └── Accion                    botón contextual abajo a la derecha
│   ├── Velo                         ColorRect a rectángulo completo
│   │   └── Centro                   CenterContainer
│   │       └── Panel                PanelContainer
│   │           └── Margen           MarginContainer
│   │               └── Columna      VBoxContainer
│   │                   ├── Etiqueta / Titulo / Mensaje     tres Label
│   │                   ├── Imagen                          TextureRect
│   │                   └── Botones                         HBoxContainer
│   └── Aviso                        Label de exclamación
└── Maullido                         AudioStreamPlayer
```

En el editor, los nombres usados con `%` en `interfaz.gd` tienen activado **Acceder como nombre único**. Mantén `HUD` y `Pantalla` con Mouse Filter en Ignore y el control `Mapa` en Stop. Los botones quedan por encima del mapa. Las ventanas de regalos, inicio, pausa y álbum reutilizan el mismo panel y crean los botones que corresponden a cada pantalla. El proyecto usa un lienzo base de 960 × 540, ampliación canvas_items y filtro Nearest.

## Etapa 2 · Interactuables

**Escena recuerdo.tscn.** La raíz `Recuerdo` es un Area2D, capa 0 y máscara 2, con `scripts/recuerdo.gd`. Añade `Icono` (Sprite2D) y `Alcance` (CollisionShape2D con CircleShape2D de radio 28). Cada entrada del JSON instancia esta escena bajo `Elementos`. La ficha suministra la posición y la textura. El script mueve el icono ligeramente hacia arriba y abajo.

Entrar al área habilita la acción del recuerdo más cercano. Abrirlo pausa el mundo y cambia su estado a leído. Abrir de nuevo un cupón ya usado muestra el botón deshabilitado. La foto mantiene sus proporciones. La canción abre su URL mediante `OS.shell_open`.

## Etapa 3 · Gatitos

**Escena pasto.tscn.** Raíz `PastoAlto` de tipo Area2D, máscara 2, capa 0 y script `scripts/pasto.gd`. Añade `Zona` como CollisionShape2D. Al instanciar, el script crea su RectangleShape2D a partir del JSON y dibuja la vegetación con la misma extensión. Para editar la ubicación de una zona, modifica su fila en `pasto`.

La señal de desplazamiento de Ella lleva la distancia y los dos extremos del movimiento físico real. El controlador comprueba el punto medio contra los mismos rectángulos que definen las áreas. Acumula distancia únicamente dentro del pasto. Al activarse un encuentro, el juego selecciona uno de los gatos pendientes y pausa el paseo. Una cortina de hojas abre un claro. Observa la pista, elige un señuelo y espera a que se acerque. Mantén «Tender la mano» en el panel inferior mientras el gato camina y olfatea tus dedos durante 1,2 segundos con el dedo, el ratón o la tecla de activación del botón. Al soltar pronto puedes intentarlo otra vez. Cuando el gato ofrezca contacto, toca su retrato o usa «Acariciar suavemente» para registrar la amistad y abrir su ficha. «Dejar espacio» o Esc te devuelve al mapa y permite encontrarlo más adelante.

Las fichas conservan los identificadores del guardado anterior. Miga corresponde a Chubi, Nube a Maki y Mora a Mochi. Sus nombres, descripciones, preferencias y tiempos de espera se editan en data/contenido.json. Los nombres antiguos solo se usan como identificadores internos. Las partidas que ya tienen los tres hallazgos los verán con los diseños nuevos en el álbum. Al ganar la confianza de los tres gatos, se acaban los encuentros. Puedes seguir acariciándolos desde el álbum.

## Señales

Todas las conexiones ya se realizan en GDScript. Si reconstruyes los nodos con los mismos nombres y adjuntas los scripts, conectar estas señales otra vez desde el editor duplicaría eventos.

| Emisor | Destino |
| --- | --- |
| `Mapa.gui_input` → `Interfaz.toque_mapa` | `Jardin._tocar_mapa` transforma el toque a coordenadas del mundo y llama a `Ella.ir_a`. |
| `Joystick.cambio` → `Interfaz.cambio_eje` | `Jardin._eje` actualiza la dirección manual de Ella. |
| `Ella.camino` | `Jardin._camino` revisa proximidad y tiradas de encuentro. |
| `Recuerdo.body_entered / body_exited` | `Jardin._cerca` añade o quita el recuerdo de los candidatos. |
| `Accion.pressed` → `Interfaz.interactuar` | `Jardin.abrir_objetivo` registra el recuerdo y abre el panel. |
| `Interfaz.canjear` | `Jardin._canjear` cambia el estado del cupón y refresca el panel. |
| `Album.pressed` → `pedir_coleccion`, `pedir_gato` | `Jardin._coleccion` y `_ver_gato` muestran la lista o la ficha elegida. |
| `Pausa.pressed`, botones de volver, `modal_cambiado` | La interfaz cambia de vista. `Jardin._modal` detiene el movimiento y pausa o reanuda el árbol de escenas. |

Los archivos de `scripts/` contienen el código completo y editable. Los recursos de los atlas, los SpriteFrames, el shader verde y el tema están integrados en las escenas. Godot genera su caché al importar.

## Portada, álbum y ajustes

Abre el project.godot incluido y pulsa F5. Las conexiones y los nodos de la portada ya están montados. La interfaz sigue usando el panel de scenes/interfaz.tscn. Flipin tiene una animación propia y el jardín de juego permanece en pausa durante la portada.

Continuar recupera los hallazgos que ya estaban en guardado.json. Durante la misma sesión también conserva el punto del paseo al volver del menú. Al reiniciar la aplicación la posición inicial sigue siendo la del proyecto original. Nueva partida solicita confirmación y sustituye los tres listados de progreso solo cuando consigue guardar. Los volúmenes y la preferencia de vibración se escriben aparte, en user://ajustes.json.

El álbum recorre los objetos y gatos de data/contenido.json. Cada recuerdo o gato cuenta una vez. Canjear un cupón no suma un descubrimiento adicional. Se puede releer desde el álbum y se canjea junto al objeto en el mapa. Con Tab, flechas, Enter y Esc puedes navegar con teclado.

### Música y exportación Android

1. Para añadir música, copia un OGG, MP3 o WAV dentro de assets/musica/ y espera a que el editor lo importe. Se reproduce en bucle la primera pista por orden alfabético. La carpeta vacía permite jugar en silencio con los efectos activos.
2. En el preset de Android, abre Recursos, selecciona exportar todos los recursos y añade data/*.json al filtro de archivos que no son recursos. Los PNG y WAV de la portada los importa Godot. El texto de créditos ya está dentro del JSON.
3. En Permisos, activa Vibrate. La opción de vibración se habilita si Android informa que hay un vibrador. En PC aparece deshabilitada.
4. Para actualizar una instalación y probar su partida existente, conserva el nombre de aplicación del proyecto, el identificador del paquete de Android y la firma usados anteriormente.

### Pruebas para el regalo

- Abre una instalación con progreso. Comprueba el contador, un recuerdo leído, un cupón usado y un gato conocido. Las entradas pendientes deben decir «Por descubrir».
- Abre el álbum desde inicio, pausa y el HUD. Cambia las cinco pestañas, relee la carta, abre la foto o canción y acaricia un gato. Al volver se recupera la vista de origen.
- Pulsa Nueva partida y cancela. Prueba la confirmación en una partida de prueba y verifica que reinicia los hallazgos, conserva los ajustes y permite descubrir de nuevo los gatos.
- Ajusta música y efectos por separado. Reinicia para comprobar la persistencia. Prueba también con una pista en assets/musica/ y con esa carpeta vacía.
- Entra al jardín, usa WASD, flechas, joystick y el toque en el suelo. Comprueba el árbol con shader, las colisiones, los recuerdos, el canje único y los encuentros en pasto alto. Esc debe pausar y reanudar.
- En Android prueba las zonas táctiles, los deslizadores, el sonido al pulsar y la vibración. Sal de la aplicación y vuelve para comprobar los hallazgos y el acceso al JSON exportado.

La cortina de hojas da paso a un primer plano animado de Ella antes de mostrar el gato entre la hierba. Prioriza siempre a los que falten para completar el álbum.

En el claro hay cuatro macizos de pasto. Mientras eliges un señuelo, el gato espera, se asoma y camina a otro refugio. El botón Tender la mano permanece en el panel inferior. Mantenerlo pulsado hace que el brazo suba desde el borde del claro y que el gato se acerque de perfil.
