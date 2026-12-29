from contextlib import closing

from db import get_connection


def predict_transaction(features):
    columns = ['"Time"'] + [f'"V{i}"' for i in range(1, 29)] + ['"Amount"']

    placeholders = ", ".join(["%s"] * len(columns))
    column_names = ", ".join(columns)

    query = f"""
        INSERT INTO fraud.transactions ({column_names})
        VALUES ({placeholders})
        RETURNING
            id,
            fraud_probability,
            is_fraud_predicted,
            scored_at;
    """

    values = [features["Time"]]
    values.extend(features[f"V{i}"] for i in range(1, 29))
    values.append(features["Amount"])

    with closing(get_connection()) as conn, conn, conn.cursor() as cursor:
        cursor.execute(query, values)
        result = cursor.fetchone()

    return {
        "id": result[0],
        "fraud_probability": result[1],
        "is_fraud_predicted": result[2],
        "scored_at": result[3],
    }
