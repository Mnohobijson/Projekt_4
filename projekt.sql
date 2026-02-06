-- primární tabulka

CREATE TABLE t_lukas_fojt_project_SQL_primary_final AS
WITH ceny AS (
    SELECT 
        p.category_code,
        pc.name AS category_name,
        EXTRACT(YEAR FROM p.date_from) AS rok,
        AVG(p.value) AS avg_price
    FROM czechia_price p
    JOIN czechia_price_category pc 
        ON p.category_code = pc.code
    GROUP BY p.category_code, pc.name, rok
),
mzdy AS (
    SELECT 
        payroll_year AS rok,
        AVG(value) AS avg_wage
    FROM czechia_payroll
    WHERE value_type_code = 5958
      AND calculation_code = 100
    GROUP BY payroll_year
)
SELECT 
    c.category_code,
    c.category_name,
    c.rok,
    c.avg_price,
    m.avg_wage,
    m.avg_wage / c.avg_price AS units_affordable
FROM ceny c
JOIN mzdy m USING (rok);

-- ověření primární tabulky

select *
from t_lukas_fojt_project_SQL_primary_final;

-- sekundární tabulka

CREATE TABLE t_lukas_fojt_project_SQL_secondary_final AS
WITH econ AS (
    SELECT 
        country,
        year,
        gdp,
        population,
        gini,
        taxes,
        fertility,
        mortaliy_under5,
        gdp / NULLIF(population, 0) AS gdp_per_capita
    FROM economies
    WHERE year IS NOT NULL
),
info AS (
    SELECT 
        country,
        capital_city,
        currency_name,
        region_in_world
    FROM countries
)
SELECT 
    e.country,
    e.year,
    e.gdp,
    e.population,
    e.gini,
    e.taxes,
    e.fertility,
    e.mortaliy_under5,
    e.gdp_per_capita,
    i.capital_city,
    i.currency_name,
    i.region_in_world
FROM econ e
LEFT JOIN info i
    ON e.country = i.country;

-- Je tam překlep v názvu přímo v databázi. Chybí tam t. Místo mortality_under5 je tam mortaliy_under5.

-- ověření sekundární tabulky

select *
from t_lukas_fojt_project_SQL_secondary_final;

-- 1. Rostou v průběhu let mzdy ve všech odvětvích, nebo v některých klesají?

-- porovnání mzdy mezi nejmladším a nejstrším rokem v odvětví.

