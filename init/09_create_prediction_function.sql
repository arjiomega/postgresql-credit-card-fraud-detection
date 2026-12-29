
CREATE OR REPLACE FUNCTION fraud.score_transaction()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    features REAL[];
    probabilities REAL[];
    predicted_class REAL;
BEGIN
    -- Build the feature array in exactly the same order
    -- used during model training.
    features := ARRAY[
        NEW."Time"::REAL,
        NEW."V1"::REAL,
        NEW."V2"::REAL,
        NEW."V3"::REAL,
        NEW."V4"::REAL,
        NEW."V5"::REAL,
        NEW."V6"::REAL,
        NEW."V7"::REAL,
        NEW."V8"::REAL,
        NEW."V9"::REAL,
        NEW."V10"::REAL,
        NEW."V11"::REAL,
        NEW."V12"::REAL,
        NEW."V13"::REAL,
        NEW."V14"::REAL,
        NEW."V15"::REAL,
        NEW."V16"::REAL,
        NEW."V17"::REAL,
        NEW."V18"::REAL,
        NEW."V19"::REAL,
        NEW."V20"::REAL,
        NEW."V21"::REAL,
        NEW."V22"::REAL,
        NEW."V23"::REAL,
        NEW."V24"::REAL,
        NEW."V25"::REAL,
        NEW."V26"::REAL,
        NEW."V27"::REAL,
        NEW."V28"::REAL,
        NEW."Amount"::REAL
    ];

    -- Get class probabilities.
    probabilities := pgml.predict_proba(
        'credit_card_fraud_xgb_random',
        features
    );

    -- Validate the probability result.
    IF probabilities IS NULL
       OR array_length(probabilities, 1) < 2 THEN
        RAISE EXCEPTION 'Invalid prediction probabilities returned by PostgresML';
    END IF;

    -- Get the predicted class.
    predicted_class := pgml.predict(
        'credit_card_fraud_xgb_random',
        features
    );

    -- Store the prediction results.
    NEW.fraud_probability := probabilities[2];
    NEW.is_fraud_predicted := (predicted_class = 1);
    NEW.scored_at := NOW();

    RETURN NEW;
END;
$$;
