-- 02_dw_etl.sql (MySQL 8): dimensoes e factos
USE dw_ren;

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS Production, InstalledCapacity, LNGBalance, LNGStock, RNTGBalance, RNTGStock, EnergyImports, UndergroundStock, ElectricityBalance,
  `Time`, Month, Source, Transport, Region, Flux, `Position`, tmp_prod, tmp_inst, tmp_gas_lng, tmp_gas_rntg, tmp_elec;
SET FOREIGN_KEY_CHECKS = 1;

-- ===================== DIMENSOES =====================
CREATE TABLE `Time` (
  timeKey INT AUTO_INCREMENT PRIMARY KEY,
  year INT, semester INT, quarter INT, month INT, day INT, hour INT, minute15 INT,
  KEY ix_time (year, month, day, hour, minute15));
CREATE TABLE Month (
  monthKey INT AUTO_INCREMENT PRIMARY KEY,
  year INT, semester INT, quarter INT, month INT,
  UNIQUE KEY uk_month (year, month));
CREATE TABLE Source (
  sourceKey INT AUTO_INCREMENT PRIMARY KEY,
  source_name VARCHAR(40), source_type VARCHAR(20), energy_carrier VARCHAR(20),
  UNIQUE KEY uk_source (source_name));
CREATE TABLE Transport (
  transportKey INT AUTO_INCREMENT PRIMARY KEY,
  transport_mode VARCHAR(40), energy_carrier VARCHAR(20), flow_direction VARCHAR(10),
  UNIQUE KEY uk_transport (transport_mode, energy_carrier, flow_direction));
CREATE TABLE Region (
  regionKey INT AUTO_INCREMENT PRIMARY KEY,
  region_name VARCHAR(40), region_volume DECIMAL(14,3),
  UNIQUE KEY uk_region (region_name));
CREATE TABLE Flux (
  fluxKey INT AUTO_INCREMENT PRIMARY KEY, flux_type VARCHAR(10), UNIQUE KEY uk_flux (flux_type));
CREATE TABLE `Position` (
  positionKey INT AUTO_INCREMENT PRIMARY KEY, `position` VARCHAR(40), UNIQUE KEY uk_position (`position`));

-- load Time
INSERT INTO `Time`(year, semester, quarter, month, day, hour, minute15)
SELECT YEAR(p.`date`), FLOOR((MONTH(p.`date`)-1)/6)+1, FLOOR((MONTH(p.`date`)-1)/3)+1,
       MONTH(p.`date`), DAY(p.`date`),
       CAST(SUBSTR(p.x,1,2) AS SIGNED), CAST(SUBSTR(p.x,4,2) AS SIGNED)
FROM (SELECT DISTINCT `date`, x_index, x FROM stg_production) p
ORDER BY p.`date`, p.x_index;

-- load Month
INSERT INTO Month(year, semester, quarter, month)
SELECT `year`, FLOOR((`month`-1)/6)+1, FLOOR((`month`-1)/3)+1, `month`
FROM stg_installed
ORDER BY `year`, `month`;

-- load Source
INSERT INTO Source(source_name, source_type, energy_carrier)
SELECT x.src,
       CASE WHEN x.src IN ('Hydro','Solar','Wind','Biomass','Waves') THEN 'renewable' ELSE 'non-renewable' END,
       'electricity'
FROM (SELECT 'Hydro' src UNION ALL SELECT 'Solar' UNION ALL SELECT 'Wind' UNION ALL SELECT 'Natural Gas'
      UNION ALL SELECT 'Other Thermal' UNION ALL SELECT 'Biomass' UNION ALL SELECT 'Coal' UNION ALL SELECT 'Waves') x;

-- load Transport
INSERT INTO Transport(transport_mode, energy_carrier, flow_direction)
SELECT x.m, 'gas', x.d
FROM (SELECT 'tanker truck' m, 'out' d UNION ALL SELECT 'ship','out' UNION ALL SELECT 'RNTG pipeline','out'
      UNION ALL SELECT 'ship','in' UNION ALL SELECT 'interconnection','in') x;
INSERT INTO Transport(transport_mode, energy_carrier, flow_direction) VALUES ('interconnection', 'electricity', 'in'), ('interconnection', 'electricity', 'out');

