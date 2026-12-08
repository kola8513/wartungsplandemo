# Contributing

Thank you for helping to improve Wartungsplan.

## Workflow

1. Open an issue that describes the problem or the idea.
2. Create a branch from `main` (`fix/…`, `feature/…`).
3. Make the change, add or adjust tests, update `CHANGELOG.md`.
4. Run the tests locally: `Rscript tests/run_tests.R` must end with
   `0 Fehler`.
5. Open a pull request. It is merged when the GitHub Actions run is green and
   one other person has reviewed it.

## Rules

- **Never commit credentials** (`.Renviron`, passwords, tokens) or real
  laboratory data.
- Files are UTF-8. Prefer `\uXXXX` escapes for umlauts in R strings.
- Weekdays with `format(d, "%u")`, never `weekdays()`; compare dates with `==`.
- Plan entries are keyed by row position: never reorder rows of a stored plan
  without remapping the history.
- Every bug fix gets a test that fails without the fix.
- Keep functions in `R/` free of database access while loading.

Background: [docs/TECHNICAL_DOCUMENTATION.md](docs/TECHNICAL_DOCUMENTATION.md),
[docs/TESTING.md](docs/TESTING.md).

## Versioning

[Semantic Versioning](https://semver.org): `APP_VERSION` and `APP_RELEASES` in
`R/00_config.R` and `CHANGELOG.md` are updated together; every release gets a
tag `vX.Y.Z` and a GitHub release.
