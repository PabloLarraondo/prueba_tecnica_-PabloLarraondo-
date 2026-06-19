


/* 
    Query 1 Ventas comparables (Comp Sales)

    QUERY PARA HACER UN CRECIMIENTO YOY SACANDO EL GMV TY, GMV LY, GMVvsLY, COMP_GROWTH Y UN RANK_GROWTH BASADO EN EL COMP_GROWTH
    SE DEJAN GMV TY Y LY PARA VERIFICACIÓN
*/

WITH gmv as (
  -- SUBQUERY DE GMV PARA UNIR LAS VTAS Y EL OPENING DATE DE LA TIENDA POR MEDIO DE LEFT JOIN
  SELECT
    str.country as CNTRY
    , str.format as FMT_NM
    , str.store_id as STR_ID
    , str.store_name as STR_NM
    , str.opening_date as STR_OPN_DT
    , DATE_TRUNC(t.transaction_date, MONTH) as MTH_DT
    , SUM ( t.total_amount ) as GMV
    
  FROM `wmt-k1-cons-data-users.k1_adhoc_tables.techtest_stores` str
  LEFT JOIN `wmt-k1-cons-data-users.k1_adhoc_tables.techtest_transactions` t
    ON str.store_id = t.store_id
    
  GROUP BY 1, 2, 3, 4, 5, 6
)

--------------------------------

SELECT
  -- QUERY DONDE SE HACE EL SELF JOIN PARA UNIFICAR GMV TY Y GMV LY, PONER AMBAS EN LA MISMA LÍNEA Y HACER EL CÁLCULO DE COMP GROWTH CON EL RANKING
  ty.CNTRY as CNTRY
  , ty.FMT_NM as FMT_NM
  , ty.STR_ID as STR_ID
  , ty.STR_NM as STR_NM
  , ty.MTH_DT as MTH_DT 

    -- CALCULOS DE TY_GMV, LY_GMV, GMV_vs_LY, COMP_GROWTH, RANK_GROWTH
  , ROUND( ty.GMV, 2 ) as TY_GMV
  , ROUND( ly.GMV, 2 ) as LY_GMV
  , ROUND( ty.GMV - ly.GMV, 2 ) as GMV_vs_LY
  , ROUND( ( ( ty.GMV - ly.GMV ) / ly.GMV ) * 10, 1 ) as COMP_GROWTH
  , RANK() OVER ( PARTITION BY ty.FMT_NM ORDER BY ( ( ty.GMV - ly.GMV ) / ly.GMV ) DESC ) as RANK_GROWTH  -- RANKING DEL COMP GROWTH DELIMITADO POR FORMATO

 FROM GMV ty
 LEFT JOIN GMV ly
  ON ty.STR_ID = ly.STR_ID AND ty.MTH_DT = DATE_ADD( ly.MTH_DT, INTERVAL 1 YEAR )

 WHERE ty.STR_OPN_DT < DATE_SUB( ty.MTH_DT, INTERVAL 13 MONTH )
  ORDER BY RANK_GROWTH ASC
             






/* 
    Query 2 Productividad por metro cuadrado

    QUERY PARA SACAR PRODUCTIVIDAD POR METRO CUADRADO DE TIENDAS EN LOS ULTIMOS 3 MESES. SE HACEN SUBQUERIES PARA CALCULAR LOS MESES, LAS VENTAS DE LAS TIENDAS Y LOS CALCULOS ESPECIALES.
*/


WITH quarters as (
  -- SUBQUERY PARA EL ÚLTIMO TRIMESTRE PRESENTE (VA A SER ROLLING DEPENDIENDO DE LA FECHA)
  SELECT

    DATE_TRUNC( MAX( transaction_date ), QUARTER ) as start_quarter  -- INICIO DEL QUARTER
    , LAST_DAY ( MAX ( transaction_date ), QUARTER) as end_quarter  -- FINAL DEL QUARTER

  FROM `wmt-k1-cons-data-users.k1_adhoc_tables.techtest_transactions`
)

--------------------------------

