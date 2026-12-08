# Security policy

## Reporting a vulnerability

Please do **not** open a public issue for security problems. Report them
privately via GitHub: tab **Security → Report a vulnerability** of this
repository, with a short description and, if possible, steps to reproduce.
We aim to answer within five working days.

## Secrets

- No password, token or key is ever committed. Database credentials are read
  from environment variables (`DB_*`, `Demo_DB_*`) that live in a `.Renviron`
  outside the repository (see `docs/TECHNICAL_DOCUMENTATION.md`, section 3.1).
- `.Renviron`, `*.env`, `.Rhistory` and `.RData` are listed in `.gitignore`.
- GitHub secret scanning and push protection are enabled for this repository.
- If a secret is committed by mistake, treat it as leaked: rotate it first,
  then remove it from the history.

## Data

The repository and the public demo contain **no real laboratory data**: no
entries, names, initials or patient information. The demo uses a separate
database with synthetic data that is regenerated every day
([docs/DEMO.md](docs/DEMO.md)).

## Demo isolation

The public demo connects with a dedicated, non-superuser database role that
owns only the demo database, never reads the production credentials, and
refuses to start against a database whose name does not end in `_demo`.
