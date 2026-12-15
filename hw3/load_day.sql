CREATE TABLE IF NOT EXISTS mart.weather_daily_stage AS mart.weather_daily;

TRUNCATE TABLE mart.weather_daily_stage;

INSERT INTO mart.weather_daily_stage
    (day, latitude, longitude, avg_temperature, min_temperature,
     max_temperature, avg_humidity, total_precipitation)
SELECT
    toDate(time, 'UTC') AS day,
    latitude,
    longitude,
    avg(temperature_2m),
    min(temperature_2m),
    max(temperature_2m),
    avg(relative_humidity_2m),
    sum(precipitation)
FROM ods.weather_hourly
WHERE toDate(time, 'UTC') = {load_day:Date}
GROUP BY day, latitude, longitude;

ALTER TABLE mart.weather_daily
    REPLACE PARTITION {load_day:Date}
    FROM mart.weather_daily_stage;

SELECT *
FROM mart.weather_daily
WHERE day = {load_day:Date}
FORMAT Vertical;
