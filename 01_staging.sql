-- 01_staging.sql (MySQL 8): tabelas stg_* e carga dos CSV
-- requer SET GLOBAL local_infile=1; mudar o caminho dos CSV se necessario

CREATE DATABASE IF NOT EXISTS dw_ren DEFAULT CHARACTER SET utf8mb4;
USE dw_ren;

DROP TABLE IF EXISTS stg_production;
CREATE TABLE stg_production (
  `date` DATE,
  `x_index` INT,
  `x` VARCHAR(5),
  `consumo_armazenamento` DECIMAL(14,3),
  `consumo` DECIMAL(14,3),
  `bombagem` DECIMAL(14,3),
  `hidrica` DECIMAL(14,3),
  `solar` DECIMAL(14,3),
  `importacao` DECIMAL(14,3),
  `exportacao` DECIMAL(14,3),
  `eolica` DECIMAL(14,3),
  `gas_natural` DECIMAL(14,3),
  `outra_termica` DECIMAL(14,3),
  `biomassa` DECIMAL(14,3),
  `carvao` DECIMAL(14,3),
  `ondas` DECIMAL(14,3),
  `consumo_baterias` DECIMAL(14,3),
  `injecao_baterias` DECIMAL(14,3)
);
DROP TABLE IF EXISTS stg_underground;
CREATE TABLE stg_underground (
  `date` DATE,
  `extracao` DECIMAL(14,3),
  `existencias` DECIMAL(14,3),
  `percentagem` DECIMAL(14,3),
  `injecao` DECIMAL(14,3)
);
DROP TABLE IF EXISTS stg_installed;
CREATE TABLE stg_installed (
  `year` INT,
  `month` INT,
  `bombagem` DECIMAL(14,3),
  `carvao` DECIMAL(14,3),
  `consumo` DECIMAL(14,3),
  `hidrica` DECIMAL(14,3),
  `gas_natural` DECIMAL(14,3),
  `outra_termica` DECIMAL(14,3),
  `eolica` DECIMAL(14,3),
  `ondas` DECIMAL(14,3),
  `solar` DECIMAL(14,3),
  `producao_total` DECIMAL(14,3),
  `biomassa` DECIMAL(14,3)
);
DROP TABLE IF EXISTS stg_rntg;
CREATE TABLE stg_rntg (
  `date` DATE,
  `saidas_armazenamento_subterraneo` DECIMAL(14,3),
  `saidas_grms` DECIMAL(14,3),
  `saidas_interligacoes` DECIMAL(14,3),
  `existencias` DECIMAL(14,3),
  `entradas_armazenamento_subterraneo` DECIMAL(14,3),
  `entradas_interligacoes` DECIMAL(14,3),
  `entradas_tgnl` DECIMAL(14,3)
);
DROP TABLE IF EXISTS stg_lng;
CREATE TABLE stg_lng (
  `date` DATE,
  `saidas_cisternas` DECIMAL(14,3),
  `saidas_navios` DECIMAL(14,3),
  `saidas_rntg` DECIMAL(14,3),
  `existencias` DECIMAL(14,3),
  `percentagem` DECIMAL(14,3),
  `entradas_navios` DECIMAL(14,3)
);
DROP TABLE IF EXISTS stg_lng_m;
CREATE TABLE stg_lng_m (
  `year` INT,
  `month` INT,
  `saidas_cisternas` DECIMAL(14,3),
  `saidas_no_cisternas` DECIMAL(14,3),
  `saidas_no_navios` DECIMAL(14,3),
  `saidas_navio` DECIMAL(14,3),
  `saidas_rntg` DECIMAL(14,3),
  `existencias` DECIMAL(14,3),
  `percentagem` DECIMAL(14,3),
  `entradas_no_navios` DECIMAL(14,3),
  `entradas_navio` DECIMAL(14,3),
  `nigeria` DECIMAL(14,3),
  `estados_unidos` DECIMAL(14,3),
  `russia` DECIMAL(14,3),
  `qatar` DECIMAL(14,3),
  `outros` DECIMAL(14,3),
  `trinidade_tobago` DECIMAL(14,3)
);
DROP TABLE IF EXISTS stg_supply;
CREATE TABLE stg_supply (
  `year` INT,
  `month` INT,
  `total` DECIMAL(14,3),
  `pct_interligacoes_espanha` DECIMAL(14,3),
  `pct_nigeria` DECIMAL(14,3),
  `pct_russia` DECIMAL(14,3),
  `pct_qatar` DECIMAL(14,3),
  `pct_estados_unidos` DECIMAL(14,3),
  `pct_outros` DECIMAL(14,3),
  `pct_trinidade_tobago` DECIMAL(14,3)
);

