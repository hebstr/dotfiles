---
name: reference_duckdb_storage_version_split
description: duckdb storage is one-way readable across versions and the compat setting needs a `v` prefix; the split is closed between CLI, PyPI and CRAN, open with the older engines Positron and ggsql embed (`STORAGE_VERSION` per file)
metadata:
  type: reference
---

A database written by a newer duckdb is unreadable by an older client: the CLI says "The database file was created with a newer version of DuckDB", and the R client fails inside `rapi_startup` with an `IO` error naming no version, so the cause does not read off the message.
The converse is safe: an existing older file stays readable after a newer client writes to it and checkpoints, the format not being upgraded in place.
Re-measured 2026-10-28 between R clients, 2.0.0 writing and 1.5.6 failing to open.

`SET storage_compatibility_version='v1.5.6'` before the `ATTACH` makes a newer CLI write a file an older client reads.
The `v` prefix is mandatory: `'1.5.6'` raises `Invalid Input Error`, and the error lists every accepted version.

Between the CLI (`~/.local/bin/duckdb`, kept current by `duckdb-update`), PyPI and the CRAN the split is closed, all shipping 2.0.0 since 2026-10-23.
It is open with the engines other tools embed, measured 2026-12-19: Positron 2026.12.0's Data Connections (1.5.5) and `ggsql-jupyter` 0.6.0 (1.5.2) refuse a file the R client 2.0.1 writes by default.
Per file, `ATTACH '<path>' AS x (STORAGE_VERSION 'v1.5.0')` writes one that all of them read, which beats downgrading duckdb in the lockfile: `easy_cache()` of `~/Documents/packages/snds_test/_setup.R`.
What the monoculture costs is a one-way door: a project whose lockfile moves to duckdb 2.0.0 cannot move back once a cache has been written under it.
That door is what forced a fix rather than a rollback in `eds-prise`, `1940d83:DESIGN-COLLECT.md` of its notes bundle (read per its `AGENTS.md`, section « Notes »), section « La collecte du 2026-10-28 », where duckdb 2.0.0 also broke `tbl(con, I("name"))` by letting `dbExistsTable()` raise where it used to return `FALSE`.

Related: [[reference_dbplyr_in_vs_semi_join]], [[reference_dbplyr_null_semantics]].
