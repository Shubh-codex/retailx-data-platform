from datetime import datetime
from decimal import Decimal, InvalidOperation

def validate_sales_row(row):
    reasons = []

    def num(k):
        try:
            v = Decimal(row[k])
            return v if v.is_finite() else None
        except (InvalidOperation, KeyError, TypeError):
            return None

    q, p, d, g, n = (num(k) for k in ("quantity", "unit_price", "discount_pct", "gross_amount", "net_amount"))
    try:
        datetime.strptime(row["transaction_ts"], "%Y-%m-%d %H:%M:%S")
    except (ValueError, KeyError, TypeError):
        reasons.append("BAD_TS")
    if q is None or q <= 0 or q % 1:
        reasons.append("BAD_QTY")
    if p is None or p < 0:
        reasons.append("BAD_PRICE")
    if d is None or not 0 <= d <= 1:
        reasons.append("BAD_DISCOUNT")
    if None in (q, p, g) or abs(q * p - g) > Decimal("0.01"):
        reasons.append("BAD_GROSS")
    if None in (g, d, n) or abs(g * (1 - d) - n) > Decimal("0.01"):
        reasons.append("BAD_NET")
    return (not reasons, reasons)
