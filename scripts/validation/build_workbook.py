"""Build excel/sales_validation.xlsx: source CSV data, live Excel formulas and the comparison with SQL and Power BI.

Python only copies source values and writes formulas. Every KPI is calculated by Excel.

Usage (Windows, Microsoft Excel installed, after export_references.py):
    python scripts/validation/build_workbook.py [--output <file.xlsx>]
"""
import argparse
import csv
import datetime as dt
import re
import shutil
import tempfile
import zipfile
from pathlib import Path

from openpyxl import Workbook
from openpyxl.formatting.rule import CellIsRule, FormulaRule
from openpyxl.styles import Alignment, Border, Font, PatternFill, Side
from openpyxl.utils import get_column_letter as L

from sample_rules import read_csv, select_sample

ROOT = Path(__file__).resolve().parents[2]
RAW, PROCESSED = ROOT / "data" / "raw", ROOT / "data" / "processed"
YEARS = [2021, 2022, 2023, 2024]
MONTHS = "Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec".split()
REGIONS = ["Atlantic", "Gulf", "Interior", "Pacific"]
DIVISIONS = ["Chocolate", "Other", "Sugar"]

# Unit: (number format, tolerance). Ratios are fractions, so 0.0001 is 0.01 percentage point.
UNITS = {"count": ("#,##0", 0), "money": ("#,##0.00", 0.01), "ratio": ("0.00%", 0.0001), "pp": ("0.0000", 0.01), "text": ("General", None)}

FONT = "Calibri"
HEAD, SUB, INPUT = (PatternFill("solid", fgColor=c) for c in ("1F3A5F", "DCE6F1", "FFF8E1"))
GOOD, BAD, WAIT = (PatternFill("solid", bgColor=c) for c in ("D5EFDB", "F8CBCB", "FFE9A8"))
LINE = Border(bottom=Side(style="thin", color="D9D9D9"))


# --------------------------------------------------------------------------- helpers
class Sheet:
    def __init__(self, wb, name, color, widths=()):
        self.ws, self.name = wb.create_sheet(name), name
        self.ws.sheet_properties.tabColor = color
        self.ws.sheet_view.showGridLines = False
        for i, w in enumerate(widths, 1):
            self.ws.column_dimensions[L(i)].width = w

    def put(self, row, col, value, fmt=None, bold=False, fill=None, color=None, wrap=False, size=None, text=False):
        c = self.ws.cell(row, col, value)
        if text or (isinstance(value, str) and not value.startswith("=")):
            c.data_type = "s"
        c.font = Font(name=FONT, size=size or 10, bold=bold, color=color)
        if fmt:
            c.number_format = fmt
        if fill:
            c.fill = fill
        c.alignment = Alignment(wrap_text=wrap, vertical="top" if wrap else "center")
        return c

    def head(self, row, names, col=1):
        for i, n in enumerate(names):
            c = self.put(row, col + i, n, bold=True, fill=HEAD, color="FFFFFF", wrap=True)
            c.alignment = Alignment(wrap_text=True, vertical="center")

    def title(self, text, note=None):
        self.put(1, 1, text, bold=True, size=14)
        if note:
            self.put(2, 1, note, color="595959")

    def section(self, row, text):
        self.put(row, 1, text, bold=True, size=11, color="1F3A5F")

    def ref(self, row, col):
        return f"{self.name}!${L(col)}${row}"

    def rng(self, r1, c1, r2, c2=None):
        return f"{self.name}!${L(c1)}${r1}:${L(c2 or c1)}${r2}"


def typed(name, text):
    """CSV text to a cell value. Customer ID and Postal Code stay text so that leading zeros survive."""
    if name in ("Order Date", "Ship Date"):
        return dt.date.fromisoformat(text)
    if name in ("Row ID", "Units"):
        return int(text)
    if name in ("Sales", "Gross Profit", "Cost", "Unit Price", "Unit Cost", "Target", "Latitude", "Longitude"):
        return float(text)
    return text


FORMATS = {"Order Date": "yyyy-mm-dd", "Ship Date": "yyyy-mm-dd", "Sales": "#,##0.00", "Gross Profit": "#,##0.00", "Cost": "#,##0.00",
           "Customer ID": "@", "Postal Code": "@"}


def source_sheet(wb, name, file):
    with open(RAW / file, encoding="utf-8-sig", newline="") as f:
        header, *rows = list(csv.reader(f))
    s = Sheet(wb, name, "7F7F7F", [max(11, len(h) + 4) for h in header])
    s.head(1, header)
    for r, row in enumerate(rows, 2):
        for c, (h, v) in enumerate(zip(header, row), 1):
            cell = s.ws.cell(r, c, typed(h, v))
            if h in FORMATS:
                cell.number_format = FORMATS[h]
    s.ws.freeze_panes = "B2"
    s.ws.auto_filter.ref = f"A1:{L(len(header))}{len(rows) + 1}"
    s.header, s.last = header, len(rows) + 1
    s.col = lambda field: s.rng(2, header.index(field) + 1, s.last)
    s.letter = lambda field: L(header.index(field) + 1)
    return s


# Number of results the workbook must contain. Fixed on purpose: counting the rows that happen to be there
# would hide a missing result. Change these only when the scope of the validation changes.
EXPECTED_CHECKS = {"reconciliation": 576, "clean": 552, "mart": 408}


