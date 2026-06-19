
<br>
==================  DATA AUDIT:  ================== 

<br>
<br>

En esta sección encontraremos los diferentes audits de la data.  En este caso se completaron con SQL ya que se crearon unas tablas usando los CSV en BigQuery.

<br>
<br>

=====  Completitud:

<br>

¿Qué porcentaje de transacciones no tiene customer_id ? ¿Es consistente con loyalty_card = FALSE ?  

¿QUÉ SE HIZO? 

Se sacó un porcentaje de la cantidad de datos en blanco.  Se hace un conteo total de los datos con count(*), se hace un conteo de los missing cust usando un case y se hace una división de ambos para sacar el porcentaje.  \
\
RECOMENDACIÓN:  Continuar usando la data y alertar ya que la falta de clientes para las transacciones es del 59.8 %, una cantidad muy alta (aunque podría ser por no usar tarjeta de lealtad).  Se podría incentivar a hacer una campaña para la tarjeta de lealtad.

<br>

SELECT    \
	COUNT(*) as total  &emsp;-- CONTEO TOTAL DE LOS DATOS COMPLETOS    \
	, SUM( CASE WHEN Customer_id IS NULL AND loyalty_card is false THEN 1 ELSE 0 END ) as missing_cust  &emsp;-- CONTEO TOTAL DE LOS CLIENTES SIN CUST NUMBER NI LOYALTY CARD    \
	, ROUND( SUM( CASE WHEN Customer_id IS NULL AND loyalty_card is false THEN 1 ELSE 0 END ) / COUNT(*), 3) * 100 as per_missing_cust  &emsp;-- PORCENTAJE TOTAL DE MISSING CUST   \
FROM wmt-k1-cons-data-users.k1_adhoc_tables.techtest_transactions    

<br>
<br>

=====  Consistencia:

<br>

¿El total_amount en transactions coincide con la suma de unit_price × quantity en transaction_items ?


¿QUÉ SE HIZO? 

Se unieron ambos datasets (transactions y transaction_items) por medio de un left join y se compararon los total amounts vs la multiplicación de quantity por unit price de la tabla de transactions.   \
Se descubrió que sólo había una transacción sin coincidir (TX_00003154). 
\
RECOMENDACIÓN:  Se recomiendo proseguir e ignorar la transacción que no coincide ya que sólo impacta menos del 0.001 % de la totalidad del dataset.

<br>

SELECT  \
	  t.transaction_id  \
	, ti.transaction_id  \
	, AVG(t.total_amount) as total_amount  \
	, SUM(ti.quantity) as quantity  \
	, SUM(ti.unit_price) as unit_price  \
	, ROUND( SUM(ti.quantity * ti.unit_price), 2) as total_price  \
	, AVG(t.total_amount) = ROUND( SUM(ti.quantity * ti.unit_price), 2) as matching  \
	, COUNT(*) as total_rows  \
	, CASE WHEN (AVG(t.total_amount) = ROUND( SUM(ti.quantity * ti.unit_price), 2)) is false then 1 else 0 END  as not_matching  \
FROM wmt-k1-cons-data-users.k1_adhoc_tables.techtest_transactions as t  \
LEFT JOIN wmt-k1-cons-data-users.k1_adhoc_tables.techtest_transactions_items as ti  \
 ON t.transaction_id  = ti.transaction_id  \
GROUP BY 1, 2


SELECT   \
	 COUNT(*) as total_rows  \
	, CASE WHEN (AVG(t.total_amount) = ROUND( SUM(ti.quantity * ti.unit_price), 2)) is false then 1 else 0 END  as not_matching  \
FROM wmt-k1-cons-data-users.k1_adhoc_tables.techtest_transactions as t  \
LEFT JOIN wmt-k1-cons-data-users.k1_adhoc_tables.techtest_transactions_items as ti  \
 ON t.transaction_id  = ti.transaction_id

<br>
<br>

=====  Unicidad:

