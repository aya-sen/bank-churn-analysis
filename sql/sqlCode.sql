-- 3.1 Create the table
CREATE TABLE clients (
    clientnum                TEXT,
    attrition_flag           TEXT,
    customer_age             INTEGER,
    gender                   TEXT,
    dependent_count          INTEGER,
    education_level          TEXT,
    marital_status           TEXT,
    income_category          TEXT,
    card_category            TEXT,
    months_on_book           INTEGER,
    total_relationship_count INTEGER,
    months_inactive_12_mon   INTEGER,
    contacts_count_12_mon    INTEGER,
    credit_limit             NUMERIC,
    total_revolving_bal      INTEGER,
    avg_open_to_buy          NUMERIC,
    total_amt_chng_q4_q1     NUMERIC,
    total_trans_amt          INTEGER,
    total_trans_ct           INTEGER,
    total_ct_chng_q4_q1      NUMERIC,
    avg_utilization_ratio    NUMERIC,
    churn                    INTEGER,
    age_group                TEXT
);

-- 3.2 Check the data
SELECT
    COUNT(*)                         AS total_clients,
    SUM(churn)                       AS churned_clients,
    ROUND(AVG(churn) * 100, 2)       AS churn_rate_pct
FROM clients;

-- 3.3 Churn rate by segment
SELECT
    age_group,
    COUNT(*)                             AS clients,
    SUM(churn)                           AS churned,
    ROUND(100.0 * SUM(churn) / COUNT(*), 2) AS churn_rate_pct
FROM clients
GROUP BY age_group
ORDER BY churn_rate_pct DESC;

-- Income
SELECT income_category,
       COUNT(*) AS clients,
       SUM(churn) AS churned,
       ROUND(100.0 * SUM(churn) / COUNT(*), 2) AS churn_rate_pct
FROM clients
GROUP BY income_category
ORDER BY churn_rate_pct DESC;

-- Card type
SELECT card_category,
       COUNT(*) AS clients,
       SUM(churn) AS churned,
       ROUND(100.0 * SUM(churn) / COUNT(*), 2) AS churn_rate_pct
FROM clients
GROUP BY card_category
ORDER BY churn_rate_pct DESC;

-- Gender
SELECT gender,
       COUNT(*) AS clients,
       SUM(churn) AS churned,
       ROUND(100.0 * SUM(churn) / COUNT(*), 2) AS churn_rate_pct
FROM clients
GROUP BY gender
ORDER BY churn_rate_pct DESC;


-- 3.4 CTE: income vs overall rate
WITH overall AS (
    SELECT AVG(churn) * 100 AS overall_rate
    FROM clients
),
by_income AS (
    SELECT income_category,
           COUNT(*) AS clients,
           100.0 * SUM(churn) / COUNT(*) AS churn_rate
    FROM clients
    GROUP BY income_category
)
SELECT b.income_category,
       b.clients,
       ROUND(b.churn_rate, 2)                AS churn_rate_pct,
       ROUND(o.overall_rate, 2)              AS overall_pct,
       ROUND(b.churn_rate - o.overall_rate, 2) AS diff_vs_overall
FROM by_income b
CROSS JOIN overall o
ORDER BY diff_vs_overall DESC;

----------
WITH by_income AS (
    SELECT income_category,
           COUNT(*)   AS clients,
           SUM(churn) AS churned,
           100.0 * SUM(churn) / COUNT(*) AS churn_rate
    FROM clients
    GROUP BY income_category
)
SELECT income_category,
       clients,
       churned,
       ROUND(churn_rate, 2) AS churn_rate_pct,
       RANK() OVER (ORDER BY churn_rate DESC) AS rank_by_rate,
       ROUND(100.0 * churned / SUM(churned) OVER (), 2) AS pct_of_all_churners
FROM by_income
ORDER BY rank_by_rate;