-- load Region
INSERT INTO Region(region_name, region_volume)
SELECT x.n, NULL
FROM (SELECT 'Nigeria' n UNION ALL SELECT 'United States' UNION ALL SELECT 'Russia' UNION ALL SELECT 'Qatar'
      UNION ALL SELECT 'Trinidad and Tobago' UNION ALL SELECT 'Others' UNION ALL SELECT 'Spain') x;

-- load Flux e Position
INSERT INTO Flux(flux_type) SELECT 'in' UNION ALL SELECT 'out';
INSERT INTO `Position`(`position`)
SELECT x.p FROM (SELECT 'Underground storage' p UNION ALL SELECT 'GRMS' UNION ALL SELECT 'Interconnection'
                 UNION ALL SELECT 'LNG terminal') x;

-- ===================== FACTOS =====================
CREATE TABLE Production (
  sourceKey INT, timeKey INT, production DECIMAL(14,3), energy_produced DECIMAL(14,3),
  PRIMARY KEY (sourceKey, timeKey),
  FOREIGN KEY (sourceKey) REFERENCES Source(sourceKey), FOREIGN KEY (timeKey) REFERENCES `Time`(timeKey));
CREATE TABLE InstalledCapacity (
  sourceKey INT, monthKey INT, installed_capacity DECIMAL(14,3),
  PRIMARY KEY (sourceKey, monthKey),
  FOREIGN KEY (sourceKey) REFERENCES Source(sourceKey), FOREIGN KEY (monthKey) REFERENCES Month(monthKey));
CREATE TABLE LNGBalance (
  transportKey INT, timeKey INT, volume DECIMAL(14,3),
  PRIMARY KEY (transportKey, timeKey),
  FOREIGN KEY (transportKey) REFERENCES Transport(transportKey), FOREIGN KEY (timeKey) REFERENCES `Time`(timeKey));
CREATE TABLE LNGStock (
  timeKey INT PRIMARY KEY, lng_stock DECIMAL(14,3), FOREIGN KEY (timeKey) REFERENCES `Time`(timeKey));
CREATE TABLE RNTGBalance (
  fluxKey INT, positionKey INT, timeKey INT, losses DECIMAL(14,3), volume DECIMAL(14,3),
  PRIMARY KEY (fluxKey, positionKey, timeKey),
  FOREIGN KEY (fluxKey) REFERENCES Flux(fluxKey), FOREIGN KEY (positionKey) REFERENCES `Position`(positionKey),
  FOREIGN KEY (timeKey) REFERENCES `Time`(timeKey));
CREATE TABLE RNTGStock (
  timeKey INT PRIMARY KEY, rntg_stock DECIMAL(14,3), FOREIGN KEY (timeKey) REFERENCES `Time`(timeKey));
CREATE TABLE EnergyImports (
  transportKey INT, regionKey INT, monthKey INT, energy_import DECIMAL(14,3),
  PRIMARY KEY (transportKey, regionKey, monthKey),
  FOREIGN KEY (transportKey) REFERENCES Transport(transportKey), FOREIGN KEY (regionKey) REFERENCES Region(regionKey),
  FOREIGN KEY (monthKey) REFERENCES Month(monthKey));

CREATE TABLE UndergroundStock (
  timeKey INT PRIMARY KEY, underground_stock DECIMAL(14,3),
  FOREIGN KEY (timeKey) REFERENCES `Time`(timeKey));

-- load Production
CREATE TABLE tmp_prod AS
SELECT ROW_NUMBER() OVER (ORDER BY p.`date`, p.x_index) AS timeKey, p.* FROM stg_production p;

INSERT INTO Production
SELECT s.sourceKey, x.timeKey, x.v, x.v * 0.25
FROM (SELECT timeKey, 'Hydro' src, `hidrica` v FROM tmp_prod
UNION ALL
SELECT timeKey, 'Solar' src, `solar` v FROM tmp_prod
UNION ALL
SELECT timeKey, 'Wind' src, `eolica` v FROM tmp_prod
UNION ALL
SELECT timeKey, 'Natural Gas' src, `gas_natural` v FROM tmp_prod
UNION ALL
SELECT timeKey, 'Other Thermal' src, `outra_termica` v FROM tmp_prod
UNION ALL
SELECT timeKey, 'Biomass' src, `biomassa` v FROM tmp_prod
UNION ALL
SELECT timeKey, 'Coal' src, `carvao` v FROM tmp_prod
UNION ALL
SELECT timeKey, 'Waves' src, `ondas` v FROM tmp_prod) x
JOIN Source s ON s.source_name = x.src
WHERE x.v IS NOT NULL;

