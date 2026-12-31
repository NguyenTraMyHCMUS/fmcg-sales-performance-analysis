"""Export the SQL and Power BI results that the Excel workbook is compared with.

The workbook never calculates from these files. They only fill the comparison columns.

Usage (Windows, Power BI Desktop open with the project):
    python scripts/validation/export_references.py --server localhost --pbi-port <port>

Output, ignored by Git: data/processed/reference_results.csv and data/processed/reference_records.csv
"""
import argparse
import csv
import subprocess
from pathlib import Path

import pyodbc
import win32com.client

from sample_rules import read_csv, select_sample

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "data" / "processed"
MONTHS = "Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec".split()

# Filter combinations checked on the report: (label, year, Country, Region, Division)
SCENARIOS = [
    ("All years", None, None, None, None),
    ("2023", 2023, None, None, None),
    ("2024", 2024, None, None, None),
    *[(f"2024, {c}", 2024, c, None, None) for c in ("United States", "Canada")],
    *[(f"2024, {r}", 2024, None, r, None) for r in ("Pacific", "Atlantic", "Interior", "Gulf")],
    *[(f"2024, {d}", 2024, None, None, d) for d in ("Chocolate", "Other", "Sugar")],
    ("2024, Pacific, Chocolate", 2024, None, "Pacific", "Chocolate"),
]


def number(text):
    """sqlcmd text to number. Empty and NULL become None."""
    if text in ("", "NULL"):
        return None
    try:
        return float(text)
    except ValueError:
        return text


def pct(text):
    value = number(text)
    return None if value is None else value / 100