<br>

¿Existen transaction_id duplicados?


¿QUÉ SE HIZO? 

Se revisan ambas tablas de transactions y transactions_item para revisar duplicados.  La tabla transactions no tiene ninguna transacción duplicada, aunque la tabla de transactions_id sí tiene transacciones duplicadas.   \
Esto es lógico ya que en la tabla de transactions_items tenemos desgloce por item y pueden haber varios items por cada transacción . 
\
RECOMENDACIÓN:  Se recomiendo proseguir usando el dataset e ignorar las transacciones duplicadas en la tabla de transaction_items.

<br>

SELECT  \
	 transaction_id  \
	 , COUNT(*) as duplicate_transaction_id  \
FROM wmt-k1-cons-data-users.k1_adhoc_tables.techtest_transactions as t  \
GROUP BY transaction_id  \
HAVING COUNT(*) > 1


SELECT   \
	 transaction_id  \
	 , COUNT(*) as duplicate_transaction_id  \
FROM wmt-k1-cons-data-users.k1_adhoc_tables.techtest_transactions_items as t  \
GROUP BY transaction_id  \
HAVING COUNT(*) > 1

<br>
<br>

=====  Validez:

<br>

¿Hay total_amount negativos o cero? ¿Hay unit_price = 0 con was_on_promo = FALSE ?



¿QUÉ SE HIZO? 

Se revisa tablas de transactions para encontrar el total_amount y se encuentran tres transacciones con total_amount en 0.   \
Se revisa la tabla de transactions_items y se encuentran 231 items con unit_price = 0 y was_on_promo = false, esto fue para el item "ITEM_089" en todos los casos . 
\
RECOMENDACIÓN:  Se recomiendo ignorar las tres transacciones encontradas con el total_amount = 0 en la tabla de transactions y se recomienda ignorar los 231 items ya que equivalen a menos del 0.001% de impacto en los datos.  De igual manera se recomienda escalar el item ITEM_089 que está influyendo en estos resultados.

<br>

SELECT * FROM wmt-k1-cons-data-users.k1_adhoc_tables.techtest_transactions \
WHERE total_amount <= 0


SELECT * FROM wmt-k1-cons-data-users.k1_adhoc_tables.techtest_transactions_items \
WHERE unit_price <= 0 and was_on_promo is false

<br>
<br>

=====  Integridad referencial:

<br>

¿Hay store_id en transactions que no existan en stores ? ¿ vendor_id en products que no existan en vendors ?




¿QUÉ SE HIZO? 

Se hace un full outer join entre la tabla de transactions y la tabla de stores para verificar si hay alguna tienda que esté fuera de alguna de las tablas pero presente en las otras.  No existe ninguna tienda que no esté presente en ambas   \
Se hace un full outer join entre las tablas de products y las tablas de vendors para verificar si existen vendors que estén presentes en una tabla y no en la otra.  Se detecta al vendor VND_031 que exste en la tabla de productos pero no de vendors. 
\
RECOMENDACIÓN:  Se recomienda verificar el vendor que no existe en la tabla de catálogo de vendors, aunque sólo influya en un 0.03 % del total de los vendors. 

<br>

SELECT \
	  t.store_id \
	, str.store_id \
FROM wmt-k1-cons-data-users.k1_adhoc_tables.techtest_transactions as t \
FULL OUTER JOIN wmt-k1-cons-data-users.k1_adhoc_tables.techtest_stores as str \
 ON t.store_id  = str.store_id \
GROUP BY 1, 2


SELECT 
	  prod.vendor_id
	, vn.vendor_id
FROM wmt-k1-cons-data-users.k1_adhoc_tables.techtest_products as prod
FULL OUTER JOIN wmt-k1-cons-data-users.k1_adhoc_tables.techtest_vendors as vn
 ON prod.vendor_id  = vn.vendor_id
WHERE vn.vendor_id is null
GROUP BY 1, 2

<br>
<br>