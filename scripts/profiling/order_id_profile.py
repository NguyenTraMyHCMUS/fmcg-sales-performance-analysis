"""Profile the source Order ID and Customer ID (docs/data_profiling.md, sections 6.1-6.4)."""
import re
from collections import Counter
from decimal import Decimal
from itertools import combinations

from common import group_by, load_sales, unchanged_raw_data

DERIVED = ("Row ID", "Order Prefix")
ATTRIBUTES = (
    "Order Date", "Ship Date", "Ship Mode", "Customer ID", "Country/Region", "State/Province",
    "City", "Postal Code", "Region", "Division", "Product ID", "Product Name",
    "Units", "Sales", "Cost", "Gross Profit",
)
ORDER_ID = re.compile(r"(US|CA)-(\d{4})-(\d{6})-([A-Z]{3}-[A-Z]{3}-\d{5})")
COUNTRY = {"US": "United States", "CA": "Canada"}


def content(row):
    return tuple(value for name, value in row.items() if name not in DERIVED)


def structure(rows):
    matched = 0
    for row in rows:
        match = ORDER_ID.fullmatch(row["Order ID"])
        matched += bool(match) and (
            COUNTRY[match[1]], match[2], match[3], match[4]
        ) == (row["Country/Region"], row["Order Date"][:4], row["Customer ID"], row["Product ID"])
    print(f"\n[6.1] Order ID = country-year-customer-product: {matched}/{len(rows)} rows")


def consistency(title, groups):
    multi = [group for group in groups.values() if len(group) > 1]
    print(f"\n{title}: {len(groups)} keys, {len(multi)} multi-row keys, {sum(map(len, multi))} rows in them")
    print("  rows per key:", dict(sorted(Counter(map(len, groups.values())).items())))
    for name in ATTRIBUTES:
        varying = sum(len({row[name] for row in group}) > 1 for group in multi)
        print(f"  keys with more than one {name}: {varying}")
    return multi


def repeated_rows(rows, multi):
    duplicates = [group for group in group_by(rows, content).values() if len(group) > 1]
    extra = [row for group in duplicates for row in group[1:]]
    print(f"\n[5, 6.2] Identical apart from Row ID: {len(duplicates)} groups, {len(extra)} extra rows,"
          f" Sales {sum(row['Sales'] for row in extra)}")
    extra_2024 = [row for row in extra if row["Order Date"].startswith("2024")]
    print(f"  2024: {len(extra_2024)} extra rows, Sales {sum(row['Sales'] for row in extra_2024)}")
    print(f"  Sales in multi-row Order IDs: {sum((row['Sales'] for group in multi for row in group), Decimal(0))}")

    # If Units were independent draws from each product's own distribution,
    # how many same-Order-ID pairs would have equal Units?
    units = {pid: Counter(row["Units"] for row in group)
             for (pid,), group in group_by(rows, lambda row: (row["Product ID"],)).items()}
    pairs = equal = 0
    expected = 0.0
    for group in multi:
        counts = units[group[0]["Product ID"]]
        chance = sum((n / counts.total()) ** 2 for n in counts.values())
        for left, right in combinations(group, 2):
            pairs += 1
            equal += left["Units"] == right["Units"]
            expected += chance
    print(f"  Same-Order-ID pairs: {pairs}; equal Units observed {equal}, expected by chance {expected:.1f}")


def customers(rows):
    groups = group_by(rows, lambda row: row["Customer ID"])
    several = [g for g in groups.values() if len({row["Order Prefix"] for row in g}) > 1]
    print(f"\n[6.4] Customer IDs: {len(groups)}")
    print("  with more than one Order Date:",
          sum(len({row["Order Date"] for row in g}) > 1 for g in groups.values()))
    print("  with more than one Order ID prefix:", len(several))
    print("    of which in both countries:", sum(len({row["Country/Region"] for row in g}) > 1 for g in several))
    print("    of which all dates share month and day:",
          sum(len({row["Order Date"][5:] for row in g}) == 1 for g in several))
    for country, group in group_by(rows, lambda row: row["Country/Region"]).items():
        print(f"  {country}: {len(group)} rows, {len({row['Order Prefix'] for row in group})} prefixes,"
              f" {len({row['Customer ID'] for row in group})} Customer IDs")


def main():
    with unchanged_raw_data():
        rows = load_sales()
        structure(rows)
        multi = consistency("[6.2] Order ID", group_by(rows, lambda row: row["Order ID"]))
        repeated_rows(rows, multi)
        consistency("[6.3] Order ID prefix", group_by(rows, lambda row: row["Order Prefix"]))
        customers(rows)


if __name__ == "__main__":
    main()