# --------------------------------------------------------------------------- SQL
def sql_results(server, cn):
    """Run 05_data_analysis.sql, the script of the project, and read its result sets."""
    script = ROOT / "sql" / "05_data_analysis.sql"
    text = subprocess.run(["sqlcmd", "-S", server, "-E", "-b", "-W", "-s", "|", "-f", "65001", "-i", str(script)],
                          capture_output=True, check=True).stdout.decode("utf-8")
    blocks, header = {}, None
    for line in text.splitlines():
        if line.startswith("question|"):
            header = line.split("|")
        elif header and "|" in line and not line.startswith("---") and "status" not in header:
            row = dict(zip(header, line.split("|")))
            blocks.setdefault(row["question"], []).append(row)

    out = {}

    def add(question, metric, scope, value):
        if value is not None:
            out[question, metric, scope] = value

    for r in blocks["Q1"]:
        y = r["sales_year"]
        for metric, column in (("Total Sales", "total_sales"), ("Total Units", "total_units"), ("Gross Profit", "gross_profit")):
            add("Q1", metric, y, number(r[column]))
        for metric, column in (("Gross Profit Margin %", "margin_pct"), ("YoY Sales Growth %", "yoy_sales_pct"),
                               ("YoY Units Growth %", "yoy_units_pct"), ("YoY Gross Profit Growth %", "yoy_gross_profit_pct")):
            add("Q1", metric, y, pct(r[column]))
    for r in blocks["Q2a"]:
        m = int(r["month_number"])
        for y in range(2021, 2025):
            add("Q2", "Total Sales", f"{y}-{m:02d}", number(r[f"sales_{y}"]))
        add("Q2", "Years above the monthly average", MONTHS[m - 1], number(r["years_above_average"]))
    for r in blocks["Q2b"]:
        add("Q2", "Quarter share of year %", f"{r['sales_year']} {r['sales_quarter']}", pct(r["share_of_year_pct"]))
    for r in blocks["Q3a"]:
        scope = f"{r['sales_year']}, {r['region']}"
        add("Q3", "Total Sales", scope, number(r["total_sales"]))
        add("Q3", "Sales Share %", scope, pct(r["sales_share_pct"]))
        add("Q3", "YoY Sales Growth %", scope, pct(r["yoy_sales_pct"]))
    for r in blocks["Q3b"]:
        add("Q3", "YoY Sales Growth %", f"2024 {r['sales_quarter']}, {r['region']}", pct(r["yoy_sales_pct"]))
    for r in blocks["Q4"]:
        y = r["sales_year"]
        add("Q4", "Estimated Orders", y, number(r["estimated_orders"]))
        add("Q4", "Estimated AOV", y, number(r["estimated_aov"]))
        add("Q4", "YoY Estimated Orders Growth %", y, pct(r["yoy_orders_pct"]))
        add("Q4", "YoY Estimated AOV Growth %", y, pct(r["yoy_aov_pct"]))
    for r in blocks["Q5a"]:
        p = r["product_name"]
        for metric, column in (("Sales Lines", "sales_lines"), ("Total Sales", "total_sales"), ("Gross Profit", "gross_profit")):
            add("Q5", metric, p, number(r[column]))
        for metric, column in (("Sales Share %", "sales_share_pct"), ("Gross Profit Share %", "gross_profit_share_pct")):
            add("Q5", metric, p, pct(r[column]))
        if number(r["total_sales"]):
            add("Q5", "Product Rank", p, number(r["sales_rank"]))
            add("Q5", "Cumulative Sales Share %", p, pct(r["cumulative_share_pct"]))
    for r in blocks["Q5b"]:
        add("Q5", "Top 1 Sales Share %", r["sales_year"], pct(r["top1_share_pct"]))
        add("Q5", "Top 5 Sales Share %", r["sales_year"], pct(r["top5_share_pct"]))
    low = {r["product_name"]: r for r in blocks["Q6"]}
    for r in blocks["Q5a"]:
        add("Q6", "Below Overall Margin (1 = yes)", r["product_name"], float(r["product_name"] in low))
    for p, r in low.items():
        add("Q6", "Gross Profit Margin %", p, pct(r["margin_pct"]))
        add("Q6", "Margin vs Overall (pp)", p, number(r["margin_gap_pp"]))
    for r in blocks["Q7a"]:
        add("Q7", "Margin Mix Effect (pp)", r["product_name"], number(r["mix_effect_pp"]))
    total = next(r for r in blocks["Q7b"] if r["sales_year"] == "2024")
    add("Q7", "Margin Mix Effect (pp)", "Total", number(total["total_mix_effect_pp"]))
    add("Q7", "Change of overall margin (pp)", "2024 vs 2023", number(total["margin_change_pp"]))
    for r in blocks["Q8"]:
        f = r["factory"]
        for metric, column in (("Sales Lines", "sales_lines"), ("Total Sales", "total_sales"), ("Products in catalog", "catalog_products"),
                               ("Products with sales", "products_with_sales")):
            add("Q8", metric, f, number(r[column]))
        add("Q8", "Sales Share %", f, pct(r["sales_share_pct"]))
    for r in blocks["Q9"]:
        d = r["division"] if r["division"] in ("Chocolate", "Other", "Sugar") else "Company"
        for metric, column in (("Actual Sales 2024", "actual_sales"), ("Sales Target 2024", "sales_target"), ("Target Variance", "target_variance")):
            add("Q9", metric, d, number(r[column]))
        add("Q9", "Target Achievement %", d, pct(r["achievement_pct"]))
        add("Q9", "Target Status", d, r["target_status"])
    for r in blocks["Q10"]:
        add("Q10", "Actual Sales 2024", r["product_name"], number(r["total_sales"]))
        add("Q10", "Share of Division %", r["product_name"], pct(r["share_of_division_pct"]))
    for r in blocks["Q11a"]:
        for d in ("Chocolate", "Other", "Sugar"):
            add("Q11", "Cumulative Sales 2024", f"{r['sales_month']}, {d}", number(r[d.lower()]))
        add("Q11", "Cumulative Sales 2024", f"{r['sales_month']}, Company", number(r["all_divisions"]))
    for r in blocks["Q11b"]:
        d = r["division"] if r["division"] in ("Chocolate", "Other", "Sugar") else "Company"
        add("Q11", "Target Reached Month", d, r["month_reached"] if r["month_reached"].startswith("2024") else "Not reached")

    # Filter scenarios: a direct query, because the script does not print every one of them.
    for label, year, country, region, division in SCENARIOS:
        def totals(y):
            where, args = [], []
            for column, value in (("YEAR(f.[Order Date])", y), ("g.[Country/Region]", country), ("g.[Region]", region), ("p.[Division]", division)):
                if value is not None:
                    where.append(f"{column} = ?")
                    args.append(value)
            return cn.execute(
                "SELECT COUNT(*), SUM(f.Sales), SUM(f.Units), SUM(f.[Gross Profit]), COUNT(DISTINCT f.[Inferred Order Key]) "
                "FROM mart.FactSales f JOIN mart.DimGeography g ON g.[Geography Key] = f.[Geography Key] "
                "JOIN mart.DimProduct p ON p.[Product ID] = f.[Product ID]" + (" WHERE " + " AND ".join(where) if where else ""), args).fetchone()
        lines, sales, units, profit, orders = (float(v) for v in totals(year))
        for metric, value in (("Sales Lines", lines), ("Total Sales", sales), ("Total Units", units), ("Gross Profit", profit),
                              ("Gross Profit Margin %", profit / sales), ("Estimated Orders", orders), ("Estimated AOV", sales / orders)):
            add("Filters", metric, label, value)
        if year:
            add("Filters", "YoY Sales Growth %", label, sales / float(totals(year - 1)[1]) - 1)
    return out