, stores as (
  -- SUBQUERY DE LAS TIENDAS CON SUS CALCULOS, UNIENDO EL LIMITANTE DE QUARTERS DEL CTE ANTERIOR 
  SELECT
    str.country as CNTRY
    , str.format as FMT_NM
    , str.store_id as STR_ID
    , str.store_name as STR_NM
    , str.size_sqm as SQ_MTRS

    -- CALCULOS DE GMV, TNX, AVG_TICKET, GMV_M2, TNX_M2
    , SUM ( t.total_amount ) as GMV
    , COUNT ( t.transaction_id ) as TNX
    , ( SUM ( t.total_amount ) / COUNT ( t.transaction_id ) ) as AVG_TICKET
    , ( SUM ( t.total_amount ) / str.size_sqm ) as GMV_M2   -- GMV POR METRO CUADRADO
    , ( COUNT ( t.transaction_id ) / str.size_sqm ) as TNX_M2   -- TRANSACCIONES POR METRO CUADRADO

  FROM `wmt-k1-cons-data-users.k1_adhoc_tables.techtest_stores` str
  LEFT JOIN `wmt-k1-cons-data-users.k1_adhoc_tables.techtest_transactions` t
    ON str.store_id = t.store_id
  
  CROSS JOIN quarters
  WHERE t.transaction_date BETWEEN quarters.start_quarter AND quarters.end_quarter   -- LIMITANTE DEL QUARTER
 
  GROUP BY 1, 2, 3, 4, 5
)

--------------------------------

, rankings as (
  -- PARA CALCULAR EL RANKING Y EL PERCENTIL
  SELECT *

  , RANK() OVER ( PARTITION BY FMT_NM ORDER BY GMV_M2 DESC ) as RANK_GMV_M2   -- RANKING BASADO EN LOS M2 Y DELIMITADO POR FORMATO
  , PERCENTILE_CONT(GMV_M2, 0.25) OVER ( PARTITION BY FMT_NM ) as PERC_GMV_M2   -- SE USA FUNCION DE SQL PARA EL PERCENTIL Y DELIMITADO POR EL FORMATO

  FROM stores
  GROUP BY 1, 2, 3, 4, 5, 6, 7, 8, 9, 10
)

--------------------------------

SELECT
  -- QUERY DONDE SE HACE EL SELF JOIN PARA UNIFICAR GMV TY Y GMV LY, PONER AMBAS EN LA MISMA LÍNEA Y HACER EL CÁLCULO DE COMP GROWTH CON EL RANKING
  CNTRY
  , FMT_NM
  , STR_ID
  , STR_NM
  , SQ_MTRS

  , ROUND( GMV, 2 ) as TY_GMV
  , ROUND( GMV_M2, 2 ) as GMV_M2
  , ROUND( TNX_M2, 2 ) as TNX_M2
  , ROUND( AVG_TICKET, 2 ) as AVG_TICKET
  , RANK_GMV_M2
  , ROUND( PERC_GMV_M2, 2 ) as PERC_GMV_M2
  , CASE WHEN GMV_M2 < PERC_GMV_M2 THEN "BAJO_RENDIMIENTO" ELSE "ALTO_RENDIMIENTO" END as RENDIMIENTO_FLAG  -- FLAG DE RENDIMIENTO PARA MARCAR COMO ALTO O BAJO RENDIMIENTO

 FROM rankings 
  ORDER BY FMT_NM, RANK_GMV_M2 ASC







/* 
    Query 5 Detección de posibles quiebres de stock

    QUERY PARA ENTENDER EL GMV PERDIDO POR CADA ITEM QUE HA TENIDO QUIEBRES EN STOCK DE 3 DIAS O MAS EN TIENDAS QUE USUALMENTE LOS VENDEN
*/


WITH daily_sales as (
  -- SUBQUERY PARA LAS VENTAS DIARIAS
  SELECT
    t.store_id
    , s.store_name
    , ti.item_id
    , prod.category
    , t.transaction_date as SALE_DATE
    , SUM(ti.quantity) as UNITS
    , SUM(ti.quantity * ti.unit_price) as GMV

  FROM `wmt-k1-cons-data-users.k1_adhoc_tables.techtest_transactions` t
  JOIN `wmt-k1-cons-data-users.k1_adhoc_tables.techtest_transactions_items` ti
    ON t.transaction_id = ti.transaction_id

  JOIN `wmt-k1-cons-data-users.k1_adhoc_tables.techtest_stores` s
    ON t.store_id = s.store_id

  JOIN `wmt-k1-cons-data-users.k1_adhoc_tables.techtest_products` prod
    ON ti.item_id = prod.item_id

  GROUP BY 1, 2, 3, 4, 5
)

