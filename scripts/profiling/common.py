"""Shared helpers for the read-only profiling scripts (standard library only)."""
import csv
import hashlib
from collections import defaultdict
from contextlib import contextmanager
from decimal import Decimal
from pathlib import Path

RAW_DIR = Path(__file__).resolve().parents[2] / "data" / "raw"

# SHA-256 of the source files that docs/data_profiling.md is based on.
EXPECTED_SHA256 = {
    "Candy_Factories.csv": "c5d759929f34b05c2a9a5977a154d9ecb63e6581f5fc512dda34a75ca71e5735",
    "Candy_Products.csv": "5d6feb9c4cfe4278302dbf80d9ef11ee41661711cefa249de70fa8aeebd09a9d",
    "Candy_Sales.csv": "b22d51f5baceff5141a88753852cf698c0e66d76ae4b847b570dfa914cf15346",
    "Candy_Targets.csv": "52dc5127ceb8c1d834d56b53b8f586b64373911049eb74c58c22332be2f4c345",
    "candy_distributor_data_dictionary.csv": "5ab1f6d093f2dcf38981028d1b714edf9afa4438f152171e01aa490ad2fe3336",
}

ADDRESS = ("Country/Region", "State/Province", "City", "Postal Code")


def _fields(*names):
    return lambda row: tuple(row[name] for name in names)


# Candidate order keys compared in docs/data_profiling.md, section 6.5.
CANDIDATES = {
    "K1 Order ID": _fields("Order ID"),
    "K2 Order ID prefix": _fields("Order Prefix"),
    "K3 Country+Customer+OrderDate": _fields("Country/Region", "Customer ID", "Order Date"),
    "K4 K3+ShipDate+ShipMode": _fields("Country/Region", "Customer ID", "Order Date", "Ship Date", "Ship Mode"),
    "K5 K3+City+PostalCode": _fields("Country/Region", "Customer ID", "Order Date", "City", "Postal Code"),
    "K6 Customer+OrderDate": _fields("Customer ID", "Order Date"),
    "K7 Customer ID": _fields("Customer ID"),
    "K8 Dates+ShipMode+Address": _fields("Order Date", "Ship Date", "Ship Mode", *ADDRESS),
}


def load_sales():
    """Load Candy_Sales in Row ID order, adding the derived 'Order Prefix' in memory."""
    with open(RAW_DIR / "Candy_Sales.csv", newline="", encoding="utf-8") as handle:
        rows = list(csv.DictReader(handle))
    for row in rows:
        row["Row ID"] = int(row["Row ID"])
        row["Units"] = int(row["Units"])
        for name in ("Sales", "Cost", "Gross Profit"):
            row[name] = Decimal(row[name])
        suffix = "-" + row["Product ID"]
        if not row["Order ID"].endswith(suffix):
            raise ValueError(f"Order ID does not end with Product ID: Row ID {row['Row ID']}")
        row["Order Prefix"] = row["Order ID"][: -len(suffix)]
    return sorted(rows, key=lambda row: row["Row ID"])


def load_product_divisions():
    """Map Product ID to the standard Division taken from Candy_Products."""
    with open(RAW_DIR / "Candy_Products.csv", newline="", encoding="utf-8") as handle:
        return {row["Product ID"]: row["Division"] for row in csv.DictReader(handle)}


def group_by(rows, key):
    groups = defaultdict(list)
    for row in rows:
        groups[key(row)].append(row)
    return groups


def partition(groups):
    """Represent a grouping by its Row ID sets, so two keys can be compared exactly."""
    return {frozenset(row["Row ID"] for row in group) for group in groups.values()}


def _hash_raw():
    return {
        path.name: hashlib.sha256(path.read_bytes()).hexdigest()
        for path in sorted(RAW_DIR.glob("*.csv"))
    }


@contextmanager
def unchanged_raw_data():
    """Hash data/raw before and after a run; fail if the source differs or changes."""
    before = _hash_raw()
    for name, expected in EXPECTED_SHA256.items():
        if before.get(name) != expected:
            raise SystemExit(f"{name} is missing or differs from the profiled version")
    yield
    if _hash_raw() != before:
        raise SystemExit("data/raw changed during the run")
    print(f"\nRaw data check: {len(before)} CSV files, SHA-256 identical before and after")
