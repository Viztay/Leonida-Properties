# Leonida Properties

**0.5.0 · GTA VI en PC · Modo historia · Adaptación de Viztay**

[**Descargar la última versión**](https://github.com/Viztay/Leonida-Properties/releases/latest) · [Instalar](#instalación) · [Controles](#controles) · [Compatibilidad](#compatibilidad) · [Solución de problemas](#solución-de-problemas)

![Ilustración promocional de Leonida Properties 0.5.0. Un café al atardecer y la llave de tu próximo negocio.](Leonida-Properties-0.5.0.png)

**¿Te gastarías 180.000 $ en una cafetería?** En Capri, Volcano Coffee Co. paga 7.200 $ por día de juego. A los 15 cobros habrás recuperado el 60 % del precio. Con 10 más, el café se habrá pagado solo.

Elige entre **511 negocios**, marca la ruta desde el móvil y paga con **efectivo o banco**. En **Mías** puedes consultar las rentas, ver cuánto te falta para recuperar la inversión y vender por el 50 % del precio.

## Novedades de la 0.5.0

- **Dos saldos en la misma ficha.** Compara cuánto te quedaría al pagar con cada uno. Si te falta dinero, verás cuánto. El mod nunca suma las dos cuentas para completar el pago.
- **Confirmación con cuenta atrás.** El importe, el negocio y la forma de pago deben coincidir en las dos pulsaciones. Cambiar de método cancela la confirmación.
- **Progreso por negocio.** La ficha muestra el porcentaje recuperado y los cobros pendientes. Una vez amortizado, muestra el beneficio acumulado por rentas.
- **Instalador reversible.** Comprueba la carpeta de VISE, conserva los archivos anteriores y verifica los seis archivos del mod. Admite rutas personalizadas.
- **Vista compacta.** Si el port dispone de HUD pero carece de la interfaz del móvil, abre Propiedades con **F7**.

![Simulación del pago en efectivo de Volcano Coffee Co. y de su ficha tras 15 cobros](menu-0.5.0.svg)

*Simulación de la interfaz con datos de ejemplo. La ilustración de portada se ha creado con IA.*

## Instalación

1. Cierra el juego, guarda una copia de tu partida y descarga **Leonida-Properties-0.5.0.zip** desde [Releases](https://github.com/Viztay/Leonida-Properties/releases/latest). Extrae todo el ZIP **fuera del juego**. El ZIP de la 0.4.3 que figura en el historial es anterior.
2. En Windows, abre **Instalar.cmd**. Elige la versión del port que realmente ejecutas o **M** para buscar la carpeta de VISE. Puedes seleccionar su carpeta `scripts`.
3. Usa **1 · Comprobar** para revisar el destino sin escribir. Para aplicar los cambios, abre el instalador y elige **2 · Instalar o actualizar**. Repite el proceso para cada instalación que tenga su propia carpeta de scripts.
4. Entra en modo historia, espera unos **15 segundos** y abre **Propiedades** en el móvil. Si no ves el icono, prueba **F7** con el móvil abierto.

El instalador solo gestiona los seis archivos de la tabla. Antes de cambiarlos hace una copia en `.Leonida-Properties` junto a `scripts`. Para volver a la versión anterior o retirar una instalación nueva, usa **3 · Deshacer última instalación**. Si has editado algún archivo, la restauración se detendrá para conservar tus cambios. Las partidas y los datos de `scripts/.data` quedan fuera de la restauración.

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
.\Instalar.ps1 -Action Check -Path 'D:\Mi port\scripts'
```

Para aplicar o deshacer, cambia `Check` por `Install` o `Restore`. En Linux con PowerShell 7 puedes usar `pwsh ./Instalar.ps1 -Action Check -Path /ruta/al/port`. Se reconoce la estructura Linux de VISE, pendiente de prueba en Linux.

</details>

## Primera compra

1. En **En venta**, elige una de las 40 ofertas más cercanas y marca el destino. También puedes abrir la ficha de una oferta en **Mías** si todavía no has comprado nada.
2. Acércate a **25 m o menos** y entra en **Aquí**. Si hay varios negocios, selecciona el correcto.
3. El banco aparece seleccionado al iniciar el mod. Pulsa **P** en teclado, **A** en Xbox o **Cruz** en PlayStation para alternar entre banco y efectivo. Comprueba el saldo restante.
4. Pulsa **Enter**, **X de Xbox** o **Cuadrado de PlayStation** y vuelve a pulsar antes de **6 segundos**. La compra se valida con el saldo actual.
5. Cada cambio de día, los negocios activos ingresan su renta en el **banco**, incluso si pagaste en efectivo. Las ventas también se abonan en el banco.

## Controles

| Acción | Teclado | Xbox | PlayStation |
| --- | --- | --- | --- |
| Cambiar pestaña | ← / → | Cruceta izquierda / derecha | Cruceta izquierda / derecha |
| Elegir negocio | ↑ / ↓ | Cruceta arriba / abajo | Cruceta arriba / abajo |
| Abrir ficha en Mías | Enter | A o X | Cruz o Cuadrado |
| Marcar una oferta | X o Enter | A o X | Cruz o Cuadrado |
| Cambiar pago en Aquí, junto al negocio | **P** | **A** | **Cruz** |
| Comprar en Aquí o vender desde Mías | Enter ×2 | X ×2 | Cuadrado ×2 |
| Volver o salir | Retroceso | B | Círculo |

**X del teclado** solo marca destinos. Con el móvil abierto, **F7** abre la app o alterna la vista compacta si hay HUD. Si el port carece de la API del móvil, **F7** abre y cierra directamente la vista compacta.

## Compatibilidad

El mod utiliza [VISE con Luau](https://github.com/letilav0/VISE). El ZIP incluye el mod, el instalador y la documentación. El juego y VISE se instalan por separado. El nombre del port por sí solo no garantiza que funcionen el móvil, los pagos o el guardado.

| Entorno | Qué se ha comprobado |
| --- | --- |
| Suspect 2.0.1, 2.1.0, 2.2.1 y 2.3.0 con VISE 0.9.5 | Detección local de los archivos de VISE y Luau en Windows. |
| Suspect Classic 3.0.0 y Native | Se reconocen sus ubicaciones locales. En las copias revisadas faltaba VISE con Luau. |
| VIctory Bogdy, VODKA y Tequila | Búsqueda en carpetas de versiones o configuración del launcher. Requieren una instalación válida de VISE. |
| Otros ports y carpetas portátiles | Selección manual de la raíz de VISE o de `scripts`. También se comprueba `VISE-Hook` cuando contiene el entorno reconocido. |

La 0.5.0 se ha probado **en simulación**. Falta validar en partida real cada combinación de port, versión de VISE y mando. Para preparar el entorno, consulta [VISE Manager](https://github.com/letilav0/VISE/tree/main/tools/vise-manager) y la [guía del instalador de VISE](https://github.com/letilav0/VISE/blob/main/docs/installer-cli.md).

**Pagos.** Cuando están disponibles las cuatro funciones de BuckMe, se usan sus transacciones bancarias. En versiones anteriores se utiliza el saldo bancario disponible mediante `_ADD_CASH`. El efectivo utiliza la cartera del personaje. Si el port no puede leer una cuenta, esa opción queda inactiva. Según la [guía de VISE](https://github.com/letilav0/VISE/blob/main/docs/luau-cookbook.md#money), en la compilación 1.0.2.1 la escritura bancaria antigua puede afectar a los cajeros hasta volver a cargar la partida.

**Partidas.** Se conserva el formato de guardado de Rent Mod. Los 511 negocios son el catálogo. La capacidad de cada partida depende de la longitud de los datos. El mod comprueba antes de comprar si la propiedad y un cobro más cabrían en los [4096 bytes de la entrada de guardado](https://github.com/letilav0/VISE/blob/main/docs/luau-cookbook.md#data-in-the-players-saves). Si falta la API de partida, usa la copia local de VISE, compartida entre partidas de esa instalación. Si aparece un aviso de espacio, guarda una copia y revisa la carga antes de seguir comprando.

**Bandas.** Las ocupaciones requieren `scripts/lib/npc_director.luau` de una distribución compatible de VISE. Un negocio ocupado sigue siendo tuyo, pero no genera renta. Si hay una ocupación guardada y falta el módulo, las compras, ventas y rentas se pausan hasta recuperarlo.

## Solución de problemas

- **No aparece la aplicación.** Comprueba la ruta con la opción 1 y busca `Leonida Properties 0.5.0 loaded` y `LP050 banco=` en `vise.log`. Si se carga otra versión, revisa qué carpeta está activa. Cuando la pantalla del móvil falla y hay HUD, el mod intenta mostrar la vista compacta a los tres segundos.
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

[Procedencia y avisos](AVISOS.txt) · [Licencia del repositorio](LICENSE) · [Base de Rent Mod por extralifemike](https://github.com/extralifemike/gta6-rent-mod)
