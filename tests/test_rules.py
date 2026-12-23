import pytest
from src.rules import validate_sales_row

GOOD = dict(transaction_ts="2026-10-01 10:00:00", quantity="2", unit_price="100",
            discount_pct="0.1", gross_amount="200", net_amount="180")

def test_good():
    assert validate_sales_row(GOOD) == (True, [])

@pytest.mark.parametrize("field,value,code", [
    ("transaction_ts", "31/31/2026", "BAD_TS"), ("quantity", "-1", "BAD_QTY"),
    ("unit_price", "-5", "BAD_PRICE"), ("discount_pct", "1.25", "BAD_DISCOUNT"),
    ("gross_amount", "999", "BAD_GROSS"), ("net_amount", "1", "BAD_NET")])
def test_bad(field, value, code):
    assert code in validate_sales_row({**GOOD, field: value})[1]
