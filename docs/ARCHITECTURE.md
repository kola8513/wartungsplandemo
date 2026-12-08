# Architecture (overview)

R Shiny application (shinydashboard / AdminLTE) on PostgreSQL. Details:
[TECHNICAL_DOCUMENTATION.md](TECHNICAL_DOCUMENTATION.md).

```
                 ../wartungsplan/app.R  (production, single file – current source of truth)
                          │  Rscript make_demo.R   (cut at fixed anchors, code unchanged)
                          ▼
app.R ── sources ──► R/00_config ► 01_date_helpers ► 02_theme ► 03_database
   │                 ► 04_device_templates ► 05_data_helpers ► 06_pdf ► 07_table
   │                 ► 08_demo            (demo: DB guard, reset, synthetic data)
   ├── ui            (header, top navigation, pages)
   ├── ensure_schema(); demo_after_schema()
   └── server()      (session state, schedule engine, flows)
          └── sources R/09_demo_server.R (auto-login, banner)
```

| Layer | Content |
|---|---|
| pure logic | `01` dates/cycles, `04` templates, parts of `05`/`07`, schedule engine in `server()` |
| persistence | `03` connection + schema, `05` entries/remarks/audit |
| presentation | `02` theme, `06` PDF, `07` grid, UI + `server()` in `app.R` |
| demo | `08`, `09` – see [DEMO.md](DEMO.md) |

Rules:

- Modules define functions and constants only; no DB access while loading
  (exception: `08_demo.R` checks the demo database on purpose).
- `R/_disable_autoload.R` stops Shiny from sourcing `R/` itself; `app.R`
  sources it in numeric order.
- Weekdays via `format(d, "%u")`, dates compared with `==`.
- Entries are keyed by row position; never reorder plan rows without remapping.
- Credentials only from the environment.

Testing: [TESTING.md](TESTING.md).
