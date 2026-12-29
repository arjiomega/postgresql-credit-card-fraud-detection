from contextlib import closing

import pandas as pd
import plotly.express as px
import streamlit as st
from db import get_connection
from predict import predict_transaction

st.set_page_config(
    page_title="Credit Card Fraud Detection",
    page_icon="🛡️",
    layout="wide",
)

st.title("Credit Card Fraud Detection")
st.caption("Real-time transaction monitoring powered by PostgreSQL and PostgresML")


@st.cache_data(ttl=5)
def load_summary():
    with closing(get_connection()) as conn:
        return pd.read_sql_query(
            "SELECT * FROM fraud.dashboard_summary",
            conn,
        )


@st.cache_data(ttl=5)
def load_risk_distribution():
    with closing(get_connection()) as conn:
        return pd.read_sql_query(
            "SELECT * FROM fraud.dashboard_risk_distribution",
            conn,
        )


@st.cache_data(ttl=5)
def load_recent_transactions():
    with closing(get_connection()) as conn:
        return pd.read_sql_query(
            """
            SELECT *
            FROM fraud.dashboard_recent_transactions
            LIMIT 100
            """,
            conn,
        )


try:
    summary = load_summary()
    risk_data = load_risk_distribution()
    transactions = load_recent_transactions()

    if summary.empty:
        st.info("No transaction data is available yet.")
        st.stop()

    metrics = summary.iloc[0]

    # KPI cards
    col1, col2, col3, col4 = st.columns(4)

    col1.metric(
        "Total Transactions",
        f"{int(metrics['total_transactions']):,}",
    )

    col2.metric(
        "Predicted Fraud",
        f"{int(metrics['predicted_fraud_transactions']):,}",
    )

    col3.metric(
        "Predicted Legitimate",
        f"{int(metrics['predicted_legitimate_transactions']):,}",
    )

    fraud_percentage = metrics["predicted_fraud_percentage"]

    col4.metric(
        "Predicted Fraud Rate",
        f"{fraud_percentage:.2f}%" if pd.notna(fraud_percentage) else "N/A",
    )

    st.divider()

    # Risk distribution
    st.subheader("Fraud Risk Distribution")

    if not risk_data.empty:
        risk_order = ["Low", "Medium", "High"]
        risk_data["risk_level"] = pd.Categorical(
            risk_data["risk_level"],
            categories=risk_order,
            ordered=True,
        )
        risk_data = risk_data.sort_values("risk_level")

        fig = px.bar(
            risk_data,
            x="risk_level",
            y="transaction_count",
            labels={
                "risk_level": "Risk Level",
                "transaction_count": "Transactions",
            },
            title="Transactions by Risk Level",
        )

        st.plotly_chart(fig, use_container_width=True)
    else:
        st.info("No scored transactions are available.")

    st.divider()

    # Recent transactions
    st.subheader("Recent Transactions")

    if not transactions.empty:
        display_data = transactions.copy()

        display_data["fraud_probability"] = (
            display_data["fraud_probability"] * 100
        ).round(2)

        display_data = display_data.rename(
            columns={
                "id": "Transaction ID",
                "Time": "Transaction Time",
                "Amount": "Amount",
                "fraud_probability": "Fraud Probability (%)",
                "is_fraud_predicted": "Predicted Fraud",
                "scored_at": "Scored At",
                "is_fraud_confirmed": "Confirmed Fraud",
            }
        )

        st.dataframe(
            display_data,
            use_container_width=True,
            hide_index=True,
        )
    else:
        st.info("No transactions have been recorded yet.")

    st.caption("Dashboard data refreshes automatically every 5 seconds.")

    st.divider()

    st.subheader("Test a New Transaction")

    st.write(
        "Enter the 30 model features to submit a transaction "
        "for real-time fraud scoring."
    )

    with st.form("transaction_form"):
        time_value = st.number_input(
            "Time",
            min_value=0.0,
            value=100000.0,
        )

        amount = st.number_input(
            "Transaction Amount",
            min_value=0.0,
            value=100.0,
        )

        st.write("PCA Features (V1–V28)")

        feature_columns = st.columns(4)
        feature_values = {}

        for i in range(1, 29):
            with feature_columns[(i - 1) % 4]:
                feature_values[f"V{i}"] = st.number_input(
                    f"V{i}",
                    value=0.0,
                    format="%.6f",
                    key=f"new_V{i}",
                )

        submitted = st.form_submit_button("Submit Transaction for Prediction")

        if submitted:
            features = {
                "Time": time_value,
                "Amount": amount,
                **feature_values,
            }

            try:
                result = predict_transaction(features)

                st.success(f"Transaction #{result['id']} scored successfully.")

                st.metric(
                    "Fraud Probability", f"{result['fraud_probability'] * 100:.2f}%"
                )

                if result["is_fraud_predicted"]:
                    st.error("Model prediction: Potential Fraud")
                else:
                    st.success("Model prediction: Likely Legitimate")

                st.caption(f"Scored at: {result['scored_at']}")

                st.cache_data.clear()

            except Exception as error:
                st.error(f"Prediction failed: {error}")


except Exception as error:
    st.error("Unable to load dashboard data.")
    st.exception(error)
