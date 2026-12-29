
-- Inspect the model versions and their metrics.
SELECT
    *
FROM pgml.models
WHERE project_id = (
    SELECT id
    FROM pgml.projects
    WHERE name = 'credit_card_fraud_xgb'
);
