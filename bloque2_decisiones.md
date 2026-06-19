
<br>
==================  A.  DECISIONES DEL MODELO DIMENSIONAL:  ================== 

<br>

=====  Decisión 1:

<br>

Se decide conectar la tabla de dimensiones de tiendas y de promociones de tiendas directamente a la tabla de fact transactions solamente ya que la de transactions items no tiene Store_ID.  Se decide que la tabla de dimensiones de store promotions será conectada a la de transacciones por un many-to-many both directions ya que ninguna tiene unique ids para las store id.

<br>

=====  Decisión 2:

<br>

La tabla de vendors se conecta directamente a los productos por el item_id y los productos se conectan a la tabla de fact transactions items para poder incluir la información de los vendors junto con los productos.


<br>

=====  Decisión 3:

<br>

Se decide crear una nueva tabla dimensional de fechas para no tener que basar todo el modelo en la fecha de la taba de transactions y poder incluir cualquier modificación de fecha o alguna extracción diferente necesaria y que no impacte el rendimiento del modelo.


<br>
<br>
<br>


==================  B.  DISEÑO DEL PIPELINE ETL/ELT:  ================== 

<br>

=====  ¿Cómo manejarías que las tiendas reportan ventas con hasta 2 horas de retraso?

<br>

Tomaría en cuenta que no se podría cerrar el horario o el día sin volver a procesar las ventas de las últimas 3 o 4 horas.  Se tendría que definir un cierre para varias horas después del cierre de tienda o incluso el siguiente día y así asegurarse que no se pierde ninguna transacción por los retrasos.

<br>

=====  ¿Cómo detectarías automáticamente que una tienda dejó de enviar datos?

<br>

Se tendría que crear un query automático para saber la última fecha de ingesta de datos de cada tienda, se podría incluso incluir una alerta respecto a un periodo de treshold (por ejemplo data de ayer no present o la última fecha de ventas es de hace dos días).


<br>

=====  ¿Cómo harías cargas incrementales sin duplicar transacciones?

<br>

En este modelo, se delimitaría el transaction id cómo unique key y actualizar la tabla con los datos de retraso, de esa manera no se hace un append y se incluirían sólo las líneas de transaction id no existente en la data anterior.


<br>

=====  ¿Con qué frecuencia correría el pipeline si el dashboard necesita refresh diario?

<br>

Se podrían tener actualizaciones con retraso (por el retraso de dos horas por tienda), por ejemplo una vez al medio día, otra al final del día, una actualización unas cuantas horas después del cierre de la tienda y todavía incluiría una actualización en las primeras horas del siguiente día para asegurarse de que no se han perdido datos en ninguna de las actualizaciones.


<br>
<br>
<br>



==================  C.  GOBERNANZA:  ================== 

<br>

=====  ¿Cómo protegerías customer_id para cumplir con políticas de privacidad?

<br>

Primero creo que no se deberían presentar customer ids en análisis o tablas de las cuales no sean necesarios.  Se podrían hacer vistas de una tabla para no incluir le Customer ID.  También se podría restringir el acceso a la columna de customer id por privacidad.

<br>

=====  ¿Quién debería ser el data owner de la tabla de transacciones?

<br>

Tendría que ser el departamento de negocio responsable de estos datos, las personas de finanzas o comercial los que serían los responsables de la data de transacciones.


<br>

=====  Si dos reportes muestran GMV diferente para la misma tienda y el mismo día — ¿cuál sería tu proceso para
resolverlo?

<br>

Validar si los reportes realmente están comparando la misma tienda, el mismo día y las mismas transacciones.  Se validarían los insumos de los datos para asegurarse que ambos son correctos y validados.  Identificar de qué pipeline ingresa y si existen devoluciones o atrasos de la actualización. Luego comparar a nivel transaccional e incluso por item.


