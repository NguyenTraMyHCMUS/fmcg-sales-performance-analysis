"""Test the KPI formulas and print reference values (docs/kpi_definitions.md, section 6)."""
import csv
from decimal import Decimal

from common import RAW_DIR, group_by, load_product_divisions, load_sales, unchanged_raw_data


def total(rows, field):
    return sum((row[field] for row in rows), Decimal(0))


def margin(rows):
    return total(rows, "Gross Profit") / total(rows, "Sales")


def summary(rows):
    orders = len({row["Order Prefix"] for row in rows})
    sales = total(rows, "Sales")
    return {"sales": sales, "units": sum(row["Units"] for row in rows), "gross profit": total(rows, "Gross Profit"),
            "margin": margin(rows), "orders": orders, "AOV": sales / orders}


def show(label, values):
    text = [f"{k} {v:.4%}" if k == "margin" else f"{k} {v:.2f}" if k == "AOV" else f"{k} {v}" for k, v in values.items()]
    print(f"  {label}: " + ", ".join(text))


def main():
    with unchanged_raw_data():
        rows = load_sales()
        division = load_product_divisions()
        with open(RAW_DIR / "Candy_Targets.csv", newline="", encoding="utf-8") as handle:
            targets = {row["Division"]: Decimal(row["Target"]) for row in csv.DictReader(handle)}
        years = {year: group for year, group in sorted(group_by(rows, lambda r: r["Order Date"][:4]).items())}

        print("\nCore KPIs")
        show("all years", summary(rows))
        for year, group in years.items():
            show(year, summary(group))

        print("\nYoY growth, 2024 against 2023")
        now, before = summary(years["2024"]), summary(years["2023"])
        for name in ("sales", "units", "gross profit", "orders", "AOV"):
            print(f"  {name}: {Decimal(now[name]) / Decimal(before[name]) - 1:.2%}")

        print("\nGross Profit Margin % at total level, all years")
        products = group_by(rows, lambda r: r["Product ID"])
        divisions = group_by(rows, lambda r: division[r["Product ID"]])
        print(f"  sum(GP) / sum(Sales), correct: {margin(rows):.2%}")
        print(f"  average of row margins: {sum(r['Gross Profit'] / r['Sales'] for r in rows) / len(rows):.2%}")
        print(f"  average of 15 product margins: {sum(map(margin, products.values())) / len(products):.2%}")
        print(f"  average of 3 division margins: {sum(map(margin, divisions.values())) / len(divisions):.2%}")
        for name, group in divisions.items():
            print(f"    {name}: {margin(group):.2%}")

        print("\nMargin change 2023 to 2024 explained by product mix (percentage points)")
        base = margin(years["2023"])
        effect = {}
        for pid, group in products.items():
            share = [total([r for r in years[y] if r["Product ID"] == pid], "Sales") / total(years[y], "Sales")
                     for y in ("2023", "2024")]
            effect[pid] = (share[1] - share[0]) * (margin(group) - base)
        print(f"  total change {(margin(years['2024']) - base) * 100:.4f}, sum of product effects {sum(effect.values()) * 100:.4f}")

        print("\nTarget KPIs, 2024")
        actual = {name: total(group, "Sales") for name, group in
                  group_by(years["2024"], lambda r: division[r["Product ID"]]).items()}
        for name, target in targets.items():
            print(f"  {name}: actual {actual[name]}, target {target}, variance {actual[name] - target},"
                  f" achievement {actual[name] / target:.2%}")
        print(f"  Total: actual {sum(actual.values())}, target {sum(targets.values())},"
              f" variance {sum(actual.values()) - sum(targets.values())},"
              f" achievement {sum(actual.values()) / sum(targets.values()):.2%}")
        print(f"  average of 3 division achievements, incorrect: {sum(actual[n] / t for n, t in targets.items()) / 3:.2%}")


if __name__ == "__main__":
    main()
