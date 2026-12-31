"""Check the figures of docs/business_insights.md without relying on the SQL logic.

1. Recompute every figure of sql/06_business_insights.sql from the CSV files, in exact arithmetic,
   with and without the 313 suspected repeats.
2. Read the numbers written in the document and look them up in the results of the queries cited there.

Usage (after the SQL scripts 01 to 04):
    python scripts/validation/verify_insights.py --server localhost

Reads only. Exit code 1 when a check fails.
"""
import argparse
import csv
import re
import subprocess
import sys
from decimal import ROUND_HALF_UP, Decimal
from fractions import Fraction as F
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
YEARS = (2021, 2022, 2023, 2024)
PEAK = (9, 11, 12)
# Numbers of the document that no query prints, with the way to get them from printed results.
DERIVED = {
    "10.194": ("rows of Candy_Sales.csv", lambda q, rows: len(rows)),
    "2,5": ("2.47 rounded for planning", lambda q, rows: 2.5 if q("I2", "All lines", "2022", 2) == Decimal("2.47") else None),
    "7,64": ("100 - Chocolate share (I4)", lambda q, rows: 100 - q("I4", "All lines", None, 0)),
    "102,13": ("United States sales / 45,000", lambda q, rows: round(100 * sum(F(r["Sales"]) for r in rows if r["Order Date"][:4] == "2024" and r["Country/Region"] == "United States") / 45000, 2)),
    "831,21": ("sales without repeats - 45,000 (I6)", lambda q, rows: q("I6", "Without repeats", "All divisions", 2) - 45000),
}


def read(name):
    with open(ROOT / "data" / "raw" / name, encoding="utf-8-sig", newline="") as f:
        return list(csv.DictReader(f))


def run(server, script):
    out = subprocess.run(["sqlcmd", "-S", server, "-E", "-b", "-W", "-s", "|", "-f", "65001", "-i", str(ROOT / "sql" / script)], capture_output=True)
    if out.returncode:
        sys.exit(f"{script} failed: {out.stdout.decode('utf-8', 'replace')[-300:]}")
    return [line.rstrip("\r").split("|") for line in out.stdout.decode("utf-8").split("\n")]


# --------------------------------------------------------------------------- figures from the CSV files
def load(sales, products):
    catalog, seen, lines = {p["Product ID"]: p for p in products}, set(), []
    for r in sorted(sales, key=lambda r: int(r["Row ID"])):
        content = tuple(v for k, v in r.items() if k != "Row ID")
        p = catalog[r["Product ID"]]
        lines.append({"repeat": content in seen, "year": int(r["Order Date"][:4]), "month": int(r["Order Date"][5:7]), "region": r["Region"],
                      "division": p["Division"], "product": p["Product Name"].replace(" -S", " - S"),
                      "order": r["Order ID"][:-len(r["Product ID"]) - 1], "units": int(r["Units"]), "sales": F(r["Sales"]), "gp": F(r["Gross Profit"])})
        seen.add(content)
    return lines