# --------------------------------------------------------------------------- calculation sheets
def build(sales_rows, product_rows, references, records):
    wb = Workbook()
    wb.remove(wb.active)
    guide = Sheet(wb, "guide", "1F3A5F", [26, 110])
    summary = Sheet(wb, "summary", "2E7D32", [15, 60, 12, 12, 12, 12, 14, 14, 60])
    recon = Sheet(wb, "reconciliation", "2E7D32", [9, 9, 31, 40, 8, 15, 15, 15, 10, 13, 13, 17, 10])
    check = Sheet(wb, "record_check", "2E7D32", [9, 24, 28, 28, 28, 24, 28, 28, 11, 11])
    diff = Sheet(wb, "differences", "2E7D32", [7, 44, 14, 60, 60])
    over = Sheet(wb, "calc_overview", "2F75B5", [18] + [13] * 14)
    prod = Sheet(wb, "calc_products", "2F75B5", [16, 34, 34, 12, 18] + [12] * 21)
    targ = Sheet(wb, "calc_target", "2F75B5", [34, 14, 14, 14, 14, 16, 16])
    filt = Sheet(wb, "calc_filters", "2F75B5", [28] + [14] * 13)
    samp = Sheet(wb, "calc_sample", "2F75B5", [30, 10, 78])
    calc = Sheet(wb, "calc_sales", "2F75B5", [9, 8, 8, 9, 12, 18, 10, 18, 11, 10, 11, 28, 11, 40, 11, 11, 11, 10])
    ss = source_sheet(wb, "src_sales", "Candy_Sales.csv")
    sp = source_sheet(wb, "src_products", "Candy_Products.csv")
    st = source_sheet(wb, "src_targets", "Candy_Targets.csv")
    sf = source_sheet(wb, "src_factories", "Candy_Factories.csv")
    rres = Sheet(wb, "ref_results", "BF8F00", [60, 9, 31, 40, 18, 20])
    rrec = Sheet(wb, "ref_records", "BF8F00")
    X = {}  # (question, metric, scope) -> (cell, unit)
    Sales, Units, Profit = ss.col("Sales"), ss.col("Units"), ss.col("Gross Profit")
    Country, Region, PID, RowID = ss.col("Country/Region"), ss.col("Region"), ss.col("Product ID"), ss.col("Row ID")
    n = ss.last

    # ---- calc_sales: one formula row per source row
    a = {h: ss.letter(h) for h in ss.header}
    content = '&"|"&'.join(f"src_sales!{a[h]}{{r}}" for h in ss.header if h != "Row ID")
    columns = [
        ("Row ID", f"=src_sales!{a['Row ID']}{{r}}"),
        ("Order Year", f"=YEAR(src_sales!{a['Order Date']}{{r}})"),
        ("Order Month", f"=MONTH(src_sales!{a['Order Date']}{{r}})"),
        ("Catalog Row", f"=MATCH(src_sales!{a['Product ID']}{{r}},{sp.col('Product ID')},0)"),
        ("Standard Division", f"=INDEX({sp.col('Division')},D{{r}})"),
        ("Factory", f"=INDEX({sp.col('Factory')},D{{r}})"),
        ("Division Differs", f"=IF(src_sales!{a['Division']}{{r}}<>E{{r}},1,0)"),
        ("Inferred Order Key", f"=IF(RIGHT(src_sales!{a['Order ID']}{{r}},LEN(src_sales!{a['Product ID']}{{r}})+1)=\"-\"&src_sales!{a['Product ID']}{{r}},"
                               f"LEFT(src_sales!{a['Order ID']}{{r}},LEN(src_sales!{a['Order ID']}{{r}})-LEN(src_sales!{a['Product ID']}{{r}})-1),NA())"),
        ("Order First Row", f"=MATCH(H{{r}},$H$2:$H${n},0)"),
        ("Count Order", "=IF(I{r}=ROW()-1,1,0)"),
        ("Order Consistent", f"=IF(AND(B{{r}}=INDEX($B$2:$B${n},I{{r}}),src_sales!{a['Region']}{{r}}=INDEX({Region},I{{r}}),"
                             f"src_sales!{a['Country/Region']}{{r}}=INDEX({Country},I{{r}})),1,0)"),
        ("Order Division Key", '=H{r}&"|"&E{r}'),
        ("Count Order In Division", f"=IF(MATCH(L{{r}},$L$2:$L${n},0)=ROW()-1,1,0)"),
        ("Content Key", "=" + content),
        ("Content First Row", f"=MATCH(N{{r}},$N$2:$N${n},0)"),
        ("In Repeated Group", f"=IF(COUNTIF($O$2:$O${n},O{{r}})>1,1,0)"),
        ("Surplus Repeat", f"=IF(P{{r}}=0,0,IF(COUNTIFS($O$2:$O${n},O{{r}},$A$2:$A${n},\"<\"&A{{r}})>0,1,0))"),
        ("Month Key", "=B{r}*100+C{r}"),
    ]
    calc.head(1, [c for c, _ in columns])
    for r in range(2, n + 1):
        for c, (_, f) in enumerate(columns, 1):
            calc.ws.cell(r, c, f.format(r=r))
    calc.ws.freeze_panes = "B2"
    calc.ws.row_dimensions[1].height = 30
    C = {name: calc.rng(2, i, n) for i, (name, _) in enumerate(columns, 1)}
    Year, Month, Division, Factory = C["Order Year"], C["Order Month"], C["Standard Division"], C["Factory"]

    def total(column, *criteria):
        return "ROUND(SUMIFS(" + ",".join([column] + [x for pair in criteria for x in pair]) + "),2)"

    def register(sheet, row, col, formula, unit, *key):
        sheet.put(row, col, "=" + formula if not formula.startswith("=") else formula, UNITS[unit][0])
        if key:
            X[key] = (sheet.ref(row, col), unit)

    # ---- calc_overview: Q1, Q4, Q2, Q3
    o = over
    o.title("Q1–Q4: company, months, quarters and regions", "Every number is a formula on src_sales and calc_sales.")
    o.section(4, "Q1 and Q4. Company by order year")
    o.head(5, ["Order Year", "Sales Lines", "Total Sales", "Total Units", "Gross Profit", "Gross Profit Margin %", "YoY Sales Growth %", "YoY Units Growth %",
               "YoY Gross Profit Growth %", "Estimated Orders", "Estimated AOV", "YoY Estimated Orders Growth %", "YoY Estimated AOV Growth %"])
    for i, y in enumerate(YEARS):
        r, k = 6 + i, (Year, f"$A{6 + i}")
        o.put(r, 1, y, bold=True)
        register(o, r, 2, f"COUNTIFS({Year},$A{r})", "count")
        register(o, r, 3, total(Sales, k), "money", "Q1", "Total Sales", str(y))
        register(o, r, 4, f"SUMIFS({Units},{Year},$A{r})", "count", "Q1", "Total Units", str(y))
        register(o, r, 5, total(Profit, k), "money", "Q1", "Gross Profit", str(y))
        register(o, r, 6, f"E{r}/C{r}", "ratio", "Q1", "Gross Profit Margin %", str(y))
        register(o, r, 10, f"SUMIFS({C['Count Order']},{Year},$A{r})", "count", "Q4", "Estimated Orders", str(y))
        register(o, r, 11, f"C{r}/J{r}", "money", "Q4", "Estimated AOV", str(y))
        if i:
            for col, src, q, m in ((7, "C", "Q1", "YoY Sales Growth %"), (8, "D", "Q1", "YoY Units Growth %"), (9, "E", "Q1", "YoY Gross Profit Growth %"),
                                   (12, "J", "Q4", "YoY Estimated Orders Growth %"), (13, "K", "Q4", "YoY Estimated AOV Growth %")):
                register(o, r, col, f"{src}{r}/{src}{r - 1}-1", "ratio", q, m, str(y))
    o.section(12, "Q2. Total Sales by month. The last column counts the years in which the month is above the monthly average of its own year")
    o.head(13, ["Month", *YEARS, "Years above the monthly average"])
    for m in range(1, 13):
        r = 13 + m
        o.put(r, 1, MONTHS[m - 1], bold=True)
        for i, y in enumerate(YEARS):
            register(o, r, 2 + i, total(Sales, (C["Month Key"], f"{L(2 + i)}$13*100+{m}")), "money", "Q2", "Total Sales", f"{y}-{m:02d}")
        register(o, r, 6, "+".join(f"IF({c}{r}>{c}$26,1,0)" for c in "BCDE"), "count", "Q2", "Years above the monthly average", MONTHS[m - 1])
    o.put(26, 1, "Monthly average", bold=True)
    for c in "BCDE":
        o.put(26, " ABCDE".index(c), f"=AVERAGE({c}14:{c}25)", "#,##0.00", bold=True)
    o.section(29, "Q2. Quarter share of the year")
    o.head(30, ["Quarter", *YEARS, *[f"Share {y}" for y in YEARS]])
    for q in range(4):
        r = 31 + q
        o.put(r, 1, f"Q{q + 1}", bold=True)
        for i, y in enumerate(YEARS):
            c = L(2 + i)
            register(o, r, 2 + i, f"ROUND(SUM({c}{14 + 3 * q}:{c}{16 + 3 * q}),2)", "money")
            register(o, r, 6 + i, f"{c}{r}/{c}$35", "ratio", "Q2", "Quarter share of year %", f"{y} Q{q + 1}")
    o.put(35, 1, "Total", bold=True)
    for i in range(4):
        o.put(35, 2 + i, f"=ROUND(SUM({L(2 + i)}31:{L(2 + i)}34),2)", "#,##0.00", bold=True)
    o.section(38, "Q3. Total Sales, share and growth by region")
    o.head(39, ["Region", *YEARS, *[f"Share {y}" for y in YEARS], *[f"YoY {y}" for y in YEARS[1:]]])
    for j, g in enumerate(REGIONS):
        r = 40 + j
        o.put(r, 1, g, bold=True)
        for i, y in enumerate(YEARS):
            c = L(2 + i)
            register(o, r, 2 + i, total(Sales, (Year, f"{c}$39"), (Region, f"$A{r}")), "money", "Q3", "Total Sales", f"{y}, {g}")
            register(o, r, 6 + i, f"{c}{r}/$C${6 + i}", "ratio", "Q3", "Sales Share %", f"{y}, {g}")
            if i:
                register(o, r, 9 + i, f"{c}{r}/{L(1 + i)}{r}-1", "ratio", "Q3", "YoY Sales Growth %", f"{y}, {g}")
    o.section(46, "Q3. Growth by region and quarter, 2024 vs 2023")
    o.head(47, ["Region", *[f"{y} Q{q}" for y in (2023, 2024) for q in range(1, 5)], *[f"YoY Q{q}" for q in range(1, 5)]])
    for j, g in enumerate(REGIONS):
        r = 48 + j
        o.put(r, 1, g, bold=True)
        for i, (y, q) in enumerate([(y, q) for y in (2023, 2024) for q in range(1, 5)]):
            register(o, r, 2 + i, total(Sales, (Region, f"$A{r}"), (C["Month Key"], f'">={y * 100 + 3 * q - 2}"'), (C["Month Key"], f'"<={y * 100 + 3 * q}"')), "money")
        for q in range(4):
            register(o, r, 10 + q, f"{L(6 + q)}{r}/{L(2 + q)}{r}-1", "ratio", "Q3", "YoY Sales Growth %", f"2024 Q{q + 1}, {g}")
    o.ws.freeze_panes = "B4"

    # ---- calc_products: Q5, Q6, Q7, Q8
    p = prod
    names = [r["Product Name"] for r in product_rows]
    display = [x if " - " in x else x.replace(" -", " - ") for x in names]
    p.title("Q5–Q8: products and factories in 2024", "Ties in rank are ordered by Product ID. Products without sales have no rank and no margin.")
    p.head(4, ["Product ID", "Product Name", "Product Display Name", "Division", "Factory", "Sales Lines 2024", "Sales 2021", "Sales 2022", "Sales 2023", "Sales 2024",
               "Gross Profit 2023", "Gross Profit 2024", "Margin", "Share 2023", "Share 2024", "Gross Profit Share 2024", "Product Rank", "Cumulative Sales Share %",
               "Margin vs Overall (pp)", "Below Overall Margin", "Margin Mix Effect (pp)"])
    f, z = 5, 4 + len(names)
    t = z + 1
    for i, d in enumerate(display):
        r = f + i
        for c, field in ((1, "Product ID"), (2, "Product Name"), (4, "Division"), (5, "Factory")):
            p.put(r, c, f"=src_products!{sp.letter(field)}{2 + i}")
        p.put(r, 3, f'=IF(ISNUMBER(SEARCH(" - ",B{r})),B{r},SUBSTITUTE(B{r}," -"," - "))')
        register(p, r, 6, f"COUNTIFS({PID},$A{r},{Year},2024)", "count", "Q5", "Sales Lines", d)
        for j, y in enumerate(YEARS):
            register(p, r, 7 + j, total(Sales, (PID, f"$A{r}"), (Year, str(y))), "money", *(("Q5", "Total Sales", d) if y == 2024 else ()))
        register(p, r, 11, total(Profit, (PID, f"$A{r}"), (Year, "2023")), "money")
        register(p, r, 12, total(Profit, (PID, f"$A{r}"), (Year, "2024")), "money", "Q5", "Gross Profit", d)
        register(p, r, 13, f'IF(J{r}<>0,L{r}/J{r},IF(I{r}<>0,K{r}/I{r},""))', "ratio", "Q6", "Gross Profit Margin %", d)
        register(p, r, 14, f"I{r}/I${t}", "ratio")
        register(p, r, 15, f"J{r}/J${t}", "ratio", "Q5", "Sales Share %", d)
        register(p, r, 16, f"L{r}/L${t}", "ratio", "Q5", "Gross Profit Share %", d)
        register(p, r, 17, f'IF(J{r}=0,"",1+SUMPRODUCT((J${f}:J${z}>J{r})+(J${f}:J${z}=J{r})*(A${f}:A${z}<A{r})))', "count", "Q5", "Product Rank", d)
        register(p, r, 18, f'IF(Q{r}="","",SUMIFS(J${f}:J${z},Q${f}:Q${z},"<="&Q{r})/J${t})', "ratio", "Q5", "Cumulative Sales Share %", d)
        register(p, r, 19, f'IF(J{r}=0,"",(L{r}/J{r}-M${t})*100)', "pp", "Q6", "Margin vs Overall (pp)", d)
        register(p, r, 20, f'IF(J{r}=0,0,IF(L{r}/J{r}<M${t},1,0))', "count", "Q6", "Below Overall Margin (1 = yes)", d)
        register(p, r, 21, f'IF(M{r}="",0,(O{r}-N{r})*(M{r}-M${t + 1})*100)', "pp", "Q7", "Margin Mix Effect (pp)", d)
    p.put(t, 1, "Total", bold=True)
    for c in [6, 7, 8, 9, 10, 11, 12]:
        p.put(t, c, f"=ROUND(SUM({L(c)}{f}:{L(c)}{z}),2)", "#,##0" if c == 6 else "#,##0.00", bold=True)
    p.put(t, 13, f"=L{t}/J{t}", "0.00%", bold=True)
    p.put(t, 20, f"=SUM(T{f}:T{z})", "0", bold=True)
    register(p, t, 21, f"SUM(U{f}:U{z})", "pp", "Q7", "Margin Mix Effect (pp)", "Total")
    p.put(t + 1, 1, "Overall margin 2023", bold=True)
    p.put(t + 1, 13, f"=K{t}/I{t}", "0.00%", bold=True)
    p.put(t + 2, 1, "Change of overall margin, 2024 vs 2023 (pp)", bold=True)
    register(p, t + 2, 13, f"(M{t}-M{t + 1})*100", "pp", "Q7", "Change of overall margin (pp)", "2024 vs 2023")
    r0 = t + 5
    p.section(r0 - 1, "Q5. Concentration by year")
    p.head(r0, ["Order Year", "Top 1 Sales Share %", "Top 5 Sales Share %"])
    for j, y in enumerate(YEARS):
        c = L(7 + j)
        p.put(r0 + 1 + j, 1, y, bold=True)
        register(p, r0 + 1 + j, 2, f"MAX({c}{f}:{c}{z})/{c}{t}", "ratio", "Q5", "Top 1 Sales Share %", str(y))
        register(p, r0 + 1 + j, 3, f"SUMPRODUCT(LARGE({c}{f}:{c}{z},{{1,2,3,4,5}}))/{c}{t}", "ratio", "Q5", "Top 5 Sales Share %", str(y))
    r1 = r0 + 8
    p.section(r1 - 1, "Q8. Factories in 2024, by the product catalog")
    p.head(r1, ["Factory", "Products in catalog", "Products with sales", "Sales Lines", "Total Sales", "Sales Share %"])
    for j in range(sf.last - 1):
        r = r1 + 1 + j
        name = list(csv.reader(open(RAW / "Candy_Factories.csv", encoding="utf-8-sig")))[j + 1][0]
        p.put(r, 1, f"=src_factories!A{2 + j}")
        register(p, r, 2, f"COUNTIFS(E${f}:E${z},A{r})", "count", "Q8", "Products in catalog", name)
        register(p, r, 3, f'COUNTIFS(E${f}:E${z},A{r},J${f}:J${z},">0")', "count", "Q8", "Products with sales", name)
        register(p, r, 4, f"COUNTIFS({Factory},A{r},{Year},2024)", "count", "Q8", "Sales Lines", name)
        register(p, r, 5, total(Sales, (Factory, f"A{r}"), (Year, "2024")), "money", "Q8", "Total Sales", name)
        register(p, r, 6, f"E{r}/J${t}", "ratio", "Q8", "Sales Share %", name)
    p.ws.freeze_panes = "D5"

    # ---- calc_target: Q9, Q10, Q11
    g = targ
    g.title("Q9–Q11: target year 2024", "Targets exist only by Division for the whole year. They are not split by product or month.")
    g.section(4, "Q9. Actual vs target")
    g.head(5, ["Division", "Actual Sales 2024", "Sales Target 2024", "Target Variance", "Target Achievement %", "Target Status", "Target Reached Month"])
    for i, d in enumerate([*DIVISIONS, "Company"]):
        r = 6 + i
        g.put(r, 1, d, bold=True)
        if d == "Company":
            register(g, r, 2, "ROUND(SUM(B6:B8),2)", "money", "Q9", "Actual Sales 2024", d)
            register(g, r, 3, "SUM(C6:C8)", "money", "Q9", "Sales Target 2024", d)
        else:
            register(g, r, 2, total(Sales, (Division, f"A{r}"), (Year, "2024")), "money", "Q9", "Actual Sales 2024", d)
            register(g, r, 3, f"INDEX({st.col('Target')},MATCH(A{r},{st.col('Division')},0))", "money", "Q9", "Sales Target 2024", d)
        register(g, r, 4, f"ROUND(B{r}-C{r},2)", "money", "Q9", "Target Variance", d)
        register(g, r, 5, f"B{r}/C{r}", "ratio", "Q9", "Target Achievement %", d)
        register(g, r, 6, f'IF(B{r}>=C{r},"Achieved","Not Achieved")', "text", "Q9", "Target Status", d)
        c = L(2 + i)
        register(g, r, 7, f'IF({c}$29<C{r},"Not reached","2024-"&TEXT(COUNTIF({c}$18:{c}$29,"<"&C{r})+1,"00"))', "text", "Q11", "Target Reached Month", d)
    g.section(15, "Q11. Cumulative sales in 2024")
    g.head(17, ["Month", *DIVISIONS, "Company"])
    for m in range(1, 13):
        r = 17 + m
        g.put(r, 1, f"2024-{m:02d}", bold=True)
        for i, d in enumerate(DIVISIONS):
            register(g, r, 2 + i, total(Sales, (Division, f"{L(2 + i)}$17"), (C["Month Key"], '">=202401"'), (C["Month Key"], f'"<={202400 + m}"')), "money",
                     "Q11", "Cumulative Sales 2024", f"2024-{m:02d}, {d}")
        register(g, r, 5, f"ROUND(SUM(B{r}:D{r}),2)", "money", "Q11", "Cumulative Sales 2024", f"2024-{m:02d}, Company")
    g.section(32, "Q10. Products within their Division in 2024")
    g.head(33, ["Product", "Division", "Actual Sales 2024", "Share of Division %"])
    for i, d in enumerate(display):
        r = 34 + i
        g.put(r, 1, f"=calc_products!C{f + i}")
        g.put(r, 2, f"=calc_products!D{f + i}")
        register(g, r, 3, f"calc_products!J{f + i}", "money", "Q10", "Actual Sales 2024", d)
        register(g, r, 4, f"C{r}/INDEX(B$6:B$8,MATCH(B{r},A$6:A$8,0))", "ratio", "Q10", "Share of Division %", d)

    # ---- calc_filters
    x = filt
    x.title("Report filter combinations", 'Change the yellow cells to test another combination. "All" means no filter.')
    x.head(4, ["Scope", "Year", "Country", "Region", "Division", "Sales Lines", "Total Sales", "Total Units", "Gross Profit", "Gross Profit Margin %",
               "Estimated Orders", "Estimated AOV", "Sales, previous year", "YoY Sales Growth %"])
    scopes = list(dict.fromkeys(k[2] for k in references if k[0] == "Filters"))
    for i, label in enumerate(scopes):
        r = 5 + i
        parts = label.split(", ")
        x.put(r, 1, label, bold=True, text=True)
        values = [int(parts[0]) if parts[0].isdigit() else "All"]
        for options in (["United States", "Canada"], REGIONS, DIVISIONS):
            values.append(next((v for v in parts[1:] if v in options), "All"))
        for c, v in enumerate(values, 2):
            x.put(r, c, v, fill=INPUT)
        where = [(col, f'IF({c}{r}="All","<>",{c}{r})') for col, c in ((Country, "$C"), (Region, "$D"), (Division, "$E"))]
        now = [(Year, f'IF($B{r}="All","<>",$B{r})'), *where]
        flat = ",".join(v for pair in now for v in pair)
        register(x, r, 6, f"COUNTIFS({flat})", "count", "Filters", "Sales Lines", label)
        register(x, r, 7, total(Sales, *now), "money", "Filters", "Total Sales", label)
        register(x, r, 8, f"SUMIFS({Units},{flat})", "count", "Filters", "Total Units", label)
        register(x, r, 9, total(Profit, *now), "money", "Filters", "Gross Profit", label)
        register(x, r, 10, f'IF(G{r}=0,"",I{r}/G{r})', "ratio", "Filters", "Gross Profit Margin %", label)
        register(x, r, 11, f'IF($E{r}="All",SUMIFS({C["Count Order"]},{flat}),SUMIFS({C["Count Order In Division"]},{flat}))', "count", "Filters", "Estimated Orders", label)
        register(x, r, 12, f'IF(K{r}=0,"",G{r}/K{r})', "money", "Filters", "Estimated AOV", label)
        register(x, r, 13, f'IF($B{r}="All","",{total(Sales, (Year, f"$B{r}-1"), *where)})', "money")
        register(x, r, 14, f'IF(N($M{r})=0,"",G{r}/M{r}-1)', "ratio", *(("Filters", "YoY Sales Growth %", label) if values[0] != "All" else ()))
    x.ws.freeze_panes = "B5"

    # ---- calc_sample: the rules, recalculated by Excel
    m = samp
    m.title("Which records are checked, and why", "Each Row ID is found by a formula, so anyone gets the same records from the same source file.")
    m.head(4, ["Rule", "Row ID", "How the record is chosen"])
    smallest = lambda condition, k=1: f"_xlfn.AGGREGATE(15,6,{RowID}/({condition}),{k})"
    name_col = ss.col("Product Name")
    sample = select_sample(sales_rows, product_rows)
    seen, line, counter = {}, 5, {}
    for rule, row_id in sample:
        k = counter[rule] = counter.get(rule, 0) + 1
        how, formula = {
            "Systematic": (f"Sort by Row ID, take position 1 + {k - 1} x (rows / 10, rounded down)", f"SMALL({RowID},1+{k - 1}*INT(COUNT({RowID})/10))"),
            "Division differs": ("Every row whose Division in Candy_Sales differs from Candy_Products", smallest(f"{C['Division Differs']}=1", k)),
            "First repeated pair": (("Earliest copy of the repeated pair below", smallest(f"{C['Content First Row']}=INDEX({C['Content First Row']},MATCH(B{line + 1},{RowID},0))"))
                                    if k == 1 else ("Smallest Row ID that repeats an earlier row on the other 17 columns", smallest(f"{C['Surplus Repeat']}=1"))),
            "Likely technical repeat": ("Fixed Row ID from the Day 1 survey (docs/data_profiling.md). It cannot be derived from the Maven files", None),
            "Canada": ("Smallest Row ID in Canada", smallest(f'{Country}="Canada"')),
            "Postal code starts with 0": ("Smallest Row ID whose postal code starts with 0", smallest(f'LEFT({ss.col("Postal Code")},1)="0"')),
            "Earliest order date": ("Smallest Row ID on the earliest order date", smallest(f"{ss.col('Order Date')}=MIN({ss.col('Order Date')})")),
            "Latest order date": ("Smallest Row ID on the latest order date", smallest(f"{ss.col('Order Date')}=MAX({ss.col('Order Date')})")),
            "Largest sale": ("Smallest Row ID with the largest Sales value", smallest(f"{Sales}=MAX({Sales})")),
            "Product name without a space": ('Smallest Row ID whose product name has " -" without the space after it',
                                             smallest(f'ISNUMBER(SEARCH(" -",{name_col}))*NOT(ISNUMBER(SEARCH(" - ",{name_col})))')),
        }[rule]
        if row_id in seen:
            how += f". Same record as row {seen[row_id]} of this sheet, checked once"
        m.put(line, 1, rule)
        m.put(line, 2, row_id if formula is None else "=" + formula, "0", fill=INPUT if formula is None else None)
        m.put(line, 3, how)
        seen.setdefault(row_id, line)
        line += 1
    sample_last = line - 1

    # ---- reference sheets
    rres.head(1, ["Key", "Question", "Metric", "Scope", "SQL", "Power BI"])
    for r, (key, (sql, pbi)) in enumerate(references.items(), 2):
        for c, v in enumerate(["|".join(key), *key, sql, pbi], 1):
            cell = rres.ws.cell(r, c, v)
            if isinstance(v, str):
                cell.data_type = "s"
    rres.ws.freeze_panes = "A2"
    rlast = len(references) + 1
    header, rec_rows = records
    rrec.head(1, header)
    for c, h in enumerate(header, 1):
        rrec.ws.column_dimensions[L(c)].width = max(12, len(h) + 2)
        field = h.split(".", 1)[1]
        for r, row in enumerate(rec_rows, 2):
            v = row[c - 1]
            v = int(v) if field.startswith("Is ") else typed(field, v)
            cell = rrec.ws.cell(r, c, v)
            if field in FORMATS:
                cell.number_format = FORMATS[field]
    rrec.ws.freeze_panes = "B2"

    # ---- reconciliation
    q = recon
    q.title("Excel compared with SQL Server and Power BI", "Column F links to the calculation sheets. Columns G and H come from ref_results. A blank means that tool does not show this number.")
    q.head(4, ["ID", "Question", "Metric", "Scope", "Unit", "Excel", "SQL", "Power BI", "Tolerance", "Excel - SQL", "Excel - Power BI", "Compared with", "Result"])
    missing = [k for k in references if k not in X]
    extra = [k for k in X if k not in references]
    # Margin of a product that has no 2024 sales is an Excel helper value, not a KPI.
    extra = [k for k in extra if k[2] != "Fun Dip"]
    if missing or extra:
        raise SystemExit(f"Keys without a partner. Reference only: {missing[:5]} Excel only: {extra[:5]}")
    first = 5
    for i, key in enumerate(references):
        r = first + i
        cell, unit = X[key]
        fmt, tol = UNITS[unit]
        q.put(r, 1, f"R{i + 1:03d}")
        for c, v in enumerate(key, 2):
            q.put(r, c, v, text=True)
        q.put(r, 5, unit)
        q.put(r, 6, "=" + cell, fmt)
        for c, col in ((7, "E"), (8, "F")):
            look = f"INDEX(ref_results!${col}$2:${col}${rlast},MATCH($B{r}&\"|\"&$C{r}&\"|\"&$D{r},ref_results!$A$2:$A${rlast},0))"
            q.put(r, c, f'=IF({look}="","",{look})', fmt)
        q.put(r, 9, "exact" if tol in (None, 0) else tol, None if tol in (None, 0) else ("0.00%" if unit == "ratio" else "0.00"))
        for c, col in ((10, "G"), (11, "H")):
            q.put(r, c, f'=IF({col}{r}="","",IF(AND(ISNUMBER(F{r}),ISNUMBER({col}{r})),F{r}-{col}{r},IF(EXACT(F{r},{col}{r}),0,"different")))',
                  {"ratio": "0.0000%", "text": "0"}.get(unit, "0.0000"))
        q.put(r, 12, f'=IF(AND(G{r}<>"",H{r}<>""),"SQL + Power BI",IF(G{r}<>"","SQL only",IF(H{r}<>"","Power BI only","no reference")))')
        limit = f"N(I{r})+0.000000001"
        ok = lambda c: f'IF({c}{r}="",TRUE,IF(ISNUMBER({c}{r}),ABS({c}{r})<={limit},FALSE))'
        q.put(r, 13, f'=IF(L{r}="no reference","FAIL",IF(AND({ok("J")},{ok("K")}),"PASS","FAIL"))', bold=True)
        for c in range(1, 14):
            q.ws.cell(r, c).border = LINE
    qlast = first + len(references) - 1
    q.ws.freeze_panes = "E5"
    q.ws.auto_filter.ref = f"A4:M{qlast}"

    # ---- record_check
    k = check
    k.title("Sample records, field by field: CSV, clean and mart",
            "Column C is read from src_sales by formula. Expected values follow the approved cleaning rules, so an intended change is not a difference.")
    k.head(4, ["Row ID", "Field", "Source value (CSV)", "Expected in clean", "Actual in clean", "Treatment", "Expected in mart", "Actual in mart", "clean", "mart"])
    renamed = {"Division": "Source Division"}
    not_in_mart = {"Order ID", "Ship Date", "Ship Mode", "Customer ID", "Division"}
    look = lambda column, row: f"INDEX(ref_records!${column}$2:${column}${len(rec_rows) + 1},MATCH($A{row},ref_records!$A$2:$A${len(rec_rows) + 1},0))"
    hl = {h: L(c) for c, h in enumerate(header, 1)}
    r = 5
    for row_id, sline in seen.items():
        fields = [(h, f"INDEX({ss.col(h)},MATCH($A{{r}},{RowID},0))", None, "clean." + renamed.get(h, h), None if h in not_in_mart else "mart." + h) for h in ss.header if h != "Row ID"]
        pick = lambda name: f"INDEX({C[name]},MATCH($A{{r}},{RowID},0))"
        fields += [
            ("Standard Division", f"INDEX({ss.col('Division')},MATCH($A{{r}},{RowID},0))", pick("Standard Division"), "clean.Standard Division", "mart.Division"),
            ("Is Division Mismatch", None, pick("Division Differs"), "clean.Is Division Mismatch", None),
            ("Inferred Order Key", None, pick("Inferred Order Key"), "clean.Inferred Order Key", "mart.Inferred Order Key"),
            ("Is In Repeated Group", None, pick("In Repeated Group"), "clean.Is In Repeated Group", None),
            ("Is Surplus Repeat", None, pick("Surplus Repeat"), "clean.Is Surplus Repeat", "mart.Is Surplus Repeat"),
            ("Is Likely Technical Repeat", None, "IF(OR($A{r}=392,$A{r}=1700),1,0)", "clean.Is Likely Technical Repeat", "mart.Is Likely Technical Repeat"),
            ("Product Display Name", f"INDEX({name_col},MATCH($A{{r}},{RowID},0))",
             f"INDEX(calc_products!$C${f}:$C${z},MATCH(INDEX({PID},MATCH($A{{r}},{RowID},0)),calc_products!$A${f}:$A${z},0))", None, "mart.Product Display Name"),
        ]
        for field, source, rule, clean_h, mart_h in fields:
            fmt = FORMATS.get(field, "General")
            fmt = "General" if fmt == "@" else fmt
            k.put(r, 1, f"=calc_sample!B{sline}", "0")
            k.put(r, 2, field)
            k.put(r, 3, "=" + source.format(r=r) if source else "–", fmt)
            expected = "=" + rule.format(r=r) if rule else f"=C{r}"
            if clean_h:
                k.put(r, 4, expected, fmt)
                k.put(r, 5, "=" + look(hl[clean_h], r), fmt)
            else:
                k.put(r, 4, "–"), k.put(r, 5, "–")
            if rule is None:
                treatment = "Kept in clean only" if mart_h is None else "Unchanged"
            elif source:
                e = "D" if clean_h else "G"
                treatment = f'=IF(EXACT(C{r},{e}{r}),"Unchanged","Intended change")'
            else:
                treatment = "Added by the project"
            k.put(r, 6, treatment)
            if mart_h:
                k.put(r, 7, expected if not clean_h else f"=D{r}", fmt)
                k.put(r, 8, "=" + look(hl[mart_h], r), fmt)
            else:
                k.put(r, 7, "–"), k.put(r, 8, "–")
            for c, e, act in ((9, "D", "E"), (10, "G", "H")):
                here = clean_h if c == 9 else mart_h
                k.put(r, c, f'=IF(AND(ISNUMBER({e}{r}),ISNUMBER({act}{r})),IF(ABS(N({e}{r})-N({act}{r}))<0.000001,"PASS","FAIL"),'
                            f'IF(ISNUMBER({e}{r})<>ISNUMBER({act}{r}),"FAIL",IF(EXACT({e}{r},{act}{r}),"PASS","FAIL")))' if here else "n/a", bold=True)
            for c in range(1, 11):
                k.ws.cell(r, c).border = LINE
            r += 1
    klast = r - 1
    k.ws.freeze_panes = "C5"
    k.ws.auto_filter.ref = f"A4:J{klast}"

    # ---- summary
    w = summary
    w.title("Validation summary")
    w.put(2, 1, "Overall result", bold=True)
    w.section(4, "1. Reconciliation by question")
    w.head(5, ["Question", "Content", "Checks", "PASS", "FAIL", "SQL + Power BI", "SQL only", "Power BI only", "Note"])
    topics = {"Q1": "Company by year", "Q2": "Months and quarters", "Q3": "Regions", "Q4": "Estimated orders and AOV", "Q5": "Product ranking and concentration",
              "Q6": "Products below the overall margin", "Q7": "Margin mix effect", "Q8": "Factories", "Q9": "Actual vs target", "Q10": "Products within Division",
              "Q11": "Cumulative sales and the target month", "Filters": "KPI cards under report filters"}
    notes = {"Q2": "Báo cáo vẽ 48 tháng nhưng không có số cho tỷ trọng quý và số năm trên trung bình", "Q5": "Top 1 không có measure riêng",
             "Q6": "SQL chỉ liệt kê sản phẩm có biên thấp hơn biên chung", "Q8": "Báo cáo không hiện số sản phẩm của nhà máy"}
    col = lambda c: f"reconciliation!${c}${first}:${c}${qlast}"
    for i, (key, text) in enumerate(topics.items()):
        r = 6 + i
        w.put(r, 1, key, bold=True), w.put(r, 2, text)
        w.put(r, 3, f"=COUNTIFS({col('B')},A{r})", "#,##0")
        for c, result in ((4, "PASS"), (5, "FAIL")):
            w.put(r, c, f'=COUNTIFS({col("B")},$A{r},{col("M")},"{result}")', "#,##0")
        for c, kind in ((6, "SQL + Power BI"), (7, "SQL only"), (8, "Power BI only")):
            w.put(r, c, f'=COUNTIFS({col("B")},$A{r},{col("L")},"{kind}")', "#,##0")
        w.put(r, 9, notes.get(key), color="595959")
    r = 6 + len(topics)
    tot = r
    w.put(r, 1, "Total", bold=True)
    for c in range(3, 9):
        w.put(r, c, f"=SUM({L(c)}6:{L(c)}{r - 1})", "#,##0", bold=True)
    r += 2
    w.section(r, "2. Sample records")
    w.head(r + 1, ["Check", "Content", "Expected", "PASS", "FAIL", "Missing or error"])
    kc = lambda c: f"record_check!${c}$5:${c}${klast}"
    for i, (key, text, c) in enumerate((("clean", "CSV compared with the clean schema", "I"), ("mart", "CSV compared with the mart schema", "J"))):
        rr = r + 2 + i
        w.put(rr, 1, key, bold=True), w.put(rr, 2, f"{text}, {len(seen)} records")
        w.put(rr, 3, EXPECTED_CHECKS[key], "#,##0")
        for cc, result in ((4, "PASS"), (5, "FAIL")):
            w.put(rr, cc, f'=COUNTIF({kc(c)},"{result}")', "#,##0")
        w.put(rr, 6, f"=C{rr}-D{rr}-E{rr}", "#,##0")
    rec_a, rec_b = r + 2, r + 3
    r += 6
    w.section(r, "3. Checks on the workbook itself")
    w.head(r + 1, ["Check", "Content", "Expected", "Actual", "Result"])
    integrity = [
        ("Rows in src_sales", 10194, f"=COUNT({RowID})"),
        ("Distinct Row ID values", 10194, f"=SUMPRODUCT(--(FREQUENCY({RowID},{RowID})>0))"),
        ("Rows without a product in the catalog", 0, f"=COUNT({RowID})-COUNT({C['Catalog Row']})"),
        ("Rows whose Order ID does not end with the Product ID", 0, f"=COUNT({RowID})-SUMPRODUCT(--ISTEXT({C['Inferred Order Key']}))"),
        ("Rows whose order spans another year, country or region", 0, f"=COUNT({RowID})-SUM({C['Order Consistent']})"),
        ("Sum of the four years minus the sum of the column, Sales", 0, f"=ROUND(SUM(calc_overview!C6:C9)-SUM({Sales}),2)"),
        ("Sum of the regions minus the company, 2024", 0, "=ROUND(SUM(calc_overview!E40:E43)-calc_overview!C9,2)"),
        ("Sum of the products minus the company, 2024", 0, f"=ROUND(calc_products!J{t}-calc_overview!C9,2)"),
        ("Sum of the mix effects minus the change of margin (pp)", 0, f"=ROUND(calc_products!U{t}-calc_products!M{t + 2},8)"),
        ("Rows in repeated groups", 620, f"=SUM({C['In Repeated Group']})"),
        ("Surplus repeats kept in every total", 313, f"=SUM({C['Surplus Repeat']})"),
        ("Rows with another Division in Candy_Sales", 6, f"=SUM({C['Division Differs']})"),
        ("Comparisons that have no Power BI value", 42, f"=COUNTIF({col('L')},\"SQL only\")"),
        ("Comparisons that have no SQL value", 10, f"=COUNTIF({col('L')},\"Power BI only\")"),
        ("Formula errors in the calculation sheets", 0, "=" + "+".join(f"SUMPRODUCT(--ISERROR({s}))" for s in (
            f"calc_sales!A2:R{n}", "calc_overview!A1:N60", f"calc_products!A1:U{r1 + 8}", "calc_target!A1:G50", "calc_filters!A1:N20", "calc_sample!A1:C40"))),
        ("KPI comparisons with a PASS or FAIL result", EXPECTED_CHECKS["reconciliation"], f"=D{tot}+E{tot}"),
        ("Sample record checks with a PASS or FAIL result, clean", EXPECTED_CHECKS["clean"], f"=D{rec_a}+E{rec_a}"),
        ("Sample record checks with a PASS or FAIL result, mart", EXPECTED_CHECKS["mart"], f"=D{rec_b}+E{rec_b}"),
        ("Formula errors in reconciliation, record_check and this sheet", 0, None),  # filled below
        ("Acceptance rows with a PASS, FAIL or PENDING result", None, None),  # filled below
    ]
    ia = r + 2
    for i, (text, expected, actual) in enumerate(integrity):
        rr = ia + i
        w.put(rr, 1, f"I{i + 1}", bold=True), w.put(rr, 2, text), w.put(rr, 3, expected, "#,##0"), w.put(rr, 4, actual, "#,##0.00" if "minus" in text else "#,##0")
        w.put(rr, 5, f'=IF(ISNUMBER(D{rr}),IF(D{rr}=C{rr},"PASS","FAIL"),"FAIL")', bold=True)
    ib = ia + len(integrity) - 1

    r = ib + 3
    w.section(r, "4. Acceptance criteria (docs/business_requirements.md, section 8)")
    w.head(r + 1, ["No.", "Criterion", "Expected", "Excel", "SQL", "Power BI", "Result", "", "Evidence"])
    pos = {key: first + i for i, key in enumerate(references)}
    def triple(key):
        i = pos[key]
        return [f"=reconciliation!{c}{i}" for c in "FGH"], f'reconciliation!M{i}="PASS"'
    D8, D9 = ("Q5", "Top 5 Sales Share %", "2024"), ("Q1", "Gross Profit Margin %", "2024")
    lines = [
        ("1", "Ba trang trả lời đủ các câu hỏi Must", None, None, "PAGE", "Q1–Q3 ở Sales Overview, Q5–Q6 ở Product Performance, Q9–Q10 ở Target Performance"),
        ("2", "Total Sales, toàn bộ dữ liệu", 141783.63, ("Filters", "Total Sales", "All years"), "", "Mọi điều kiện lọc khác nằm trong reconciliation"),
        ("2", "Total Units, toàn bộ dữ liệu", 38654, ("Filters", "Total Units", "All years"), "", ""),
        ("2", "Gross Profit, toàn bộ dữ liệu", 93442.80, ("Filters", "Gross Profit", "All years"), "", ""),
        ("3", "Estimated Orders, toàn bộ dữ liệu", 5111, ("Filters", "Estimated Orders", "All years"), "", ""),
        ("3", "Estimated Orders, 2024", 1723, ("Q4", "Estimated Orders", "2024"), "", ""),
        ("4", "Doanh số thực tế 2024 của trang Target Performance", 46968.11, ("Q9", "Actual Sales 2024", "Company"), "", ""),
        ("4", "Tổng chỉ tiêu 2024", 45000, ("Q9", "Sales Target 2024", "Company"), "", ""),
        ("5", "Mỗi nhận định nêu chỉ số, phạm vi, thời gian, giới hạn và truy vấn SQL", None, None, "DOC", "Sáu nhận định trong docs/business_insights.md, dẫn về sql/05_data_analysis.sql và sql/06_business_insights.sql"),
        ("6", "Giao diện tiếng Anh, giả định được ghi trên trang", None, None, "PAGE", "Kiểm tra trên trang, ghi trong docs/data_validation.md"),
        ("7", "Chọn Sugar: Target Achievement % của toàn công ty không đổi", 1.0437, ("Q9", "Target Achievement %", "Company"), "", "Số liệu ở đây, phản ứng khi bấm được thử trên trang"),
        ("7", "Tổng doanh số Sugar 2024", 117.40, ("Q9", "Actual Sales 2024", "Sugar"), "", ""),
        ("7", "Fun Dip 2024", 0, ("Q10", "Actual Sales 2024", "Fun Dip"), "", ""),
        ("8", "Top 5 Sales Share %, 2024", 0.9236, D8, "", "Nút Top 5 được thử trên trang"),
        ("8", "Biên chung vẫn giữ nguyên khi bật Top 5", 0.6590, D9, "", ""),
        ("9", "Biểu đồ tháng luôn đủ bốn năm", None, None, "PAGE", "Đã thử khi chọn từng năm và khi không chọn năm. 48 giá trị nằm trong reconciliation, Q2"),
    ]
    acc = r + 2
    for i, (no, text, expected, key, status, evidence) in enumerate(lines):
        rr = acc + i
        w.put(rr, 1, no, bold=True), w.put(rr, 2, text, wrap=True), w.put(rr, 9, evidence, color="595959", wrap=True)
        if key:
            unit = X[key][1]
            fmt = UNITS[unit][0]
            w.put(rr, 3, expected, fmt)
            cells, passed = triple(key)
            for c, v in enumerate(cells, 4):
                w.put(rr, c, v, fmt)
            eps = 0.00005001 if unit == "ratio" else 0.000001
            w.put(rr, 7, f'=IF(AND({passed},ABS(D{rr}-C{rr})<={eps}),"PASS","FAIL")', bold=True)
        else:
            w.put(rr, 7, {"PAGE": "PASS (page test)", "DOC": "PASS (document)"}[status], bold=True)
        for c in range(1, 10):
            w.ws.cell(rr, c).border = LINE

    last = acc + len(lines) - 1
    results = f"G{acc}:G{last}"
    # The last two integrity checks also cover this section, so they are written once its rows are known.
    w.put(ib - 1, 4, "=" + "+".join(f"SUMPRODUCT(--ISERROR({s}))" for s in (
        f"reconciliation!A{first}:M{qlast}", f"record_check!A5:J{klast}", f"C6:H{tot}", f"C{rec_a}:F{rec_b}", f"C{acc}:G{last}")), "#,##0")
    w.put(ib, 3, len(lines), "#,##0")
    w.put(ib, 4, f'=COUNTIF({results},"PASS*")+COUNTIF({results},"FAIL")+COUNTIF({results},"PENDING*")', "#,##0")
    # Overall result: every expected result is there, none is FAIL, and anything Excel cannot evaluate counts as FAIL.
    conditions = [f"C{tot}={EXPECTED_CHECKS['reconciliation']}", f"D{tot}={EXPECTED_CHECKS['reconciliation']}", f"E{tot}=0"]
    for rr, key in ((rec_a, "clean"), (rec_b, "mart")):
        conditions += [f"D{rr}={EXPECTED_CHECKS[key]}", f"E{rr}=0"]
    conditions += [f'COUNTIF(E{ia}:E{ib},"PASS")={len(integrity)}', f'COUNTIF({results},"PASS*")+COUNTIF({results},"PENDING*")={len(lines)}']
    w.put(2, 2, f'=IFERROR(IF(AND({",".join(conditions)}),"PASS","FAIL"),"FAIL")', bold=True, size=12)

    # ---- differences
    d = diff
    d.title("Differences found and how they are handled")
    d.head(4, ["ID", "Difference", "Size", "Explanation", "Decision"])
    fizzy = [(Year, "2024"), (C["Division Differs"], "1")]
    items = [
        ("Dòng có Division trong Candy_Sales khác Candy_Products", f"=SUM({C['Division Differs']})", "#,##0",
         "Cả sáu dòng là Fizzy Lifting Drinks: Candy_Sales ghi Sugar, Candy_Products ghi Other.",
         "Dùng Division của Candy_Products cho toàn dự án (quyết định D4). Giá trị nguồn vẫn được giữ ở clean, cột Source Division."),
        ("Doanh số 2024 của các dòng này", "=" + total(Sales, *fizzy), "#,##0.00",
         "Đây là phần chênh của Sugar và Other nếu dùng Division của Candy_Sales. Tổng công ty không đổi.",
         "Giữ số theo danh mục sản phẩm: Sugar 117,40 và Other 3.470,75."),
        ("Sản phẩm có tên hiển thị khác tên nguồn", f"=SUMPRODUCT(--(calc_products!B{f}:B{z}<>calc_products!C{f}:C{z}))", "#,##0",
         'Nguồn viết "Wonka Bar -Scrumdiddlyumptious", thiếu dấu cách sau gạch nối.',
         "Chỉ sửa ở Product Display Name để hiển thị. Product Name giữ nguyên theo nguồn."),
        ("Dòng lặp lại toàn bộ 17 cột ngoài Row ID", f"=SUM({C['Surplus Repeat']})", "#,##0",
         "Không có bằng chứng các dòng này là lỗi nhập trùng.", "Giữ trong mọi tổng (quyết định D2) và gắn cờ Is Surplus Repeat. Excel, SQL và Power BI đều tính cả các dòng này."),
        ("Doanh số của các dòng lặp, bốn năm", f"=ROUND(SUMIFS({Sales},{C['Surplus Repeat']},1),2)", "#,##0.00",
         "Phần doanh số sẽ giảm nếu sau này xác nhận tất cả đều là dòng trùng.", "Đã phân tích độ nhạy ở Day 2.3."),
        ("Dòng có Ship Date sau Order Date hơn một năm", f"=SUMPRODUCT(--({ss.col('Ship Date')}-{ss.col('Order Date')}>366))", "#,##0",
         "Ship Date của nguồn cách Order Date từ 2.000 đến 2.011 ngày, nên không phản ánh thời gian giao hàng.", "Giữ nguyên ở clean, không đưa vào mart và không dùng cho KPI nào."),
    ]
    for i, (text, value, fmt, why, decision) in enumerate(items):
        rr = 5 + i
        d.put(rr, 1, f"G{i + 1}", bold=True, wrap=True), d.put(rr, 2, text, wrap=True), d.put(rr, 3, value, fmt, wrap=True), d.put(rr, 4, why, wrap=True), d.put(rr, 5, decision, wrap=True)
    rr = 5 + len(items) + 2
    d.section(rr, "Largest gap between tools (all within the tolerance)")
    d.head(rr + 1, ["Unit", "Compared with", "Largest gap", "Explanation"])
    for j, (unit, tool, c, why) in enumerate([(u, tl, cc, "SQL in tỷ lệ với 2 chữ số thập phân, Excel giữ đủ số lẻ" if tl == "SQL" and u != "count" else "") for u in ("count", "money", "ratio", "pp") for tl, cc in (("SQL", "J"), ("Power BI", "K"))]):
        i = rr + 2 + j
        d.put(i, 1, unit), d.put(i, 2, tool)
        hit = lambda k_: f'IFERROR(_xlfn.AGGREGATE({k_},6,{col(c)}/({col("E")}=$A{i}),1),0)'
        d.put(i, 3, f"=MAX({hit(14)},-{hit(15)})", "0.0000%" if unit == "ratio" else "0.0000")
        d.put(i, 4, "SQL in AOV với 2 chữ số thập phân" if (unit, tool) == ("money", "SQL") else "Cả hai cùng là số nguyên" if unit == "count" else
              "Hai bên cùng giữ đủ số lẻ, chỉ còn sai số dấu phẩy động của máy tính" if tool == "Power BI" else why, color="595959")

    # ---- guide
    write_guide(guide, len(references), len(seen))

    for s, columns_ in ((q, f"M5:M{qlast}"), (k, f"I5:J{klast}"), (w, "B2"), (w, f"E{ia}:E{ib}"), (w, f"G{acc}:G{acc + len(lines)}")):
        top = columns_.split(":")[0]
        s.ws.conditional_formatting.add(columns_, FormulaRule(formula=[f'LEFT({top},4)="PASS"'], fill=GOOD, font=Font(color="1B5E20", bold=True)))
        s.ws.conditional_formatting.add(columns_, CellIsRule(operator="equal", formula=['"FAIL"'], fill=BAD, font=Font(color="9C0006", bold=True)))
        s.ws.conditional_formatting.add(columns_, FormulaRule(formula=[f'LEFT({top},7)="PENDING"'], fill=WAIT))
    k.ws.conditional_formatting.add(f"F5:F{klast}", CellIsRule(operator="equal", formula=['"Intended change"'], fill=WAIT))
    center = Alignment(horizontal="center", vertical="center")
    for s, letters in ((q, "ILM"), (k, "FIJ"), (w, "EG")):
        for letter in letters:
            for cell in s.ws[letter][4:]:
                if isinstance(cell.value, str) and not cell.value.startswith("=SUM") and not cell.value.startswith("=COUNT") and not cell.value.startswith("=recon"):
                    cell.alignment = center
    for cell in k.ws["A"][4:]:
        cell.alignment = Alignment(horizontal="left", vertical="center")
    for s in (w, q, k, d, o, p, g, x):
        s.ws.page_setup.orientation, s.ws.page_setup.fitToWidth, s.ws.page_setup.fitToHeight = "landscape", 1, 0
        s.ws.sheet_properties.pageSetUpPr.fitToPage = True
    wb.properties.creator = wb.properties.lastModifiedBy = "FMCG Sales Performance Analysis"
    wb.properties.title = "Sales validation workbook"
    wb.calculation.fullCalcOnLoad = True
    return wb


