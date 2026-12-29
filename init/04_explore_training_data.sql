-- 1. Preview transactions
SELECT *
FROM fraud.training_transactions
LIMIT 10;

-- 2. Count transactions by class
SELECT
    "Class",
    COUNT(*) AS transaction_count
FROM fraud.training_transactions
GROUP BY "Class"
ORDER BY "Class";

-- 3. Explore transaction amounts by class
SELECT
    "Class",
    COUNT(*) AS total_transactions,
    ROUND(AVG("Amount")::NUMERIC, 2) AS average_amount,
    ROUND(MIN("Amount")::NUMERIC, 2) AS minimum_amount,
    ROUND(MAX("Amount")::NUMERIC, 2) AS maximum_amount,
    ROUND(
        PERCENTILE_CONT(0.5)
        WITHIN GROUP (ORDER BY "Amount")::NUMERIC,
        2
    ) AS median_amount
FROM fraud.training_transactions
GROUP BY "Class"
ORDER BY "Class";

-- 4. Explore transaction time range
SELECT
    MIN("Time") AS first_transaction_time,
    MAX("Time") AS last_transaction_time,
    ROUND(AVG("Time")::NUMERIC, 2) AS average_time
FROM fraud.training_transactions;

-- 5. Check feature ranges
SELECT
    MIN("V1") AS v1_min,
    MAX("V1") AS v1_max,
    AVG("V1") AS v1_avg,
    MIN("V2") AS v2_min,
    MAX("V2") AS v2_max,
    AVG("V2") AS v2_avg,
    MIN("V14") AS v14_min,
    MAX("V14") AS v14_max,
    AVG("V14") AS v14_avg
FROM fraud.training_transactions;
