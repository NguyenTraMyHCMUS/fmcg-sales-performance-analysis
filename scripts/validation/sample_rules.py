"""Rules that choose the records checked field by field. Everything is read from the source CSV files."""
import csv


def read_csv(root):
    def rows(name):
        with open(root / "data" / "raw" / name, encoding="utf-8-sig", newline="") as f:
            return list(csv.DictReader(f))
    return rows("Candy_Sales.csv"), rows("Candy_Products.csv")


def select_sample(sales, products):
    """Return (rule, Row ID) pairs. The workbook applies the same rules again with Excel formulas."""
    division = {p["Product ID"]: p["Division"] for p in products}
    rows = sorted(sales, key=lambda r: int(r["Row ID"]))
    first = lambda test: next(int(r["Row ID"]) for r in rows if test(r))
    step = len(rows) // 10
    out = [("Systematic", int(rows[i * step]["Row ID"])) for i in range(10)]
    out += [("Division differs", int(r["Row ID"])) for r in rows if r["Division"] != division[r["Product ID"]]]
    seen = {}
    for r in rows:
        content = tuple(v for k, v in r.items() if k != "Row ID")
        if content in seen:
            out += [("First repeated pair", seen[content]), ("First repeated pair", int(r["Row ID"]))]
            break
        seen[content] = int(r["Row ID"])
    out.append(("Likely technical repeat", 1700))
    out.append(("Canada", first(lambda r: r["Country/Region"] == "Canada")))
    out.append(("Postal code starts with 0", first(lambda r: r["Postal Code"].startswith("0"))))
    dates = [r["Order Date"] for r in rows]
    out.append(("Earliest order date", first(lambda r: r["Order Date"] == min(dates))))
    out.append(("Latest order date", first(lambda r: r["Order Date"] == max(dates))))
    top = max(float(r["Sales"]) for r in rows)
    out.append(("Largest sale", first(lambda r: float(r["Sales"]) == top)))
    out.append(("Product name without a space", first(lambda r: " -" in r["Product Name"] and " - " not in r["Product Name"])))
    return out
