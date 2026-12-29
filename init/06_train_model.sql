
-- Train an XGBoost classification model.
SELECT *
FROM pgml.train(
    project_name  => 'credit_card_fraud_xgb',
    task          => 'classification',
    relation_name => 'fraud.training_features',
    y_column_name => 'Class',
    algorithm     => 'xgboost',
    test_size     => 0.20
);
