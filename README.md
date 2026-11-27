# Workplace Mental Health Analytics

A Healthcare Business Intelligence project that analyzes the relationship between workplace conditions and employee mental wellbeing using **SSIS, SQL Server, Power BI, DAX, and Machine Learning**.

## Project Objectives

- Identify and clean data quality issues in the original dataset.
- Implement an ETL process using SQL Server Integration Services (SSIS).
- Design a relational database using Fact and Dimension tables.
- Build an interactive Power BI dashboard with KPIs and DAX measures.
- Apply a Machine Learning classification or regression model.
- Generate insights that support better workplace wellbeing decisions.

## Dataset

**Dataset:** Remote Work & Mental Health

**Original Records:** 5,000  
**Dirty Records:** 5,500  
**Features:** 20 columns

The dataset contains employee information related to work location, working hours, stress levels, work-life balance, sleep quality, physical activity, social isolation, and mental health.

The original dataset contains data quality issues that will be addressed during the ETL process.

*Note: The dataset includes synthetic elements, including its survey date and mental health target labels. ML predictions will not represent clinical diagnoses.*

## Project Workflow

1. **Data Cleaning & ETL:** Extract, clean, transform, and load the data using SSIS.
2. **Database Design:** Create SQL Server tables and implement a Star Schema.
3. **Data Analysis:** Connect Power BI to SQL Server and develop DAX measures.
4. **Dashboard Development:** Create interactive visualizations, KPIs, and filters.
5. **Machine Learning:** Apply and evaluate a classification or regression model.
6. **Final Documentation:** Present the methodology, results, insights, and recommendations.

## Project Architecture

**Original Dataset → SSIS → SQL Server → Power BI & DAX → Machine Learning → Business Insights**

## Repository Structure

```text
workplace-mental-health-analytics/
│
├── Dataset/
├── SSIS/
├── SQL/
├── PowerBI/
├── Machine_Learning/
├── Documentation/
│
├── README.md
└── .gitignore
```

## Technology Stack

| Component | Technology |
|---|---|
| ETL & Data Cleaning | SSIS |
| Database | SQL Server |
| Data Modeling | Star Schema |
| Dashboard | Power BI |
| Calculations | DAX |
| Machine Learning | Python, Scikit-learn |
| Data Processing | Pandas, NumPy |
| Version Control | Git & GitHub |

## Team Members

| Member | Responsibility |
|---|---|
| Member 1 | Dataset & Business Analysis |
| Member 2 | SSIS & Data Cleaning |
| Member 3 | SQL Server & Data Modeling |
| Member 4 | Power BI Data Model & DAX |
| Member 5 | Power BI Dashboard |
| Member 6 | Machine Learning |

## Course Information

- **University:** Capital University, Egypt
- **Course:** Business Intelligence
- **Domain:** Healthcare
- **Academic Year:** 2026