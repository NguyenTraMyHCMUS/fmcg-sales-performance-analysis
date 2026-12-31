# FMCG Sales Performance Analysis

An end-to-end analysis of a candy distributor's sales, product profitability and target achievement, built with SQL Server, Power BI and Excel.

> This is a portfolio project on a **public sample dataset** from Maven Analytics. The figures do not describe a real company.

![Sales Overview page, 2024](images/sales_overview.png)

## Project Overview & Business Objectives

The report answers three questions for a sales manager. This reader is an assumption, because the source does not describe any users.

1. **Sales:** How are sales changing over time and across regions?
2. **Products:** Which products bring in sales and profit, and which have low margins?
3. **Targets:** Did the company and each product division reach the 2024 target?

| 2024 result | Value | Compared with |
| --- | ---: | --- |
| Total sales | 46,968.11 | +27.43% vs 2023 |
| Gross profit | 30,950.79 | +27.16% vs 2023 |
| Gross profit margin | 65.90% | −0.14 percentage points vs 2023 |
| Target achievement | 104.37% | Target of 45,000 |

The source does not state a currency, so amounts carry no symbol.

## Dataset & Data Quality Challenges

[US Candy Distributor](https://mavenanalytics.io/data-playground/us-candy-distributor) (labelled Public Domain by Maven Analytics) has 10,194 sales lines from 2021 to 2024 in the United States and Canada, plus 15 products, 5 factories and 3 division targets.

| Issue found | How it was handled |
| --- | --- |
| 313 rows look like repeats of other rows, but the source does not confirm it | Kept, then the main conclusions were retested without them |
| No confirmed order number: `Order ID` contains the product code | Built an inferred order key. Order counts are labelled "Estimated" |
| Ship dates fall 2,000–2,011 days after order dates | Not used. All time analysis is based on the order date |
| 6 rows have a division that differs from the product catalog | Used the division in the catalog |
| Targets have no year column | Applied to 2024, as stated in the source dictionary |

Details: [data profiling](docs/data_profiling.md) (in Vietnamese).

## Tools & Technologies

| Tool | Used for |
| --- | --- |
| **SQL Server, T-SQL** | Loading, quality checks, cleaning, data modeling, analysis |
| **Power BI, DAX** | Semantic model, measures and a three-page interactive report |
| **Excel** | Independent recalculation of the KPIs with formulas |
| **Python** | Data profiling and automated validation |
| **Git, GitHub** | Version control, including the Power BI project in text format (PBIP) |

## Data Analysis Workflow

```mermaid
flowchart TB
    CSV["Source CSV files"] --> SQLPREP["SQL Server:<br/>load, check and clean"]
    SQLPREP --> MODEL["SQL Server:<br/>fact and dimension tables"]
    MODEL --> SQL["SQL analysis"]
    MODEL --> PBI["Power BI report"]
    CSV --> XL["Excel calculation"]
    SQL --> VAL["Cross-tool validation"]
    PBI --> VAL
    XL --> VAL
    VAL --> INS["Business insights"]
```

Excel calculates the KPIs directly from the CSV files, without using the SQL or Power BI results. Python does the same for the additional figures behind the insights. Business questions, KPI definitions and assumptions were written before the KPIs were built.

## Data Model

The model is a **Fact Constellation Schema with a Snowflake Branch**.

- **Fact constellation:** `FactSales` and `FactTarget` are two fact tables that share the `DimDivision` dimension.
- **Snowflake branch:** `DimDivision` connects to `FactSales` through `DimProduct`, not directly.

Sales and targets have different levels of detail: one row per sales line, and one row per division for the full year. Keeping them in separate tables prevents an annual target from being repeated on every sales line.

```mermaid
erDiagram
    DimDate ||--o{ FactSales : "order date"
    DimGeography ||--o{ FactSales : "location"
    DimProduct ||--o{ FactSales : "product"
    DimDivision ||--o{ DimProduct : "division"
    DimDivision ||--o{ FactTarget : "division"
```

Each line is a one-to-many relationship, with the "many" side at the forked end. Filters flow in **one direction only**, from the "one" side to the "many" side:

- A division filter reaches both sales (`DimDivision` → `DimProduct` → `FactSales`) and targets (`DimDivision` → `FactTarget`), so the two can be compared by division.
- Date, geography and product filters reach `FactSales` only. The source has no targets at those levels.

Details: [data model](docs/data_model.md) (in Vietnamese).

## Dashboard Preview

**View it without SQL Server:** [PDF, 3 pages](dashboard/FMCG_Sales_Performance.pdf) or [interactive PBIX file](dashboard/FMCG_Sales_Performance.pbix), which opens in Power BI Desktop (created with version 2.161) with the data already loaded.

**1. Sales Overview** (shown at the top of this page). Sales, units and profit compared with the previous year, gross profit margin, monthly sales for all four years, and results by region.

**2. Product Performance.** Sales and margin by product, products below the overall margin, and sales by factory. A button switches between all products and the top five.

![Product Performance page, 2024](images/product_performance.png)

**3. Target Performance.** Actual sales against the 2024 target for the company and each division, cumulative sales during the year, and product detail.

![Target Performance page, 2024](images/target_performance.png)

Details: [filters and interactions on each page](dashboard/README.md) (in Vietnamese).

## Key Business Insights

1. **Sales depend on one product group.** In 2024, five Chocolate products brought in 92.36% of sales and 94.55% of gross profit, and the catalog links them to only two factories. *Suggested action:* monitor their availability closely and confirm backup plans with both factories.
2. **The company total does not show two opposite gaps.** The company reached 104.37% of its target, but Chocolate reached 160.67% and Sugar 0.78%. The Chocolate target was below its 2023 sales, while the Sugar target was about 81 times that division's best year. *Suggested action:* ask how the targets were set before using them to judge results.
3. **Three months stand out every year.** An average month among September, November and December sold 2.20–2.47 times as much as an average month in the rest of the year, in each of the four years. *Suggested action:* plan stock and staff by month instead of evenly across the year.
4. **Growth came with more orders, not higher order values.** Estimated orders rose 28.58% in 2024, while estimated value per order fell 0.90%. *Suggested action:* track both measures side by side.
5. **Two regions grew more slowly than the company, in different ways.** Gulf's share of sales has fallen every year since 2021. Interior led growth in 2023 and slowed in 2024. *Suggested action:* review them separately.

The data shows what happened, not why. Full evidence, limits and additional data needed are in [Business Insights](docs/business_insights.md).

## Data Validation

| Check | Number of checks | Failed |
| --- | ---: | ---: |
| KPIs recalculated in Excel vs SQL Server, Power BI or both | 576 | 0 |
| Fields of 24 sample records, from CSV to the final tables | 960 | 0 |
| Derived figures behind the insights, SQL Server vs Python | 378 | 0 |

- "0 failed" means every difference is within a set tolerance. The remaining differences come from rounding.
- Errors were also introduced on purpose to confirm that the checks detect them.
- All 22 conclusions tested still hold when the 313 suspected repeats are removed. However, the surplus over target shrinks by more than half, and achievement falls from 104.37% to 101.85%.
- Matching results show that the tools calculate consistently. They do not prove that the source data is correct.

Details: [validation workbook](excel/sales_validation.xlsx) (notes in Vietnamese) and [validation log](docs/data_validation.md) (in Vietnamese).

## Repository Structure

```
├── data/raw/      Source CSV files, unchanged
├── sql/           Six scripts, numbered in running order
├── dashboard/     Power BI project (PBIP), PBIX file and PDF export
├── excel/         Validation workbook
├── scripts/       Python scripts for profiling and validation
├── docs/          Requirements, KPI definitions, data model, validation, insights
└── images/        Dashboard screenshots
```

The report, code, this README and [Business Insights](docs/business_insights.md) are in English. The other documents are in Vietnamese. Good starting points are the [KPI definitions](docs/kpi_definitions.md), [data model](docs/data_model.md) and [DAX measures](docs/dax_measures.md).

## How to Reproduce

To view the report only, use the PDF or PBIX file above. The steps below rebuild everything from the CSV files.

**Requirements:** Windows, SQL Server 2017 or later on the same machine (tested on 2022), `sqlcmd` and Power BI Desktop. Python 3.10 or later is needed only for step 3.

**1. Build the database.** Run in PowerShell from the root folder of the repository. Replace `localhost` if your server has another name. The scripts create a database named `FMCG_Sales`, or rebuild the project's tables if it already exists.

```powershell
$env:DataPath = (Resolve-Path data\raw).Path
Get-ChildItem sql\*.sql | Sort-Object Name | ForEach-Object {
    sqlcmd -S "localhost" -E -b -W -s "|" -i $_.FullName
    if ($LASTEXITCODE -ne 0) { throw "$($_.Name) failed" }
}
```

**2. Open the report.** Open `dashboard/FMCG_Sales_Performance.pbip` and select **Refresh**. If asked to sign in, choose **Windows** and keep the current credentials. For a server other than `localhost`, first change `ServerName` under **Transform data > Edit parameters**.

**3. Check the insight figures (optional).** This step needs `sqlcmd` but no extra Python packages.

```powershell
python scripts/validation/verify_insights.py --server localhost
```

The steps to rebuild the Excel workbook are in [excel/README.md](excel/README.md) (in Vietnamese).

## Limitations

- The data is a sample and appears to be adapted from another fictional dataset. The insights demonstrate a method, not findings about a real market.
- Order counts and order values are estimates, because the source has no confirmed order number.
- Targets exist only by division for the full year, so there is no target by month, region or product. Counting Canada towards the targets is an assumption.
- Gross profit subtracts production cost only. Shipping, marketing and overheads are not in the data.
- Customer-level analysis is left out because the customer IDs are not reliable enough.
- Some groups are very small. For example, Sugar has only 13 sales lines in 2024.

## License

| Content | License |
| --- | --- |
| Code: `sql/`, `scripts/`, and the Power BI model and report (PBIP and PBIX) | [MIT](LICENSE) |
| Original documents: README and other Markdown files, `images/`, the PDF export and the Excel workbook | [CC BY 4.0](LICENSE-CC-BY-4.0) |
| Source data: `data/raw/`, and the copies inside the PBIX and Excel files | Not covered by the two licenses above. Maven Analytics labels the [US Candy Distributor](https://mavenanalytics.io/data-playground/us-candy-distributor) dataset Public Domain |