-- load staging

LOAD DATA LOCAL INFILE '/Users/ruimendes/AMestre/AD/ETL_REN_DW/ren_tables/elec_production_breakdown_daily.csv'
INTO TABLE stg_production
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(@date, @x_index, @x, @consumo_armazenamento, @consumo, @bombagem, @hidrica, @solar, @importacao, @exportacao, @eolica, @gas_natural, @outra_termica, @biomassa, @carvao, @ondas, @consumo_baterias, @injecao_baterias)
SET `date` = NULLIF(@date, ''),
    `x_index` = NULLIF(@x_index, ''),
    `x` = NULLIF(@x, ''),
    `consumo_armazenamento` = NULLIF(@consumo_armazenamento, ''),
    `consumo` = NULLIF(@consumo, ''),
    `bombagem` = NULLIF(@bombagem, ''),
    `hidrica` = NULLIF(@hidrica, ''),
    `solar` = NULLIF(@solar, ''),
    `importacao` = NULLIF(@importacao, ''),
    `exportacao` = NULLIF(@exportacao, ''),
    `eolica` = NULLIF(@eolica, ''),
    `gas_natural` = NULLIF(@gas_natural, ''),
    `outra_termica` = NULLIF(@outra_termica, ''),
    `biomassa` = NULLIF(@biomassa, ''),
    `carvao` = NULLIF(@carvao, ''),
    `ondas` = NULLIF(@ondas, ''),
    `consumo_baterias` = NULLIF(@consumo_baterias, ''),
    `injecao_baterias` = NULLIF(@injecao_baterias, '');

LOAD DATA LOCAL INFILE '/Users/ruimendes/AMestre/AD/ETL_REN_DW/ren_tables/elec_installed_power_monthly.csv'
INTO TABLE stg_installed
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(@year, @month, @bombagem, @carvao, @consumo, @hidrica, @gas_natural, @outra_termica, @eolica, @ondas, @solar, @producao_total, @biomassa)
SET `year` = NULLIF(@year, ''),
    `month` = NULLIF(@month, ''),
    `bombagem` = NULLIF(@bombagem, ''),
    `carvao` = NULLIF(@carvao, ''),
    `consumo` = NULLIF(@consumo, ''),
    `hidrica` = NULLIF(@hidrica, ''),
    `gas_natural` = NULLIF(@gas_natural, ''),
    `outra_termica` = NULLIF(@outra_termica, ''),
    `eolica` = NULLIF(@eolica, ''),
    `ondas` = NULLIF(@ondas, ''),
    `solar` = NULLIF(@solar, ''),
    `producao_total` = NULLIF(@producao_total, ''),
    `biomassa` = NULLIF(@biomassa, '');

LOAD DATA LOCAL INFILE '/Users/ruimendes/AMestre/AD/ETL_REN_DW/ren_tables/gas_rntg_balance_daily.csv'
INTO TABLE stg_rntg
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(@date, @saidas_armazenamento_subterraneo, @saidas_grms, @saidas_interligacoes, @existencias, @entradas_armazenamento_subterraneo, @entradas_interligacoes, @entradas_tgnl)
SET `date` = NULLIF(@date, ''),
    `saidas_armazenamento_subterraneo` = NULLIF(@saidas_armazenamento_subterraneo, ''),
    `saidas_grms` = NULLIF(@saidas_grms, ''),
    `saidas_interligacoes` = NULLIF(@saidas_interligacoes, ''),
    `existencias` = NULLIF(@existencias, ''),
    `entradas_armazenamento_subterraneo` = NULLIF(@entradas_armazenamento_subterraneo, ''),
    `entradas_interligacoes` = NULLIF(@entradas_interligacoes, ''),
    `entradas_tgnl` = NULLIF(@entradas_tgnl, '');

