SELECT *
FROM covid_vaccinations
LIMIT 10;


SELECT *
FROM covid_deaths
LIMIT 10;

-- Alter covid_deaths table and add new columns: code and continent
ALTER TABLE covid_deaths
ADD COLUMN code TEXT,
ADD COLUMN continent TEXT;

UPDATE covid_deaths d
SET code=v.code,
	continent=v.continent
FROM covid_vaccinations v
WHERE d.country=v.country 
	AND d.date=v.date;

-- Look at the updated table
SELECT *
FROM covid_deaths
WHERE continent IS NOT NULL;

-- Select only columns you want
SELECT country, date, total_cases, new_cases, total_deaths, population
FROM covid_deaths;

-- Looking at total cases vs total deaths
-- Shows the death percentage after contracting covid 
SELECT country,
	date,
	NULLIF(total_cases, 0) AS total_cases,
	NULLIF(total_deaths, 0) AS total_deaths,
	(total_deaths/NULLIF(total_cases, 0)) * 100 AS death_percentages
FROM covid_deaths;

-- Getting the highest death percentages per country and year
SELECT country,
	EXTRACT (YEAR FROM date) AS year,
	MAX(total_cases) AS total_cases,
	MAX(total_deaths) AS total_deaths, 
	(MAX(total_deaths) / NULLIF(MAX(total_cases), 0)) * 100 AS death_percentages
FROM covid_deaths cd
GROUP BY country,year
ORDER BY country, year;

-- Total cases vs population
-- Shows what percentage of the population had covid
SELECT country,
	date,
	population,
	total_cases,
	(total_cases/population) * 100 AS population_percentage_infected
FROM covid_deaths
ORDER BY country, date;

-- Shows countries with highest infection rate
SELECT continent,
	country,
	population,
	MAX(total_cases) AS max_cases,
	MAX(total_cases/population) * 100 AS population_percentage_infected
FROM covid_deaths
GROUP BY continent, country, population
ORDER BY population_percentage_infected DESC;


-- Shows countries with highest death counts
SELECT country,
	MAX(total_deaths) AS total_death_count
FROM covid_deaths
WHERE continent IS NOT NULL
	AND total_deaths IS NOT NULL
GROUP BY country
ORDER BY total_death_count DESC;


-- BREAK IT DOWN BY CONTINENT
-- Showing continents with highest death count

SELECT continent,
	MAX(total_deaths) AS total_death_count
FROM covid_deaths
WHERE continent IS NOT NULL
	AND total_deaths IS NOT NULL
GROUP BY continent
ORDER BY total_death_count DESC;

-- Alternatively, get the values where continent is null. More precise & correct
SELECT country,
	MAX(total_deaths) AS total_death_count
FROM covid_deaths
WHERE continent IS NULL
	AND total_deaths IS NOT NULL
GROUP BY country
ORDER BY total_death_count DESC;

-- GLOBAL COUNTS

-- Showing death percentage per day
SELECT date, SUM(new_cases) AS total_cases,
	SUM(new_deaths) AS total_deaths,
	(SUM(new_deaths) / NULLIF(SUM(new_cases),0)) * 100 AS death_percentage
FROM covid_deaths
WHERE continent IS NOT NULL
GROUP BY date
ORDER BY date;

-- Shows total death percentage globally
SELECT SUM(new_cases) AS total_cases,
	SUM(new_deaths) AS total_deaths,
	(SUM(new_deaths) / NULLIF(SUM(new_cases),0)) * 100 AS death_percentage
FROM covid_deaths
WHERE continent IS NOT NULL;
	
-- LOOK AT VACCINATION TABLE

--Join both tables
SELECT *
FROM covid_deaths dea
JOIN covid_vaccinations vac
	ON dea.country = vac.country
	AND dea.date = vac.date;

-- Looking at Total Population vs Vaccinations
SELECT dea.continent, dea.country, dea.date, dea.population, vac.new_vaccinations
FROM covid_deaths dea
JOIN covid_vaccinations vac
	ON dea.country = vac.country
	AND dea.date = vac.date
WHERE dea.continent IS NOT NULL
ORDER BY  dea.country, dea.date;

-- Shows the cumulative sum of vaccinations

-- Uisng CTE
WITH PopvsVac AS 
	(SELECT dea.continent, dea.country, dea.date, dea.population, vac.new_vaccinations,
		SUM(new_vaccinations) OVER(PARTITION BY dea.country ORDER BY dea.country, dea.date) AS cum_total_vaccinations
	FROM covid_deaths dea
	JOIN covid_vaccinations vac
		ON dea.country = vac.country
		AND dea.date = vac.date
	WHERE dea.continent IS NOT NULL
	ORDER BY  dea.country, dea.date)

SELECT *,
	(cum_total_vaccinations/population) AS percentage_vac
FROM PopvsVac;


-- Using TEMP Table

DROP TABLE IF EXISTS percentage_pop_vac;

CREATE TEMP TABLE percentage_pop_vac AS
	(SELECT dea.continent, 
		dea.country, 
		dea.date, 
		dea.population, 
		vac.new_vaccinations,
		SUM(new_vaccinations) OVER(PARTITION BY dea.country ORDER BY dea.country, dea.date) AS cum_total_vaccinations
	FROM covid_deaths dea
	JOIN covid_vaccinations vac
		ON dea.country = vac.country
		AND dea.date = vac.date
	WHERE dea.continent IS NOT NULL
	)

SELECT *
FROM percentage_pop_vac;

SELECT *,
	(cum_total_vaccinations/population) AS percentage_vac
FROM percentage_pop_vac;

-- Create a view of the same
DROP VIEW IF EXISTS PercentagePopVac;

CREATE VIEW PercentagePopVac AS
SELECT dea.continent, 
		dea.country, 
		dea.date, 
		dea.population, 
		vac.new_vaccinations,
		SUM(new_vaccinations) OVER(PARTITION BY dea.country ORDER BY dea.country, dea.date) AS cum_total_vaccinations
FROM covid_deaths dea
JOIN covid_vaccinations vac
	ON dea.country = vac.country
	AND dea.date = vac.date
WHERE dea.continent IS NOT NULL;

SELECT *
FROM PercentagePopVac;