def figures(rows, target):
    """Return the expected rows of I1 to I6 and the expected S rows as (measured, holds)."""
    def total(field="sales", **where):
        test = [(k, v if isinstance(v, (set, tuple)) else (v,)) for k, v in where.items()]
        return sum((r[field] for r in rows if all(r[k] in v for k, v in test)), F(0))
    out, S = {}, {}
    sales = {y: total(year=y) for y in YEARS}
    gp = {y: total("gp", year=y) for y in YEARS}
    orders = {y: len({r["order"] for r in rows if r["year"] == y}) for y in YEARS}
    growth, margin = sales[2024] / sales[2023], gp[2024] / sales[2024]

    effect = {}
    for y in YEARS[1:]:
        aov = sales[y - 1] / orders[y - 1]
        effect[y] = ((orders[y] - orders[y - 1]) * aov, (sales[y] / orders[y] - aov) * orders[y])
        out["I1", str(y)] = [sales[y] - sales[y - 1], *effect[y]]
    S["S1.1"] = effect[2024][1], all(effect[y][0] > 0 > effect[y][1] for y in (2023, 2024))
    change = sales[2022] / sales[2021] - 1
    S["S1.2"] = 100 * change, orders[2022] > orders[2021] and abs(change) < F(1, 100)

    rest = tuple(m for m in range(1, 13) if m not in PEAK)
    ratios, above, low = [], {}, 0
    for y in YEARS:
        row = []
        for field in ("sales", "units"):
            peak, other = total(field, year=y, month=PEAK), total(field, year=y, month=rest)
            row += [peak, 100 * peak / (peak + other), (peak / 3) / (other / 9)]
        out["I2", str(y)] = row
        ratios.append(row[2])
        month = {m: total(year=y, month=m) for m in range(1, 13)}
        for m in month:
            above[m] = above.get(m, 0) + (month[m] > sales[y] / 12)
        order = sorted(month, key=month.get)
        low += (order[0] == 2) + (order[1] == 1)
    peaks = sum(above[m] for m in PEAK)
    S.update({"S2.1": (peaks, peaks == 12), "S2.2": (low, low == 8), "S2.3": (min(ratios), min(ratios) >= 2), "S2.4": (above[10], above[10] == 2)})

    regions = {r["region"] for r in rows}
    gap, yoy = {}, {}
    for g in regions:
        a, b = total(year=2023, region=g), total(year=2024, region=g)
        gap[g], yoy[g] = b - a * growth, 100 * (b / a - 1)
        out["I3", g] = [a, b, yoy[g], 100 * (b - a) / (sales[2024] - sales[2023]), gap[g]]
    period = lambda g, months: 100 * (total(year=2024, region=g, month=months) / total(year=2023, region=g, month=months) - 1)
    share = [100 * total(year=y, region="Gulf") / sales[y] for y in YEARS]
    by_gap = sorted(gap, key=gap.get)
    q1, h1, h2 = period("Gulf", (1, 2, 3)), period("Interior", tuple(range(1, 7))), period("Interior", tuple(range(7, 13)))
    S["S3.1"] = yoy["Pacific"], max(yoy, key=yoy.get) == "Pacific" == max(regions, key=lambda g: total(year=2024, region=g))
    S["S3.2"] = gap["Interior"], by_gap[0] == "Interior" and gap["Interior"] < 0
    S["S3.3"] = gap["Gulf"], by_gap[1] == "Gulf" == min(yoy, key=yoy.get) and gap["Gulf"] < 0
    S["S3.4"] = share[3], share[0] > share[1] > share[2] > share[3]
    S["S3.5"] = q1, q1 < 0 < period("Gulf", (10, 11, 12))
    S["S3.6"] = h2, h2 < h1

    choc, choc_gp = {y: total(year=y, division="Chocolate") for y in YEARS}, total("gp", year=2024, division="Chocolate")
    out["I4", None] = [100 * choc[2024] / sales[2024], 100 * choc_gp / gp[2024], 100 * (choc[2024] - choc[2023]) / (sales[2024] - sales[2023]), -choc_gp / 10, -10 * choc_gp / gp[2024]]
    names = {r["product"] for r in rows}
    now = {p: total(year=2024, product=p) for p in names}
    lowest, largest = 100 * min(choc[y] / sales[y] for y in YEARS), 100 * max(now.values()) / sales[2024]
    S.update({"S4.1": (lowest, lowest > 90), "S4.2": (100 * choc_gp / gp[2024], choc_gp / gp[2024] > F(9, 10)), "S4.3": (largest, largest < 25)})

    short, mix = {}, {}
    for p in names:
        own = total("gp", product=p) / total(product=p)
        short[p] = now[p] * margin - total("gp", year=2024, product=p)
        mix[p] = 100 * (now[p] / sales[2024] - total(year=2023, product=p) / sales[2023]) * (own - gp[2023] / sales[2023])
        if short[p] > 0:
            n = sum(r["year"] == 2024 and r["product"] == p for r in rows)
            out["I5", p] = [n, total("units", year=2024, product=p), now[p], 100 * own, short[p], 100 * short[p] / gp[2024], now[p] / 100]
    L = "Lickable Wallpaper"
    ratio = min(now["Wonka Bar - Milk Chocolate"], now["Wonka Bar - Triple Dazzle Caramel"]) / now[L]
    S.update({"S5.1": (short[L], max(short, key=short.get) == L), "S5.2": (mix[L], min(mix, key=mix.get) == L and mix[L] < 0), "S5.3": (ratio, ratio > F(5, 2))})

    for name, group in (("All divisions", set(target)), ("Chocolate + Other", {"Chocolate", "Other"}), *((d, {d}) for d in target)):
        v, t = {y: total(year=y, division=group) for y in YEARS}, sum(target[d] for d in group)
        out["I6", name] = [v[2023], t, v[2024], 100 * (t / v[2023] - 1), 100 * v[2024] / t, max(v.values()), t / max(v.values())]
    I6 = {k[1]: v for k, v in out.items() if k[0] == "I6"}
    month = next(m for m in range(1, 13) if total(year=2024, division="Chocolate", month=tuple(range(1, m + 1))) >= target["Chocolate"])
    S.update({"S6.1": (I6["All divisions"][4], I6["All divisions"][4] >= 100), "S6.2": (I6["Chocolate"][3], I6["Chocolate"][3] < 0),
              "S6.3": (I6["Sugar"][6], I6["Sugar"][6] > 10), "S6.4": (month, month == 10)})
    return out, S


