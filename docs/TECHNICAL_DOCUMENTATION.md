---
title: "Wartungsplan – Technical Documentation"
subtitle: "How the application works – a guide for developers"
date: "November 2026 (v1.11.1)"
---

# 1. Purpose and audience

**Wartungsplan** is a web application for documenting recurring maintenance
tasks of laboratory analysers. Staff tick off daily, weekly, bi-weekly,
monthly and quarterly tasks per device; administrators maintain the task
plans; every change is written to an append-only audit trail (traceability as
expected in an accredited laboratory, DIN EN ISO 15189).

This document explains how the code is organised, how the parts work together
and where to change what. It is written for developers who will **maintain or
extend** the application.

| Document | Content |
|---|---|
| this file | architecture, modules, data model, schedule engine, flows |
| [DEMO.md](DEMO.md) | public demo and synthetic data generation |
| [TESTING.md](TESTING.md) | test suite, how to run and extend it |
| [ARCHITECTURE.md](ARCHITECTURE.md) | one-page overview of files and build |

| Item | Value |
|---|---|
| Language / framework | R ≥ 4.5, Shiny, shinydashboard(Plus) (AdminLTE) |
| Database | PostgreSQL (`DBI` + `RPostgres`) |
| Grid component | `rhandsontable` (Monatsübersicht) |
| PDF | base R graphics on `cairo_pdf` (no LaTeX) |
| Password hashing | `bcrypt` |
| Dependency management | `renv` (`renv.lock`) |
| Version constant | `APP_VERSION` in `R/00_config.R` (currently 1.11.1) |
| UI language | German; code comments German and English |

# 2. Repository layout and build

```
wartungsplandemo/
├── app.R                      UI + server() + shinyApp()           (generated)
├── R/
│   ├── 00_config.R            packages, version, release history, links   (generated)
│   ├── 01_date_helpers.R      German dates, holidays, cycles (pure)        (generated)
│   ├── 02_theme.R             colours + AdminLTE theme                     (generated)
│   ├── 03_database.R          connection, ensure_schema(), layout/serials  (generated)
│   ├── 04_device_templates.R  default task plan of every device            (generated)
│   ├── 05_data_helpers.R      task logic, entries, remarks, audit log      (generated)
│   ├── 06_pdf_helpers.R       PDF export                                   (generated)
│   ├── 07_table_helpers.R     schedule names, grid rendering/locking       (generated)
│   ├── 08_demo.R              demo: DB guard, reset, synthetic data        (by hand)
│   ├── 09_demo_server.R       demo: auto-login, banner (inside server())   (by hand)
│   └── _disable_autoload.R    stops Shiny from auto-sourcing R/            (generated)
├── (make_demo.R)              internal, not published: builds app.R + R/00–07 from the lab version
├── tests/                     testthat suite + tests/run_tests.R
├── docs/                      documentation
└── www/                       static files (header image, user handbook)
```

**Source of truth.** The production application is still one file,
`../wartungsplan/app.R` (~12,000 lines). `make_demo.R` cuts it at fixed
anchors into the modules `R/00`–`R/07` and `app.R` without changing a single
line, and adds four hook lines for the demo layer. After every change to the
production app run:

```
Rscript make_demo.R
Rscript tests/run_tests.R
```

`make_demo.R` stops with a clear message if an anchor is missing, checks that
every written file is valid UTF-8 and parses, and copies `www/`. Making the
modular code the only source of truth (one code base for production, test
and demo, switched by `APP_ENV`) is a planned next step.

## 2.1 Loading order

`R/_disable_autoload.R` switches off Shiny's automatic sourcing of `R/`.
`app.R` sources the modules explicitly in numeric order, then `08_demo.R`.
`09_demo_server.R` is sourced at the end of `server()` with `local = TRUE`,
because it needs the session (`rv`, `input`, `output`).

Rules for modules:

1. A module only **defines** functions and constants. It never opens a
   database connection while loading. Exception: `08_demo.R` checks the demo
   database on purpose, before `ensure_schema()`.
2. Functions may call functions of any module (resolved at call time), but
   *top-level* code may only use objects from **lower-numbered** files.
3. A later module may redefine a function of an earlier one; the demo uses this
   for `check_db_env()` and `pg_connect_new()`.

# 3. Application lifecycle

1. The R process starts. `app.R` sources `R/00`–`R/07`: functions and
   constants only.
2. `app.R` builds the UI (`header`, `sidebar`, `body`, `ui`).
3. `ensure_schema()` runs **once per R process**: creates or migrates tables,
   seeds devices and admin users, writes the release history to the audit log.
   It must never run inside `server()`, which runs for every browser session.
