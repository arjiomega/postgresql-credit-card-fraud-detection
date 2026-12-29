# Real-Time Credit Card Fraud Detection with PostgreSQL and PostgresML

I built this project to explore how PostgreSQL can be used for more than just storing data. With PostgresML, I trained an XGBoost model directly inside PostgreSQL and connected it to a transaction-scoring workflow.

When a new transaction is inserted into the database, a PostgreSQL trigger calls the model and stores its prediction and estimated fraud probability. I also built a Streamlit dashboard to view scored transactions and their results.

## Project Overview

One of the interesting challenges in credit card fraud detection is the imbalance between legitimate and fraudulent transactions. In this dataset, fraudulent transactions account for less than 1% of the total.

I used the [Credit Card Fraud Detection dataset](https://www.kaggle.com/datasets/mlg-ulb/creditcardfraud) from Kaggle to build the project.

The main things I worked on were:

- Importing and exploring historical transaction data.
- Training an XGBoost classification model with PostgresML.
- Handling class imbalance through stratified sampling and class weighting experiments.
- Exploring hyperparameter optimization using random search.
- Evaluating the model using several classification metrics.
- Creating a PostgreSQL function and trigger to score new transactions.
- Storing prediction results in a separate live transactions table.
- Building a Streamlit dashboard to display transaction statistics and predictions.

The main idea was to keep model training and prediction close to the database instead of moving data between separate systems for every step.

## Dashboard Preview

![Credit Card Fraud Detection Dashboard](screenshots/dashboard.png)

## System Architecture

PostgreSQL is at the center of the project. It stores historical and incoming transactions, runs the trained model, and provides the data used by the dashboard.

```mermaid
flowchart TB
    subgraph DATA["Historical Data"]
        CSV["Kaggle Credit Card Dataset"]
    end

    subgraph DB["PostgreSQL + PostgresML"]
        TRAIN["Training Transactions"]
        VIEW["Training Features View"]
        MODEL["XGBoost Model"]
        LIVE["Live Transactions"]
        TRIGGER["Prediction Trigger"]
        FUNC["Prediction Function"]
        PRED["Fraud Probability and Prediction"]
        DASH_VIEWS["Dashboard SQL Views"]
    end

    subgraph APP["Python Application"]
        STREAMLIT["Streamlit Dashboard"]
        PYTHON["Python + Pandas"]
        CHARTS["Plotly Visualizations"]
    end

    CSV --> TRAIN
    TRAIN --> VIEW
    VIEW --> MODEL
    STREAMLIT --> PYTHON
    PYTHON -->|"Insert transaction"| LIVE
    LIVE --> TRIGGER
    TRIGGER --> FUNC
    FUNC --> MODEL
    MODEL --> PRED
    PRED --> LIVE
    LIVE --> DASH_VIEWS
    DASH_VIEWS --> PYTHON
    PYTHON --> CHARTS
    CHARTS --> STREAMLIT
```

## Machine Learning Workflow

I kept the training process inside PostgreSQL using PostgresML. The historical dataset is imported first, then exposed through a view used to train the XGBoost model.

Since the dataset is highly imbalanced, I use stratified sampling to maintain the class distribution across training and testing data. I also experiment with `scale_pos_weight` to give more importance to fraudulent transactions during training.

For hyperparameter optimization, I use random search to explore different XGBoost configurations without testing every possible combination.

```mermaid
flowchart TD
    A["Kaggle Credit Card Dataset"] --> B["Import CSV into PostgreSQL"]
    B --> C["Explore and Validate Data"]
    C --> D["Create Training Features View"]
    D --> E["Stratified 80/20 Split"]
    E --> F["XGBoost Random Hyperparameter Search"]
    F --> G["Cross-Validation"]
    G --> H["Select Best Configuration"]
    H --> I["Evaluate Model"]
    I --> J["Use Trained Model for Inference"]
    J --> K["Score Incoming Transactions"]
```

### Training Configuration

The current training experiment uses the following configuration:

| Setting | Value |
|---|---|
| Project name | `credit_card_fraud_xgb_random` |
| Task | Classification |
| Algorithm | XGBoost |
| Training data | `fraud.training_features` |
| Target column | `Class` |
| Test size | 20% |
| Sampling strategy | Stratified |
| Search method | Random search |
| Number of sampled configurations | 20 |
| Cross-validation folds | 3 |

### Random Hyperparameter Search

Instead of manually choosing one set of XGBoost parameters, I use random search to test different combinations.

The current search explores:

| Parameter | Values |
|---|---|
| `max_depth` | 3, 5, 7, 9 |
| `n_estimators` | 100, 200, 300 |
| `scale_pos_weight` | 1, 100, 300, 578 |
| `learning_rate` | 0.01, 0.05, 0.1 |

The search evaluates 20 sampled configurations using 3-fold cross-validation.

Here is the PostgresML training query:

```sql
-- Train XGBoost using random hyperparameter search.
SELECT *
FROM pgml.train(
    project_name  => 'credit_card_fraud_xgb_random',
    task          => 'classification',
    relation_name => 'fraud.training_features',
    y_column_name => '"Class"',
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
```

The `scale_pos_weight` values are candidates for experimentation. The value of 578 is approximately the negative-to-positive class ratio in the full dataset, not a guaranteed optimal weight.

## Real-Time Transaction Prediction

For incoming transactions, I used a separate table so that new records don't need a known fraud label.

A `BEFORE INSERT` trigger calls `fraud.score_transaction()`. The function prepares the input features, calls PostgresML for the prediction and probability, and adds the results to the row before it is saved.

```mermaid
flowchart TD
    A["Transaction Submitted"] --> B["Python Inserts Transaction"]
    B --> C["BEFORE INSERT Trigger"]
    C --> D["fraud.score_transaction()"]
    D --> E["Build Feature Array"]
    E --> F["pgml.predict_proba()"]
    F --> G["pgml.predict()"]
    G --> H["Store Fraud Probability"]
    H --> I["Store Predicted Class"]
    I --> J["Store Scoring Timestamp"]
    J --> K["Transaction Saved"]
    K --> L["Dashboard Retrieves Prediction"]
    L --> M["Display Prediction"]
```

## Technology Stack

| Technology | How I used it |
|---|---|
| PostgreSQL | Stores training data and incoming transactions |
| PostgresML 2.10.0 | Trains and runs the model inside PostgreSQL |
| XGBoost | Classification algorithm |
| Python | Connects the dashboard to the database |
| Streamlit | Dashboard interface |
| Pandas | Reads and handles dashboard data |
| Plotly | Creates dashboard charts |
| Docker Compose | Runs the database and dashboard containers |
| uv | Manages Python dependencies in the dashboard |
| SQL / PL/pgSQL | Creates database objects, prediction function, and trigger |

## Dataset

I used the **Credit Card Fraud Detection** dataset from the Machine Learning Group at Université Libre de Bruxelles (ULB), available on Kaggle.

It contains transactions made by European cardholders over a two-day period.

### Dataset Features

| Column | Description |
|---|---|
| `Time` | Seconds elapsed between this transaction and the first transaction in the dataset |
| `V1`–`V28` | Anonymized features produced using Principal Component Analysis (PCA) |
| `Amount` | Transaction amount |
| `Class` | Target label: `0` for legitimate transactions and `1` for fraudulent transactions |

The original meanings of `V1`–`V28` are not available because these features have been anonymized through PCA.

### Dataset Summary

| Metric | Value |
|---|---:|
| Total transactions | 284,807 |
| Legitimate transactions | 284,315 |
| Fraudulent transactions | 492 |
| Fraud rate | 0.1727% |

The imbalance is worth keeping in mind when looking at the model results. A model could achieve high accuracy simply by predicting most transactions as legitimate, so I also look at precision, recall, F1 score, and MCC.

## Model Evaluation

I evaluate the model using several classification metrics rather than relying on accuracy alone.

The following results are from my **initial baseline XGBoost training run**, before the random hyperparameter search experiment.

| Metric | Baseline Result |
|---|---:|
| Accuracy | 99.95% |
| Precision | 90.48% |
| Recall | 85.59% |
| F1 Score | 87.96% |
| ROC-AUC | 85.58% |
| Matthews Correlation Coefficient (MCC) | 0.8797 |

Precision gives an idea of how many transactions flagged as fraud were actually fraudulent in the test data, while recall shows how many of the fraudulent transactions the model identified.

I plan to compare these baseline results with the tuned model after running the random search experiment.

These results are from the initial training run, so they should not be taken as a guarantee of how the model will perform on new transactions.

## Database Design

I separated the historical training data from the transactions submitted for prediction. This way, the model can learn from labeled data while incoming transactions can be scored without having a known outcome.

### 1. Training Transactions

`fraud.training_transactions`

This table stores the historical transactions imported from the Kaggle dataset.

It contains the 30 input features, the `Class` target column, and a generated database ID.

### 2. Live Transactions

`fraud.transactions`

This table stores transactions submitted for prediction. It contains the same 30 input features, along with these additional columns:

| Column | Description |
|---|---|
| `fraud_probability` | Model-estimated probability that the transaction is fraudulent |
| `is_fraud_predicted` | Predicted class: `TRUE` for fraud and `FALSE` for legitimate |
| `scored_at` | Timestamp when the prediction was generated |
| `is_fraud_confirmed` | Optional ground-truth label that can be added later |

The live table doesn't need the actual fraud label when a transaction is inserted. The model makes its prediction first; the actual outcome can be recorded separately if it becomes available later.

## Dashboard

I used Streamlit for the dashboard and connected it to PostgreSQL through Python.

The dashboard reads from SQL views that provide summary information, risk distribution, and recent transaction predictions.

The dashboard includes:

- Total number of transactions scored.
- Number of transactions predicted as fraudulent.
- Number of transactions predicted as legitimate.
- Fraud risk distribution.
- Recent transaction predictions.
- Fraud probability for each scored transaction.

The prediction interface uses the dataset's 30 input features for technical testing. These are anonymized features, not ordinary customer or payment details that would typically be entered into a real payment system.

## Project Structure

```text
postgresql-credit-card-fraud-detection/
│
├── docker-compose.yml
├── README.md
├── .gitignore
│
├── init/
│   ├── 01_create_schema.sql
│   ├── 02_create_training_table.sql
│   ├── 03_import_training_data.sql
│   ├── 04_explore_training_data.sql
│   ├── 05_create_training_view.sql
│   ├── 06_train_model.sql
│   ├── 07_evaluate_model.sql
│   ├── 08_create_live_table.sql
│   ├── 09_create_prediction_function.sql
│   ├── 10_create_prediction_trigger.sql
│   ├── 11_test_predictions.sql
│   └── 12_create_dashboard_views.sql
│
├── scripts/
│   └── init.sh
│
├── data/
│   └── .gitkeep
│
├── dashboard/
│   ├── Dockerfile
│   ├── pyproject.toml
│   ├── uv.lock
│   ├── app.py
│   ├── db.py
│   └── predict.py
│
└── screenshots/
    └── dashboard.png
```

The original dataset isn't included in the repository. Download it separately and place it at `data/creditcard.csv`.

## Getting Started

### Prerequisites

- Docker
- Docker Compose
- Git
- The Kaggle Credit Card Fraud Detection dataset

### 1. Clone the Repository

```bash
git clone https://github.com/YOUR_USERNAME/postgresql-credit-card-fraud-detection.git
cd postgresql-credit-card-fraud-detection
```

### 2. Download the Dataset

Download `creditcard.csv` from Kaggle and place it in the project's `data/` directory.

The expected location is:

```text
data/creditcard.csv
```

The dataset is excluded from Git, so you'll need to download it yourself.

### 3. Start the Containers

Build and start PostgreSQL, PostgresML, and the Streamlit dashboard:

```bash
docker compose up -d --build
```

The services use these local addresses:

| Service | Address |
|---|---|
| PostgreSQL | `localhost:5433` |
| Streamlit dashboard | `http://localhost:8501` |
| PostgresML service port | `localhost:8000` |

### 4. Initialize the Database

Run the initialization script inside the PostgreSQL container:

```bash
docker exec -it postgres-ml bash /app/scripts/init.sh
```

Review `scripts/init.sh` before running it. Database setup and data import should be handled separately from model training and test inserts, so repeated initialization doesn't unintentionally retrain the model or add duplicate test transactions.

After the training data has been imported and the training view has been created, run the training SQL script deliberately.

### 5. Train the Model

Run the random-search training query from your training SQL script after the database has been initialized.

The training script should be run deliberately rather than automatically every time the containers start.

### 6. Open the Dashboard

Once the containers are running and the database setup is complete, open:

```text
http://localhost:8501
```

To check the dashboard logs:

```bash
docker compose logs -f dashboard
```

To check the status of both containers:

```bash
docker compose ps
```

The dashboard connects to PostgreSQL through the Compose service name `pgml` on port `5432`. You don't need to configure a separate local Python environment to run it.

## Things I'd Like to Improve Next

There are still a few things I'd like to explore:

- Compare the baseline and tuned XGBoost models.
- Evaluate the model using precision-recall curves and PR-AUC.
- Compare XGBoost with other classification algorithms.
- Record confirmed transaction outcomes so predictions can be compared with actual results.
- Monitor model performance as more labeled transactions become available.
- Add authentication and access control to the dashboard.
- Explore how the project could be deployed in a production-like environment.

## Disclaimer

This is an educational project, not a production fraud detection system.

The dataset contains anonymized historical transactions, and the model's predictions should not be treated as definitive fraud determinations. A real payment-processing system would need additional data, validation, monitoring, security controls, and integration with payment systems.
