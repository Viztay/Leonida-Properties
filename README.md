# Leonida Properties

**0.5.2 · Instalador R2 · PC · Modo historia · Adaptación de Viztay**

[**Descargar el ZIP 0.5.2**](https://github.com/Viztay/Leonida-Properties/releases/download/0.5.2/Leonida-Properties-0.5.2.zip) · [Instalar](#instalación) · [Controles](#controles) · [Compatibilidad](#compatibilidad) · [Solución de problemas](#solución-de-problemas)

![Ilustración promocional de Leonida Properties 0.5.0. Un café al atardecer y la llave de tu próximo negocio.](Leonida-Properties-0.5.0.png)

**¿Te gastarías 180.000 $ en una cafetería?** En Capri, Volcano Coffee Co. paga 7.200 $ por día de juego. A los 15 cobros habrás recuperado el 60 % del precio. Con 10 más, el café se habrá pagado solo.

Elige entre **511 negocios**, marca la ruta desde el móvil y paga con **efectivo o banco**. En **Mías** puedes consultar las rentas, ver cuánto te falta para recuperar la inversión y vender por el 50 % del precio.

## Novedades de la 0.5.2

- **Pulsa la letra O para alternar entre banco y efectivo.** En Native 3.2.0, la tecla anterior también abría la pausa. El móvil y la vista compacta muestran el nuevo control. En mando se mantienen **A** y **Cruz**.
- La ficha de compra distingue «1 día» de «2 días» al mostrar el plazo de amortización.

## Instalador R2 y accesos rápidos

- El instalador distingue **Classic y Native**, muestra la versión local del motor y reconoce el mod instalado. Pulsa **A** para consultar actualizaciones o **R** para volver a buscar carpetas.
- La opción **1** revisa los archivos y consulta el último registro de VISE para saber si el mod arrancó, si registró el icono y qué cuentas pudo leer al iniciar.
- **F7** queda para Propiedades. El mod ignora **Mayús+F7**, que usa Real Badges 2.6, y **Ctrl+F7**.
- La lista ajusta el número de filas para evitar que se corte el texto del móvil. La app reserva margen para otros elementos de pantalla y puede pasar a la vista compacta si la ficha es demasiado larga.
- Si BuckMe devuelve un error al consultar la cuenta, el pago bancario queda desactivado. Puedes elegir **efectivo** si la cartera está disponible. Las ventas y rentas requieren banco.

## Tu cartera de negocios

- **Dos saldos en la misma ficha.** Compara cuánto te quedaría al pagar con cada uno. Si te falta dinero, verás cuánto. El mod nunca suma las dos cuentas para completar el pago.
- **Confirmación con cuenta atrás.** El importe, el negocio y la forma de pago deben coincidir en las dos pulsaciones. Cambiar de método cancela la confirmación.
- **Progreso por negocio.** La ficha muestra el porcentaje recuperado y los cobros pendientes. Una vez amortizado, muestra el beneficio acumulado por rentas.
- **Instalador reversible.** Comprueba la carpeta de VISE, conserva los archivos anteriores y verifica los seis archivos del mod. Admite rutas personalizadas.
- **Vista compacta.** Si el port dispone de HUD pero carece de la interfaz del móvil, abre Propiedades con **F7**.

![Simulación del pago en efectivo de Volcano Coffee Co. y de su ficha tras 15 cobros](menu-0.5.0.svg)

*Simulación de la interfaz con datos de ejemplo. La ilustración de portada se ha creado con IA.*

## Instalación

1. Cierra el juego, guarda una copia de tu partida y descarga **Leonida-Properties-0.5.2.zip** desde [Releases](https://github.com/Viztay/Leonida-Properties/releases/latest). Extrae todo el ZIP **fuera del juego**.
2. En Windows, abre **Instalar.cmd**. Elige la versión del port que realmente ejecutas o **M** para buscar la carpeta de VISE. Puedes seleccionar su carpeta `scripts`.
3. Usa **1 · Comprobar** para revisar el destino sin escribir. Para aplicar los cambios, abre el instalador y elige **2 · Instalar o actualizar**. Repite el proceso para cada instalación que tenga su propia carpeta de scripts.
4. Entra en modo historia, espera unos **15 segundos** y abre **Propiedades** en el móvil. Si no ves el icono, prueba **F7** con el móvil abierto.

El instalador solo gestiona los seis archivos de la tabla. Antes de cambiarlos hace una copia en `.Leonida-Properties` junto a `scripts`. Para volver a la versión anterior o retirar una instalación nueva, usa **3 · Deshacer última instalación**. Si has editado algún archivo, la restauración se detendrá para conservar tus cambios. Las partidas y los datos de `scripts/.data` quedan fuera de la restauración.

### Suspect 3.2.0

[Suspect 3.2.0](https://github.com/DKSus17/Suspect/releases/tag/v3.2.0) actualiza el launcher y **Native a 3.2.0**. **Classic sigue en 3.1.0**. Abre una vez el motor que quieras usar, ciérralo e instala [VISE con Luau](https://github.com/letilav0/VISE/releases/tag/v1.2.2) para ese motor. Repite la instalación de VISE y del mod si alternas entre los dos.

| Motor | Dónde buscar `scripts` en la instalación predeterminada de Windows |
| --- | --- |
| Classic 3.1.0 | `%LOCALAPPDATA%\Suspect\versions\v3.1.0\scripts` |
| Native 3.2.0 | `%LOCALAPPDATA%\Suspect\native\scripts` o `%LOCALAPPDATA%\Suspect\native\native\scripts` |

**El instalador R2 detecta las dos ubicaciones de Native.** Si tienes dos copias de VISE, busca la línea `luau directory watch active` del último `vise.log`. Selecciona esa carpeta con **M** para instalar o deshacer allí. Evita duplicar el mod. Los archivos Luau de Leonida Properties van en la carpeta de scripts que usa VISE. El directorio compartido `Suspect\mods` del launcher sirve para otros formatos.

**Si Native tarda en arrancar**, deja que termine la preparación gráfica. Puede continuar en el segundo inicio. Cuenta los 15 segundos desde que ya puedes mover al personaje. Si el personaje tiene el teléfono en la mano durante la animación inicial, espera a recuperar el control y vuelve a abrir el móvil antes de pulsar **F7**.

**Si VISE Manager no muestra Classic**, comprueba primero que abriste ese motor al menos una vez. Busca la carpeta con `suspect-classic.exe` y comprueba si VISE con Luau ya está instalado allí. Si lo está, usa **M** para elegir esa carpeta. Si falta, consulta la [guía de instalación de VISE](https://github.com/letilav0/VISE/blob/v1.2.2/docs/installer-cli.md) antes de continuar. Evita copiar las DLL de otro motor o de una versión anterior.

### Cuando cambia el port

Cada inicio del instalador vuelve a buscar carpetas locales. **A** consulta las últimas publicaciones de Suspect, VISE y Leonida Properties en GitHub. Compara los archivos publicados de Classic y Native por separado con la versión local más reciente de cada uno. Solo consulta metadatos públicos. No envía rutas ni descarga ejecutables. La instalación local funciona sin conexión.

Después de actualizar el port, pulsa **R**, selecciona el motor que vas a jugar y usa **1**. Si falta VISE o Luau, resuelve ese requisito en el motor nuevo. Si vienes de la 0.5.0, pulsa **2** para actualizar los scripts. **6 de 6** confirma los archivos. Para verificar la carga, entra en modo historia y vuelve a usar **1**. El registro incluye la fecha y puede corresponder a una ejecución anterior.

<details>
<summary>Instalación manual, Linux y otras rutas</summary>

Copia el **contenido** de `scripts` del ZIP en el directorio de scripts que usa VISE según `vise.log`. Combina las carpetas sin borrar otros mods. Evita `scripts/scripts` y otras copias activas de Rent Mod. Comparten nombres y datos de partida.

| Carpeta de destino | Archivos |
| --- | --- |
| `scripts/` | `rent_mod.luau` |
| `scripts/lib/` | `rent_phone.luau`, `rent_streets.luau`, `rent_gangs.luau` |
| `scripts/rent/` | `icon.png`, `lp03_font.png` |

En el repositorio, los seis archivos están en la raíz y el instalador también reconoce esa distribución. Para actualizar, sustituye el conjunto completo. Para retirar una instalación manual, elimina solo esos seis archivos y recupera las copias anteriores que correspondan.

En PowerShell puedes comprobar una ubicación sin escribir archivos.

```powershell
.\Instalar.ps1 -Action List
.\Instalar.ps1 -Action Updates
.\Instalar.ps1 -Action Check -Path 'D:\Mi port\scripts'
```

Para aplicar o deshacer, cambia `Check` por `Install` o `Restore`. En Linux con PowerShell 7 puedes usar `pwsh ./Instalar.ps1 -Action Check -Path /ruta/al/port`. Se reconoce la estructura Linux de VISE, pendiente de prueba en Linux.

</details>

## Primera compra

1. En **En venta**, elige una de las 40 ofertas más cercanas y marca el destino. También puedes abrir la ficha de una oferta en **Mías** si todavía no has comprado nada.
2. Acércate a **25 m o menos** y entra en **Aquí**. Si hay varios negocios, selecciona el correcto.
3. El banco aparece seleccionado al iniciar el mod. Pulsa la letra **O** en teclado, **A** en Xbox o **Cruz** en PlayStation para alternar entre banco y efectivo. Comprueba el saldo restante.
4. Pulsa **Enter**, **X de Xbox** o **Cuadrado de PlayStation** y vuelve a pulsar antes de **6 segundos**. La compra se valida con el saldo actual.
5. Cada cambio de día, los negocios activos ingresan su renta en el **banco**, incluso si pagaste en efectivo. Las ventas también se abonan en el banco.

## Controles

| Acción | Teclado | Xbox | PlayStation |
| --- | --- | --- | --- |
| Cambiar pestaña | ← / → | Cruceta izquierda / derecha | Cruceta izquierda / derecha |
| Elegir negocio | ↑ / ↓ | Cruceta arriba / abajo | Cruceta arriba / abajo |
| Abrir ficha en Mías | Enter | A o X | Cruz o Cuadrado |
| Marcar una oferta | X o Enter | A o X | Cruz o Cuadrado |
| Cambiar pago en Aquí, junto al negocio | **O** | **A** | **Cruz** |
| Comprar en Aquí o vender desde Mías | Enter ×2 | X ×2 | Cuadrado ×2 |
| Volver o salir | Retroceso | B | Círculo |

**X del teclado** solo marca destinos. Con el móvil abierto, **F7** abre la app o alterna la vista compacta si hay HUD. Si el port carece de la API del móvil, **F7** abre y cierra directamente la vista compacta.

## Compatibilidad

El mod utiliza [VISE con Luau](https://github.com/letilav0/VISE). El ZIP incluye el mod, el instalador y la documentación. El juego y VISE se instalan por separado. El nombre del port por sí solo no garantiza que funcionen el móvil, los pagos o el guardado.

| Entorno | Qué se ha comprobado |
| --- | --- |
| Suspect 2.0.1, 2.1.0, 2.2.1 y 2.3.0 con VISE 0.9.5 | Detección local de los archivos de VISE y Luau en Windows. |
| Suspect Classic 3.1.0 con VISE 1.2.2 | Se cargaron los 511 negocios y se leyó la partida. Se comprobó la lista en el móvil con F7, el cambio de cuenta con **O** y la compra con banco desde **Aquí**. |
| Suspect Native 3.2.0 con VISE 1.2.2 | Se cargaron los 511 negocios y se leyó la partida. Se comprobó la lista en el móvil con F7, el cambio de cuenta con **O** y la compra con banco desde **Aquí**. |
| VIctory Bogdy, VODKA y Tequila | Búsqueda en carpetas de versiones o configuración del launcher. Requieren una instalación válida de VISE. |
| Otros ports y carpetas portátiles | Selección manual de la raíz de VISE o de `scripts`. También se comprueba `VISE-Hook` cuando contiene el entorno reconocido. |

**Cómo se comprobó el pago en partida.** En cada motor se usó una copia aislada de una partida con BuckMe activo. Para poder comprar junto al personaje se sustituyó una entrada del catálogo por un local temporal de 1 $. Se mantuvieron el código de compra y la interfaz de la 0.5.2. En **Aquí**, se usó la letra **O** para pasar a **Efectivo** y volver a **Banco**. Tras dos pulsaciones de **Enter**, el banco descontó 1 $, el efectivo quedó intacto y el móvil mostró **Ya es tuya**. El registro de VISE confirmó la compra. El ZIP conserva los precios y las ubicaciones originales.

**Alcance de las pruebas.** El débito en efectivo y su devolución se comprobaron por separado en la 0.5.1 con la misma función de compra y un local temporal. En una partida sin BuckMe, el banco apareció como no disponible. Las **23 pruebas simuladas** incluyen pagos rechazados, rentas y ventas. Queda por verificar el mando físico, el cobro de rentas, las ventas y la persistencia tras reiniciar en ambos motores. Una actualización del port o de VISE puede cambiar estos resultados.

**Real Badges 2.6.** El script opcional de nombres `VCRB_English.luau` se cargó junto con Propiedades 0.5.1 en Classic y Native. En ambos registró 477 de 477 nombres enviados al juego. Queda por comprobar cómo se ven los emblemas. El instalador de Propiedades conserva los archivos de Real Badges.

**Otros mods.** Evita ejecutar otra copia de Rent Mod o Leonida Properties. Comparten archivos y la misma entrada de guardado. El instalador detecta posibles duplicados en `scripts`. Prueba por separado los mods que cambien las cuentas, el móvil, el mapa o las teclas. La detección de archivos no garantiza la compatibilidad con todas las combinaciones.

**Pagos.** Cuando están disponibles las cuatro funciones de BuckMe, se usan sus transacciones bancarias. En versiones anteriores se utiliza el saldo bancario disponible mediante `_ADD_CASH`. El efectivo utiliza la cartera del personaje. Si el port no puede leer una cuenta, esa opción queda inactiva. Según la [guía de VISE](https://github.com/letilav0/VISE/blob/main/docs/luau-cookbook.md#money), en la compilación 1.0.2.1 la escritura bancaria antigua puede afectar a los cajeros hasta volver a cargar la partida.

**Partidas.** Se conserva el formato de guardado de Rent Mod. Los 511 negocios son el catálogo. La capacidad de cada partida depende de la longitud de los datos. El mod comprueba antes de comprar si la propiedad y un cobro más cabrían en los [4096 bytes de la entrada de guardado](https://github.com/letilav0/VISE/blob/main/docs/luau-cookbook.md#data-in-the-players-saves). Si falta la API de partida, usa la copia local de VISE, compartida entre partidas de esa instalación. Si aparece un aviso de espacio, guarda una copia y revisa la carga antes de seguir comprando.

**Bandas.** Las ocupaciones requieren `scripts/lib/npc_director.luau` de una distribución compatible de VISE. Un negocio ocupado sigue siendo tuyo, pero no genera renta. Si hay una ocupación guardada y falta el módulo, las compras, ventas y rentas se pausan hasta recuperarlo.

## Solución de problemas

- **No aparece la aplicación.** Comprueba la ruta con la opción 1 y busca `Leonida Properties 0.5.2 loaded` y `LP050 banco=` en `vise.log`. Si se carga otra versión, revisa qué carpeta está activa. Cuando la pantalla del móvil falla y hay HUD, el mod intenta mostrar la vista compacta a los tres segundos.
- **El pago no está disponible.** Comprueba que estás dentro del radio y que la partida ha terminado de cargar. Si ves un aviso de pago parcial, revisa el saldo y el registro antes de volver a cargar una partida. El mod bloquea más operaciones tras detectar un importe parcial.
- **El GPS no dibuja ruta.** «Destino marcado» indica que el punto coincide con el negocio con un margen de 5 m. Si aparece «Pin creado», guarda el móvil en los 12 segundos siguientes para que lo intente de nuevo. El juego decide si dibuja la ruta.
- **Informar de un fallo.** Indica el port, la versión de VISE, el negocio, la tecla o botón y las líneas relevantes de `vise.log` que contengan `LP050`. Oculta nombres de usuario y rutas personales.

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
