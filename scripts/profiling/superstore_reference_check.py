"""Optional: compare Candy_Sales with a local copy of the Tableau Sample Superstore workbook.

The workbook is not part of this repository. See README.md for how to obtain it.
Requires xlrd (pip install xlrd). Reproduces docs/data_profiling.md, section 6.8.
"""
import argparse
from collections import Counter
from datetime import date

from common import CANDIDATES, group_by, load_sales, unchanged_raw_data


def load_reference(path):
    import xlrd

    book = xlrd.open_workbook(path)
    sheet = book.sheet_by_name("Orders")
    header = sheet.row_values(0)
    reference = {}
    for index in range(1, sheet.nrows):
        row = dict(zip(header, sheet.row_values(index)))
        for name in ("Order Date", "Ship Date"):
            row[name] = xlrd.xldate_as_datetime(row[name], book.datemode).date()
        code = row["Postal Code"]
        row["Postal Code"] = str(int(code)).zfill(5) if isinstance(code, float) else code.strip().zfill(5)
        reference[int(row["Row ID"])] = row
    return reference


def row_match(rows, reference):
    same = Counter()
    for row in rows:
        ref = reference[row["Row ID"]]
        same["Order ID prefix = reference Order ID"] += row["Order Prefix"] == ref["Order ID"]
        same["Customer ID = number inside reference Order ID"] += row["Customer ID"] == ref["Order ID"].split("-")[2]
        same["Order Date"] += date.fromisoformat(row["Order Date"]) == ref["Order Date"]
        same["Ship Date = reference + 2000 days"] += (date.fromisoformat(row["Ship Date"]) - ref["Ship Date"]).days == 2000
        same["Units = Quantity"] += row["Units"] == ref["Quantity"]
        same["Postal Code"] += row["Postal Code"].zfill(5) == ref["Postal Code"]
        for name in ("Ship Mode", "Country/Region", "State/Province", "City"):
            same[name] += row[name] == ref[name]
    print("\nRows matching the reference, joined on Row ID")
    for name, count in same.items():
        print(f"  {name}: {count}/{len(rows)}")
    print("  reference: distinct Order IDs", len({r["Order ID"] for r in reference.values()}),
          "| distinct Customer IDs", len({r["Customer ID"] for r in reference.values()}))


def merge_split(rows, reference):
    print("\nCandidate keys against reference orders")
    print(f"{'key':32}{'keys':>7}{'merging >1 order':>18}{'orders split':>14}")
    for name, key in CANDIDATES.items():
        groups = group_by(rows, key)
        merged = sum(len({reference[r["Row ID"]]["Order ID"] for r in g}) > 1 for g in groups.values())
        orders = group_by(rows, lambda r: reference[r["Row ID"]]["Order ID"])
        split = sum(len({key(r) for r in g}) > 1 for g in orders.values())
        print(f"{name:32}{len(groups):7}{merged:18}{split:14}")


def repeated_rows(rows, reference):
    content = lambda r: tuple(v for k, v in r.items() if k not in ("Row ID", "Order Prefix"))
    groups = [g for g in group_by(rows, content).values() if len(g) > 1]
    same = [g for g in groups if len({reference[r["Row ID"]]["Product ID"] for r in g}) < len(g)]
    print(f"\nRepeated-content groups: {len(groups)}; all rows are different reference products:"
          f" {len(groups) - len(same)}")
    for group in same:
        print("  same reference product:", [r["Row ID"] for r in group],
              {(reference[r["Row ID"]]["Product ID"], reference[r["Row ID"]]["Sales"]) for r in group})


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("reference", help="path to the Sample Superstore .xls workbook")
    args = parser.parse_args()
    with unchanged_raw_data():
        rows = load_sales()
        reference = load_reference(args.reference)
        if set(reference) != {row["Row ID"] for row in rows}:
            raise SystemExit("Row IDs differ: use the 10,194-row workbook described in README.md")
        row_match(rows, reference)
        merge_split(rows, reference)
        repeated_rows(rows, reference)


if __name__ == "__main__":
    main()
