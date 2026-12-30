#!/usr/bin/env python3
"""Reproducible ScopeReceipt price and scale sensitivities.

All inputs are copied from the existing hypothetical ScopeReceipt economics
model or are arithmetic derived from those inputs. This is not a forecast:
price is varied while conversion, churn, CAC, service cost and support are
held constant, which real demand may not permit.
"""

from __future__ import annotations

import json
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parent

INPUTS = {
    "classification": "Author-created scenarios; no observed price, conversion, churn, CAC or cost data.",
    "currency": "USD",
    "monthly_prices": [9.0, 19.0, 29.0, 39.0, 49.0],
    "platform_fee_rates": [0.15, 0.30],
    "refund_fraction": 0.03,
    "variable_service_per_paid_month": 1.25,
    "support_hours_per_paid_month": 0.12,
    "founder_hour_value": 50.0,
    "monthly_churn": 0.06,
    "qualified_visitors_per_year": 2500.0,
    "visitor_to_trial": 0.12,
    "trial_to_paid": 0.40,
    "acquisition_cash_per_month_at_10_starts": 150.0,
    "acquisition_hours_per_month_at_10_starts": 12.0,
    "maintenance_hours_per_month": 16.0,
    "fixed_cash_per_month": 75.0,
    "onboarding_hours_per_new_payer": 0.25,
    "intake_hours_per_trial": 0.05,
    "service_per_trial": 0.20,
    "startup_build_hours": 240.0,
    "startup_cash_allowance": 1000.0,
}


def rounded(value: float, places: int = 2) -> float:
    return round(value, places)


def paid_starts_per_month() -> float:
    i = INPUTS
    return (
        i["qualified_visitors_per_year"]
        * i["visitor_to_trial"]
        * i["trial_to_paid"]
        / 12
    )


def trial_starts_per_month() -> float:
    i = INPUTS
    return i["qualified_visitors_per_year"] * i["visitor_to_trial"] / 12


def monthly_contribution(price: float, fee: float) -> float:
    i = INPUTS
    after_store = price * (1 - i["refund_fraction"]) * (1 - fee)
    support_cost = i["support_hours_per_paid_month"] * i["founder_hour_value"]
    return after_store - i["variable_service_per_paid_month"] - support_cost


def price_rows(fee: float) -> list[dict[str, float | bool | None]]:
    i = INPUTS
    churn = i["monthly_churn"]
    cohort_factor = sum((1 - churn) ** month for month in range(6))
    starts = paid_starts_per_month()
    trials = trial_starts_per_month()
    acquisition_per_start = (
        i["acquisition_cash_per_month_at_10_starts"]
        + i["acquisition_hours_per_month_at_10_starts"] * i["founder_hour_value"]
    ) / starts
    onboarding = i["onboarding_hours_per_new_payer"] * i["founder_hour_value"]
    trial_intake = (
        i["intake_hours_per_trial"] * i["founder_hour_value"]
        / i["trial_to_paid"]
    )
    trial_service = i["service_per_trial"] / i["trial_to_paid"]
    initial_non_acquisition = onboarding + trial_intake + trial_service

    rows: list[dict[str, float | bool | None]] = []
    for price in i["monthly_prices"]:
        monthly = monthly_contribution(price, fee)
        six_month = monthly * cohort_factor
        cac_ceiling = six_month - initial_non_acquisition
        rows.append(
            {
                "monthly_price": price,
                "platform_fee_fraction": fee,
                "monthly_contribution_before_fixed_cost": rounded(monthly, 4),
                "six_month_cohort_contribution_before_fixed_cost": rounded(six_month, 2),
                "initial_onboarding_trial_intake_and_trial_service_per_start": rounded(
                    initial_non_acquisition, 2
                ),
                "maximum_marketing_cac_for_six_month_payback": rounded(cac_ceiling, 2),
                "current_modeled_loaded_cac": rounded(acquisition_per_start, 2),
                "six_month_gate_passes_at_current_modeled_cac": (
                    monthly > 0 and acquisition_per_start <= cac_ceiling
                ),
            }
        )
    return rows


def base_volume_break_even(fee: float) -> dict[str, float | None]:
    i = INPUTS
    starts = paid_starts_per_month()
    trials = trial_starts_per_month()
    non_payer_cost = (
        i["fixed_cash_per_month"]
        + i["acquisition_cash_per_month_at_10_starts"]
        + (
            i["acquisition_hours_per_month_at_10_starts"]
            + i["maintenance_hours_per_month"]
        )
        * i["founder_hour_value"]
        + starts
        * i["onboarding_hours_per_new_payer"]
        * i["founder_hour_value"]
        + trials * i["intake_hours_per_trial"] * i["founder_hour_value"]
        + trials * i["service_per_trial"]
    )
    stable_active = starts / i["monthly_churn"]
    rows = []
    for price in i["monthly_prices"]:
        contribution = monthly_contribution(price, fee)
        break_even_active = (
            math.ceil(non_payer_cost / contribution) if contribution > 0 else None
        )
        rows.append(
            {
                "monthly_price": price,
                "monthly_contribution_before_fixed_cost": rounded(contribution, 4),
                "modeled_non_payer_monthly_cost_at_10_new_starts": rounded(
                    non_payer_cost, 2
                ),
                "steady_active_payers_if_10_starts_and_6pct_churn": rounded(
                    stable_active, 2
                ),
                "active_payers_needed_to_cover_modeled_recurring_cost": break_even_active,
                "steady_state_monthly_surplus_at_10_starts": rounded(
                    stable_active * contribution - non_payer_cost, 2
                ),
            }
        )
    return {"platform_fee_fraction": fee, "price_rows": rows}


