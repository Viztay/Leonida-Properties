Leonida Properties
v0.4.3 · Versión preliminar · Modo historia · Adaptación de Viztay

Compra negocios en Leonida y cobra sus rentas en el banco del juego. Desde el móvil puedes comparar precios, marcar un destino y ver cuánto ha generado cada propiedad.

Instalación · Primera compra · Controles · Mapa y GPS · Ayuda

Vista previa de la interfaz 0.4.3 con datos simulados. Si aún no tienes negocios, «Mías» te mostrará ofertas cercanas.
Qué puedes hacer
Pestaña	Qué encontrarás
Mías	Ingresos diarios, cobros acumulados, impagos y valor de reventa.
Aquí	Precio, dirección, distancia, plazo de amortización y saldo tras la compra. Si estás lejos, verás el negocio en venta más cercano.
En venta	Hasta 40 ofertas ordenadas por distancia, dentro de un catálogo de 511 negocios. Puedes marcar una sin comprarla.
Por ejemplo, Volcano Coffee Co. en Capri cuesta 180.000 $ y genera 7.200 $ por día de juego. Recuperas la inversión tras 25 cobros. Si vendes el negocio, recibes el 50 % del precio de compra.
Compatibilidad
La configuración de referencia es Windows, VIctory Suspect 2.0.1, VISE 0.9.5 y el complemento Luau activo. El ZIP contiene el mod y su documentación. Necesitas disponer del juego y del entorno de ejecución.

La interfaz se ha visto en el móvil de Suspect. Los cambios de GPS y mando de la 0.4.3 se han probado en simulación y quedan pendientes de validación en el juego. La compatibilidad de esta versión con otros ports sigue sin confirmar.
Instalación
1. Descarga Leonida-Properties-0.4.3.zip en Releases → Assets. Extrae el ZIP fuera del juego.
2. Cierra el juego. Haz una copia de tu partida y, si vas a actualizar, guarda los archivos anteriores del mod fuera de scripts.
3. Pulsa Win + R y abre la ruta de Suspect 2.0.1 que aparece debajo. Si usas otra ubicación, comprueba en vise.log qué directorio de scripts está activo.
4. Copia el contenido de la carpeta scripts del ZIP dentro de la carpeta que acabas de abrir. Combina lib y rent. Conserva los archivos de otros mods.
5. Entra en modo historia, espera unos 15 segundos y abre Propiedades en el móvil.
%LOCALAPPDATA%\VIctorySuspect\versions\v2.0.1\scripts
El archivo principal debe quedar en scripts\rent_mod.luau. Si ves scripts\scripts, hay una carpeta de más.

Al actualizar desde la 0.4.2, sustituye juntos rent_mod.luau y lib\rent_phone.luau. La descarga completa ya incluye los dos. Evita ejecutar otra copia de Rent Mod a la vez porque comparte archivos y datos de partida.
<details>
<summary>Comprobar los seis archivos instalados</summary>Ubicación	Archivos
scripts\	rent_mod.luau
scripts\lib\	rent_phone.luau, rent_streets.luau, rent_gangs.luau
scripts\rent\	icon.png, lp03_font.png
Para desinstalar, cierra el juego y retira únicamente estos seis archivos. Restaura las copias anteriores si sustituiste otro mod. Conserva tus partidas y los datos de VISE.
</details>Primera compra
1. Elige un negocio en En venta y marca su ubicación. Para probar el GPS sin gastar dinero, elige uno a más de 100 m y comprueba el mapa.
2. Acércate a 25 m o menos. En Aquí, comprueba el nombre, el precio y el saldo. El pago se hace desde el banco del juego.
3. Pulsa el botón de compra y confirma en los siguientes 6 segundos. La propiedad aparecerá en Mías.
4. Al cambiar el día del juego, el mod abona las rentas de los negocios que estén pagando. Abre una ficha en Mías para consultar sus cobros o vender.
Controles
Acción	Teclado	Xbox	PlayStation
Cambiar pestaña	← / →	Cruceta izquierda / derecha	Cruceta izquierda / derecha
Elegir negocio	↑ / ↓	Cruceta arriba / abajo	Cruceta arriba / abajo
Abrir ficha en Mías	Enter	A o X	Cruz o cuadrado
Marcar en En venta o en una ficha de oferta	X o Enter	A o X	Cruz o cuadrado
Confirmar compra o venta	Enter dos veces	X dos veces	Cuadrado dos veces
Volver o salir	Retroceso	B	Círculo
Con el móvil abierto, F7 permite abrir la aplicación manualmente o alternar la vista auxiliar si el port la admite. La tecla X del teclado permite marcar ofertas sin confirmar pagos.
Mapa y GPS
La versión 0.4.3 comprueba si el punto activo coincide con el negocio seleccionado. Al marcar una oferta puedes sustituir el destino que tenías en el mapa.
Mensaje	Qué significa
Destino marcado	El punto activo coincide con el negocio con un margen de 5 m. El juego decide si dibuja la ruta.
Pin creado. GPS sin confirmar	Hay un marcador provisional. Consulta el mapa de pausa. Si el GPS sigue inactivo, guarda el móvil en los 12 segundos siguientes para que el mod vuelva a intentarlo una vez.
Mapa sin confirmar	No se ha podido verificar el punto ni crear el marcador. Revisa el registro.
Guardado y bandas
[!WARNING]
Los 511 negocios son el catálogo. El número que puedes conservar en una partida varía con los ingresos acumulados. Esta versión guarda propiedades y cobros en una sola entrada de hasta 4096 bytes, según la documentación de VISE. Si aparece un aviso de espacio en Mías, conserva una copia anterior y evita nuevas compras hasta comprobar que la partida se guarda y carga correctamente.

Las ocupaciones requieren scripts\lib\npc_director.luau de una distribución compatible de VISE. Este archivo es externo al mod. Un negocio ocupado sigue siendo tuyo, pero deja de pagar. Si cargas una partida con una ocupación activa y falta el módulo de bandas, se pausan las compras, ventas y rentas hasta recuperarlo.
Ayuda
- Falta el icono. Revisa la ruta, los seis archivos y la carga de vise-luau.asi en el registro.
- El móvil muestra una versión anterior. Busca LP04 interfaz 0.4.3 activa en el registro tras abrir Propiedades.
- No responde el GPS. Repite la prueba y busca LP043. Para comunicar el fallo, indica las versiones de Suspect y VISE, el botón usado, el negocio y el mensaje que apareció. Comparte solo las líneas relevantes y oculta los nombres de usuario y las rutas personales.
Registro de la instalación de referencia de Suspect 2.0.1
%LOCALAPPDATA%\VIctorySuspect\versions\v2.0.1\vise.log
Leonida Properties · Viztay · [Procedencia de los componentes y avisos](docs/AVISOS.txt)