LOAD DATA LOCAL INFILE '/Users/ruimendes/AMestre/AD/ETL_REN_DW/ren_tables/gas_lng_terminal_balance_daily.csv'
INTO TABLE stg_lng
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(@date, @saidas_cisternas, @saidas_navios, @saidas_rntg, @existencias, @percentagem, @entradas_navios)
SET `date` = NULLIF(@date, ''),
    `saidas_cisternas` = NULLIF(@saidas_cisternas, ''),
    `saidas_navios` = NULLIF(@saidas_navios, ''),
    `saidas_rntg` = NULLIF(@saidas_rntg, ''),
    `existencias` = NULLIF(@existencias, ''),
    `percentagem` = NULLIF(@percentagem, ''),
    `entradas_navios` = NULLIF(@entradas_navios, '');

LOAD DATA LOCAL INFILE '/Users/ruimendes/AMestre/AD/ETL_REN_DW/ren_tables/gas_lng_terminal_balance_monthly.csv'
INTO TABLE stg_lng_m
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(@year, @month, @saidas_cisternas, @saidas_no_cisternas, @saidas_no_navios, @saidas_navio, @saidas_rntg, @existencias, @percentagem, @entradas_no_navios, @entradas_navio, @nigeria, @estados_unidos, @russia, @qatar, @outros, @trinidade_tobago)
SET `year` = NULLIF(@year, ''),
    `month` = NULLIF(@month, ''),
    `saidas_cisternas` = NULLIF(@saidas_cisternas, ''),
    `saidas_no_cisternas` = NULLIF(@saidas_no_cisternas, ''),
    `saidas_no_navios` = NULLIF(@saidas_no_navios, ''),
    `saidas_navio` = NULLIF(@saidas_navio, ''),
    `saidas_rntg` = NULLIF(@saidas_rntg, ''),
    `existencias` = NULLIF(@existencias, ''),
    `percentagem` = NULLIF(@percentagem, ''),
    `entradas_no_navios` = NULLIF(@entradas_no_navios, ''),
    `entradas_navio` = NULLIF(@entradas_navio, ''),
    `nigeria` = NULLIF(@nigeria, ''),
    `estados_unidos` = NULLIF(@estados_unidos, ''),
    `russia` = NULLIF(@russia, ''),
    `qatar` = NULLIF(@qatar, ''),
    `outros` = NULLIF(@outros, ''),
    `trinidade_tobago` = NULLIF(@trinidade_tobago, '');

LOAD DATA LOCAL INFILE '/Users/ruimendes/AMestre/AD/ETL_REN_DW/ren_tables/gas_supply_breakdown_monthly.csv'
INTO TABLE stg_supply
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(@year, @month, @total, @pct_interligacoes_espanha, @pct_nigeria, @pct_russia, @pct_qatar, @pct_estados_unidos, @pct_outros, @pct_trinidade_tobago)
SET `year` = NULLIF(@year, ''),
    `month` = NULLIF(@month, ''),
    `total` = NULLIF(@total, ''),
    `pct_interligacoes_espanha` = NULLIF(@pct_interligacoes_espanha, ''),
    `pct_nigeria` = NULLIF(@pct_nigeria, ''),
    `pct_russia` = NULLIF(@pct_russia, ''),
    `pct_qatar` = NULLIF(@pct_qatar, ''),
    `pct_estados_unidos` = NULLIF(@pct_estados_unidos, ''),
    `pct_outros` = NULLIF(@pct_outros, ''),
    `pct_trinidade_tobago` = NULLIF(@pct_trinidade_tobago, '');

LOAD DATA LOCAL INFILE '/Users/ruimendes/AMestre/AD/ETL_REN_DW/ren_tables/gas_underground_storage_daily.csv'
INTO TABLE stg_underground
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(@date, @extracao, @existencias, @percentagem, @injecao)
SET `date` = NULLIF(@date, ''),
    `extracao` = NULLIF(@extracao, ''),
    `existencias` = NULLIF(@existencias, ''),
    `percentagem` = NULLIF(@percentagem, ''),
    `injecao` = NULLIF(@injecao, '');
