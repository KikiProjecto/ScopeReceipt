# Economics — scenarios, not a profit forecast

**As of:** December 23, 2026. **Currency:** USD. **Actual sales, observed CAC/LTV and actual research charges:** not available / not measured. No charges are invented.

## Inputs that have not been validated

The inherited base assumes $19/month, 2,500 qualified visitors/year, 12% visitor-to-trial, 40% trial-to-paid, 6% monthly churn and 3% refunds. That creates 300 trials and 120 paying starts/year, not observed traffic or sales. New starts are billed in their starting month and churn applies to the previous stock.

Further allowances: $1.25 service per paid month; $0.20 per trial; $75 fixed cash/month; $150 acquisition cash/month. Founder time: 12 acquisition hours and 16 maintenance hours/month, 0.12 support hours per payer-month, 0.25 onboarding hours per new payer and 0.05 intake hours per trial, all valued at $50/hour. Startup allowance: 240 build hours plus $1,000 cash. These are planning assumptions, not vendor quotes or promised delivery time.

A 15% platform fee is conditional on eligibility/enrollment; 30% is a sensitivity, not an assertion of the actual applicable rate. Software subscription payment policy must be evaluated separately from cleaning-service payments. See source IDs SR12/SR13 in [the ledger](/home/kiki/appleDev/IOS/ScopeReceipt/docs/research/sources.json).

## First-year results

| Scenario | Gross billings | After recurring cash costs, before founder labor | After recurring valued founder labor | Also after startup allowance |
|---|---:|---:|---:|---:|
| Base / conditional 15% fee | $11,999.82 | $6,344.39 | −$16,495.03 | −$29,495.03 |
| 30% fee sensitivity | $11,999.82 | $4,598.42 | −$18,241.00 | −$31,241.00 |
| Half trial-to-paid conversion | $5,999.91 | $1,792.20 | −$18,402.51 | −$31,402.51 |
| 18 min support / payer-month | $11,999.82 | $6,344.39 | −$22,179.15 | −$35,179.15 |

The base reaches an expected 87.35 active accounts in month 12. Fractional users are expectations, not real customer counts. Its 456.79 recurring founder hours cost $22,839.42 at the chosen valuation. The additional startup allowance is $13,000.00.

**Interpretation:** gross revenue and low hosting costs do not establish an income-producing business. The base remains negative after valuing acquisition, maintenance, support, onboarding and trial intake. Cash contribution is not accounting net profit. Taxes, FX, devices, insurance, unusual legal/security incidents and extraordinary support are excluded. Founder labor is not an actual cash payroll payment.

## Stricter six-month payback check

The earlier parent report included a simpler no-churn ceiling. This project uses an explicit one-cohort check that adds churn and initial service costs; the difference is a more conservative **calculation**, not new market evidence.

1. Support-adjusted contribution per paid month before fixed overhead: `19 × 0.97 × 0.85 − 1.25 − (0.12 × 50)` = **$8.42**.
2. Modeled marketing acquisition/start: `($150 + 12h × $50) / 10` = **$75.00**.
3. Initial onboarding **$12.50**, allocated successful/unsuccessful trial intake **$6.25** and trial service **$0.50** bring total initial cohort cost to **$94.25**.
4. Expected six-month contribution: `sum(8.4155 × 0.94^m, m=0..5)` = **$43.50**, before fixed overhead/startup/tax.
5. Maximum marketing acquisition budget under those other assumptions is only **$24.25**. Base-case cohort recovery first occurs in modeled month **19**, not within six months.

Thus the base **fails** the proposed payback gate. Merely meeting the 8/20 payment threshold does not fix it. A different price, better support burden or cheaper acquisition could change the result, but none has been observed. The $150 + 10h pilot recruitment cap is not evidence of achievable acquisition cost and is not spending permission.

Initial service costs above are already included in the annual scenarios; do **not** add them again to the annual total. This check ignores fixed overhead and is therefore necessary but not sufficient for whole-business viability. Do not present the geometric calculation as measured lifetime value.

## Reproduce and inspect

- [Inputs and inherited cross-check totals](/home/kiki/appleDev/IOS/ScopeReceipt/research-models/inputs.json)
- [Offline Python model](/home/kiki/appleDev/IOS/ScopeReceipt/research-models/economics.py)
- [Structured output](/home/kiki/appleDev/IOS/ScopeReceipt/research-models/economics.json)
- [Monthly rows for four scenarios](/home/kiki/appleDev/IOS/ScopeReceipt/research-models/monthly.csv)

```sh
python3 /home/kiki/appleDev/IOS/ScopeReceipt/research-models/economics.py
```

The current run matched **56 inherited yearly arithmetic values** across four scenarios. This verifies arithmetic consistency, not the assumptions or commercial demand. Input provenance includes the original parent model path and a content fingerprint. No network, account or paid API is used by this script.
