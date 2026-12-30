"""Check whether the data is dense enough for each business question (docs/business_requirements.md)."""
from collections import Counter

from common import group_by, load_product_divisions, load_sales, unchanged_raw_data


def density(title, rows, key):
    print(f"\n{title}: rows / rows in 2024 / months with sales (of 48)")
    for name, group in sorted(group_by(rows, key).items(), key=lambda item: -len(item[1])):
        in_2024 = sum(row["Order Date"].startswith("2024") for row in group)
        months = len({row["Order Date"][:7] for row in group})
        print(f"  {name:36}{len(group):7}{in_2024:7}{months:5}")


def main():
    with unchanged_raw_data():
        rows = load_sales()
        divisions = load_product_divisions()
        density("Division (from Products)", rows, lambda row: divisions[row["Product ID"]])
        density("Product", rows, lambda row: row["Product Name"])
        density("Region", rows, lambda row: row["Region"])
        density("Country", rows, lambda row: row["Country/Region"])

        months = Counter(row["Order Date"][:7] for row in rows)
        cells = Counter((row["Region"], row["Order Date"][:7]) for row in rows)
        print("\nRows per month: min", min(months.values()), "max", max(months.values()))
        print("Rows per region and month: cells", len(cells), "min", min(cells.values()),
              "| cells under 30 rows", sum(n < 30 for n in cells.values()))
        quarters = Counter((row["Region"], row["Order Date"][:4], (int(row["Order Date"][5:7]) - 1) // 3)
                           for row in rows)
        print("Rows per region and quarter: cells", len(quarters), "min", min(quarters.values()),
              "| cells under 30 rows", sum(n < 30 for n in quarters.values()))
        prices = group_by(rows, lambda row: row["Product ID"])
        print("Products with more than one unit price or unit cost over time:",
              sum(len({(row["Sales"] / row["Units"], row["Cost"] / row["Units"]) for row in g}) > 1
                  for g in prices.values()))


if __name__ == "__main__":
    main()
