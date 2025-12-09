CREATE OR REPLACE WAREHOUSE FINAL_WH
  WAREHOUSE_SIZE = 'XSMALL'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE;

USE WAREHOUSE FINAL_WH;

CREATE OR REPLACE DATABASE BIGDATA_FINAL;

CREATE OR REPLACE SCHEMA BIGDATA_FINAL.CRYPTO_APP;

USE DATABASE BIGDATA_FINAL;
USE SCHEMA CRYPTO_APP;
USE WAREHOUSE FINAL_WH;

SELECT
  CURRENT_DATABASE()   AS DB,
  CURRENT_SCHEMA()     AS SCHEMA,
  CURRENT_WAREHOUSE()  AS WH;
USE DATABASE BIGDATA_FINAL;
USE SCHEMA CRYPTO_APP;
USE WAREHOUSE FINAL_WH;

CREATE OR REPLACE TABLE COINGECKO_RAW (
  INGESTED_AT TIMESTAMP_NTZ,
  RAW_VARIANT VARIANT
);

CREATE OR REPLACE TABLE COINGECKO_MARKET (
  ID STRING,
  SYMBOL STRING,
  NAME STRING,
  CURRENT_PRICE FLOAT,
  MARKET_CAP FLOAT,
  MARKET_CAP_RANK INTEGER,
  TOTAL_VOLUME FLOAT,
  HIGH_24H FLOAT,
  LOW_24H FLOAT,
  PRICE_CHANGE_24H FLOAT,
  PRICE_CHANGE_PCT_24H FLOAT,
  CIRCULATING_SUPPLY FLOAT,
  TOTAL_SUPPLY FLOAT,
  ATH FLOAT,
  ATH_CHANGE_PCT FLOAT,
  LAST_UPDATED TIMESTAMP_NTZ,
  INGESTED_AT TIMESTAMP_NTZ
);

USE DATABASE BIGDATA_FINAL;
USE SCHEMA CRYPTO_APP;

SHOW TABLES;

SELECT * FROM KAGGLE_RAW LIMIT 10;

USE DATABASE BIGDATA_FINAL;
USE SCHEMA CRYPTO_APP;

CREATE OR REPLACE TABLE KAGGLE_CLEAN AS
SELECT
    C1  ::string                                AS show_id,
    C2  ::string                                AS type,
    C3  ::string                                AS title,
    C4  ::string                                AS director,
    C5  ::string                                AS cast,
    C6  ::string                                AS country,
    C7  ::string                                AS date_added_raw,
    TRY_TO_DATE(C7, 'MMMM DD, YYYY')           AS date_added,
    TRY_TO_NUMBER(C8)::int                     AS release_year,
    C9  ::string                                AS rating,
    C10 ::string                                AS duration,
    C11 ::string                                AS listed_in,
    C12 ::string                                AS description
FROM KAGGLE_RAW
WHERE C1 IS NULL OR C1 <> 'show_id';

SELECT * FROM KAGGLE_CLEAN LIMIT 10;



SELECT
    country,
    COUNT(*) AS num_titles
FROM KAGGLE_CLEAN
WHERE country IS NOT NULL
GROUP BY country
ORDER BY num_titles DESC
LIMIT 15;




SELECT
    release_year,
    type,
    COUNT(*) AS num_titles
FROM KAGGLE_CLEAN
WHERE release_year IS NOT NULL
GROUP BY release_year, type
ORDER BY release_year ASC, type;




WITH per_country_year AS (
    SELECT
        release_year,
        country,
        COUNT(*) AS num_titles
    FROM KAGGLE_CLEAN
    WHERE release_year IS NOT NULL
      AND country IS NOT NULL
    GROUP BY release_year, country
),
ranked AS (
    SELECT
        release_year,
        country,
        num_titles,
        RANK() OVER (
            PARTITION BY release_year
            ORDER BY num_titles DESC
        ) AS rnk
    FROM per_country_year
)
SELECT
    release_year,
    country,
    num_titles
FROM ranked
WHERE rnk = 1
ORDER BY release_year;

WITH exploded_genres AS (
    SELECT
        show_id,
        type,
        TRIM(value::string) AS genre
    FROM KAGGLE_CLEAN,
         LATERAL FLATTEN(INPUT => SPLIT(listed_in, ','))  -- explode genres
    WHERE listed_in IS NOT NULL
)

SELECT
    genre,
    COUNT(*) AS num_titles
FROM exploded_genres
GROUP BY genre
ORDER BY num_titles DESC
LIMIT 20;




WITH movie_only AS (
    SELECT
        title,
        rating,
        duration,
        TRY_TO_NUMBER(SPLIT_PART(duration, ' ', 1)) AS minutes
    FROM KAGGLE_CLEAN
    WHERE type = 'Movie'
      AND duration ILIKE '%min%'
),
rating_stats AS (
    SELECT
        rating,
        COUNT(*) AS num_movies,
        AVG(minutes) AS avg_duration_min,
        MIN(minutes) AS min_duration_min,
        MAX(minutes) AS max_duration_min
    FROM movie_only
    WHERE minutes IS NOT NULL
    GROUP BY rating
)





SELECT
    rating,
    num_movies,
    ROUND(avg_duration_min, 1) AS avg_duration_min,
    min_duration_min,
    max_duration_min
FROM rating_stats
ORDER BY avg_duration_min DESC;

WITH daily_counts AS (
    SELECT
        date_added,
        COUNT(*) AS titles_added
    FROM KAGGLE_CLEAN
    WHERE date_added IS NOT NULL
    GROUP BY date_added
),
growth AS (
    SELECT
        date_added,
        titles_added,
        SUM(titles_added) OVER (
            ORDER BY date_added
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS cumulative_titles
    FROM daily_counts
)
SELECT
    date_added,
    titles_added,
    cumulative_titles
FROM growth
ORDER BY date_added;

