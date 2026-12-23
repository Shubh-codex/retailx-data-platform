# Data quality report

Source files were not modified. Counts can overlap between issues.

| Issue | Rows | Example | Impact |
|---|---|---|---|
| Exact duplicate rows | 493 | `T00022577` in sales_2026-10-01.csv | Revenue counted twice |
| Invalid timestamp 31/31/2026 | 150 | `T00000657` in sales_31-31-2026.csv | Cannot be assigned to a date |
| Quantity zero or negative | 200 | `T00036009` in sales_2026-10-01.csv | Understates units and revenue checks fail |
| Negative unit price | 200 | `T00064840` in sales_2026-10-01.csv | Distorts revenue |
| Discount above 1 | 200 | `T00061672` in sales_2026-10-01.csv | Implies negative net value |
| Unknown product | 200 | `T00103265` in sales_2026-10-01.csv | Sale cannot join to a product |
| Blank customer | 250 | `T00001436` in sales_2026-10-01.csv | Customer metrics incomplete; mapped to unknown |
| Same ID, different content, both valid | 2 | `T00174499` in sales_2026-10-02.csv | Unclear which version is true |
| Cost above list price (products) | 265 | `P00006` | Negative margin; warning only |
| SALE movements with positive delta | 8818 | `IM0000003` | Sign conflicts with type; stock may be wrong |
