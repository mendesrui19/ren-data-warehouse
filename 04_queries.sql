-- 04_queries.sql (MySQL 8): queries de analise sobre o DW
USE dw_ren;

-- Q1. Mix de producao por estacao do ano (TWh, % da estacao e ranking)
WITH s AS (
  SELECT CASE WHEN t.month IN (12,1,2) THEN '1-Winter' WHEN t.month IN (3,4,5) THEN '2-Spring'
              WHEN t.month IN (6,7,8) THEN '3-Summer' ELSE '4-Autumn' END season,
         so.source_name, SUM(p.energy_produced)/1e6 twh
  FROM Production p JOIN `Time` t USING (timeKey) JOIN Source so USING (sourceKey)
  GROUP BY season, so.source_name)
SELECT season, source_name, ROUND(twh,2) twh,
       ROUND(100*twh/SUM(twh) OVER (PARTITION BY season),1) pct_of_season,
       RANK() OVER (PARTITION BY season ORDER BY twh DESC) rnk
FROM s
WHERE source_name IN ('Hydro','Wind','Solar','Natural Gas')
ORDER BY season, rnk;

-- Q2. Os 10 meses com menos renovaveis: o que se produziu a gas e o que se importou
WITH prod AS (
  SELECT t.year, t.month,
         SUM(CASE WHEN so.source_type='renewable' THEN p.energy_produced END)/SUM(p.energy_produced) ren_share,
         SUM(CASE WHEN so.source_name='Natural Gas' THEN p.energy_produced END)/1e3 gasfired_gwh
  FROM Production p JOIN `Time` t USING (timeKey) JOIN Source so USING (sourceKey)
  GROUP BY t.year, t.month),
imp AS (
  SELECT m.year, m.month, SUM(e.energy_import) imp_total,
         SUM(CASE WHEN tr.transport_mode='interconnection' THEN e.energy_import ELSE 0 END) imp_spain
  FROM EnergyImports e JOIN Month m USING (monthKey) JOIN Transport tr USING (transportKey)
  GROUP BY m.year, m.month),
r AS (
  SELECT p.year, p.month, p.ren_share, p.gasfired_gwh, i.imp_total, i.imp_spain,
         ROW_NUMBER() OVER (ORDER BY p.ren_share) rn
  FROM prod p JOIN imp i USING (year, month))
SELECT rn, year, month, ROUND(100*ren_share,1) ren_pct, ROUND(gasfired_gwh) gasfired_gwh,
       ROUND(imp_total) imports_gwh, ROUND(100*imp_spain/imp_total,1) spain_pct
FROM r WHERE rn <= 10 ORDER BY rn;

-- Q3. Quartis de renovaveis: menos renovaveis implica mais gas e mais importacao?
WITH prod AS (
  SELECT t.year, t.month,
         SUM(CASE WHEN so.source_type='renewable' THEN p.energy_produced END)/SUM(p.energy_produced) ren_share,
         SUM(CASE WHEN so.source_name='Natural Gas' THEN p.energy_produced END)/1e3 gasfired_gwh
  FROM Production p JOIN `Time` t USING (timeKey) JOIN Source so USING (sourceKey)
  GROUP BY t.year, t.month),
imp AS (
  SELECT m.year, m.month, SUM(e.energy_import) imp_total,
         SUM(CASE WHEN tr.transport_mode='interconnection' THEN e.energy_import ELSE 0 END) imp_spain
  FROM EnergyImports e JOIN Month m USING (monthKey) JOIN Transport tr USING (transportKey)
  GROUP BY m.year, m.month),
q AS (
  SELECT p.*, i.imp_total, i.imp_spain, NTILE(4) OVER (ORDER BY p.ren_share) quartile
  FROM prod p JOIN imp i USING (year, month))
SELECT quartile, COUNT(*) months,
       ROUND(100*MIN(ren_share),1) ren_min, ROUND(100*MAX(ren_share),1) ren_max,
       ROUND(AVG(gasfired_gwh)) avg_gasfired_gwh, ROUND(AVG(imp_total)) avg_imports_gwh,
       ROUND(100*SUM(imp_spain)/SUM(imp_total),1) spain_pct
FROM q GROUP BY quartile ORDER BY quartile;

-- Q4. Importacoes por origem e estacao, com totais (rollup)
SELECT IF(GROUPING(x.season),'All seasons',x.season) season,
       IF(GROUPING(x.region_name),'All origins',x.region_name) origin,
       ROUND(SUM(x.gwh)) total_gwh
FROM (SELECT CASE WHEN m.month IN (12,1,2) THEN '1-Winter' WHEN m.month IN (3,4,5) THEN '2-Spring'
                  WHEN m.month IN (6,7,8) THEN '3-Summer' ELSE '4-Autumn' END season,
             r.region_name, e.energy_import gwh
      FROM EnergyImports e JOIN Month m USING (monthKey) JOIN Region r USING (regionKey)) x
GROUP BY x.season, x.region_name WITH ROLLUP;

