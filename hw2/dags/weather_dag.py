import os
import subprocess
from datetime import datetime, timedelta, timezone

from airflow.sdk import DAG, Param, task
from weather_pipeline import check_weather, load_ods, load_raw, save_weather_batch


@task(task_id="load_ods")
def publish_weather(day: str, package: str):
    import clickhouse_connect

    hour = 10 if package == "corrected" else 9
    received_at = datetime.fromisoformat(day) + timedelta(days=1)
    received_at = received_at.replace(hour=hour, tzinfo=timezone.utc)

    client = clickhouse_connect.get_client(
        host="clickhouse",
        username=os.environ["CLICKHOUSE_USER"],
        password=os.environ["CLICKHOUSE_PASSWORD"],
        database="ods",
    )
    try:
        save_weather_batch(day, received_at, client)
        load_ods(day, client)
    finally:
        client.close()


@task
def run_dbt():
    subprocess.run(
        [
            "/home/airflow/dbt-venv/bin/dbt",
            "run",
            "--project-dir", "/opt/hw2/dbt",
            "--profiles-dir", "/opt/hw2/dbt",
            "--select", "+weather_temperature_history",
        ],
        check=True,
    )


with DAG(
    dag_id="weather_daily",
    schedule=None,
    params={
        "day": Param("2025-01-01", type="string", format="date"),
        "package": Param("original", enum=["original", "corrected"]),
    },
    max_active_runs=1,
    default_args={"retries": 1, "retry_delay": timedelta(seconds=10)},
) as dag:
    day = "{{ params.day }}"
    package = "{{ params.package }}"

    extract = task(load_raw)(day, package)
    check = task(check_weather)(day)
    publish = publish_weather(day, package)

    extract >> check >> publish >> run_dbt()