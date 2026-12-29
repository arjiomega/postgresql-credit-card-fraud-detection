import os

import psycopg2


def get_connection():
    return psycopg2.connect(
        host=os.getenv("DB_HOST", "pgml"),
        port=os.getenv("DB_PORT", "5432"),
        dbname=os.getenv("DB_NAME", "postgresml"),
        user=os.getenv("DB_USER", "postgresml"),
        password=os.getenv("DB_PASSWORD", "postgresml"),
    )
