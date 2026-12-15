WITH hourly_totals AS (
    SELECT
        toDate(time, 'UTC') AS day,
        latitude,
        longitude,
        sum(precipitation) AS expected_mm
    FROM ods.weather_hourly
    GROUP BY day, latitude, longitude
)
SELECT throwIf(
    countIf(
        isNull(h.expected_mm)
        OR isNull(m.total_precipitation)
        OR abs(h.expected_mm - m.total_precipitation) > 0.000001
    ) > 0,
    'Daily precipitation does not match hourly data'
) AS precipitation_check
FROM hourly_totals AS h
FULL OUTER JOIN mart.weather_daily AS m
    USING (day, latitude, longitude)
SETTINGS join_use_nulls = 1;
