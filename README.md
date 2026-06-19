
<br>
==================  USO DE LA IA:  ================== 

<br>
<br>
=====  QUERY 2, BLOQUE SQL:

<br>

Tuve que usar la IA para la Query 2 del bloque de SQL, específicamente respecto a los percentiles.  Se le preguntó a la IA si existía alguna función construida en Big Query para los percentiles, ya que lo desconocía. 

<br>

¿QUÉ SE LE PREGUNTO? 

CONTEXT:  I AM WORKING ON AN SQL QUERY WHERE I NEED TO PULL THE LOWEST 25 PERCENTILE OF A CALCULATION AND MARK IT AS LOW PERFORMANCE. 

WHAT I NEED:  IS THERE ANY BUILT IN FUNCTION IN BIG QUERY THAT CAN PULL THE PERCENTILE CALCULATION? 

<br>

¿QUÉ RESPONDIÓ? 

Yes — BigQuery has built-in percentile functions you can use to get the 25th percentile and flag “low performance” rows. 

✅ Main Options

1. PERCENTILE_CONT (exact percentile)

This is the most common and precise way:


SELECT \
  metric, \
  PERCENTILE_CONT(metric, 0.25) OVER() AS p25 \
FROM your_table; 


0.25 = 25th percentile \
OVER() makes it a window function across all rows \


📊 Partitioned Percentiles (very common use case) \
If you need percentiles per group (e.g., per region/team): \


SELECT \
  *, \
  CASE  \
    WHEN metric <= PERCENTILE_CONT(metric, 0.25) OVER(PARTITION BY region) \
    THEN 'LOW' \
    ELSE 'OK' \
  END AS performance_flag \
FROM your_table;


✅ Summary \

✔ Yes, BigQuery supports percentile calculations \
✅ PERCENTILE_CONT → exact percentile (recommended) \
⚡ APPROX_QUANTILES → faster, approximate \
🔁 Use OVER() and PARTITION BY for grouped analysis \


<br>

<br>
<br>

=====  Completitud:

<br>

¿Qué porcentaje de transacciones no tiene customer_id ? ¿Es consistente con loyalty_card = FALSE ?  

¿QUÉ SE HIZO? 

Se sacó un porcentaje de la cantidad de datos en blanco.  Se hace un conteo total de los datos con count(*), se hace un conteo de los missing cust usando un case y se hace una división de ambos para sacar el porcentaje.  \
\
RECOMENDACIÓN:  Corregir y alertar ya que la falta de clientes para las transacciones es del 59.8 %, una cantidad muy alta.

<br>

SELECT    \
	COUNT(*) as total  &emsp;-- CONTEO TOTAL DE LOS DATOS COMPLETOS    \
	, SUM( CASE WHEN Customer_id IS NULL AND loyalty_card is false THEN 1 ELSE 0 END ) as missing_cust  &emsp;-- CONTEO TOTAL DE LOS CLIENTES SIN CUST NUMBER NI LOYALTY CARD    \
	, ROUND( SUM( CASE WHEN Customer_id IS NULL AND loyalty_card is false THEN 1 ELSE 0 END ) / COUNT(*), 3) * 100 as per_missing_cust  &emsp;-- PORCENTAJE TOTAL DE MISSING CUST   \
FROM wmt-k1-cons-data-users.k1_adhoc_tables.techtest_transactions    

<br>
<br>