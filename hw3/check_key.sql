SELECT throwIf(
    count() = 0 OR count() != uniqExact(day, latitude, longitude),
    'Weather mart is empty or contains duplicate keys'
) AS key_check
FROM mart.weather_daily;

