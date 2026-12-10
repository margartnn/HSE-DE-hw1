{{ config(materialized='view') }}

with batches as (
    select
        received_at,
        JSONExtractFloat(payload, 'latitude') as latitude,
        JSONExtractFloat(payload, 'longitude') as longitude,
        JSONExtractRaw(payload, 'hourly') as hourly
    from {{ source('raw', 'weather_batches') }} final
),
observations as (
    select
        received_at,
        latitude,
        longitude,
        JSONExtract(hourly, 'time', 'Array(String)') as times,
        JSONExtract(hourly, 'temperature_2m', 'Array(Float64)') as temperatures,
        JSONExtract(hourly, 'relative_humidity_2m', 'Array(UInt8)') as humidities,
        JSONExtract(hourly, 'precipitation', 'Array(Float64)') as precipitation,
        JSONExtract(hourly, 'wind_speed_10m', 'Array(Float64)') as wind_speeds,
        JSONExtract(hourly, 'pressure_msl', 'Array(Float64)') as pressures,
        JSONExtract(hourly, 'cloud_cover', 'Array(UInt8)') as cloud_cover
    from batches
)
select
    received_at,
    latitude,
    longitude,
    parseDateTimeBestEffort(times[i], 'UTC') as time,
    temperatures[i] as temperature_2m,
    humidities[i] as relative_humidity_2m,
    precipitation[i] as precipitation_mm,
    wind_speeds[i] as wind_speed_10m,
    pressures[i] as pressure_msl,
    cloud_cover[i] as cloud_cover_pct
from observations
array join arrayEnumerate(times) as i