-- eletricidade mensal
CREATE TABLE tmp_elec AS
SELECT YEAR(`date`) y, MONTH(`date`) mo, SUM(importacao)*0.25/1000 imp, SUM(exportacao)*0.25/1000 exp
FROM tmp_prod GROUP BY YEAR(`date`), MONTH(`date`);
DROP TABLE tmp_prod;

-- load InstalledCapacity
CREATE TABLE tmp_inst AS
SELECT m.monthKey, i.* FROM stg_installed i JOIN Month m ON m.year = i.`year` AND m.month = i.`month`;

INSERT INTO InstalledCapacity
SELECT s.sourceKey, x.monthKey, x.v
FROM (SELECT monthKey, 'Hydro' src, `hidrica` v FROM tmp_inst
UNION ALL
SELECT monthKey, 'Solar' src, `solar` v FROM tmp_inst
UNION ALL
SELECT monthKey, 'Wind' src, `eolica` v FROM tmp_inst
UNION ALL
SELECT monthKey, 'Natural Gas' src, `gas_natural` v FROM tmp_inst
UNION ALL
SELECT monthKey, 'Other Thermal' src, `outra_termica` v FROM tmp_inst
UNION ALL
SELECT monthKey, 'Biomass' src, `biomassa` v FROM tmp_inst
UNION ALL
SELECT monthKey, 'Coal' src, `carvao` v FROM tmp_inst
UNION ALL
SELECT monthKey, 'Waves' src, `ondas` v FROM tmp_inst) x
JOIN Source s ON s.source_name = x.src
WHERE x.v IS NOT NULL;
DROP TABLE tmp_inst;

-- gas diario
CREATE TABLE tmp_gas_lng AS
SELECT t.timeKey, g.* FROM stg_lng g JOIN `Time` t ON t.year = YEAR(g.`date`) AND t.month = MONTH(g.`date`) AND t.day = DAY(g.`date`) AND t.hour = 0 AND t.minute15 = 0;

-- load LNGBalance
INSERT INTO LNGBalance
SELECT tr.transportKey, x.timeKey, x.v
FROM (SELECT timeKey, 'tanker truck' m, 'out' d, `saidas_cisternas` v FROM tmp_gas_lng
UNION ALL
SELECT timeKey, 'ship' m, 'out' d, `saidas_navios` v FROM tmp_gas_lng
UNION ALL
SELECT timeKey, 'RNTG pipeline' m, 'out' d, `saidas_rntg` v FROM tmp_gas_lng
UNION ALL
SELECT timeKey, 'ship' m, 'in' d, `entradas_navios` v FROM tmp_gas_lng) x
JOIN Transport tr ON tr.transport_mode = x.m AND tr.flow_direction = x.d
WHERE x.v IS NOT NULL;

-- load LNGStock
INSERT INTO LNGStock SELECT timeKey, existencias FROM tmp_gas_lng WHERE existencias IS NOT NULL;
DROP TABLE tmp_gas_lng;

CREATE TABLE tmp_gas_rntg AS
SELECT t.timeKey, g.* FROM stg_rntg g JOIN `Time` t ON t.year = YEAR(g.`date`) AND t.month = MONTH(g.`date`) AND t.day = DAY(g.`date`) AND t.hour = 0 AND t.minute15 = 0;

-- load RNTGBalance
INSERT INTO RNTGBalance
SELECT f.fluxKey, p.positionKey, x.timeKey, NULL, x.v
FROM (SELECT timeKey, 'out' fx, 'Underground storage' pos, `saidas_armazenamento_subterraneo` v FROM tmp_gas_rntg
UNION ALL
SELECT timeKey, 'out' fx, 'GRMS' pos, `saidas_grms` v FROM tmp_gas_rntg
UNION ALL
SELECT timeKey, 'out' fx, 'Interconnection' pos, `saidas_interligacoes` v FROM tmp_gas_rntg
UNION ALL
SELECT timeKey, 'in' fx, 'Underground storage' pos, `entradas_armazenamento_subterraneo` v FROM tmp_gas_rntg
UNION ALL
SELECT timeKey, 'in' fx, 'Interconnection' pos, `entradas_interligacoes` v FROM tmp_gas_rntg
UNION ALL
SELECT timeKey, 'in' fx, 'LNG terminal' pos, `entradas_tgnl` v FROM tmp_gas_rntg) x
JOIN Flux f ON f.flux_type = x.fx
JOIN `Position` p ON p.`position` = x.pos
WHERE x.v IS NOT NULL;

