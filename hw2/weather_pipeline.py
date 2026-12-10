from pathlib import Path
from shutil import copyfile 
import json
from datetime import date, datetime, timezone 

BASE_DIR = Path(__file__).resolve().parent


# проверка качества даннвх. проверим, на параметрах влажности и количества осадков
def check_weather(day: str):
    path = BASE_DIR / "raw" / f"{day}.json"
    hourly = json.loads(path.read_text())['hourly']

    for humidity in hourly['relative_humidity_2m']:
        if not 0 <= humidity <= 100:
            raise ValueError(f'некорректное значение влажности')
        
    for precipitation in hourly['precipitation']: 
        if precipitation < 0: 
            raise ValueError(f'некорректное значение осадков')
        
    print(f"{day}: влажность и осадки в порядке")


def prepare_rows(day: str): 
    path = BASE_DIR / "raw" / f"{day}.json"
    data = json.loads(path.read_text())
    hourly = data['hourly']
    rows = []

    for i, time in enumerate(hourly['time']): 
        rows.append((
            datetime.fromisoformat(time).replace(tzinfo=timezone.utc),
            data['latitude'], 
            data['longitude'],
            hourly['temperature_2m'][i],
            hourly['relative_humidity_2m'][i],
            hourly['precipitation'][i],
            hourly['wind_speed_10m'][i],
            hourly['pressure_msl'][i],
            hourly['cloud_cover'][i]
        ))

    return rows


def load_ods(day: str, client): 
    rows = prepare_rows(day)
    client.command("TRUNCATE TABLE ods.weather_hourly_stage")
    client.insert("ods.weather_hourly_stage", rows)
    client.command("""
                    ALTER TABLE ods.weather_hourly
                    REPLACE PARTITION {day:Date} FROM ods.weather_hourly_stage
                    """,
                   parameters={"day": day})
    

def load_raw(day: str, package: str = "original"):
    folder = BASE_DIR / "sample_data"
    if package == "corrected":
        folder = folder / "corrected"

    source = folder / f"{day}.json"
    target = BASE_DIR / "raw" / f"{day}.json"

    target.parent.mkdir(exist_ok=True)
    copyfile(source, target)
    

def save_weather_batch(day: str, received_at: datetime, client):
    path = BASE_DIR / "raw" / f"{day}.json"

    client.insert(
        "raw.weather_batches",
        [[date.fromisoformat(day), received_at, path.read_text()]],
        column_names=["day", "received_at", "payload"],
    )