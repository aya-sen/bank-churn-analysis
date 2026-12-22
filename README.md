# Bank Credit Card Churn Analysis and Customer Segmentation

## 1. Business context
A bank wants to understand why customers cancel their credit card, find the customers most at risk, and suggest actions to keep them.

## 2. Goals
- Clean and check the data quality
- Find which customer groups leave the most
- Segment customers with an RFM approach
- Predict churn with a logistic regression
- Build an interactive Power BI dashboard
- Suggest retention actions

## 3. Dataset
- Source: Kaggle, "Credit Card Customers" (file `BankChurners.csv`). **(Add the link here)**
- 10,127 customers, 23 columns kept after cleaning.
- Target: `Attrition_Flag`. 16.07% of customers left (1,627 customers), so the classes are imbalanced.
- The raw file is not in this repository. Download it from Kaggle and put it in `data/raw/`.

## 4. Tools
Power BI Desktop (Power Query, DAX), PostgreSQL and pgAdmin, Python (Pandas, NumPy, Matplotlib, Seaborn, Scikit-learn), VS Code and Jupyter, Git and GitHub.

## 5. Project structure
```
bank-churn-analysis/
├── data/processed/   clean data (clients_clean.csv)
├── notebooks/        Python notebooks
├── sql/              SQL queries (churn_analysis.sql)
├── powerbi/          Power BI file (.pbix)
├── requirements.txt  Python libraries
└── README.md
```

## 6. Method

**Step 1. Data check (Python).** No duplicates. 16.07% churn. "Unknown" values in Education_Level (1,519), Marital_Status (749) and Income_Category (1,112). `Avg_Open_To_Buy` equals `Credit_Limit` minus `Total_Revolving_Bal` for 100% of rows, so it is redundant and will be left out of the model.

**Step 2. Cleaning (Power Query).** Removed 2 unused columns, set the right data types (decimal columns read with the English locale), and created `Churn` (1 = left, 0 = stayed) and `Age_Group`. "Unknown" values were kept as their own category, because deleting them would remove many customers and guessing them would invent data.

**Step 3. SQL analysis (PostgreSQL).** Churn rate by age group, income, card type and gender (GROUP BY), comparison with the overall rate (CTE), and ranking and share of all churners (window functions).

**Step 4. Exploratory analysis (Python).** Histograms, boxplots (leavers vs stayers), correlation heatmap, and churn rate by category and by behavior. I checked the number of customers behind each bar before trusting a rate.

**Step 5. RFM segmentation.** The dataset has no dates, so I used stand-ins:
- Recency = `Months_Inactive_12_mon` (months without activity in the last 12 months). This is a stand-in, not a true "days since last purchase".
- Frequency = `Total_Trans_Ct`
- Monetary = `Total_Trans_Amt`

Each customer got a score from 1 (worst) to 4 (best). F and M use 4 groups of equal size. R was scored by hand from the observed churn rates (0-1 months = 4, 2 = 3, 3 = 2, 4+ = 1).

Monetary was **not** used to build the segments, because its link with churn is not a straight line (see finding 6). Segments use R and F only:

| Segment | Rule | Customers | Churn rate | Share of all churners |
|---|---|---|---|---|
| At risk | F 1-2 and R 1-2 | 2,429 | 37.67% | 56.24% |
| Quiet but recent | F 1-2 and R 3-4 | 2,694 | 21.05% | 34.85% |
| Active but fading | F 3-4 and R 1-2 | 2,154 | 4.27% | 5.65% |
| Active and loyal | F 3-4 and R 3-4 | 2,850 | 1.86% | 3.26% |

