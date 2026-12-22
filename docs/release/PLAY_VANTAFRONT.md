# Cómo instalar y jugar VANTAFRONT (build de desarrollo)

## Descargar el build de Windows

El build lo genera el CI de GitHub en cada push a `ionfall-custom`.

1. Abre el repositorio en GitHub, pestaña **Actions**, y entra en la última
   ejecución verde del workflow **CI** de la rama `ionfall-custom`.
2. Baja hasta **Artifacts** y descarga el artefacto `vantafront-<número>-desktop`.
3. Descomprime. Dentro hay las carpetas de Windows y Linux. El build del CI
   incluye la extensión nativa y las credenciales de juego online si el
   repositorio tiene los secretos configurados.

Los artefactos del CI caducan y el espacio de Actions es limitado; si falla la
subida, hay que volver a lanzar el workflow.

## Jugar

1. Descomprime **toda** la carpeta de Windows (no ejecutes el `.exe` desde
   dentro del ZIP). Deja los `.dll` y el `.pck` junto al `.exe`.
2. Doble clic en `VANTAFRONT.exe`. Requiere Windows 10/11 de 64 bits y una GPU
   con Vulkan o Direct3D 12.
3. Windows SmartScreen puede avisar de "editor desconocido": el build no está
   firmado. "Más información" y "Ejecutar de todos modos".

### Una partida Battle Royale (modo por defecto, mapa CINDER BASIN)

1. En el menú principal, pulsa **JUGAR**. Por defecto es Battle Royale en
   CINDER BASIN con bots (11 en PC; el límite real del anfitrión es 16 en PC,
   8 online y 4 en móvil).
2. Cuenta atrás. Todos empiezan dentro del **helicóptero de transporte**. La
   cámara lo sigue; con el ratón puedes orbitar.
3. Cuando el helicóptero sobrevuela el campo de batalla, pulsa **ESPACIO**
   (botón de salto en móvil) para saltar. Si no saltas, te suelta solo al salir
   de la zona de salto.
4. **Caída libre**: WASD dirige, **SHIFT** pica (más rápido, menos alcance).
   **ESPACIO** abre el paracaídas (se abre solo cerca del suelo).
   Planea hacia donde quieras aterrizar; el mapa (**M**) y la brújula ayudan.
5. Aterriza, busca loot (E recoge), sobrevive. La **zona tóxica** se cierra;
   fuera del círculo recibes daño.
6. Si te eliminan, observas a los vivos. Al terminar: pantalla de resultados
   con puesto, XP, y la siguiente partida arranca sola.

### Controles (PC)
WASD mover · ratón mirar · clic izquierdo disparar · clic derecho apuntar ·
ESPACIO saltar / abrir paracaídas · SHIFT correr / picar · CTRL o C agacharse ·
R recargar · Q cambiar arma · 1/2 armas · G granada · V o F cuerpo a cuerpo ·
E interactuar · TAB marcador · M mapa grande.

### Multijugador
- Anfitrión desde el menú (HOST) y los demás con la IP (JOIN). Servidor
  dedicado: `VANTAFRONT.exe --headless -- --server --map cinder_basin --mode br --bots 6`.
- Probado: ver `docs/qa/QA_REPORT.md` (4 clientes de red + 2 bots, procesos
  separados en loopback). **No** se ha probado con jugadores humanos remotos.

## Probar desde el código

```
godot --path .                       # menú
godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json -gexit   # tests
godot --headless --path . -- --server --map cinder_basin --mode br --no-discovery --smoke-test
```

Necesita Godot 4.7.2 y `git lfs pull` antes de importar (si no, los modelos
son punteros de texto y la importación falla).

## Estado verificado (2026-12-19)

- Suite de tests: 379 de 379.
- Arranque de servidor en 4 mapas × 4 modos (ffa, tdm, ctf, waves): 16 de 16.
- Export de Windows (preset del proyecto): sin errores; el PCK arranca RED CANYON
  y Foundry en el motor de Linux.

## Errores conocidos y lo que NO está hecho

- **Nadie ha jugado aún una partida real de RED CANYON en Windows.** Todo lo
  anterior son pruebas automáticas y capturas por software. El equilibrio del
  mapa (carrera de bandera, peso de la mesa central) requiere partidas reales.
- El `.exe` nunca se ha ejecutado en Windows en estas pruebas (solo el PCK en
  Linux).
- El build no está firmado (aviso de SmartScreen).
- El job **build-android** del CI falló una vez por un límite de peticiones
  (HTTP 429) de Maven Central al bajar una dependencia; no es un fallo de
  código y pasó en el push anterior. Se arregla relanzando el job.
- La miniatura de RED CANYON en el menú sigue siendo el SVG anterior; hay una
  miniatura renderizada pendiente de subir (Git LFS estaba bloqueado).
- Mapas **DEEP OCEAN** y **FRONTIER**: no creados (prioridad: terminar RED CANYON).
- **Tienda:** solo vista previa. Las compras están deshabilitadas, no hay moneda
  ni backend. Los cosméticos se guardan en local pero aún no se dibujan en el
  personaje ni en el arma.
- **Pase de batalla y misiones:** existen los datos y las reglas con tests, pero
  no hay pantallas en el menú y nada concede XP de misión todavía.
- Backend, pagos reales y panel de administración: no existen; ver
  `docs/monetization-backend.md`. La política de privacidad actual no cubre
  cuentas ni pagos.
- Al importar aparecen dos errores de textura de `art/characters/ubc`:
  `Superhero_Male_FullBody.gltf` referencia `T_Hair_1_Normal_png.png` y
  `T_Eye_Normal_png.png`, que no están en el repositorio. La carpeta es idéntica
  a la de la rama base (ya ocurría antes) y está excluida del export, así que no
  afecta al build.
