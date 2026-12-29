-- Train XGBoost using random hyperparameter search.
SELECT *
FROM pgml.train(
    project_name  => 'credit_card_fraud_xgb_random',
    task          => 'classification',
    relation_name => 'fraud.training_features',
    y_column_name => 'Class',
    algorithm     => 'xgboost',
    test_size     => 0.20,
    test_sampling => 'stratified',

    search        => 'random',

    search_params => '{
        "max_depth": [3, 5, 7, 9],
        "n_estimators": [100, 200, 300],
        "scale_pos_weight": [1, 100, 300, 578],
        "learning_rate": [0.01, 0.05, 0.1]
    }'::JSONB,

    search_args   => '{
        "n_iter": 20,
        "cv": 3
    }'::JSONB
);