# --------------------------------------------------------------------------- Power BI
def power_bi_results(port):
    cn = win32com.client.Dispatch("ADODB.Connection")
    cn.Open(f"Provider=MSOLAP;Data Source=localhost:{port};")

    def dax(groups, filters, measures):
        parts = list(groups) + [f"TREATAS({{{', '.join(v)}}}, {c})" for c, v in filters]
        parts += [f'"m{i}", [{m}]' for i, m in enumerate(measures)]
        rs = cn.Execute("EVALUATE SUMMARIZECOLUMNS(" + ", ".join(parts) + ")")[0]
        rows = []
        while not rs.EOF:
            values = [rs.Fields.Item(i).Value for i in range(rs.Fields.Count)]
            rows.append([v if v is None or isinstance(v, str) else float(v) for v in values])
            rs.MoveNext()
        rs.Close()
        return rows

    out = {}

    def add(question, scope, measures, values):
        for m, v in zip(measures, values):
            if v is not None and v != "":
                out[question, m, scope] = v

    Y, YEAR, REGION = "DimDate[Year]", ("DimDate[Year]", ["2024"]), "DimGeography[Region]"
    PRODUCT, DIVISION = "DimProduct[Product Display Name]", "DimDivision[Division]"
    ms = ["Total Sales", "Total Units", "Gross Profit", "Gross Profit Margin %", "YoY Sales Growth %", "YoY Units Growth %", "YoY Gross Profit Growth %"]
    for r in dax([Y], [], ms):
        add("Q1", str(int(r[0])), ms, r[1:])
    for r in dax([Y, "DimDate[Month Number]"], [], ["Total Sales"]):
        add("Q2", f"{int(r[0])}-{int(r[1]):02d}", ["Total Sales"], r[2:])
    ms = ["Total Sales", "Sales Share %", "YoY Sales Growth %"]
    for r in dax([Y, REGION], [], ms):
        add("Q3", f"{int(r[0])}, {r[1]}", ms, r[2:])
    for r in dax(["DimDate[Quarter]", REGION], [YEAR], ["YoY Sales Growth %"]):
        add("Q3", f"2024 {r[0]}, {r[1]}", ["YoY Sales Growth %"], r[2:])
    ms = ["Estimated Orders", "Estimated AOV", "YoY Estimated Orders Growth %", "YoY Estimated AOV Growth %"]
    for r in dax([Y], [], ms):
        add("Q4", str(int(r[0])), ms, r[1:])
    ms = ["Sales Lines", "Total Sales", "Gross Profit", "Sales Share %", "Gross Profit Share %", "Product Rank", "Cumulative Sales Share %"]
    for r in dax([PRODUCT], [YEAR], ms):
        add("Q5", r[0], ms, r[1:])
    for r in dax([Y], [], ["Top 5 Sales Share %"]):
        add("Q5", str(int(r[0])), ["Top 5 Sales Share %"], r[1:])
    ms = ["Gross Profit Margin %", "Margin vs Overall (pp)", "Below Overall Margin", "Total Sales"]
    for r in dax([PRODUCT], [YEAR], ms):
        add("Q6", r[0], ms[:2], r[1:3])
        out["Q6", "Below Overall Margin (1 = yes)", r[0]] = r[3] or 0.0
    for r in dax([PRODUCT], [YEAR], ["Margin Mix Effect (pp)"]):
        add("Q7", r[0], ["Margin Mix Effect (pp)"], r[1:])
    add("Q7", "Total", ["Margin Mix Effect (pp)"], dax([], [YEAR], ["Margin Mix Effect (pp)"])[0])
    now, before = (dax([], [(Y, [y])], ["Overall Margin %"])[0][0] for y in ("2024", "2023"))
    out["Q7", "Change of overall margin (pp)", "2024 vs 2023"] = (now - before) * 100
    ms = ["Sales Lines", "Total Sales", "Sales Share %"]
    for r in dax(["DimProduct[Factory]"], [YEAR], ms):
        add("Q8", r[0], ms, r[1:])
    ms = ["Actual Sales 2024", "Sales Target 2024", "Target Variance", "Target Achievement %", "Target Status"]
    for r in dax([DIVISION], [], ms):
        add("Q9", r[0], ms, r[1:])
    add("Q9", "Company", ms, dax([], [], ms)[0])
    ms = ["Actual Sales 2024", "Share of Division %"]
    for r in dax([PRODUCT], [], ms):
        add("Q10", r[0], ms, r[1:])
    for groups, scope in (([DIVISION], None), ([], "Company")):
        for r in dax(["DimDate[Month Number]"] + groups, [YEAR], ["Cumulative Sales 2024"]):
            add("Q11", f"2024-{int(r[0]):02d}, {scope or r[1]}", ["Cumulative Sales 2024"], r[-1:])
        for r in dax(groups, [], ["Target Reached Month"]):
            text = r[-1]
            out["Q11", "Target Reached Month", scope or r[0]] = f"2024-{MONTHS.index(text[:3]) + 1:02d}" if text[:3] in MONTHS else "Not reached"
    ms = ["Sales Lines", "Total Sales", "Total Units", "Gross Profit", "Gross Profit Margin %", "Estimated Orders", "Estimated AOV", "YoY Sales Growth %"]
    for label, year, country, region, division in SCENARIOS:
        filters = [(c, [str(v) if c == Y else f'"{v}"']) for c, v in ((Y, year), ("DimGeography[Country/Region]", country), (REGION, region), (DIVISION, division)) if v is not None]
        add("Filters", label, ms, dax([], filters, ms)[0])
    cn.Close()
    return out


