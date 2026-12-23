# Data Quality Report

Source files were not modified. Counts below are issue counts from the challenge profiling; categories can overlap and must not be added together as a unique rejected-row total.

| Issue | Rows | Example | Impact / handling |
|---|---:|---|---|
| Exact duplicate rows | 493 | `T00022577` in `sales_2026-10-01.csv` | Prevents double counting |
| Invalid timestamp `31/31/2026` | 150 | `T00000657` in `sales_31-31-2026.csv` | Cannot be assigned to a valid transaction date |
| Quantity zero or negative | 200 | `T00036009` | Invalid sales quantity |
| Negative unit price | 200 | `T00064840` | Invalid monetary input |
| Discount above 1 | 200 | `T00061672` | Invalid discount fraction |
| Unknown product | 200 | `T00103265` | Cannot resolve product dimension |
| Blank customer | 250 | `T00001436` | Mapped to unknown customer member where permitted |
| Same ID, different content, both valid | 2 | `T00174499` | Conflicting transaction identity |
| Product cost above list price | 265 | `P00006` | Margin warning; not necessarily a sales-row rejection |
| SALE movements with positive delta | 8,818 | `IM0000003` | Movement sign conflicts with movement type |

## Reconciliation outcome

The recorded full-source pipeline reconciliation is documented in `docs/RESULTS.md` and `docs/reconciliation.csv`. It accounts for 384,160 rows across 38 batches with no unexplained rows.