--------------------------------

, active_stores as (
  -- SUBQUERY DE TIENDAS DONDE SI SE HA VENDIDO EL PRODUCTO PARA DELIMITAR HISTORICO
  SELECT 
    store_id
    , item_id

  FROM daily_sales
  GROUP BY 1, 2
  HAVING COUNT(DISTINCT SALE_DATE) >= 10
)

--------------------------------

, sales_prev_days as (
  -- SUBQUERY DE FECHAS ANTERIORES DE VENTA
  SELECT
    sales.*
    , LAG(sales.sale_date) OVER ( PARTITION BY sales.store_id, sales.item_id ORDER BY sales.sale_date ) as PREV_SALES_DATE  -- EL DIA ANTERIOR DE VENTA USANDO LA FUNCION LAG

  FROM daily_sales sales
  INNER JOIN active_stores str
    ON sales.store_id = str.store_id AND sales.item_id = str.item_id
)

--------------------------------

, no_sale AS (
  -- SUBQUERY PARA DELIMITAR LOS GAPS SIN VENTAS DE 3 O MAS DIAS
  SELECT
    store_id
    , store_name
    , item_id
    , category

    , DATE_ADD( PREV_SALES_DATE, INTERVAL 1 DAY ) as START_GAP  -- PRIMER DIA SIN VENTA
    , DATE_SUB( SALE_DATE, INTERVAL 1 DAY ) as END_GAP  -- ULTIMO DIA SIN VENTA
    , DATE_DIFF( SALE_DATE, PREV_SALES_DATE, DAY ) - 1  as GAP_DAYS  -- DIFERENCIA ENTRE EL INICIO Y EL FINAL (CANTIDAD DE DIAS)
    , PREV_SALES_DATE as LAST_SALE

  FROM sales_prev_days
  WHERE PREV_SALES_DATE IS NOT NULL AND DATE_DIFF( SALE_DATE, PREV_SALES_DATE, DAY ) - 1 >= 3  -- FILTRO PARA SABER SI SON 3 O MAS DIAS SIN VENTA
)

--------------------------------

, sale_avg as (
  -- PROMEDIO DIARIO DE VENTA (EN ESTE CASO 30 DIAS ANTES DE LA ULTIMA VENTA PERO PODRIAN SER CUALQUIER CANTIDAD)
  SELECT
    nos.store_id
    , nos.item_id
    , nos.LAST_SALE
    , ROUND(AVG(ds.GMV), 2) as GMV_DAILY
    , ROUND(AVG(ds.UNITS), 2) as UNITS_DAILY

  FROM no_sale nos
  JOIN daily_sales ds
    ON  nos.store_id = ds.store_id
    AND nos.item_id  = ds.item_id
    AND nos.LAST_SALE BETWEEN DATE_SUB(nos.LAST_SALE, INTERVAL 30 DAY) AND nos.LAST_SALE 

  GROUP BY 1, 2, 3
)

--------------------------------

SELECT
  -- QUERY DONDE SE UNEN LOS DATOS DE LA TIENDA CON LAS FECHAS DE GAP Y LOS DATOS DE LAS VENTAS PARA SACAR EL GMV PERDIDO
  nos.store_id as STR_ID
  , nos.store_name as STR_NAME
  , nos.item_id as ITEM_ID
  , nos.category as CATEGORY
  , nos.START_GAP as START_GAP
  , nos.END_GAP  as END_GAP
  , nos.GAP_DAYS as GAP_DAYS
  , sa.GMV_DAILY as DAILY_GMV
  , sa.UNITS_DAILY as DAILY_UNITS
  , ROUND(sa.GMV_DAILY * nos.GAP_DAYS, 2) as GMV_LOST

FROM no_sale nos
JOIN sale_avg sa

  ON  nos.store_id = sa.store_id
  AND nos.item_id = sa.item_id
  AND nos.LAST_SALE = sa.LAST_SALE

ORDER BY GMV_LOST DESC