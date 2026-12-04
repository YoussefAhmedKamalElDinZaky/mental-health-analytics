# DAX Measures – Workplace Mental Health Analytics

All measures go in a separate table called **`_Measures`** (see the guide, Part F).
Table names assume you removed the `dw ` prefix after import (e.g. `dw FactEmployeeWellbeing` → `FactEmployeeWellbeing`).

**How to add one:** select the `_Measures` table → **Home → New measure** → paste the formula → Enter → set the format (Measure tools ribbon → Format).

The **Check** column is the value a Card visual should show **with no filters**. Use it to confirm the model is right.

---

## 1. Headcount & target

| # | Measure | Format | Check |
|---|---|---|---|
| 1 | Total Employees | Whole number | **7,000** |
| 2 | Employees Bad MH | Whole number | **2,510** |
| 3 | Employees Good MH | Whole number | **4,490** |
| 4 | % Bad Mental Health | Percentage, 1 decimal | **35.9%** |
| 5 | % Good Mental Health | Percentage, 1 decimal | **64.1%** |
| 6 | Bad MH vs Overall | Custom `+0.0%;-0.0%;0.0%` | **0.0%** |

```DAX
Total Employees =
COUNTROWS ( FactEmployeeWellbeing )
```

```DAX
Employees Bad MH =
SUM ( FactEmployeeWellbeing[IsMentalHealthBad] )
```

```DAX
Employees Good MH =
[Total Employees] - [Employees Bad MH]
```

```DAX
% Bad Mental Health =
DIVIDE ( [Employees Bad MH], [Total Employees] )
```

```DAX
% Good Mental Health =
DIVIDE ( [Employees Good MH], [Total Employees] )
```

```DAX
-- How much worse/better a group is than the whole company.
-- Example: filter Stress Level = High  →  about +27.9%
Bad MH vs Overall =
[% Bad Mental Health]
    - CALCULATE ( [% Bad Mental Health], REMOVEFILTERS () )
```

## 2. Work factors

| # | Measure | Format | Check |
|---|---|---|---|
| 7 | Avg Hours Worked | Decimal, 1 | **39.8** |
| 8 | % Working Over 50 Hours | Percentage, 1 | **20.1%** |
| 9 | Avg Virtual Meetings | Decimal, 1 | **7.7** |
| 10 | Avg Work-Life Balance | Decimal, 2 | **3.05** |
| 11 | Avg Years of Experience | Decimal, 1 | **16.1** |

```DAX
Avg Hours Worked =
AVERAGE ( FactEmployeeWellbeing[HoursWorkedPerWeek] )
```

```DAX
-- Share of employees (with known hours) working more than 50 h/week
% Working Over 50 Hours =
DIVIDE (
    CALCULATE ( [Total Employees], FactEmployeeWellbeing[HoursWorkedPerWeek] > 50 ),
    CALCULATE ( [Total Employees], NOT ISBLANK ( FactEmployeeWellbeing[HoursWorkedPerWeek] ) )
)
```

```DAX
Avg Virtual Meetings =
AVERAGE ( FactEmployeeWellbeing[VirtualMeetings] )
```

```DAX
Avg Work-Life Balance =
AVERAGE ( FactEmployeeWellbeing[WorkLifeBalanceRating] )
```

```DAX
Avg Years of Experience =
AVERAGE ( FactEmployeeWellbeing[YearsOfExperience] )
```

## 3. Wellbeing factors

| # | Measure | Format | Check |
|---|---|---|---|
| 12 | % High Stress | Percentage, 1 | **32.9%** |
| 13 | % Poor Sleep | Percentage, 1 | **33.1%** |
| 14 | Avg Social Isolation | Decimal, 2 | **3.01** |
| 15 | % With Resource Access | Percentage, 1 | **49.2%** |

The "%" measures divide by employees whose answer is **known**, so the Unknown group doesn't pull the percentage down.

```DAX
% High Stress =
DIVIDE (
    CALCULATE ( [Total Employees], DimStressLevel[StressLevel] = "High" ),
    CALCULATE ( [Total Employees], DimStressLevel[StressLevel] <> "Unknown" )
)
```

```DAX
% Poor Sleep =
DIVIDE (
    CALCULATE ( [Total Employees], DimSleepQuality[SleepQuality] = "Poor" ),
    CALCULATE ( [Total Employees], DimSleepQuality[SleepQuality] <> "Unknown" )
)
```

```DAX
Avg Social Isolation =
AVERAGE ( FactEmployeeWellbeing[SocialIsolationRating] )
```

```DAX
% With Resource Access =
DIVIDE (
    CALCULATE ( [Total Employees], DimResourceAccess[ResourceAccess] = "Yes" ),
    CALCULATE ( [Total Employees], DimResourceAccess[ResourceAccess] <> "Unknown" )
)
```

---

## Quick test after adding them

Make a **Table** visual: rows = `DimStressLevel[StressLevel]`, values = `Total Employees`, `% Bad Mental Health`, `Bad MH vs Overall`.

| StressLevel | Total Employees | % Bad Mental Health | Bad MH vs Overall |
|---|---|---|---|
| Low | 2,181 | 9.5% | −26.4% |
| Medium | 2,395 | 33.2% | −2.7% |
| High | 2,243 | 63.8% | +27.9% |
| Unknown | 181 | 42.0% | +6.1% |
| **Total** | **7,000** | **35.9%** | **0.0%** |

The rows should appear in the order Low → Medium → High. If they're alphabetical, the Sort-by-column step in the guide (Part E) was missed.

## Suggested dashboard pages (for the dashboard teammate)

1. **Overview:** KPI cards (1, 4, 7, 12, 15), % Bad MH by Work Location, by Region (map or bar), slicers for Gender, Age Group, Job Family.
2. **Work factors:** % Bad MH by Hours band / Virtual meetings, Work-life balance vs % Bad MH, Work location × Stress level matrix.
3. **Lifestyle:** % Bad MH by Sleep Quality, Physical Activity, Social Isolation rating.
4. **People:** by Age Group, Gender, Job Role / Job Family, Resource access.
5. **ML predictions:** added later from the notebook's output.
