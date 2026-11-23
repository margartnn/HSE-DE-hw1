CREATE DATABASE IF NOT EXISTS weather;

CREATE TABLE IF NOT EXISTS weather.weather_hourly
(
    time DateTime('UTC'),
    temperature_2m Float64,
    relative_humidity_2m Float64,
    precipitation Float64,
    wind_speed_10m Float64,
    pressure_msl Float64,
    cloud_cover Float64,
    latitude Float64,
    longitude Float64
)
ENGINE = MergeTree
ORDER BY (latitude, longitude, time);
