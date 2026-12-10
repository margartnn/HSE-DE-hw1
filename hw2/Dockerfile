FROM apache/airflow:3.1.5-python3.12

RUN pip install --no-cache-dir "apache-airflow==3.1.5" "clickhouse-connect==0.8.18"

RUN python -m venv /home/airflow/dbt-venv \
    && PIP_USER=false /home/airflow/dbt-venv/bin/python -m pip install \
       --no-cache-dir "dbt-core==1.9.8" "dbt-clickhouse==1.9.4"