-- Q5. Peso de cada origem por ano e variacao em pontos percentuais
WITH y AS (
  SELECT m.year, r.region_name, SUM(e.energy_import) gwh
  FROM EnergyImports e JOIN Month m USING (monthKey) JOIN Region r USING (regionKey)
  GROUP BY m.year, r.region_name),
s AS (SELECT y.*, 100*gwh/SUM(gwh) OVER (PARTITION BY year) share FROM y)
SELECT year, region_name, ROUND(gwh) gwh, ROUND(share,1) share_pct,
       ROUND(share - LAG(share) OVER (PARTITION BY region_name ORDER BY year),1) change_pp,
       RANK() OVER (PARTITION BY year ORDER BY gwh DESC) rnk
FROM s
WHERE region_name IN ('Russia','Spain','United States','Nigeria')
ORDER BY region_name, year;

-- Q6. Cadeia do GNL por mes: importado, entrada no terminal, saida para a RNTG e cisternas, stock
WITH d AS (
  SELECT t.fullDate, t.year, t.month,
         SUM(CASE WHEN tr.transport_mode='ship' AND tr.flow_direction='in' THEN b.volume END) ship_in,
         SUM(CASE WHEN tr.transport_mode='RNTG pipeline' THEN b.volume END) to_rntg,
         SUM(CASE WHEN tr.transport_mode='tanker truck' THEN b.volume END) to_trucks
  FROM LNGBalance b JOIN `Time` t USING (timeKey) JOIN Transport tr USING (transportKey)
  GROUP BY t.fullDate, t.year, t.month),
st AS (
  SELECT t.year, t.month, s.lng_stock,
         ROW_NUMBER() OVER (PARTITION BY t.year, t.month ORDER BY t.fullDate DESC) rn
  FROM LNGStock s JOIN `Time` t USING (timeKey)),
mo AS (
  SELECT year, month, SUM(ship_in) ship_in, SUM(to_rntg) to_rntg, SUM(to_trucks) to_trucks
  FROM d GROUP BY year, month),
imp AS (
  SELECT m.year, m.month, SUM(e.energy_import) imported
  FROM EnergyImports e JOIN Month m USING (monthKey) JOIN Transport tr USING (transportKey)
  WHERE tr.transport_mode='ship' GROUP BY m.year, m.month),
x AS (
  SELECT mo.year, mo.month, i.imported, mo.ship_in, mo.to_rntg, mo.to_trucks, st.lng_stock end_stock,
         st.lng_stock - LAG(st.lng_stock) OVER (ORDER BY mo.year, mo.month) delta_stock
  FROM mo JOIN imp i USING (year, month) JOIN st ON st.year=mo.year AND st.month=mo.month AND st.rn=1)
SELECT year, month, ROUND(imported) imported, ROUND(ship_in) terminal_in, ROUND(to_rntg) to_rntg,
       ROUND(to_trucks) to_trucks, end_stock, delta_stock,
       ROUND(ship_in - to_rntg - to_trucks - delta_stock) unexplained
FROM x ORDER BY year, month;

-- Q7. Perdas na RNTG: entradas - saidas - variacao do stock, por ano
WITH d AS (
  SELECT t.fullDate, t.year,
         SUM(CASE WHEN f.flux_type='in'  THEN b.volume ELSE 0 END) entries,
         SUM(CASE WHEN f.flux_type='out' THEN b.volume ELSE 0 END) exits
  FROM RNTGBalance b JOIN `Time` t USING (timeKey) JOIN Flux f USING (fluxKey)
  GROUP BY t.fullDate, t.year),
r AS (
  SELECT d.year, d.entries - d.exits - (s.rntg_stock - LAG(s.rntg_stock) OVER (ORDER BY d.fullDate)) residual
  FROM d JOIN `Time` t ON t.fullDate=d.fullDate AND t.slot=0 JOIN RNTGStock s ON s.timeKey=t.timeKey)
SELECT IF(GROUPING(year),'All years',year) yr, COUNT(residual) days, ROUND(AVG(residual),2) avg_residual,
       SUM(ABS(residual)>5) days_above_5, ROUND(MAX(ABS(residual))) max_abs
FROM r GROUP BY year WITH ROLLUP;

-- Q8. Fator de capacidade por fonte e ano (producao real / producao maxima possivel)
WITH p AS (
  SELECT t.year, so.sourceKey, so.source_name, SUM(pr.energy_produced) mwh, COUNT(DISTINCT t.fullDate) days
  FROM Production pr JOIN `Time` t USING (timeKey) JOIN Source so USING (sourceKey)
  GROUP BY t.year, so.sourceKey, so.source_name),
c AS (
  SELECT m.year, i.sourceKey, AVG(i.installed_capacity) avg_mw
  FROM InstalledCapacity i JOIN Month m USING (monthKey)
  GROUP BY m.year, i.sourceKey)
SELECT p.source_name, p.year, ROUND(c.avg_mw) avg_installed_mw, ROUND(p.mwh/1e3) gwh,
       ROUND(100*p.mwh/(c.avg_mw*24*p.days),1) capacity_factor_pct
FROM p JOIN c USING (year, sourceKey)
WHERE c.avg_mw > 0
ORDER BY p.source_name, p.year;
