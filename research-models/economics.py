#!/usr/bin/env python3
"""Offline research arithmetic only; this is not iOS product code or a forecast."""
from pathlib import Path
import csv
import json
import math

ROOT = Path(__file__).resolve().parent


def scenario(p):
    starts = p['qualified_visitors_per_year'] * p['visitor_to_trial'] * p['trial_to_paid'] / 12
    trials = p['qualified_visitors_per_year'] * p['visitor_to_trial'] / 12
    active = 0.0
    rows = []
    for month in range(1, 13):
        active = active * (1 - p['monthly_churn']) + starts
        gross = active * p['monthly_price']
        refund = gross * p['refund_fraction']
        fee = (gross - refund) * p['platform_fee_fraction']
        proceeds = gross - refund - fee
        operating = (active * p['variable_service_per_paid_month']
                     + trials * p['service_per_trial'] + p['fixed_cash_per_month']
                     + p['acquisition_cash_per_month'])
        hours = (p['acquisition_hours_per_month'] + p['maintenance_hours_per_month']
                 + active * p['recurring_support_hours_per_paid_month']
                 + starts * p['onboarding_hours_per_new_payer']
                 + trials * p['intake_hours_per_trial'])
        rows.append(dict(month=month, new_trials=trials, new_paid_starts=starts,
                         active_payers_expected=active, gross_billings=gross,
                         refund_allowance=refund, platform_fee=fee,
                         after_store_proceeds=proceeds, cash_operating_costs=operating,
                         cash_contribution_before_founder_labor=proceeds - operating,
                         founder_hours=hours,
                         economic_surplus_after_recurring_labor=proceeds - operating - hours * p['hour_value']))
    summed = [k for k in rows[0] if k not in ('month', 'active_payers_expected')]
    year = {k: sum(r[k] for r in rows) for k in summed}
    startup = p['startup_build_hours'] * p['hour_value'] + p['startup_cash_allowance']
    year.update(startup_economic_cost=startup,
                year_one_after_startup_economic_cost=year['economic_surplus_after_recurring_labor'] - startup,
                month_12_active_payers_expected=active,
                fully_loaded_acquisition_cost_per_start=(p['acquisition_cash_per_month'] + p['acquisition_hours_per_month'] * p['hour_value']) / starts)
    return dict(inputs=p, months=rows, year=year)


def cohort_gate(p):
    starts = p['qualified_visitors_per_year'] * p['visitor_to_trial'] * p['trial_to_paid'] / 12
    acquisition = (p['acquisition_cash_per_month'] + p['acquisition_hours_per_month'] * p['hour_value']) / starts
    onboarding = p['onboarding_hours_per_new_payer'] * p['hour_value']
    trial_intake = p['intake_hours_per_trial'] * p['hour_value'] / p['trial_to_paid']
    trial_service = p['service_per_trial'] / p['trial_to_paid']
    monthly = (p['monthly_price'] * (1 - p['refund_fraction']) * (1 - p['platform_fee_fraction'])
               - p['variable_service_per_paid_month']
               - p['recurring_support_hours_per_paid_month'] * p['hour_value'])
    q = 1 - p['monthly_churn']
    six = sum(monthly * q ** m for m in range(6))
    initial = acquisition + onboarding + trial_intake + trial_service
    total = 0.0
    payback = None
    for month in range(1, 121):
        total += monthly * q ** (month - 1)
        if total >= initial:
            payback = month
            break
    return dict(classification='Hypothetical one-cohort, first-month billed immediately; no CAC/LTV observed.',
                support_adjusted_contribution_per_paid_month_before_fixed_cost=monthly,
                loaded_marketing_acquisition_per_start=acquisition,
                onboarding_per_start=onboarding,
                failed_and_successful_trial_intake_allocated_per_start=trial_intake,
                all_trial_service_allocated_per_start=trial_service,
                initial_cohort_cost_per_start=initial,
                expected_six_month_contribution_before_fixed_cost=six,
                six_month_marketing_acquisition_ceiling_after_initial_service=six - onboarding - trial_intake - trial_service,
                first_whole_cohort_month_to_payback_within_120=payback,
                six_month_gate_passes=initial <= six,
                warning='Includes churn, support and allocated trial/onboarding costs; excludes fixed overhead, tax and startup amortization. A passing result would not prove business profitability. These costs are already in annual scenarios and must not be added twice.')


def main():
    inputs = json.loads((ROOT / 'inputs.json').read_text())
    scenarios = {name: scenario(p) for name, p in inputs['scenarios'].items()}
    checks = []
    for name, expected in inputs['inherited_cross_check'].items():
        actual = scenarios[name]['year']
        for key, value in expected.items():
            assert math.isclose(actual[key], value, rel_tol=1e-10, abs_tol=1e-7), (name, key, actual[key], value)
            checks.append(name + ':' + key)
    base = inputs['scenarios']['base_15pct_fee']
    output = dict(as_of=inputs['as_of'], currency='USD', classification=inputs['classification'],
                  provenance=inputs['provenance'],
                  fee_note='15% conditional on eligibility/enrollment; 30% is sensitivity, not an asserted actual commission.',
                  exclusions=['Tax, FX, hardware, insurance, legal/security incidents and extraordinary support.',
                              'Founder labor is valued time, not actual cash payroll.',
                              'No users, traffic, prices, retention or acquisition costs are observed.'],
                  formulas=['active_t=active_previous*(1-churn)+new_starts',
                            'gross=active*price; fee=(gross-refunds)*fee_fraction',
                            'cash contribution=after-store proceeds-operating cash',
                            'economic surplus=cash contribution-recurring founder time value',
                            'six-month cohort contribution=sum(monthly contribution*(1-churn)^m for m=0..5)'],
                  scenarios=scenarios, cohort_payback_gate=cohort_gate(base),
                  inherited_arithmetic_checks_passed=len(checks))
    (ROOT / 'economics.json').write_text(json.dumps(output, indent=2) + '\n')
    with (ROOT / 'monthly.csv').open('w', newline='') as f:
        writer = csv.DictWriter(f, ['scenario'] + list(scenarios['base_15pct_fee']['months'][0]))
        writer.writeheader()
        for name, values in scenarios.items():
            writer.writerows(dict(scenario=name, **r) for r in values['months'])
    print(json.dumps({'scenarios': len(scenarios), 'inherited_arithmetic_checks': len(checks),
                      'base_year': scenarios['base_15pct_fee']['year'],
                      'cohort_gate': output['cohort_payback_gate']}, indent=2))


if __name__ == '__main__':
    main()
