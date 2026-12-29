
-- Import only when the training table is empty.
SELECT NOT EXISTS (
    SELECT 1
    FROM fraud.training_transactions
) AS should_import
\gset

\if :should_import
    \echo 'Training table is empty. Importing creditcard.csv...'

    \copy fraud.training_transactions ("Time", "V1", "V2", "V3", "V4", "V5", "V6", "V7", "V8", "V9", "V10", "V11", "V12", "V13", "V14", "V15", "V16", "V17", "V18", "V19", "V20", "V21", "V22", "V23", "V24", "V25", "V26", "V27", "V28", "Amount", "Class") FROM '/app/data/creditcard.csv' WITH (FORMAT CSV, HEADER TRUE);

\else
    \echo 'Training data already exists. Skipping CSV import.'
\endif

-- Verify import.
SELECT COUNT(*) AS total_transactions
FROM fraud.training_transactions;

SELECT
    "Class",
    COUNT(*) AS transaction_count,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 4) AS percentage
FROM fraud.training_transactions
GROUP BY "Class"
ORDER BY "Class";
