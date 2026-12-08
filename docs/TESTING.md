# Testing

The test suite uses [testthat](https://testthat.r-lib.org/). It needs **no
database and no network** and runs in about one minute. It tests the code of
the real application: the modules `R/00`–`R/07` and the schedule engine, which
is loaded unchanged from `server()` in `app.R`.

Current status (24.11.2026, v1.11.1, R 4.5.0, testthat 3.2.3): **2,963 checks, 0
failures**, 1 skipped (integration test against a test database, planned).

## 1. Run the tests

From the project root (the folder with `app.R`):

```bash
Rscript tests/run_tests.R
```

In RStudio:

```r
setwd("path/to/wartungsplandemo")
source("tests/run_tests.R")
```

The runner prints a table per area and `GESAMT: … Prüfungen, 0 Fehler ->
ALLES IN ORDNUNG`, and saves it to `tests/testergebnis_<date>.txt`.

A single file:

```r
testthat::test_file("tests/testthat/test-schedules.R")
```

After a change to the production app, first rebuild the modules:
`Rscript make_demo.R`.

## 2. What is tested

| File | Area | What it proves |
|---|---|---|
| `test-config.R` | `00` | version is semantic and matches the newest release entry; release entries complete, newest first, unique |
| `test-date-helpers.R` | `01` | German formatting, Easter and holidays, workdays, 14-day and 28-day cycles |
| `test-theme.R` | `02` | theme object |
| `test-database-helpers.R` | `03` | shared connection reused, replaced when dead, `DB_SHARED_CONNECTION=0`; serial-number validation; bound parameters |
| `test-device-templates.R` | `04` | every template: columns, heading/task rows, at least one known schedule, umlauts intact, COBAS Pro I = II, caching |
| `test-data-db.R` | `05` | what `upsert_cell`, `upsert_remark`, `log_event` … **would write** (statements, parameters, authors, audit rows) via a fake DB |
| `test-task-helpers.R` | `05` | option codes, replacement intervals, task flow helpers |
| `test-pdf-helpers.R` | `06` | empty and filled plans render to valid PDFs; long plans continue on extra pages |
| `test-table-helpers.R` | `07` | overlay builders, weekday headers, per-cell locking (headers, invalid days, other users), remarks in hover text |
| `test-schedules.R` | schedule engine | see section 3 |
| `test-demo-seed.R` | `08` | synthetic demo data, see [DEMO.md](DEMO.md) |
| `test-db-connection.R` | integration | skipped unless a test database is configured |

Helpers (loaded automatically before the tests):

| File | Purpose |
|---|---|
| `helper-load-modules.R` | finds the project root, sources `R/00`–`R/07` (not the demo layer) |
| `helper-fake-db.R` | `local_fake_db()`: replaces `DBI::dbGetQuery/dbExecute` for one test and records every call, so no test can ever touch a real database |
| `helper-schedule.R` | loads the schedule functions from `server()`; independent reference rules `expected_due()`; device list |
| `fixtures/produktion_plaene.csv` | task structure of the production plans (headings and task texts only, no entries) |

## 3. The schedule tests

The core requirement of the application is that every task is due on exactly
the right days. `test-schedules.R` checks it in three ways:

1. **Every heading is known.** Each heading of every template and of the
   production snapshot is either a schedule (`SCHEDULE_HEADER_NAMES`) or a
   known label. A new, unknown heading fails the test.
2. **Against an independent reference.** For every schedule used by any
   device and every day of two years (09.09.2026–08.09.2028, two year changes),
   `is_header_due_on()` must equal `expected_due()` from
   `helper-schedule.R`. The reference is written from the meaning of the
   heading ("Wöchentlich (Mittwoch)" = every Wednesday), not by calling the
   app's helpers. Every schedule must also occur at least once, so a schedule
   that is never due cannot pass silently.
3. **Properties.** Weekly sections only on their weekday and every 7 days;
   4-weekly sections every 28 days; 14-day sections every 14 days (also across
   the 53-week year 2026); first-Tuesday/first-Friday and quarterly dates never
   on a weekend; "Bei Bedarf" never due; every task of every device evaluates
   without error on every day; the Monatsübersicht marks the right days.

Regression tests pin down the bugs fixed in October 2026
(see TECHNICAL_DOCUMENTATION.md, section 10), including a run under German,
English and C locale.

## 4. Writing tests

- **Pass explicit dates** (`as.Date("2026-10-07")`), never rely on
  `Sys.Date()`.
- **Compare dates with `==` / `expect_equal()`**, not `identical()`.
- **No real database.** Use `local_fake_db()`:

  ```r
  test_that("a tick writes one audit row", {
    db <- local_fake_db(select = function(sql, params) data.frame())
    upsert_cell(NULL, "g7", 2L, 5L, "✓ (ab)", "ab", month = 10, year = 2026)
    expect_length(db_calls(db, "INSERT INTO app_audit_log"), 1)
  })
  ```

- **New schedule:** add the expected rule to `expected_due()` in
  `helper-schedule.R` first; the test stays red until the app agrees.
- **A bug fix gets a test** that fails without the fix.
- One `test-<area>.R` per module; test names describe the behaviour in a
  sentence.

## 5. Beyond unit tests

| Check | How | When |
|---|---|---|
| paper plans vs. app | `tools/pruefung/` (convert, extract, compare) | after changing plans |
| browser smoke test | `tools/pruefung/smoke.js`: opens every device, checks daily list, overdue tab, Monatsübersicht, PDF, and compares today's tasks with the plan | before a release |
| production plans snapshot | `tools/pruefung/read_production_plans.R` (read-only session) | to refresh the fixture |

The test report for the laboratory (October 2026) is in
`Pruefbericht/Pruefbericht_Wartungsplan_2026-10-22.docx`.

## 6. Continuous integration

`.github/workflows/tests.yml` runs `Rscript tests/run_tests.R` on every push
and pull request (Ubuntu, R release). A pull request may only be merged when
the run is green.

## 7. Text for the README

> **Tests.** The core rule of the app, "every task is due on exactly the right
> days", is verified automatically. For every schedule of every device and
> every day of two years the app's due logic is compared with an independent
> reference; further tests cover date and holiday handling, the device plans,
> storing entries and remarks, the audit trail, the PDF export and the
> synthetic demo data (about 2,900 checks, no database needed). Run
> `Rscript tests/run_tests.R`. The suite runs on every push via GitHub
> Actions.
