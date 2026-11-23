# ДЗ-1 

## Описание источника
Для задания выбран источник REST API Open Meteo (исторические данные о погоде). Будем получать информацию в формате Json, парсить ее, а потом грузить ее в clickhouse для последующей аналитики. 

Источник выбран как один из наиболее очевидных вариантов получения данных через REST API с целью дальнейшей аналитики. 

Эндпоинт: https://archive-api.open-meteo.com/v1/archive

## Схема данных источника 
Получаем данные в виде json: местоположение, единицы измерения, почасовые погодные наблюдения. 

Отслеживаем следующие показатели: 
- time String (дата и время в utc)
- temperature_2m Float (температура воздуха)
- relative_humidity_2m Int (относительная влажность) 
- precipitation Float(осадки в мм) 
- wind_speed_10m Float (скорость ветра) 
- pressure_msl Float (атмосферное давление) 
- cloud_cover Int (облачность) 

Получаем данные из Новосибирска за период с 1 по 7 января 2025 года. Данные почасовые, следовательно, получили 168 наблюдений. 

Пример фрагмента: 
```json
    {
    "hourly": {
        "time": ["2025-01-01T00:00", "2025-01-01T01:00"],
        "temperature_2m": [-14.1, -17.2],
        "relative_humidity_2m": [88, 85],
        "precipitation": [0.0, 0.0],
        "wind_speed_10m": [6.9, 6.6],
        "pressure_msl": [1028.5, 1029.5],
        "cloud_cover": [100, 100]
    }
    }
```

Далее парсим их и записываем в clickhouse в табличном виде. 

## Схема целевой таблицы

Выбор базы обоснован целями - кликхаус ориентирован на аналитические запросы и эффективную обраблотку больших наборов данных. 

DDL таблицы для наглядности: 

```sql
-- weather.weather_hourly definition

CREATE TABLE weather.weather_hourly
(

    `time` DateTime('UTC'),

    `temperature_2m` Float64,

    `relative_humidity_2m` Float64,

    `precipitation` Float64,

    `wind_speed_10m` Float64,

    `pressure_msl` Float64,

    `cloud_cover` Float64,

    `latitude` Float64,

    `longitude` Float64
)
ENGINE = MergeTree
ORDER BY (latitude,
 longitude,
 time)
SETTINGS index_granularity = 8192;
```

Используем движок MergeTree (стандарно для КХ) с сортировкой по координатам и времени 

## Архитектура пайплайна 

Последовательно: 
1) Загрузка данных через REST API Open-Meteo в формате JSON
2) Данные из формата JSON трансформируем в Dict, а после - в Dataframe 
3) Обрабатываем признак времени из String в Datetime 
4) Добавляем параметры координат: широту и долготу 
5) Предварительно делаем truncate table для очистки таблицы (обработка случая повторного запуска ноутбука)
6) Загружаем данные в таблицу через clickhouse-connect 
7) Проверяем факт записи (количество строк + вывод первых 5 записей)

Схема: 


```mermaid
flowchart TD
    A["Open-Meteo REST API"] -->|JSON| B["Jupyter Notebook / Python"]
    B --> C["Extract"]
    C --> D["Transform / pandas"]
    D --> E["Load / clickhouse-connect"]
    E --> F[("ClickHouse")]
    F --> G["SQL-проверка"]
```




## Как запустить 
Предусловия: 
- Docker
- Python 3.10

Действия выполняются из папки hw-1. Создаем и активируем виртуальное окружение: 
``` bash
python3 -m venv .venv  
```
``` bash
source .venv/bin/activate 
```

1. Ставим библиотеки 
``` bash
pip install -r requirements.txt 
```

2. Создаем .env от .env.example 
``` bash
cp .env.example .env 
```

3. Запускаем контейнер кликхауса: 
``` bash
docker compose up -d
 ```
После запуска должна появиться база weather с таблицей weather_hourly 
4. Переходим в Jupyter notebook 
``` bash
jupyter notebook
 ```
5. Открывать в браузере notebooks/etl.ipynb и заппустить последовательно все ячейки. 
После этого можно смотреть результат выгрузки в КХ: 
``` sql
SELECT COUNT(*) FROM weather.weather_hourly
 ```

В итоге получили 168 строк с данными о погоде в Новосибирске с 1 по 7 января 2025 года (ежечасные) 

## Результат 
В результате выполнения ETL-пайплайна в таблицу `weather.weather_hourly` загрузили 168 строк наблюдений
Результат также зафиксирован в виде скриншота по пути: 
hw-1/images/etl-result.png

![Результат выполнения ETL](images/etl-result.png)

## Что можно улучшить 
Для непрерывного получения данных в большом объеме можно было бы подключить RabbitMq и выгружать данные пачками по очередям для распределения нагрузки 