def thousand_payer_stress(fee: float) -> dict[str, float | list[dict[str, float]]]:
    i = INPUTS
    active = 1000.0
    starts = active * i["monthly_churn"]
    trials = starts / i["trial_to_paid"]
    qualified_visitors = starts / (
        i["visitor_to_trial"] * i["trial_to_paid"]
    )
    acquisition_hours_per_start = (
        i["acquisition_hours_per_month_at_10_starts"] / 10
    )
    acquisition_cash_per_start = (
        i["acquisition_cash_per_month_at_10_starts"] / 10
    )
    hours = {
        "acquisition": starts * acquisition_hours_per_start,
        "maintenance": i["maintenance_hours_per_month"],
        "support": active * i["support_hours_per_paid_month"],
        "onboarding": starts * i["onboarding_hours_per_new_payer"],
        "trial_intake": trials * i["intake_hours_per_trial"],
    }
    # Support labor is already deducted inside monthly_contribution and must
    # not be counted again here. Other labor scales with the required starts.
    non_payer_hours = sum(
        value for key, value in hours.items() if key != "support"
    )
    non_payer_cost = (
        i["fixed_cash_per_month"]
        + starts * acquisition_cash_per_start
        + non_payer_hours * i["founder_hour_value"]
        + trials * i["service_per_trial"]
    )
    rows = []
    for price in i["monthly_prices"]:
        contribution = monthly_contribution(price, fee)
        rows.append(
            {
                "monthly_price": price,
                "monthly_contribution_per_active_payer": rounded(contribution, 4),
                "monthly_surplus_after_all_modeled_non_payer_costs": rounded(
                    active * contribution - non_payer_cost, 2
                ),
            }
        )
    return {
        "platform_fee_fraction": fee,
        "active_payers": active,
        "new_paid_starts_per_month_to_replace_6pct_churn": starts,
        "qualified_visitors_per_month_at_12pct_trial_and_40pct_trial_to_paid": qualified_visitors,
        "trials_per_month": trials,
        "founder_hours_per_month": rounded(sum(hours.values()), 2),
        "founder_hours_by_function": {k: rounded(v, 2) for k, v in hours.items()},
        "modeled_monthly_non_payer_cost_including_acquisition_and_founder_time": rounded(
            non_payer_cost, 2
        ),
        "price_rows": rows,
    }


def build_output() -> dict:
    return {
        "as_of": "2026-12-29",
        "inputs": INPUTS,
        "formulas": {
            "monthly_contribution": "price * (1-refund_fraction) * (1-platform_fee_fraction) - variable_service_per_paid_month - support_hours_per_paid_month * founder_hour_value",
            "six_month_cohort_contribution": "monthly_contribution * sum((1-monthly_churn)^m for m=0..5)",
            "steady_active_payers": "monthly_new_paid_starts / monthly_churn",
            "steady_state_surplus": "steady_active_payers * monthly_contribution - recurring non-payer cost at the modeled start volume",
        },
        "price_sensitivity_by_fee": [
            {"fee": fee, "rows": price_rows(fee)}
            for fee in INPUTS["platform_fee_rates"]
        ],
        "steady_state_break_even_at_inherited_volume_by_fee": [
            base_volume_break_even(fee) for fee in INPUTS["platform_fee_rates"]
        ],
        "scale_stress_test_1000_active_payers_by_fee": [
            thousand_payer_stress(fee) for fee in INPUTS["platform_fee_rates"]
        ],
        "warnings": [
            "Not a forecast, valuation, tax estimate or observed unit economics.",
            "Price sensitivity holds conversion, churn, service costs and CAC constant even though a price change can alter all of them.",
            "The 15% and 30% fee rates are conditional model cases, not a statement of the user's actual Apple terms or enrollment.",
            "The inherited $1.25 service cost, $50/hour founder value, traffic, conversion, churn and acquisition assumptions have not been measured or vendor-quoted.",
            "The 1000-payer case assumes enough qualified acquisition to replace 6% monthly churn and preserves the inherited CAC/support assumptions; the resulting founder workload is shown explicitly.",
            "Taxes, insurance, legal review, hardware, payment disputes, outages and extraordinary support are excluded.",
        ],
    }


def main() -> None:
    output = build_output()
    output_path = ROOT / "strategy-sensitivity.json"
    output_path.write_text(json.dumps(output, indent=2) + "\n")
    base19 = price_rows(0.15)[1]
    base_break_even = base_volume_break_even(0.15)["price_rows"][1]
    scale = thousand_payer_stress(0.15)
    print(
        json.dumps(
            {
                "output": str(output_path),
                "price_19_six_month_payback_case": base19,
                "price_19_steady_state_case_at_inherited_volume": base_break_even,
                "one_thousand_payer_stress": {
                    k: scale[k]
                    for k in (
                        "qualified_visitors_per_month_at_12pct_trial_and_40pct_trial_to_paid",
                        "founder_hours_per_month",
                        "modeled_monthly_non_payer_cost_including_acquisition_and_founder_time",
                    )
                },
            },
            indent=2,
        )
    )


if __name__ == "__main__":
    main()