4. `shinyApp(ui, server)` starts. For every browser session `server()` creates
   its own reactive state (`rv`) and registers observers and outputs.
5. All sessions of the R process share **one** database connection
   (`pg_con()`), checked with `SELECT 1` before each use.

## 3.1 Configuration

Credentials are never in the source code.

| Variable | Used by | Meaning |
|---|---|---|
| `DB_NAME`, `DB_HOST`, `DB_USER`, `DB_PASSWORD` | production | required |
| `DB_PORT` (5433), `DB_SSLMODE` (`disable`) | production | optional |
| `DB_SHARED_CONNECTION` (`1`) | both | `0` = new connection per access |
| `Demo_DB_NAME`, `Demo_DB_HOST`, `Demo_DB_PORT`, `Demo_DB_USER`, `Demo_DB_PASSWORD` | demo only | see [DEMO.md](DEMO.md) |

Production reads `DB_*` from the `.Renviron` of its app folder on the server
(`chmod 640`). The demo reads `Demo_DB_*` from `~/.Renviron` of the Linux user
that runs it. `check_db_env()` stops with a readable message if a variable is
missing.

# 4. Module reference

## 4.1 `R/00_config.R`

Packages (`library()` calls), `APP_VERSION`, `APP_RELEASE_DATE`,
`APP_RELEASES` (written once per version into the audit log), the help-menu
links `WP_DOC_PDF`, `WP_GITHUB`, `WP_PRIVACY`, `WP_IMPRINT`, and `HAS_DT`
(optional `DT` package for the audit viewer).

On a release: raise `APP_VERSION`, add an entry at the top of
`APP_RELEASES`, keep `CHANGELOG.md` in sync.

## 4.2 `R/01_date_helpers.R` – dates, holidays, cycles (pure)

No database, no Shiny. Every function takes the date as an argument (default
`Sys.Date()`).

**Locale rule.** The file sets `LC_TIME` to German, so `weekdays()` returns
"Samstag". All weekday logic therefore uses `format(d, "%u")` (1 = Monday …
7 = Sunday). Compare dates with `==`, never with `identical()`: since R 4.5,
`seq()` produces integer-based dates, and `identical()` treats them as
different from double-based dates of the same day.

| Function / constant | Purpose |
|---|---|
| `format_de_date`, `format_de_datetime`, `format_de_short`, `to_german_date_str` | German date strings, independent of the OS locale |
| `first_workday_of_month`, `is_first_workday_of_month`, `is_first_workday_of_quarter` | first Mon–Fri of the month / of Jan, Apr, Jul, Oct (public holidays are **not** skipped) |
| `is_first_weekday_of_month(d, iso_wday)` | real first Tuesday/Friday of the calendar month |
| `MONTHLY_CYCLE_ANCHOR`, `PHADIA_FRIDAY_ANCHOR`, `ANALYZER_TUESDAY_ANCHOR`, `COBAS_WEDNESDAY_ANCHOR` | start dates of fixed 28-day cycles |
| `is_due_28day_cycle(d, anchor)`, `next_28day_due(d, anchor)` | every 28 days from the anchor; a weekend slides to Monday |
| `BIWEEKLY_MONDAY_ANCHOR`, `BIWEEKLY_WEDNESDAY_ANCHOR`, `is_biweekly_monday`, `is_biweekly_wednesday`, `next_biweekly_wednesday` | strictly every 14 days from the anchor (not ISO-week parity, which breaks in 53-week years) |
| `previous_workday(d)` | last Mon–Fri before `d` ("offen von gestern") |
| `easter_sunday`, `de_holidays_for_year`, `is_de_holiday`, `is_workday`, `shift_to_next_workday` | public holidays of Lower Saxony (incl. Reformationstag) |

## 4.3 `R/02_theme.R`

Colour constants (`DARK_BLUE`, `MID_TEAL`, `LIGHT_BG`) and `apptheme`
(`fresh::create_theme()`).

## 4.4 `R/03_database.R` – connection, schema, persistence

| Function | Purpose |
|---|---|
| `check_db_env()` | required variables present? |
| `pg_connect_new()` | opens a connection, `SET timezone = 'Europe/Berlin'` |
| `pg_con()` | the **shared** connection of the R process; reconnects after DB restart or network break |
| `dbDisconnect(conn)` | masks `DBI::dbDisconnect`: a no-op for the shared connection, so existing `on.exit(dbDisconnect(con))` calls stay valid |
| `ensure_schema()` | idempotent schema setup and migrations (see below) |
| `load_/save_device_layout`, `load_/save_device_serials`, `load_/save_app_image` | per-device header/footer/serial numbers, hub image |