def write_guide(s, checks, records):
    s.title("Sales validation workbook – FMCG Sales Performance Analysis")
    rows = [
        ("Mục đích", "Tính lại độc lập các số liệu của dự án bằng công thức Excel từ CSV gốc, rồi so với SQL Server và Power BI."),
        ("Nguồn dữ liệu", "US Candy Distributor, Maven Analytics (Public Domain). Bốn sheet src_* chép nguyên giá trị từ các CSV trong data/raw/, theo đúng thứ tự dòng của tệp."),
        ("Excel đã kiểm thử", "{excel}, trên Windows. Đây là phiên bản duy nhất đã mở, tính lại và kiểm tra lỗi công thức."),
        ("Excel dự kiến tương thích", "Excel 2010 trở lên cho Windows, chưa kiểm thử. Dự kiến này dựa vào các hàm đã dùng: AGGREGATE có từ Excel 2010, các hàm còn lại có từ Excel 2007 hoặc sớm hơn."),
        ("Nội dung không có", "Macro, truy vấn dữ liệu và liên kết ngoài."),
        ("Tính lại", "Nhấn Ctrl+Alt+F9 để tính lại toàn bộ. calc_sales có hơn 180.000 công thức, nên máy yếu có thể cần chờ một lúc."),
        None,
        ("Đọc theo thứ tự", ""),
        ("summary", "Kết quả chung, số PASS/FAIL theo câu hỏi, chín tiêu chí nghiệm thu. Nên mở sheet này trước."),
        ("reconciliation", f"{checks} phép so sánh Excel với SQL và Power BI. Lọc cột Result để tìm FAIL."),
        ("record_check", f"{records} bản ghi mẫu, so từng trường giữa CSV, clean và mart. Cột Treatment tách giá trị giữ nguyên với thay đổi có chủ đích."),
        ("differences", "Các chênh lệch đã phát hiện, độ lớn, nguyên nhân và quyết định xử lý."),
        ("calc_overview", "Q1 đến Q4: công ty theo năm, tháng, quý, khu vực, đơn hàng ước tính."),
        ("calc_products", "Q5 đến Q8: sản phẩm, biên lợi nhuận, ảnh hưởng cơ cấu, nhà máy."),
        ("calc_target", "Q9 đến Q11: chỉ tiêu, sản phẩm trong Division, doanh số lũy kế."),
        ("calc_filters", "KPI theo các tổ hợp bộ lọc của báo cáo. Có thể đổi ô màu vàng để thử tổ hợp khác. Khi đó dòng tương ứng ở reconciliation sẽ báo FAIL vì số tham chiếu không đổi theo."),
        ("calc_sample", "Quy tắc chọn bản ghi mẫu. Row ID do công thức tìm ra."),
        ("calc_sales", "Cột phụ cho từng dòng bán hàng: năm, tháng, Division chuẩn, nhà máy, khóa đơn hàng suy luận, cờ dòng lặp."),
        ("src_*", "Dữ liệu nguồn, không chỉnh sửa. Customer ID và Postal Code là văn bản để giữ số 0 ở đầu."),
        ("ref_*", "Kết quả xuất từ SQL Server và Power BI, là giá trị cố định. Chỉ reconciliation và record_check đọc hai sheet này."),
        None,
        ("Tính độc lập", "Không sheet calc_* nào tham chiếu tới ref_*. Vì vậy, sửa số ở ref_* không làm đổi kết quả của Excel, chỉ làm đổi PASS/FAIL."),
        ("Ngưỡng chấp nhận", "Số dòng, số lượng, số đơn, thứ hạng và trạng thái: khớp tuyệt đối. Số tiền: 0,01. Tỷ lệ: 0,01 điểm phần trăm."),
        ("Overall result", f"Ô B2 của summary chỉ báo PASS khi có đủ {EXPECTED_CHECKS['reconciliation']} phép đối chiếu KPI, {EXPECTED_CHECKS['clean']} phép với clean và {EXPECTED_CHECKS['mart']} phép với mart, không có FAIL và không có lỗi công thức. Kết quả bị xóa hoặc bị lỗi cũng làm ô này báo FAIL."),
        ("PASS nghĩa là gì", "Chênh lệch nằm trong ngưỡng, không phải hai số giống hệt. Script SQL in AOV và tỷ lệ với 2 chữ số thập phân, nên vẫn có chênh lệch do làm tròn. Độ lệch lớn nhất nằm ở cuối sheet differences."),
        ("Đơn vị", "Nguồn không ghi loại tiền, nên workbook không dùng ký hiệu tiền tệ."),
        ("Quy ước màu của tab", "Xanh lá: kết quả. Xanh dương: tính toán. Xám: dữ liệu nguồn. Vàng: số tham chiếu từ SQL và Power BI."),
        ("Giới hạn", "Excel, SQL và Power BI dùng chung CSV gốc và chung định nghĩa KPI. Kết quả khớp cho thấy ba công cụ tính giống nhau, không chứng minh dữ liệu nguồn hoặc định nghĩa KPI đúng."),
    ]
    for i, row in enumerate(rows, 3):
        if row:
            s.put(i, 1, row[0], bold=True, wrap=True)
            s.put(i, 2, row[1], wrap=True)


