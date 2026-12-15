CREATE DATABASE IF NOT EXISTS mart;

CREATE TABLE IF NOT EXISTS mart.weather_daily
(
    day Date,
    latitude Float64,
    longitude Float64,
    avg_temperature Float64,
    min_temperature Float64,
    max_temperature Float64,
    avg_humidity Float64,
    total_precipitation Float64
)
ENGINE = MergeTree
PARTITION BY day
ORDER BY (day, latitude, longitude);
