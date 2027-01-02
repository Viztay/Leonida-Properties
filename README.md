# Leonida Properties

**0.7.3+mando · PC · Modo historia · Adaptación de Viztay**

[Descargas y versiones](https://github.com/Viztay/Leonida-Properties/releases) · [Instalar](#instalación) · [Primera compra](#primera-compra) · [Controles](#controles) · [Compatibilidad](#compatibilidad)

Busca entre **511 negocios** desde el móvil, guarda tus favoritos y compra con efectivo, banco o hipoteca. Mejora cada local hasta tres veces y sigue los ingresos y las deudas en **Balance**.

**¿Te interesa una cafetería de 180.000 $?** Si Volcano Coffee Co. está a ese precio, puedes pagar 45.000 $ de entrada. La deuda inicial será de 148.500 $ con la comisión incluida. De los 7.200 $ diarios, 3.600 $ irán al banco y 3.600 $ reducirán la deuda hasta la última cuota. Una vez liquidada, recibirás la renta completa.

## Novedades de 0.7.3+mando

- Al comprar tu primer local, pulsa X o Cuadrado en una oferta cercana de **Mías** para abrir las formas de pago. Esta pulsación no cobra nada.
- **Aquí** mantiene seleccionado el negocio aunque otro pase a estar más cerca. Al salir del radio permitido, la app anula la confirmación.
- **A mi alcance** incluye las propiedades para las que puedes pagar la entrada con el saldo bancario. Debes elegir **Hipoteca** de forma explícita.
- Si sueltas el gatillo durante una confirmación o falta dinero, la vista indica el motivo. La app conserva las protecciones de 0.7.2 frente a desconexiones, cambios de mando y cobros inciertos.
- Compatible con el perfil compartido de 36 controles de Leonida Mando. El ZIP independiente usa los controles que aparecen más abajo cuando no hay perfil. [Historial de cambios](CHANGELOG.md).

## Seis idiomas en el juego y en el launcher

**Español · English · Português · Français · Italiano · Polski**

Abre **Propiedades**, mantén **LT/L2** y pulsa **RS/R3** para cambiar de idioma. El cambio se aplica a la app, la vista compacta y los avisos del mod. VISE guarda el idioma y los favoritos en la instalación. El launcher tiene su propio selector. Los nombres de comercios y calles se conservan. Si el título del icono sigue en el idioma anterior, reinicia el juego.

<details>
<summary>Ver la misma hipoteca en los seis idiomas</summary>

![Ficha de Volcano Coffee Co. en español, inglés, portugués, francés, italiano y polaco](Movil.png)

Vista de prueba generada con las instrucciones de dibujo del mod y saldos de ejemplo. En cada idioma se muestra el mismo precio, la entrada del 25 % y la deuda con comisión.

</details>

## Launcher de Windows

![Vista previa del launcher con Classic y Native en carpetas de ejemplo](Launcher.png)

*Vista previa con datos de ejemplo. Las versiones disponibles se consultan al abrir el launcher.*

- **Instalador R4** con interfaz en los mismos seis idiomas que el mod. La consola de diagnóstico está en español.
- **Detección de versiones** de Classic y Native por separado. El launcher recuerda las rutas personalizadas y busca versiones nuevas sin una lista fija de números admitidos.
- **Comprobación de VISE y Luau** en el destino. Revisa los ocho archivos y el registro de la última sesión para ver si el mod arrancó, registró el icono y leyó los saldos.
- **Copia de seguridad y restauración** por instalación. Cada cambio en el juego requiere tu confirmación en el launcher. También puedes usarlo sin conexión.

## Instalación

Si el port ya tiene una carpeta **.Leonida-Mando-Multi**, actualiza desde **Leonida Mando 1.1.1** o posterior con **Aplicar a ports**. Así se conservan el perfil compartido y el respaldo de los cuatro mods. Para una instalación independiente sigue estos pasos.

1. Cierra el juego, guarda una copia de tu partida y extrae el paquete **0.7.3+mando** fuera del juego. Para los controles del mando usa VISE 1.3.0 con Luau.
2. En Windows abre **Instalar.cmd**. Selecciona tu idioma y el motor que ejecutas. Si falta tu instalación, pulsa **+ Carpeta** y elige la raíz de VISE o su carpeta `scripts`.
3. Comprueba la ruta bajo la lista. Usa **Comprobar** para revisar el destino sin instalar. Pulsa **Instalar o actualizar el mod** y confirma la ruta. Repite el proceso para cada instalación que tenga su propia carpeta de scripts.
4. Entra en modo historia, espera unos **15 segundos** y abre **Propiedades** en el móvil. Si falta el icono, prueba **LT/L2 + cruceta arriba**. Vuelve a **Comprobar** para revisar el último `vise.log`.

El launcher usa Windows PowerShell 5.1 y WPF. Si no se abre, ejecuta `Instalar.cmd console` en la carpeta extraída. La consola permite elegir una ruta con **M**, comprobar con **1**, instalar con **2** y deshacer con **3**.

El instalador solo gestiona los ocho archivos de la tabla de instalación manual. Antes de cambiarlos hace una copia en `.Leonida-Properties` junto a `scripts`. Para volver al estado anterior o retirar una instalación nueva, usa **Deshacer**. Si has editado algún archivo, la restauración se detendrá para conservar tus cambios. Las partidas y los datos de `scripts/.data` quedan fuera de la copia.

### Cuando cambia el port

El launcher revisa las carpetas al abrirse, cada minuto mientras está abierto y al pulsar **Buscar de nuevo**. Busca en las ubicaciones conocidas de Windows, en `SUSPECT_HOME` y `VICTORY_SUSPECT_HOME`, en carpetas `versions` y `builds` de aplicaciones y en las rutas que añadas. Para un port portátil, añade la carpeta de la versión o una carpeta que contenga varias versiones. Si seleccionas el contenedor, elige después la fila del motor que tiene VISE.

Con **Consultar GitHub** activado, consulta al inicio, cada 30 minutos y al buscar de nuevo las publicaciones estables de [Suspect](https://github.com/DKSus17/Suspect/releases/latest), [VISE](https://github.com/letilav0/VISE/releases/latest) y [Leonida Properties](https://github.com/Viztay/Leonida-Properties/releases/latest). Compara los archivos publicados de Classic y Native por separado con el motor seleccionado. Para otros ports, selecciona su fila, escribe el repositorio público en formato `autor/repositorio` y pulsa **Guardar**. Para dejar de seguirlo, vacía el campo y guarda.

En otros ports se leen `build-info.json` o el nombre de la carpeta de versión y la etiqueta numérica de la última publicación. **—** indica que falta información, que la consulta falló o que GitHub limitó las peticiones. El launcher envía las consultas de versiones a GitHub sin incluir rutas locales. Guarda las preferencias en `%LOCALAPPDATA%\Leonida-Properties\launcher.json`. **Olvidar ruta** retira una ruta añadida de la configuración. Las rutas que el launcher descubre por sí mismo pueden seguir apareciendo.

**¿Tengo que descargar otro ZIP cada vez que cambia el port?** Si el nuevo motor conserva las funciones necesarias de VISE y Luau, puedes reutilizar este ZIP. Actualiza el port con su gestor, comprueba VISE, selecciona la nueva ruta y pulsa **Comprobar**. Si faltan archivos, instala el mod allí. El launcher no descarga ejecutables ni modifica el port en segundo plano. Si cambian las funciones de VISE, el móvil, el dinero o el guardado, puede hacer falta adaptar el mod.

**8/8** acredita que los archivos coinciden. El registro muestra la fecha de la última sesión y puede ser anterior a la actualización. Abre el modo historia y vuelve a comprobar. Un saldo leído al arrancar no demuestra que se haya realizado una compra.

### Suspect Classic y Native

[Suspect 3.2.2](https://github.com/DKSus17/Suspect/releases/tag/v3.2.2) distribuye **Classic 3.2.1** y **Native 3.2.2**. La versión **2.4.0** pertenece a la rama anterior de Suspect. El launcher distingue `victory-suspect.exe` de `suspect-classic.exe`. Abre el motor que quieras usar una vez, ciérralo e instala [VISE con Luau](https://github.com/letilav0/VISE/releases/latest) para ese motor.

| Motor | Dónde buscar `scripts` en la instalación predeterminada de Windows |
| --- | --- |
| Classic 3.2.1 | `%LOCALAPPDATA%\Suspect\versions\v3.2.1\scripts` |
| Native 3.2.2 | `%LOCALAPPDATA%\Suspect\native\scripts` o `%LOCALAPPDATA%\Suspect\native\native\scripts` |

**El launcher detecta las dos ubicaciones de Native.** Si tienes dos copias de VISE, busca la línea `luau directory watch active` del último `vise.log`. Selecciona esa carpeta con **+ Carpeta** para instalar o deshacer allí. Evita duplicar el mod. Los archivos Luau de Leonida Properties van en la carpeta de scripts que usa VISE. El directorio compartido `Suspect\mods` del launcher sirve para otros formatos.

**Si Native tarda en arrancar**, deja que termine la preparación gráfica. Puede continuar en el segundo inicio. Cuenta los 15 segundos desde que ya puedes mover al personaje. Si el personaje tiene el teléfono en la mano durante la animación inicial, espera a recuperar el control y vuelve a abrir el móvil antes de pulsar **LT/L2 + cruceta arriba**.

**Si VISE Manager no muestra Classic**, comprueba primero que abriste ese motor al menos una vez. Busca la carpeta con `suspect-classic.exe` y comprueba si VISE con Luau ya está instalado allí. Si lo está, usa **+ Carpeta** para elegir esa carpeta. Si falta, consulta la [guía de instalación de VISE](https://github.com/letilav0/VISE/blob/v1.2.2/docs/installer-cli.md) antes de continuar. Evita copiar las DLL de otro motor o de una versión anterior.

<details>
<summary>Instalación manual, Linux y otras rutas</summary>

Copia el **contenido** de `scripts` del ZIP en el directorio de scripts que usa VISE según `vise.log`. Combina las carpetas sin borrar otros mods. Evita `scripts/scripts` y otras copias activas de Rent Mod. Comparten nombres y datos de partida.

| Carpeta de destino | Archivos |
| --- | --- |
| `scripts/` | `rent_mod.luau` |
| `scripts/lib/` | `rent_phone.luau`, `rent_streets.luau`, `rent_gangs.luau`, `rent_locale.luau`, `rent_portfolio.luau` |
| `scripts/rent/` | `icon.png`, `lp03_font.png` |

En el repositorio, los ocho archivos están en la raíz y el instalador también reconoce esa distribución. Para actualizar, sustituye el conjunto completo. Para retirar una instalación manual, elimina solo esos ocho archivos y recupera las copias anteriores que correspondan.

En PowerShell puedes comprobar una ubicación sin escribir archivos.

```powershell
.\Instalar.ps1 -Action List
.\Instalar.ps1 -Action Updates
.\Instalar.ps1 -Action Check -Path 'D:\Mi port\scripts'
```

Para aplicar o deshacer, cambia `Check` por `Install` o `Restore`. En Linux con PowerShell 7 puedes usar `pwsh ./Instalar.ps1 -Action Check -Path /ruta/al/port`. Se reconoce la estructura Linux de VISE, pendiente de prueba en Linux.

</details>

## Primera compra

1. En modo historia espera 15 segundos. Mantén **LT en Xbox o L2 en PlayStation** y pulsa arriba en la cruceta para abrir Propiedades. Mantén el gatillo al navegar.
2. En **En venta**, cambia de filtro con A o Cruz y marca favoritos con Y o Triángulo. X o Cuadrado señala el destino si está lejos. Acércate a **25 m o menos**. La distancia se mide sobre el mapa.
3. En **Aquí**, elige el nombre exacto de la tienda con arriba o abajo. También puedes pulsar X o Cuadrado en una oferta cercana de **Mías** o **En venta** para ir a la pantalla de pago.
4. Sin soltar el gatillo, pulsa **A o Cruz** para alternar entre banco, efectivo e hipoteca. Comprueba el precio y el saldo. Para la hipoteca necesitas el 25 % de entrada en el banco. Se añade una comisión del 10 % al importe financiado, con redondeo hacia arriba.
5. Con el gatillo aún pulsado, pulsa **X o Cuadrado**, suelta solo ese botón y vuelve a pulsarlo antes de seis segundos. Verás la confirmación **Ya es tuya**. Usa B o Círculo para cancelar antes de la segunda pulsación.

Si cambias de local, idioma, precio o método de pago, vuelve a comprobar la oferta antes de confirmar. El precio puede variar hasta un 10 % según el día del juego. La app bloquea los pagos mientras espera la lectura de tu partida. Si indica un pago incierto, revisa el saldo y el guardado antes de volver a intentarlo.

## Tu cartera de negocios

En **Mías**, abre una ficha y mantén LT/L2 y pulsa A o Cruz para elegir la operación. La primera es **Vender**. Comprueba el nombre y el importe antes de confirmar dos veces.

| Operación | Efecto |
| --- | --- |
| Mejorar | Cada nivel añade un 20 % de la renta base. Los niveles 1, 2 y 3 cuestan respectivamente el 15 %, 20 % y 25 % del precio de compra. |
| Pedir préstamo | Con el local libre de deuda recibes el 25 % del precio de compra. Se añade una comisión única del 10 % del préstamo. |
| Liquidar deuda | Paga el saldo pendiente desde el banco. Si prefieres esperar, hasta la mitad de cada renta bruta amortiza la deuda automáticamente. |
| Vender | Recibes en el banco la mitad del precio de adquisición menos la deuda. Si la deuda supera ese importe, la venta se bloquea. Las mejoras no elevan el precio de venta. |

En **Balance** verás la deuda total, la renta neta diaria prevista y los últimos cinco cobros diarios, con el bruto y el neto. La recuperación de la inversión compara las rentas brutas acumuladas con el coste de compra, las comisiones y las mejoras. Los negocios ocupados dejan de generar renta y su gestión se pausa.

## Controles de mando (VISE 1.3.0)

El perfil es exclusivamente para mando. No lee teclas de teclado ni botones sueltos. Mantén **LT/L2** mientras navegas. Evita pulsar otros modificadores. Xbox y PlayStation se distinguen con la información que facilita VISE; en mandos genéricos se muestran ambas referencias.

| Acción | Xbox | PlayStation |
| --- | --- | --- |
| Abrir Propiedades | LT + cruceta arriba | L2 + cruceta arriba |
| Cambiar pestaña | LT + izquierda/derecha | L2 + izquierda/derecha |
| Elegir negocio | LT + arriba/abajo | L2 + arriba/abajo |
| Abrir ficha, GPS, confirmar | LT + X | L2 + Cuadrado |
| Confirmar compra u operación | Mantén LT y pulsa X dos veces | Mantén L2 y pulsa Cuadrado dos veces |
| Filtro, forma de pago u operación | LT + A | L2 + Cruz |
| Favorito | LT + Y | L2 + Triángulo |
| Cambiar idioma | LT + RS | L2 + R3 |
| Volver/cerrar | LT + B | L2 + Círculo |

En el móvil se puede abrir el icono manteniendo el gatillo LT/L2 o abrir directamente con LT/L2 + arriba. Sin móvil abierto, el atajo muestra la vista compacta. Soltar el gatillo cancela la confirmación pendiente; desconectar el mando o activar otro mod cierra la interfaz. Cada pulsación solo cuenta una vez.

Editor (fuera de la app): LT/L2 + LS/L3 abre/cierra; LT/L2 + X/Cuadrado marca o cambia tipo, +Y/Triángulo escanea, +B/Círculo dos veces elimina y +Vista/Crear dos veces deshace.

Con los controles predeterminados, Motorworks usa LB/L1 + izquierda, Police usa RB/R1 + derecha y Real Badges con Leonida Mando usa RT/R2 + abajo. Las siete pruebas del SDK de VISE 1.3.0 verifican arranque, entradas y respuestas de pago. El simulador de Luau cubre compras, cancelaciones, guardado, idiomas y catálogo. Sigue pendiente validar la compra en partida con un mando físico. VISE y el juego se instalan por separado.

## Compatibilidad

El mod utiliza [VISE con Luau](https://github.com/letilav0/VISE). El ZIP incluye el mod, el instalador y la documentación. El juego y VISE se instalan por separado. El nombre del port por sí solo no garantiza que funcionen el móvil, los pagos o el guardado.

La versión 0.7.3+mando se ha probado con VISE 1.3.0 fuera del juego. El simulador recorrió los 511 negocios con los tres métodos de pago y comprobó los saldos y la recarga. La compatibilidad en partida depende del port. La tabla recoge resultados históricos.

| Entorno | Qué se ha comprobado |
| --- | --- |
| Classic 3.2.1 y Native 3.2.2 con [VISE 1.2.5](https://github.com/letilav0/VISE/releases/tag/v1.2.5) | Recuperación de la propiedad v3 tras reiniciar. Una rutina de prueba confirmó el dibujo de la ficha en los seis idiomas en ambos motores. En Native se revisó en pantalla en inglés y polaco. En Classic se comprobó por registro durante una llamada del juego. |
| Classic 3.2.1 y Native 3.2.2 con VISE 1.2.2 | Instalación en Windows, lectura de partida v2, carga de 511 negocios, registro del icono y compra bancaria de prueba en ambos motores. |
| Classic 3.1.0 y Native 3.2.0 con VISE 1.2.2 | Prueba anterior con la 0.5.2 en modo historia. Se abrió la lista con F7, se cambió de cuenta y se compró un local temporal de 1 $ con BuckMe. Solo bajó el saldo bancario. |
| Suspect 2.x | Detección del ejecutable antiguo y prueba de carpeta 2.4.0. No se ha verificado el juego en 2.4.0. |
| VIctory Bogdy, VODKA y Tequila | Búsqueda en carpetas de versiones o configuración del launcher. Requieren VISE con Luau. |
| Otros ports y carpetas portátiles | Selección manual de la raíz de VISE o de `scripts`. También se comprueba `VISE-Hook` cuando contiene el entorno reconocido. |

**Prueba bancaria de la 0.7.0 con VISE 1.2.2.** En copias aisladas de ambos motores se sustituyó una entrada por un negocio temporal de 1 $ junto al personaje. Una rutina local llamó a la función de compra por banco. Se verificaron el cargo único en BuckMe, el efectivo sin cambios y la escritura de la propiedad en v3. El ZIP conserva los negocios originales y excluye la rutina de prueba. En Native se abrió la app desde su icono. En Classic se usó VISE con Luau sin el complemento opcional de teclado y ratón de VISE.

**Pruebas automatizadas.** Los 43 escenarios ejecutan el código Luau con funciones simuladas de VISE. Recorren el catálogo de 511 negocios y prueban compras por banco, cambios de idioma, mejoras y cinco cobros en cada idioma. También cubren la última cuota de una hipoteca, el cambio de mes, préstamos, pagos rechazados y carga de datos anteriores. La doble confirmación de la 0.7.0 se probó en simulación. Quedan por validar el mando físico, la financiación y los cobros en partida real. Una actualización del motor o de VISE puede cambiar los resultados.

**Real Badges 2.6.** El script opcional de nombres `VCRB_English.luau` se cargó junto con Propiedades 0.5.1 en Classic y Native. En ambos registró 477 de 477 nombres enviados al juego. Queda por comprobar cómo se ven los emblemas. Usa **Mayús+F7** para Real Badges y **LT/L2 + cruceta arriba** para Propiedades. El instalador conserva los archivos de Real Badges.

**Actualizar desde la versión anterior.** Se comprobó la actualización del ZIP anterior de seis archivos al de ocho y la restauración de los seis originales en un destino de prueba. Se mantuvieron intactos los archivos de otros mods y los datos de prueba de `scripts/.data`.

**Otros mods.** Evita ejecutar otra copia de Rent Mod o Leonida Properties. Comparten archivos y la misma entrada de guardado. El instalador detecta posibles duplicados en `scripts`. Prueba por separado los mods que cambien las cuentas, el móvil, el mapa o las teclas. La detección de archivos no garantiza la compatibilidad con todas las combinaciones.

**Pagos.** Cuando están disponibles las cuatro funciones de BuckMe, se usan sus transacciones bancarias. En versiones anteriores se utiliza el saldo bancario disponible mediante `_ADD_CASH`. El efectivo utiliza la cartera del personaje. Si el port no puede leer una cuenta, esa opción queda inactiva. Según la [guía de VISE](https://github.com/letilav0/VISE/blob/main/docs/luau-cookbook.md#money), en la compilación 1.0.2.1 la escritura bancaria antigua puede afectar a los cajeros hasta volver a cargar la partida.

**Antes de actualizar, haz una copia de la partida.** La 0.7.0 lee el formato v2 de Rent Mod y guarda en v3 para conservar precios, mejoras y deudas. Las propiedades antiguas mantienen su precio base. Si vuelves a una versión anterior, recupera también tu partida anterior. **Deshacer** solo restaura archivos del mod.

Los 511 negocios son el catálogo. La capacidad de cada partida depende del límite de [4096 bytes de la entrada de guardado](https://github.com/letilav0/VISE/blob/main/docs/luau-cookbook.md#data-in-the-players-saves). Si falta espacio se reduce primero el historial de cobros. El mod puede bloquear una compra para evitar la pérdida de datos. Sin la API de partida se usa una copia local de VISE compartida entre partidas de esa instalación.

**Bandas.** Las ocupaciones requieren `scripts/lib/npc_director.luau` de una distribución compatible de VISE. Un negocio ocupado sigue siendo tuyo, pero no genera renta. Si hay una ocupación guardada y falta el módulo, las compras, ventas y rentas se pausan hasta recuperarlo.

## Solución de problemas

- **No aparece la aplicación.** Si abriste el móvil antes de que terminara de cargar el mod, ciérralo y vuelve a abrirlo para actualizar los iconos. Comprueba la ruta con **Comprobar** y busca `Leonida Properties 0.7.0 loaded` y `LP050 banco=` en `vise.log`. Si se carga otra versión, revisa qué carpeta está activa. Cuando la pantalla del móvil falla y hay HUD, el mod intenta mostrar la vista compacta a los tres segundos.
- **El pago no está disponible.** Comprueba que estás dentro del radio y que la partida ha terminado de cargar. Si ves un aviso de pago parcial, revisa el saldo y el registro antes de volver a cargar una partida. El mod bloquea más operaciones tras detectar un importe parcial.
- **El GPS no dibuja ruta.** «Destino marcado» indica que el punto coincide con el negocio con un margen de 5 m. Si aparece «Pin creado», guarda el móvil en los 12 segundos siguientes para que lo intente de nuevo. El juego decide si dibuja la ruta.
- **Informar de un fallo.** Indica el port, la versión de VISE, el negocio, la tecla o botón y las líneas relevantes de `vise.log` que contengan `LP050`, `LP070` o `LP073`. Oculta nombres de usuario y rutas personales.

<details>
<summary>Reproducir las pruebas desde el repositorio</summary>

Desde la raíz, con Python 3.10 o posterior, la CLI de Luau y Windows PowerShell, ejecuta los comandos en este orden.

```powershell
python test_mod.py luau
python package.py
python -B test_installer.py
```

La primera prueba simula las funciones de VISE y ejecuta el código de la app. La segunda crea el ZIP junto a la carpeta del repositorio. La tercera instala ese ZIP en carpetas temporales y comprueba la restauración, los archivos ajenos y los errores de copia. Los archivos de prueba solo están en el repositorio.

</details>

Basado en Rent Mod de extralifemike. [Créditos y avisos](AVISOS.txt) · [Licencia del repositorio](LICENSE)