# --------------------------------------------------------------------------- Excel and clean-up
def rewrite(path, change):
    """Rewrite the parts of an xlsx file. change(name, data) returns the new bytes."""
    tmp = path.with_suffix(".tmp")
    with zipfile.ZipFile(path) as src, zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED) as dst:
        for item in src.infolist():
            dst.writestr(item.filename, change(item.filename, src.read(item.filename)))
    tmp.replace(path)


def recalculate(path):
    """Open in the installed Excel, recalculate everything, save. Return the Excel version."""
    import win32com.client
    excel = win32com.client.DispatchEx("Excel.Application")
    try:
        excel.Visible = excel.DisplayAlerts = False
        version = f"Microsoft Excel {excel.Version}, build {int(excel.Build)}"
        wb = excel.Workbooks.Open(str(path), UpdateLinks=0)
        guide = wb.Worksheets("guide")
        for r in range(1, 40):
            value = guide.Cells(r, 2).Value
            if isinstance(value, str) and "{excel}" in value:
                guide.Cells(r, 2).Value = value.replace("{excel}", version)
        excel.CalculateFullRebuild()
        wb.Worksheets("guide").Activate()
        wb.Save()
        wb.Close(False)
    finally:
        excel.Quit()
    return version


def finish(name, data):
    """Remove the local path and the user name that Excel writes, and hide the "number stored as text" marks on ID columns."""
    if re.fullmatch(r"xl/worksheets/sheet\d+\.xml", name) and b"<ignoredErrors" not in data:
        mark = b'<ignoredErrors><ignoredError sqref="A1:AO11000" numberStoredAsText="1"/></ignoredErrors>'
        return re.sub(rb"(<pageMargins[^>]*/>(?:<pageSetup[^>]*/>)?)", lambda m: m.group(1) + mark, data, count=1)
    if name == "xl/workbook.xml":
        text = data.decode("utf-8")
        text = re.sub(r"<mc:AlternateContent[^>]*>(?:(?!</mc:AlternateContent>).)*absPath.*?</mc:AlternateContent>", "", text, flags=re.S)
        return text.encode("utf-8")
    if name == "docProps/core.xml":
        text = data.decode("utf-8")
        return re.sub(r"(<(dc:creator|cp:lastModifiedBy)>)[^<]*", r"\1FMCG Sales Performance Analysis", text).encode("utf-8")
    return data


def load_references():
    def value(text):
        try:
            return float(text) if text != "" else None
        except ValueError:
            return text
    with open(PROCESSED / "reference_results.csv", encoding="utf-8", newline="") as f:
        results = {(r["question"], r["metric"], r["scope"]): (value(r["sql"]), value(r["power_bi"])) for r in csv.DictReader(f)}
    with open(PROCESSED / "reference_records.csv", encoding="utf-8", newline="") as f:
        header, *rows = list(csv.reader(f))
    return results, (header, rows)


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--output", default=str(ROOT / "excel" / "sales_validation.xlsx"))
    args = ap.parse_args()
    out = Path(args.output).resolve()
    out.parent.mkdir(exist_ok=True)
    wb = build(*read_csv(ROOT), *load_references())
    with tempfile.TemporaryDirectory() as folder:
        work = Path(folder) / out.name
        wb.save(work)
        version = recalculate(work)
        rewrite(work, finish)
        shutil.copyfile(work, out)
    print(out.name, f"{out.stat().st_size / 1e6:.1f} MB,", version)


if __name__ == "__main__":
    main()
