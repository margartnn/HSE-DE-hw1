{{ config(
    materialized='table',
    engine='MergeTree()',
    order_by='(latitude, longitude, time, valid_from)'
) }}

with batches as (
    select
        day,
        received_at,
        row_number() over (
            partition by day order by received_at
        ) as batch_no,
        leadInFrame(toNullable(received_at), 1) over (
            partition by day order by received_at
            rows between unbounded preceding and unbounded following
        ) as next_batch_at
    from {{ source('raw', 'weather_batches') }} final
),

observations as (
    select
        w.latitude as latitude,
        w.longitude as longitude,
        w.time as time,
        w.temperature_2m as temperature_2m,
        w.received_at as received_at,
        b.next_batch_at as next_batch_at,
        b.batch_no - row_number() over (
            partition by w.latitude, w.longitude, w.time, w.temperature_2m
            order by w.received_at
        ) as version_group
    from {{ ref('stg_weather_hourly') }} as w
    inner join batches as b
        on toDate(w.time) = b.day and w.received_at = b.received_at
)

select
    latitude,
    longitude,
    time,
    temperature_2m,
    min(received_at) as valid_from,
    if(countIf(isNull(next_batch_at)) > 0, null, max(next_batch_at)) as valid_to,
    isNull(valid_to) as is_current
from observations
group by latitude, longitude, time, temperature_2m, version_group