**Step 6. Churn prediction model (Python, scikit-learn).**
- Removed `CLIENTNUM`, `Attrition_Flag` (it is the answer), `Avg_Open_To_Buy` (redundant) and `Age_Group` (repeats `Customer_Age`). Turned text columns into 0/1 columns (one-hot encoding).
- Split 80% train (8,101 customers) / 20% test (2,026 customers), keeping the same churn share (16%) in both.
- Logistic regression in a Pipeline (StandardScaler + model), with `class_weight="balanced"` because only 16% of customers left.
- 5-fold stratified cross-validation on the train set: AUC 0.927 (std 0.005), recall 0.849 (std 0.024), precision 0.518 (std 0.012).
- Final result on the hidden test set: **AUC 0.915, recall 0.818, precision 0.509**. The model caught 266 of 325 leavers, missed 59, and raised 257 false alarms.
- The strongest weights go the same way as the exploration: more transactions and more products lower the risk of leaving, more contacts with the bank and more inactive months raise it.
- `Total_Trans_Amt` has an unexpected positive weight. It is correlated with `Total_Trans_Ct` (0.81), so these two weights are not interpreted alone.
- Scores for all 10,127 customers come from `cross_val_predict` (each customer is scored by a model that did not train on them). The exported scores have AUC 0.925. Risk levels: Low (under 0.4), Medium (0.4 to 0.7), High (above 0.7).

| Risk level | Customers | Churn rate | Share of all churners |
|---|---|---|---|
| Low | 6,961 | 2.67% | 11% |
| Medium | 1,263 | 19.08% | 15% |
| High | 1,903 | 63.06% | 74% |

**Step 7. Power BI dashboard.** **TO COMPLETE (Part 7): data model, DAX measures, 3 pages, screenshots.**

## 7. Key findings
1. Overall, 16.07% of the 10,127 customers left their card.
2. Age, income, card type and gender explain little: churn rates stay between 13.5% and 18.1% (Platinum excluded: only 20 customers).
3. Customers with 61 transactions or fewer leave at 33.7% (1,404 of 4,165), versus 3.7% (223 of 5,962) for the others.
4. Customers who contacted the bank 3 times or more leave at 22.2% (1,109 of 5,002), versus 6.1% (115 of 1,898) for those with 0 or 1 contact.
5. Customers with 1 or 2 products leave at 26.9% (579 of 2,153), versus 11.4% (648 of 5,669) for those with 4 or more.
6. Churn falls clearly as the Recency and Frequency scores rise (Frequency: 37% for score 1, 1% for score 4). Spending is not a straight line: customers with total amounts of 1,914 to 3,192 leave at 41-47%, while top spenders still leave at about 13%. The cause of the top spenders' churn is unknown.
7. The "At risk" segment (24% of customers) holds 56% of all churners. Frequency matters more than recency: "Active but fading" customers leave at only 4.3%.
8. The model's "High" risk group is 19% of customers and holds 74% of all churners (real churn rate 63%).

## 8. Retention recommendations
**TO COMPLETE (Part 8).**

## 9. Dashboard
**TO COMPLETE: add screenshots and link the PDF export.**

## 10. Limitations
- The data has no dates, so there is no cohort analysis, and Recency is a stand-in.
- Some groups are very small (for example Platinum cards: 20 customers, 6 contacts: 54 customers), so their rates are not reliable.
- The Recency scores were chosen after looking at churn rates, so the segmentation describes the data and does not prove anything.
- The results show links, not causes. For example, more contacts with the bank go with more churn, but we cannot say contacts cause churn.
- Why high spenders leave at about 13% is not explained by this data.
- The model's scores are pushed up by class balancing, so they rank customers well but are not real probabilities. The real churn rate per risk level is shown instead.
- The test set has only 325 leavers, so the test scores have some uncertainty.

## 11. How to reproduce
1. Download `BankChurners.csv` from Kaggle into `data/raw/`.
2. Create the environment and install the libraries: `pip install -r requirements.txt`
3. Run the notebooks in order.
4. Open the `.pbix` file in Power BI Desktop.

## 12. Author
Aya, Master's degree in Data Science. Looking for a Data Analyst / BI internship.