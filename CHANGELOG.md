# Historial de cambios

## 0.7.3+mando

- Corrige la selección al moverse entre comercios contiguos. El segundo toque solo puede confirmar el mismo local, precio y forma de pago.
- Abre directamente las formas de pago desde una primera oferta cercana. Muestra los motivos de cancelación y redondea hacia arriba los metros para distinguir el límite de 25 m.
- Incluye los negocios financiables en el filtro de presupuesto. Conserva la doble confirmación, las protecciones de pago y el formato de guardado de 0.7.2.
- Lee el perfil opcional de Leonida Mando y cancela la compra al abrir el identificador de Real Badges. Sin perfil, conserva los controles predeterminados.
- Pruebas simuladas de compra y recarga para 511 locales por banco, efectivo e hipoteca. La prueba en el juego con dinero de una partida real queda pendiente.

## 0.7.2+mando — 2027-01-02 (candidata)

- Evita confirmar por pulsaciones mixtas de X/Cuadrado y otros botones; cancela al cambiar de tipo de mando, perder conexión, soltar LT/L2, cambiar de mod o perder la vista.
- Bloquea nuevas operaciones si la respuesta de BuckMe o ADD_CASH a una escritura no permite conocer con certeza si hubo cargo o abono. No hay reintento automático de un resultado ambiguo.
- Completa los rótulos de mando de la app en español, inglés, portugués, francés, italiano y polaco. El diagnóstico del instalador reconoce la nueva versión.
- Conserva formato de partida, ocho archivos de ejecución, 511 negocios y 27 talleres; no incluye datos del juego. Copia de seguridad antes de instalar.
- Pruebas: SDK VISE 1.3.0 (6), simulador Luau (48 escenarios), incluyendo dos pulsaciones deliberadas, desconexión/cambio de mando, otro mod, vista perdida, respuesta ambigua y saldos simulados. Falta prueba en modo historia y mando físico.

## 0.7.1+mando — base local

- Control exclusivo con LT/L2 y cruceta/botones, sin solaparse con las demás aplicaciones.
- Adaptación VISE 1.3.0; 511 negocios, financiación, seis idiomas y launcher de Windows.
