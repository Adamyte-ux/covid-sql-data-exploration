USE COVID19STATS;
GO

/*
    COVID-19 Data Exploration Project
    Database: COVID19STATS
    Tools: SQL Server / SSMS

    Tables:
    - dbo.CovidDeaths
    - dbo.[CovidVaccinations$]
*/

/* ============================================================
   1. CASES AND DEATHS
   ============================================================ */

-- 1.1 Case fatality percentage by country and date
SELECT
    dea.country,
    dea.[date],
    ROUND(
        100.0 * TRY_CONVERT(decimal(18,2), dea.total_deaths)
        / NULLIF(TRY_CONVERT(decimal(18,2), dea.total_cases), 0),
        2
    ) AS case_fatality_percentage
FROM dbo.CovidDeaths AS dea
WHERE dea.continent IS NOT NULL
ORDER BY dea.country, dea.[date];


-- 1.2 Percentage of the population infected by country and date
SELECT
    dea.country,
    dea.[date],
    ROUND(
        100.0 * TRY_CONVERT(decimal(18,2), dea.total_cases)
        / NULLIF(TRY_CONVERT(decimal(18,2), dea.population), 0),
        2
    ) AS percent_population_infected
FROM dbo.CovidDeaths AS dea
WHERE dea.continent IS NOT NULL
ORDER BY dea.country, dea.[date];


-- 1.3 Countries with the highest recorded infection count
SELECT TOP 20
    dea.country,
    MAX(TRY_CONVERT(decimal(18,2), dea.total_cases)) AS highest_infection_count
FROM dbo.CovidDeaths AS dea
WHERE dea.continent IS NOT NULL
GROUP BY dea.country
ORDER BY highest_infection_count DESC;


-- 1.4 Countries with the highest infection rate compared with population
SELECT TOP 10
    dea.country,
    ROUND(
        MAX(
            100.0 * TRY_CONVERT(decimal(18,2), dea.total_cases)
            / NULLIF(TRY_CONVERT(decimal(18,2), dea.population), 0)
        ),
        2
    ) AS highest_percent_population_infected
FROM dbo.CovidDeaths AS dea
WHERE dea.continent IS NOT NULL
GROUP BY dea.country
ORDER BY highest_percent_population_infected DESC;


-- 1.5 Countries with the highest total death count
SELECT TOP 10
    dea.country,
    MAX(TRY_CONVERT(decimal(18,2), dea.total_deaths)) AS highest_country_deaths
FROM dbo.CovidDeaths AS dea
WHERE dea.continent IS NOT NULL
GROUP BY dea.country
ORDER BY highest_country_deaths DESC;


-- 1.6 Continents with the highest total death count
SELECT TOP 3
    dea.continent,
    MAX(TRY_CONVERT(decimal(18,2), dea.total_deaths)) AS highest_continent_deaths
FROM dbo.CovidDeaths AS dea
WHERE dea.continent IS NOT NULL
GROUP BY dea.continent
ORDER BY highest_continent_deaths DESC;


/* ============================================================
   2. GLOBAL NUMBERS
   ============================================================ */

-- Global totals based on daily figures
SELECT
    SUM(TRY_CONVERT(decimal(18,2), dea.new_cases)) AS total_cases_worldwide,
    SUM(TRY_CONVERT(decimal(18,2), dea.new_deaths)) AS total_deaths_worldwide,
    ROUND(
        100.0 * SUM(TRY_CONVERT(decimal(18,2), dea.new_deaths))
        / NULLIF(SUM(TRY_CONVERT(decimal(18,2), dea.new_cases)), 0),
        2
    ) AS global_case_fatality_percentage
FROM dbo.CovidDeaths AS dea
WHERE dea.continent IS NOT NULL;


/* ============================================================
   3. VACCINATION ANALYSIS
   ============================================================ */

-- 3.1 New vaccinations by country and date
SELECT
    dea.country,
    dea.[date],
    dea.population,
    TRY_CONVERT(decimal(18,2), vac.new_vaccinations) AS new_vaccinations
FROM dbo.CovidDeaths AS dea
INNER JOIN dbo.[CovidVaccinations$] AS vac
    ON dea.country = vac.location
    AND dea.[date] = vac.[date]
WHERE dea.continent IS NOT NULL
  AND vac.new_vaccinations IS NOT NULL
ORDER BY dea.country, dea.[date];


-- 3.2 Running vaccination total by country
SELECT
    vac.location,
    vac.[date],
    TRY_CONVERT(decimal(18,2), vac.new_vaccinations) AS new_vaccinations,
    SUM(TRY_CONVERT(decimal(18,2), vac.new_vaccinations)) OVER
    (
        PARTITION BY vac.location
        ORDER BY vac.[date]
        ROWS UNBOUNDED PRECEDING
    ) AS running_vaccination_doses
FROM dbo.[CovidVaccinations$] AS vac
WHERE vac.new_vaccinations IS NOT NULL
ORDER BY vac.location, vac.[date];


-- 3.3 Top countries by vaccination doses per 100 people
;WITH VaccinationProgress AS
(
    SELECT
        vac.location,
        dea.[date],
        TRY_CONVERT(decimal(18,2), dea.population) AS population,
        TRY_CONVERT(decimal(18,2), vac.new_vaccinations) AS new_vaccinations,
        SUM(TRY_CONVERT(decimal(18,2), vac.new_vaccinations)) OVER
        (
            PARTITION BY vac.location
            ORDER BY dea.[date]
            ROWS UNBOUNDED PRECEDING
        ) AS running_vaccination_doses
    FROM dbo.CovidDeaths AS dea
    INNER JOIN dbo.[CovidVaccinations$] AS vac
        ON dea.country = vac.location
        AND dea.[date] = vac.[date]
    WHERE dea.continent IS NOT NULL
      AND vac.new_vaccinations IS NOT NULL
)
SELECT TOP 10
    location,
    ROUND(
        MAX(
            100.0 * running_vaccination_doses
            / NULLIF(population, 0)
        ),
        2
    ) AS vaccination_doses_per_100_people
FROM VaccinationProgress
GROUP BY location
ORDER BY vaccination_doses_per_100_people DESC;


/* ============================================================
   4. NOTES
   ============================================================

-- vaccination_doses_per_100_people measures cumulative doses per 100 people.
-- It is not necessarily the percentage of unique people vaccinated because
-- some people may receive more than one dose.