WITH mzdy AS (
    SELECT 
        industry_branch_code,
        payroll_year,
        AVG(value) AS avg_wage
    FROM czechia_payroll
    WHERE value_type_code = 5958  -- průměrná mzda
      AND calculation_code = 100  -- přepočtené osoby
    GROUP BY industry_branch_code, payroll_year
),
porovnani AS (
    SELECT 
        industry_branch_code,
        FIRST_VALUE(avg_wage) OVER (PARTITION BY industry_branch_code ORDER BY payroll_year) AS first_wage,
        LAST_VALUE(avg_wage) OVER (PARTITION BY industry_branch_code ORDER BY payroll_year 
            ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS last_wage
    FROM mzdy
)
SELECT DISTINCT
    industry_branch_code,
    first_wage,
    last_wage,
    last_wage - first_wage AS change,
    CASE WHEN last_wage > first_wage THEN 'ROSTE'
         WHEN last_wage < first_wage THEN 'KLESÁ'
         ELSE 'STEJNÁ'
    END AS trend
FROM porovnani
ORDER BY change;

-- Vývoj mzdy v průbehu let podle období.

WITH wages AS (
    SELECT 
        cp.payroll_year AS rok,
        ib.name AS odvetvi,
        AVG(cp.value) AS avg_wage
    FROM czechia_payroll cp
    JOIN czechia_payroll_industry_branch ib 
        ON cp.industry_branch_code = ib.code
    WHERE cp.value_type_code = 5958      
      AND cp.calculation_code = 100      
    GROUP BY cp.payroll_year, ib.name
),
yoy AS (
    SELECT 
        rok,
        odvetvi,
        avg_wage,
        LAG(avg_wage) OVER (PARTITION BY odvetvi ORDER BY rok) AS prev_wage
    FROM wages
)
SELECT 
    rok,
    odvetvi,
    avg_wage,
    (avg_wage - prev_wage) AS wage_change,
    (avg_wage - prev_wage) / prev_wage * 100 AS wage_change_pct
FROM yoy
WHERE prev_wage IS NOT NULL
ORDER BY odvetvi, rok;

-- Kdybychom porovnali první a poslední rok, tak bychom mohli říct, že v průběhu let ve všech odvětvých mzdy rostly, ale když se podíváme na průběh, tak některá odvětvý měli v nějakých letech i pokles.

-- 2. Kolik litrů mléka a kg chleba lze koupit v prvním a posledním období?

SELECT 
    rok,
    AVG(avg_price) AS avg_food_price
FROM t_lukas_fojt_project_SQL_primary_final
GROUP BY rok
ORDER BY rok;

WITH bounds AS (
    SELECT 
        MIN(rok) AS first_year,
        MAX(rok) AS last_year
    FROM t_lukas_fojt_project_SQL_primary_final
)
SELECT 
    p.category_code,
    p.category_name,
    p.rok,
    p.units_affordable
FROM t_lukas_fojt_project_SQL_primary_final p
JOIN bounds b 
    ON p.rok IN (b.first_year, b.last_year)
WHERE p.category_code IN (111301, 114201) 
ORDER BY p.category_code, p.rok;

-- V prním období šlo koupit 1257,18l mléka a 1403,97 kg chleba. V posledním období šlo koupit 1317,37l mléka a 1611,26 kg chleba. První odboí je rok 2026 a psolední 2018.

-- 3️. Která kategorie potravin zdražuje nejpomaleji

WITH price_yoy AS (
    SELECT 
        category_code,
        category_name,
        rok,
        avg_price,
        LAG(avg_price) OVER (PARTITION BY category_code ORDER BY rok) AS prev_price
    FROM t_lukas_fojt_project_SQL_primary_final
),
growth AS (
    SELECT 
        category_code,
        category_name,
        AVG((avg_price - prev_price) / prev_price * 100) AS avg_yoy_growth
    FROM price_yoy
    WHERE prev_price IS NOT NULL
    GROUP BY category_code, category_name
)
SELECT *
FROM growth
ORDER BY avg_yoy_growth ASC
LIMIT 1;

-- Nejpomaleji zdražovala kategorie 118101 (Cukr krystalový) respektive dokonce zlevňovala skoro o 2% ročně.

-- 4. Existuje rok, kdy ceny rostly o >10 % více než mzdy?

WITH yearly AS (
    SELECT 
        rok,
        AVG(avg_price) AS avg_price,
        AVG(avg_wage) AS avg_wage
    FROM t_lukas_fojt_project_SQL_primary_final
    GROUP BY rok
),
yoy AS (
    SELECT 
        rok,
        avg_price,
        avg_wage,
        LAG(avg_price) OVER (ORDER BY rok) AS prev_price,
        LAG(avg_wage) OVER (ORDER BY rok) AS prev_wage
    FROM yearly
),
diffs AS (
    SELECT 
        rok,
        (avg_price - prev_price) / prev_price * 100 AS yoy_price,
        (avg_wage - prev_wage) / prev_wage * 100 AS yoy_wage,
        ((avg_price - prev_price) / prev_price * 100) -
        ((avg_wage - prev_wage) / prev_wage * 100) AS diff
    FROM yoy
    WHERE prev_price IS NOT NULL AND prev_wage IS NOT NULL
)
SELECT *
FROM diffs
WHERE diff > 10
ORDER BY rok;

-- Takový rok neexistuje.

-- 5. Má HDP vliv na změny mezd a cen potravin

WITH cz_primary AS (
    SELECT 
        rok,
        AVG(avg_price) AS avg_price,
        AVG(avg_wage) AS avg_wage
    FROM t_lukas_fojt_project_SQL_primary_final
    GROUP BY rok
),
cz_gdp AS (
    SELECT 
        year AS rok,
        gdp
    FROM t_lukas_fojt_project_SQL_secondary_final
    WHERE country = 'Czech Republic'
),
data AS (
    SELECT 
        p.rok,
        p.avg_price,
        p.avg_wage,
        g.gdp
    FROM cz_primary p
    JOIN cz_gdp g USING (rok)
)
SELECT 
    corr(gdp, avg_wage) AS corr_gdp_wage,
    corr(gdp, avg_price) AS corr_gdp_price
FROM data;

-- Ano, HDP má vliv jak na změny mezd, tak na změny cen potravin.


