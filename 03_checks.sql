-- 03_checks.sql: verificacoes
USE dw_ren;
SELECT 'Production' tabela, COUNT(*) linhas FROM Production
UNION ALL SELECT 'InstalledCapacity', COUNT(*) FROM InstalledCapacity
UNION ALL SELECT 'LNGBalance', COUNT(*) FROM LNGBalance
UNION ALL SELECT 'LNGStock', COUNT(*) FROM LNGStock
UNION ALL SELECT 'RNTGBalance', COUNT(*) FROM RNTGBalance
UNION ALL SELECT 'RNTGStock', COUNT(*) FROM RNTGStock
UNION ALL SELECT 'EnergyImports', COUNT(*) FROM EnergyImports
UNION ALL SELECT 'UndergroundStock', COUNT(*) FROM UndergroundStock
UNION ALL SELECT 'Time', COUNT(*) FROM `Time`;

-- energia 2024 por tipo de fonte (TWh)
SELECT s.source_type, ROUND(SUM(f.energy_produced)/1e6, 2) AS TWh
FROM Production f JOIN Source s USING (sourceKey) JOIN `Time` t USING (timeKey)
WHERE t.year = 2024 GROUP BY s.source_type;

-- colunas por tabela
SELECT table_name, GROUP_CONCAT(column_name ORDER BY ordinal_position) colunas
FROM information_schema.columns
WHERE table_schema = 'dw_ren' AND table_name NOT LIKE 'stg\_%' GROUP BY table_name;