# --------------------------------------------------------------------------- comparison
def check_script(result, sales, products, target):
    lines = load(sales, products)
    n = bad = 0
    expected, S, found = {}, {}, set()
    for name, rows in (("All lines", lines), ("Without repeats", [r for r in lines if not r["repeat"]])):
        out, S[name] = figures(rows, target)
        expected.update({(k[0], name, k[1]): v for k, v in out.items()})
    def compare(where, shown, exact, decimals):
        nonlocal n, bad
        n += 1
        if abs(F(shown) - exact) > F(1, 2 * 10 ** decimals) + F(1, 10 ** 9):
            bad += 1
            print("FAIL", where, shown, float(exact))
    for f in result:
        if re.fullmatch(r"I\d", f[0]):
            key = (f[0], f[1], None if f[0] == "I4" else f[2])
            values = f[2 if f[0] == "I4" else 3:]
            found.add(key)
            assert len(values) == len(expected[key]), key
            for shown, exact in zip(values, expected[key]):
                compare(key, shown, exact, 2)
        elif re.fullmatch(r"S\d\.\d", f[0]):
            found.add(f[0])
            for shown, name in zip(f[2:4], S):
                compare((f[0], name), shown, F(S[name][f[0]][0]), 4)
            n += 1
            if f[4] != ("HOLDS" if all(S[name][f[0]][1] for name in S) else "CHANGES"):
                bad += 1
                print("FAIL", f[0], f[4])
    missing = (set(expected) | set(S["All lines"])) - found
    return n, bad + len(missing), sum(f[0].startswith("S") and f[-1] == "HOLDS" for f in result), len(S["All lines"])


def check_document(results, sales, products):
    printed, by_key = {}, {}
    for f in results:
        if not re.fullmatch(r"Q\d+[ab]?|I\d|S\d\.\d|Reference", f[0]) or f[-1] in ("PASS", "FAIL"):
            continue
        if f[0][0] == "I":
            by_key[f[0], f[1], None if f[0] == "I4" else f[2]] = f[2 if f[0] == "I4" else 3:]
        for x in f[1:]:
            if re.fullmatch(r"-?\d*\.?\d+", x):
                code = f[0].split(".")[0]
                printed.setdefault(abs(Decimal(x)), set()).add(code)
                if code[0] == "S":  # printed with 4 decimals, written with 2
                    printed.setdefault(abs(Decimal(x)).quantize(Decimal("0.01"), ROUND_HALF_UP), set()).add(code)
    for p in products:
        for c in ("Unit Price", "Unit Cost"):
            printed.setdefault(Decimal(p[c]), set()).add("Reference")
    lookup = lambda code, scenario, row, i: Decimal(by_key[code, scenario, row][i])
    text = re.sub(r"\]\([^)]*\)", "", (ROOT / "docs" / "business_insights.md").read_text(encoding="utf-8"))
    n = bad = derived = 0
    for section in re.split(r"\n(?=## )", text):
        cited = re.search(r"\*\*Truy vấn:\*\* ([^\n]*)\.", section)
        cited = set(cited.group(1).split(", ")) | {"Reference"} if cited else None
        body = re.sub(r"\b[QIADLS]\d+(?:\.\d)?[ab]?\b", "", re.sub(r"`[^`]*`", "", section))
        for token in re.findall(r"(?<![\w.,])\d[\d.]*(?:,\d+)?", body):
            token = token.rstrip(".")
            if "," not in token and "." not in token:
                continue  # years, months, counts of lines and list numbers
            n += 1
            value = Decimal(token.replace(".", "").replace(",", "."))
            source = printed.get(value)
            if source and (cited is None or source & cited):
                continue
            if token in DERIVED and DERIVED[token][1](lookup, sales) == (F(value) if token == "102,13" else value):
                derived += 1
                continue
            bad += 1
            print("FAIL", section.split("\n")[0][:30], token, "printed by" if source else "not found", sorted(source or []))
    return n, bad, derived


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--server", required=True)
    server = ap.parse_args().server
    sales, products = read("Candy_Sales.csv"), read("Candy_Products.csv")
    target = {r["Division"]: F(r["Target"]) for r in read("Candy_Targets.csv")}
    q05, q06 = run(server, "05_data_analysis.sql"), run(server, "06_business_insights.sql")
    n, bad, holds, conclusions = check_script(q06, sales, products, target)
    print(f"Script 06 against the CSV files: {n} checks, {bad} FAIL")
    print(f"Sensitivity: {holds} of {conclusions} conclusions hold without the suspected repeats")
    m, wrong, derived = check_document(q05 + q06, sales, products)
    print(f"Numbers in business_insights.md: {m} checks, {wrong} FAIL ({derived} derived from printed results)")
    sys.exit(1 if bad or wrong or holds != conclusions else 0)


if __name__ == "__main__":
    main()