The shared connection is safe because R is single-threaded: sessions of one
process never run in parallel on the connection. **Never compute a query
inside another query's `params = list(...)`**: arguments are evaluated lazily,
inside the prepared statement, and the outer statement fails. Build the
parameter list first (see `log_event()`).

`ensure_schema()` uses only `CREATE … IF NOT EXISTS` / `ADD COLUMN IF NOT
EXISTS`. It writes `APP_RELEASES` to the audit log once per version, imports
pre-audit entries once (`*.bestand`), seeds the devices (`g1`–`g11`,
`g15`–`g17`; `g12`–`g14` are out of service and removed if no history refers
to them) and seeds the admin accounts.

### Data model

| Table | Content |
|---|---|
| `devices` | `device_id` (`g1` …) and label |
| `device_tables` | the task plan of a device as JSON (`Header`, `Task`, `1`…`31`) |
| `device_cell_status` | one row per **device × row × day × month × year**: `value_text` (`✓ (abe)` or a code), `updated_by`, `updated_at` |
| `device_task_remark` | remark per device/row/date: text, `option_code`, `resolved_at/by` |
| `device_task_remark_ack` | per-user "Als gelesen markieren" |
| `device_task_meta` | per-task `last_replaced_date`, `expiry_date` (O neg) |
| `device_layout`, `serial_number_history`, `app_images` | layout, serial numbers and their history, images |
| `app_users` | username, bcrypt hash, role, initials, `must_reset`, security question |
| `due_dialog_ack` | per-day fingerprint of the acknowledged open-tasks popup |
| `app_feedback` | feedback / problem reports |
| `app_audit_log` | **append-only** audit trail |
| `task_status` | legacy, kept for compatibility |

## 4.5 `R/04_device_templates.R` – device plans

`build_initial_table(device_id)` returns the default plan of a device: a data
frame with `Header`, `Task` and `1`…`31`. `create_initial_table()` caches it.
Templates only seed a device that has no stored plan; existing devices load
from `device_tables`.

**Row model (central to everything):**

