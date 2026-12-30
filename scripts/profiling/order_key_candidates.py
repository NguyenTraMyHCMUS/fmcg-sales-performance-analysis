"""Compare candidate order keys and their KPI impact (docs/data_profiling.md, sections 6.4-6.7 and 6.9)."""
from collections import Counter
from itertools import combinations
from statistics import mean, median

from common import (
    ADDRESS, CANDIDATES, group_by, load_product_divisions, load_sales, partition, unchanged_raw_data,
)

YEARS = ("2021", "2022", "2023", "2024")
CHECKS = {
    "date": ("Order Date",),
    "customer": ("Customer ID",),
    "shipping": ("Ship Date", "Ship Mode"),
    "country": ("Country/Region",),
    "state": ("State/Province",),
    "city/postal": ("City", "Postal Code"),
}


def in_year(rows, year):
    return [row for row in rows if row["Order Date"].startswith(year)]


def compare_keys(rows):
    print("\n[6.5] Distinct keys by year and overall")
    print(f"{'key':32}" + "".join(f"{y:>8}" for y in YEARS) + f"{'all':>8}")
    for name, key in CANDIDATES.items():
        counts = [len(group_by(in_year(rows, year), key)) for year in YEARS]
        print(f"{name:32}" + "".join(f"{n:8}" for n in counts) + f"{len(group_by(rows, key)):8}")

    print("\n[6.5] Rows and distinct products per key (mean / median / max), whole data")
    for name, key in CANDIDATES.items():
        groups = group_by(rows, key).values()
        sizes = [len(g) for g in groups]
        products = [len({row["Product ID"] for row in g}) for g in groups]
        print(f"{name:32} rows {mean(sizes):.3f} / {median(sizes):g} / {max(sizes)}"
              f"   products {mean(products):.3f} / {median(products):g} / {max(products)}")

    print("\n[6.5] Keys holding more than one value of each attribute")
    print(f"{'key':32}{'multi':>8}" + "".join(f"{c:>13}" for c in CHECKS))
    for name, key in CANDIDATES.items():
        multi = [g for g in group_by(rows, key).values() if len(g) > 1]
        varying = [sum(len({tuple(row[f] for f in fields) for row in g}) > 1 for g in multi)
                   for fields in CHECKS.values()]
        print(f"{name:32}{len(multi):8}" + "".join(f"{n:13}" for n in varying))

    print("\n[6.5] Identical row grouping")
    parts = {name: partition(group_by(rows, key)) for name, key in CANDIDATES.items()}
    for left, right in combinations(parts, 2):
        if parts[left] == parts[right]:
            print(f"  {left}  ==  {right}")


def same_day_agreement(rows):
    """Do rows sharing a prefix agree on shipping and address more than other same-day rows?"""
    fields = ("Ship Date", "Ship Mode", *ADDRESS)
    pairs, agree = Counter(), Counter()
    for group in group_by(rows, lambda row: row["Order Date"]).values():
        for left, right in combinations(group, 2):
            same_key = left["Order Prefix"] == right["Order Prefix"]
            pairs[same_key] += 1
            agree[same_key] += all(left[f] == right[f] for f in fields)
    print("\n[6.5] Same-day row pairs agreeing on ship date, ship mode and address")
    for same_key, label in ((True, "same prefix"), (False, "different prefix")):
        print(f"  {label}: {agree[same_key]}/{pairs[same_key]} ({agree[same_key] / pairs[same_key]:.2%})")


def geography_anomalies(rows):
    print("\n[6.6] Prefixes with more than one city or postal code, and every prefix sharing their Customer ID")
    odd = {row["Customer ID"] for g in group_by(rows, lambda row: row["Order Prefix"]).values()
           if len({(row["City"], row["Postal Code"]) for row in g}) > 1 for row in g}
    for row in rows:
        if row["Customer ID"] in odd:
            print(*(row[f] for f in ("Row ID", "Order Prefix", "Order Date", "Ship Date", "Ship Mode",
                                            "State/Province", "City", "Postal Code", "Product ID", "Units", "Sales")),
                  sep=" | ")


def canada_overlap(rows):
    prefixes = group_by(rows, lambda row: row["Order Prefix"])
    products = {p: [row["Product ID"] for row in g] for p, g in prefixes.items()}
    lines = {p: [(row["Product ID"], row["Units"]) for row in g] for p, g in prefixes.items()}
    date = {p: g[0]["Order Date"] for p, g in prefixes.items()}
    canada = [p for p in prefixes if p.startswith("CA-")]
    us = {p.split("-")[2]: p for p in prefixes if p.startswith("US-")}
    twins = [(p, us[p.split("-")[2]]) for p in canada if p.split("-")[2] in us]
    numbers = [g for g in group_by(canada, lambda p: p.split("-")[2]).values() if len(g) > 1]
    print(f"\n[6.4] Canadian prefixes: {len(canada)}")
    print(f"  numbers used in several years: {len(numbers)} covering {sum(map(len, numbers))} prefixes;"
          f" same product sequence {sum(len({tuple(products[p]) for p in g}) == 1 for g in numbers)};"
          f" same month-day {sum(len({date[p][5:] for p in g}) == 1 for g in numbers)}")
    print(f"  prefixes sharing a number with a US prefix: {len(twins)};"
          f" same product sequence {sum(products[a] == products[b] for a, b in twins)};"
          f" also same Units {sum(lines[a] == lines[b] for a, b in twins)};"
          f" same date {sum(date[a] == date[b] for a, b in twins)};"
          f" same date and Units {sum(date[a] == date[b] and lines[a] == lines[b] for a, b in twins)}")
    for label, scope in (("all years", rows), ("2024", in_year(rows, "2024"))):
        ca_rows = [row for row in scope if row["Country/Region"] == "Canada"]
        twin_prefixes = {a for a, _ in twins}
        print(f"  {label}: Canada {len(ca_rows)} rows, Sales {sum(row['Sales'] for row in ca_rows)};"
              f" sharing a US number: Sales"
              f" {sum(row['Sales'] for row in ca_rows if row['Order Prefix'] in twin_prefixes)}")


def kpi_impact(rows):
    for label, scope in (("all years", rows), ("2024", in_year(rows, "2024"))):
        sales = sum(row["Sales"] for row in scope)
        print(f"\n[6.7] KPI estimates, {label} (Sales {sales})")
        print(f"{'key':32}{'orders':>8}{'AOV':>9}{'products/order':>16}")
        for name, key in CANDIDATES.items():
            groups = group_by(scope, key).values()
            products = mean(len({row["Product ID"] for row in g}) for g in groups)
            print(f"{name:32}{len(groups):8}{sales / len(groups):9.2f}{products:16.3f}")


def additivity(rows):
    divisions = load_product_divisions()
    levels = {"Division": lambda row: divisions[row["Product ID"]], "Product ID": lambda row: row["Product ID"]}
    print("\n[6.9] Estimated Orders (K2) summed across products and divisions")
    for label, scope in (("all years", rows), ("2024", in_year(rows, "2024"))):
        print(f"  {label}: total {len({row['Order Prefix'] for row in scope})}")
        for level, key in levels.items():
            orders = {name: len({row["Order Prefix"] for row in g}) for name, g in group_by(scope, key).items()}
            detail = f" {orders}" if level == "Division" else ""
            print(f"    sum over {level}: {sum(orders.values())}{detail}")


def main():
    with unchanged_raw_data():
        rows = load_sales()
        compare_keys(rows)
        same_day_agreement(rows)
        geography_anomalies(rows)
        canada_overlap(rows)
        kpi_impact(rows)
        additivity(rows)


if __name__ == "__main__":
    main()
