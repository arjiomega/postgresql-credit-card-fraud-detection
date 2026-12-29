
-- Dashboard view 1: Overall transaction metrics
CREATE OR REPLACE VIEW fraud.dashboard_summary AS
SELECT
    COUNT(*) AS total_transactions,

    COUNT(*) FILTER (
        WHERE is_fraud_predicted = TRUE
    ) AS predicted_fraud_transactions,

    COUNT(*) FILTER (
        WHERE is_fraud_predicted = FALSE
    ) AS predicted_legitimate_transactions,

    COUNT(*) FILTER (
        WHERE is_fraud_predicted IS NULL
    ) AS unscored_transactions,

    ROUND(
        AVG(fraud_probability)::NUMERIC,
        4
    ) AS average_fraud_probability,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE is_fraud_predicted = TRUE
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS predicted_fraud_percentage

FROM fraud.transactions;



-- Dashboard view 2: Fraud risk distribution
CREATE OR REPLACE VIEW fraud.dashboard_risk_distribution AS
SELECT
    CASE
        WHEN fraud_probability >= 0.80 THEN 'High'
        WHEN fraud_probability >= 0.40 THEN 'Medium'
        ELSE 'Low'
    END AS risk_level,

    COUNT(*) AS transaction_count

FROM fraud.transactions
WHERE fraud_probability IS NOT NULL
GROUP BY
    CASE
        WHEN fraud_probability >= 0.80 THEN 'High'
        WHEN fraud_probability >= 0.40 THEN 'Medium'
        ELSE 'Low'
    END;



-- Dashboard view 3: Recent transactions
CREATE OR REPLACE VIEW fraud.dashboard_recent_transactions AS
SELECT
    id,
    "Time",
    "Amount",
    fraud_probability,
    is_fraud_predicted,
    scored_at,
    is_fraud_confirmed
FROM fraud.transactions
ORDER BY scored_at DESC NULLS LAST, id DESC;
