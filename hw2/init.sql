CREATE DATABASE IF NOT EXISTS ods;

CREATE TABLE IF NOT EXISTS ods.weather_hourly
(
    time                 DateTime('UTC'),
    latitude             Float64,
    longitude            Float64,
    temperature_2m       Float64,
    relative_humidity_2m UInt8,
    precipitation        Float64,
    wind_speed_10m       Float64,
    pressure_msl         Float64,
    cloud_cover          UInt8
)
ENGINE = MergeTree
PARTITION BY toDate(time)
ORDER BY (latitude, longitude, time);

CREATE TABLE IF NOT EXISTS ods.weather_hourly_stage
AS ods.weather_hourly;



CREATE DATABASE IF NOT EXISTS raw;

CREATE TABLE IF NOT EXISTS raw.weather_batches
(
    day         Date,
    received_at DateTime('UTC'),
    payload     String
)
ENGINE = ReplacingMergeTree
ORDER BY (day, received_at);