- A row with a non-empty `Header` is a **heading**. If its text is in
  `SCHEDULE_HEADER_NAMES` it is a **schedule** ("Täglich", "Wöchentlich
  (Mittwoch)", "Monatlich (Mittwoch, alle 4 Wochen)" …). Otherwise it is a
  **label** (device or module name such as "PFA (SN …)", or "Arbeitstäglich").
- A row with an empty `Header` is a **task** of the section above it.
- Entries are stored **by row position** (`row_index`), not by task text.
  Never insert, move or delete rows without remapping the stored history; the
  admin task tools do this (`compute_move_remap()`, `remap_row_indices()`).
  Renaming a task in place is safe.

## 4.6 `R/05_data_helpers.R` – task logic and data access

| Area | Functions |
|---|---|
| utilities | `%\|\|%`, `UMLAUT_ASCII`, `order_cols`, `calc_invalid_days` |
| option codes | `TASK_OPTIONS`, `OPTION_MEANINGS`, `option_full_label` (unknown codes are shown as they are) |
| task flow | `task_reason_choices`, `task_state_class`, `task_remark_placeholder` |
| device plan | `load_device_table` (with guarded, idempotent migrations), `save_device_table` |
| entries | `load_cell_status`, `read_cell_value`, `upsert_cell`, `delete_cell_if_owner`, `load_entries_between` |
| remarks | `upsert_remark` (writes only on real change; `keep_option`), `resolve_remark_entry`, `resolve_open_ne_remarks`, `load_recent_remarks`, `ack_remark_for_user` |
| replacement dates | `is_last_replaced_task`, `extract_replacement_months` ("alle 2 Monate" → 2), `replacement_next_due` |
| O neg blood units | `is_oneg_task`, `oneg_return_date`, `ONEG_RETURN_DAYS`, `load_/save_task_expiry` |
| audit | `log_event`, `audit_task_name`, `audit_clear_task_cache` |

`upsert_cell()` is the single write path for entries. It reads the previous
value, upserts the row, closes open `NE` remarks of that task when the new
value is anything but `NE`, and writes an audit entry only if the value
changed. `log_event()` is fail-safe: errors are printed as `[AUDIT-FEHLER]`
and never abort the user action.

## 4.7 `R/06_pdf_helpers.R`

`render_wartungsplan_pdf()` draws the monthly plan with base graphics into a
landscape A4 `cairo_pdf`: all days on one page, tasks continue on follow-up
pages, initials in done cells, codes otherwise, a remarks list at the end, a
legend and a signature line. No LaTeX is needed.

## 4.8 `R/07_table_helpers.R`

`SCHEDULE_HEADER_NAMES` (every heading that is a schedule),
`SCHEDULE_HEADERS_NO_DUE_DATE` ("Bei Bedarf", "Wartung bei Bedarf"),
`build_overlayed_table()` / `overlay_for_render()` (entries into the plan) and
`cells_readonly_for_headers()`, which builds the Monatsübersicht grid:
"Aufgabe" column, weekday row, per-cell locking (users edit only their own
cells), due-day colouring (`due_cells`), remark markers.

# 5. The schedule engine

Whether a task is due is decided **only from the text of its section
heading** and the date. The functions live inside `server()` in `app.R`:

| Function | Purpose |
|---|---|
| `is_header_due_on(header, d)` | the rule table below |
| `schedule_header_of_rows(df)` | effective schedule of every row: a schedule heading starts a section, a label heading resets it to "" |
| `is_task_relevant_on(header, d)` | `FALSE` for O neg rows and "Bei Bedarf"; `TRUE` (always shown, never overdue) for headings that are no schedule; otherwise `is_header_due_on()` |
| `early_entry_for(header, due, entries)` | a tick up to `EARLY_WINDOW_DAYS` (7) before a due date, on a non-due day, counts for that date |
| `next_due_within`, `last_due_on_or_before`, `schedule_when_text`, `schedule_next_due` | reminders ("Demnächst fällig", 4 days ahead for monthly/quarterly sections) |
| `due_cells_for_month(df, m, y, status, entries)` | yellow/green due cells of the Monatsübersicht |

Rules of `is_header_due_on()`:

| Heading | Due on |
|---|---|
| Täglich, Täglich (ZL), Täglich (Ablesen zwischen 12:00 und 14:00 Uhr) | every day |
| Wöchentlich, Wöchentlich (Montag), Montag | Mondays (other weekdays analogously) |
| Montag und Donnerstag | Mon and Thu |
| 14-tägig / 14-tägig (Mittwoch) | every 14 days from the Monday / Wednesday anchor |
| Monatlich, Monatlich oder alle 2500 Proben | every 28 days from `MONTHLY_CYCLE_ANCHOR` (Monday) |
| Monatlich (Dienstag/Mittwoch/Freitag, alle 4 Wochen) | every 28 days from the device's anchor |
| Am ersten Dienstag / Freitag im Monat | first Tuesday / Friday of the calendar month |
| Quartalsweise, Alle 3 Monate oder alle 7500 Proben | first Mon–Fri of Jan, Apr, Jul, Oct |
| Bei Bedarf, Wartung bei Bedarf | never (no due date) |
| any heading not in `SCHEDULE_HEADER_NAMES` | no schedule: always shown, never overdue |

**Adding a schedule:** add the text to `SCHEDULE_HEADER_NAMES` (`07`), a branch
in `is_header_due_on()` (and `is_header_due_today()`), a pure date helper with
tests in `01`, and an expected rule in `tests/testthat/helper-schedule.R`. The
schedule test fails until all four agree.

# 6. `app.R` – UI and server

## 6.1 UI

A header bar (title, user, help menu "?") and a sticky top navigation
(`top_nav`). The AdminLTE sidebar is hidden but kept, because
`updateTabItems()` switches pages through its menu; keep `top_nav` and
`sidebar_menu` in sync.

| `tabName` | Page | Who |
|---|---|---|
| `hub` | start page: workstation cards, open today, open from yesterday, progress | all |
| `checklist` | device: daily list, overdue tasks (14 days), Monatsübersicht | all |
| `feedback` | report a problem | all |
| `layout` | header/footer, version, serial numbers | admins and one named user |
| `add_task`, `empty_plan`, `all_tasks`, `feedback_admin`, `audit`, `admin` | administration | admin |

## 6.2 Server state and flows

- `rv <- reactiveValues(...)`: `authed`, `user`, `role`, `user_initials`,
  `current_device`, `current_device_title`, `data` (plan), refresh counters.
  Ticks bump `rv$entries_rev` (re-renders counts only); `rv$tasks_refresh`
  rebuilds the whole daily list (device change, structure change, Nachtrag).
- **Login**: `bcrypt::checkpw`; `must_reset` forces a new password; a hashed
  security question allows a self-service reset.
- **Device view**: `load_device(did)`; per-row observers are created once
  (`ensure_task_observers`). Re-rendered inputs fire observers again, so every
  write path compares with the stored value first ("echo guard").
- **Counts and popups**: `count_open_today`, `count_open_yesterday`,
  `compute_due_today`, `show_due_tasks_dialog`, `show_recent_remarks_modal`.
- **Downloads**: `plan_file_name()` builds `Wartungsplan_<device>_<YYYY-MM>.pdf`
  from the device label; `download_table_pdf`, `download_table_csv`,
  `download_empty_plan_pdf`, audit CSV.
- **Nachtrag**: entries for any day of the last 120 days, audited; admins can
  enter on behalf of a colleague.

# 7. Roles and permissions

| Action | User | Admin |
|---|---|---|
| tick/untick own entries | ✔ | ✔ |
| delete entries of others | ✘ | ✔ |
| edit plans, add/move/delete tasks | ✘ | ✔ |
| audit log, feedback inbox, user administration | ✘ | ✔ |

Enforce roles on the server side (data helpers, observers), not only by hiding
UI elements.

# 8. Data flow: a user ticks a task

1. Checkbox click → observer from `ensure_task_observers()`.
2. Echo guard: stop if the stored value already matches.
3. `upsert_cell()` writes `✓ (initials)`, closes open `NE` remarks, writes
   `eintrag.neu` to the audit log.
4. `rv$entries_rev` changes → counts, hub progress and the grid re-render.
5. PDF/CSV exports read the same rows via `build_overlayed_table()`.

# 9. Extending the application

| Task | Where |
|---|---|
| new device | seed list in `ensure_schema()` (`03`), template (`04`), workstation card (`app.R`) |
| new schedule | section 5 |
| new option code | `TASK_OPTIONS` and `OPTION_MEANINGS` (`05`), consistency is tested |
| new table / column | `ensure_schema()`, always `IF NOT EXISTS` |
| new audited action | `log_event()` with a new `action` string |
| change a stored plan | admin task tools in the app (they remap history), or a guarded migration in `load_device_table()` |
| release | `APP_VERSION`, `APP_RELEASES`, `CHANGELOG.md`, then `make_demo.R` + tests |

**Pitfalls**

- Entries are keyed by row position (section 4.5).
- Weekdays: `format(d, "%u")`, never `weekdays()`. Dates: `==`, never `identical()`.
- Never `ensure_schema()` inside `server()`.
- Never a query inside another query's `params`.
- CSS inside R strings: no `"` in CSS comments; use px, not rem.
- JavaScript inside R strings: write a newline as `'\\n'`.
- Save `app.R` as UTF-8; transfer it in binary mode (WinSCP text mode turned
  every umlaut into `?` once).

# 10. Bugs fixed in October 2026 (found by the tests)

| Bug | Effect | Fix |
|---|---|---|
| English weekday names compared with German `weekdays()` | weekends not skipped; "14-tägig" (Monday) never due | `format(d, "%u")` |
| `identical()` on dates (R 4.5) | "Quartalsweise" and 4-weekly sections never due over date ranges | `==` |
| bi-weekly by ISO-week parity | due on 30.12.2026 and 06.01.2027 (53-week year) | 14-day cycle from an anchor |
| `sub()` instead of `gsub()` in `extract_replacement_months()` | COBAS electrode replacement reminder never shown | `gsub()` |
| `OPTION_MEANINGS[[code]]` on an unknown code | rendering aborted | lookup with `%in%` |
| lazy query inside `log_event()` parameters | audit entries lost on a cold cache | parameters built first |

Each fix has a regression test.

# 11. Known limitations and next steps

- "Arbeitstäglich" is not a schedule: its tasks are shown every day including
  weekends and count as open on the start page, but are never marked overdue.
- `overdue_info()` keeps the previous schedule for headings that are not
  schedules. On COBAS Pro I/II the "Elektrodenaustausch" tasks therefore inherit
  "Monatlich (Mittwoch, alle 4 Wochen)" and are listed as overdue every 4 weeks,
  even when no replacement is due. Inherited from the main application; a
  decision by the lab is pending.
- Monthly/quarterly due dates are not moved off public holidays (staff enter
  `FT`, as on paper).
- `server()` is one large function. Splitting it into Shiny modules (login,
  hub, device view, admin, audit) would allow `shiny::testServer()` tests.
- The production app is still a single file; the plan is to make the
  modular code the source of truth.
- Database functions are tested with a fake database only; an integration
  test against a throw-away PostgreSQL is planned.