-- load RNTGStock
INSERT INTO RNTGStock SELECT timeKey, existencias FROM tmp_gas_rntg WHERE existencias IS NOT NULL;

-- load UndergroundStock
INSERT INTO UndergroundStock
SELECT t.timeKey, u.existencias
FROM stg_underground u JOIN `Time` t ON t.year = YEAR(u.`date`) AND t.month = MONTH(u.`date`) AND t.day = DAY(u.`date`) AND t.hour = 0 AND t.minute15 = 0
WHERE u.existencias IS NOT NULL;

-- calculo de losses
UPDATE RNTGBalance b
JOIN (SELECT timeKey,
             COALESCE(entradas_armazenamento_subterraneo,0) + COALESCE(entradas_interligacoes,0) + COALESCE(entradas_tgnl,0)
             - COALESCE(saidas_armazenamento_subterraneo,0) - COALESCE(saidas_grms,0) - COALESCE(saidas_interligacoes,0)
             - (existencias - LAG(existencias) OVER (ORDER BY `date`)) AS losses
      FROM tmp_gas_rntg) l ON l.timeKey = b.timeKey
JOIN Flux f ON f.fluxKey = b.fluxKey AND f.flux_type = 'out'
JOIN `Position` p ON p.positionKey = b.positionKey AND p.`position` = 'GRMS'
SET b.losses = l.losses
WHERE b.fluxKey > 0;
DROP TABLE tmp_gas_rntg;

-- load EnergyImports (gas)
INSERT INTO EnergyImports
SELECT tr.transportKey, r.regionKey, m.monthKey, x.v
FROM (SELECT `year` y, `month` mo, 'ship' tm, 'Nigeria' reg, `nigeria` v FROM stg_lng_m
UNION ALL
SELECT `year` y, `month` mo, 'ship' tm, 'United States' reg, `estados_unidos` v FROM stg_lng_m
UNION ALL
SELECT `year` y, `month` mo, 'ship' tm, 'Russia' reg, `russia` v FROM stg_lng_m
UNION ALL
SELECT `year` y, `month` mo, 'ship' tm, 'Qatar' reg, `qatar` v FROM stg_lng_m
UNION ALL
SELECT `year` y, `month` mo, 'ship' tm, 'Trinidad and Tobago' reg, `trinidade_tobago` v FROM stg_lng_m
UNION ALL
SELECT `year` y, `month` mo, 'ship' tm, 'Others' reg, `outros` v FROM stg_lng_m
      UNION ALL
      SELECT `year`, `month`, 'interconnection', 'Spain', total * pct_interligacoes_espanha / 100 FROM stg_supply) x
JOIN Transport tr ON tr.transport_mode = x.tm AND tr.energy_carrier = 'gas' AND tr.flow_direction = 'in'
JOIN Region r ON r.region_name = x.reg
JOIN Month m ON m.year = x.y AND m.month = x.mo
WHERE x.v IS NOT NULL;

-- load EnergyImports (eletricidade)
INSERT INTO EnergyImports
SELECT tr.transportKey, r.regionKey, m.monthKey, e.imp
FROM tmp_elec e
JOIN Transport tr ON tr.transport_mode = 'interconnection' AND tr.energy_carrier = 'electricity' AND tr.flow_direction = 'in'
JOIN Region r ON r.region_name = 'Spain'
JOIN Month m ON m.year = e.y AND m.month = e.mo;

-- load EnergyImports (eletricidade, saida)
INSERT INTO EnergyImports
SELECT tr.transportKey, r.regionKey, m.monthKey, e.exp
FROM tmp_elec e
JOIN Transport tr ON tr.transport_mode = 'interconnection' AND tr.energy_carrier = 'electricity' AND tr.flow_direction = 'out'
JOIN Region r ON r.region_name = 'Spain'
JOIN Month m ON m.year = e.y AND m.month = e.mo;
DROP TABLE tmp_elec;

-- calculo de region_volume
UPDATE Region r
SET r.region_volume = (SELECT SUM(e.energy_import) FROM EnergyImports e JOIN Transport t ON t.transportKey = e.transportKey WHERE e.regionKey = r.regionKey AND t.flow_direction = 'in')
WHERE r.regionKey > 0;