# --------------------------------------------------------------------------- sample records
RECORD_QUERY = """
SELECT c.[Row ID], c.[Order ID], c.[Order Date], c.[Ship Date], c.[Ship Mode], c.[Customer ID], c.[Country/Region], c.[City],
       c.[State/Province], c.[Postal Code], c.[Source Division], c.[Region], c.[Product ID], c.[Product Name], c.[Sales], c.[Units],
       c.[Gross Profit], c.[Cost], c.[Standard Division], c.[Is Division Mismatch], c.[Inferred Order Key], c.[Is In Repeated Group],
       c.[Is Surplus Repeat], c.[Is Likely Technical Repeat],
       f.[Order Date], g.[Country/Region], g.[City], g.[State/Province], g.[Postal Code], g.[Region], f.[Product ID], p.[Product Name],
       f.[Sales], f.[Units], f.[Gross Profit], f.[Cost], p.[Division], f.[Inferred Order Key], f.[Is Surplus Repeat],
       f.[Is Likely Technical Repeat], p.[Product Display Name]
FROM clean.Candy_Sales c
JOIN mart.FactSales f ON f.[Row ID] = c.[Row ID]
JOIN mart.DimGeography g ON g.[Geography Key] = f.[Geography Key]
JOIN mart.DimProduct p ON p.[Product ID] = f.[Product ID]
WHERE c.[Row ID] IN ({})
ORDER BY c.[Row ID]"""
CLEAN = 24  # number of columns that come from clean


def export_records(cn):
    ids = sorted({row_id for _, row_id in select_sample(*read_csv(ROOT))})
    cur = cn.execute(RECORD_QUERY.format(",".join("?" * len(ids))), ids)
    header = [("clean." if i < CLEAN else "mart.") + d[0] for i, d in enumerate(cur.description)]
    with open(OUT / "reference_records.csv", "w", encoding="utf-8", newline="") as f:
        w = csv.writer(f)
        w.writerow(header)
        w.writerows([int(v) if isinstance(v, bool) else v for v in r] for r in cur.fetchall())
    return len(ids)


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--server", required=True)
    ap.add_argument("--pbi-port", required=True)
    args = ap.parse_args()
    OUT.mkdir(exist_ok=True)
    cn = pyodbc.connect(f"DRIVER={{ODBC Driver 17 for SQL Server}};SERVER={args.server};DATABASE=FMCG_Sales;Trusted_Connection=yes")
    sql, pbi = sql_results(args.server, cn), power_bi_results(args.pbi_port)
    keys = list(dict.fromkeys(list(sql) + list(pbi)))
    with open(OUT / "reference_results.csv", "w", encoding="utf-8", newline="") as f:
        w = csv.writer(f)
        w.writerow(["question", "metric", "scope", "sql", "power_bi"])
        w.writerows([*k, sql.get(k, ""), pbi.get(k, "")] for k in keys)
    print(len(sql), "SQL results,", len(pbi), "Power BI results,", export_records(cn), "records")


if __name__ == "__main__":
    main()
