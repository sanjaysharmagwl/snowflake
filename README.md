---
title: Snowflake Data Engineering Lab - 6-week course overview
status: final
audience: learner working through the lab solo
decision_needed: no
tl;dr: A self-paced, 6-week Snowflake data engineering lab: read each week's CONCEPTS.md, do the lab, tick PROGRESS.md, then tear down.
date: 2026-12-15
related: ROADMAP.md, PROGRESS.md, week-0N-*/README.md
---

# Snowflake for Data Engineering - 6-week lab

## TL;DR / Bottom Line
A hands-on path from zero to Snowflake pipelines for someone strong in Python with basic SQL, at 10+ hours a week. Read `week-0N/CONCEPTS.md` first, then `week-0N/README.md`, complete the TODOs in `exercises.sql`/`exercises.py`, check `solutions/` only after, and tick items in `PROGRESS.md`.

## What this repo contains

| File | Purpose |
| --- | --- |
| `ROADMAP.md` | What to learn each week, with resources and self-checks |
| `PROGRESS.md` | Checklist to tick off as you finish each item |
| `week-0N-*/` | One folder per week: `CONCEPTS.md` (mental models) plus the lab |
| `setup/` | Environment bootstrap and teardown |
| `data/` | Small sample files for the loading labs |

## How each week works

1. Read the week's `CONCEPTS.md` for mental models and diagrams, then its section in `ROADMAP.md` and the listed docs.
2. Open the week's `README.md`, then complete the TODOs in `exercises.sql` (and `exercises.py` from Week 4).
3. Only then compare with `solutions/`. There is usually more than one correct answer.
4. Tick the items in `PROGRESS.md`.

## One-time setup

### 1. Trial account

Sign up at https://signup.snowflake.com/. Choose **Enterprise** edition (needed for materialised views, search optimisation and masking/row access policies in Week 6) and any cloud/region.

The trial lasts **30 days from sign-up or until free credits run out, whichever comes first** - shorter than this 6-week plan. Options:

- Sign up only when ready to start Week 1, and compress Weeks 1-4 into the trial window.
- Start a second trial with a different email for Weeks 5-6. Everything is re-creatable from the scripts, so nothing is lost.

Trial limitations that matter here: AI features (Cortex) are disabled until a credit card is added, and external network access is unavailable.

### 2. Bootstrap the environment

Run `setup/00_setup.sql` in a Snowsight worksheet as a user with ACCOUNTADMIN. It creates:

| Object | Name | Notes |
| --- | --- | --- |
| Roles | `LEARN_ROLE`, `LEARN_ANALYST` | all lab work uses `LEARN_ROLE` |
| Warehouse | `LEARN_WH` | X-Small, auto-suspend 60s |
| Resource monitor | `LEARN_RM` | 20 credits/month cap on `LEARN_WH` |
| Database | `LEARN_DB` | schemas `RAW`, `STAGING`, `CURATED`, `ANALYTICS` |

The final statement is a smoke test and should return one row.

### 3. Local tools

The pinned packages were install-tested together on Python 3.13; they declare support for Python 3.10 and later.

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

Install the Snowflake CLI separately so its dependencies stay out of the lab environment:

```bash
pipx install snowflake-cli      # or: uv tool install snowflake-cli
```

Optional: the Snowflake extension for VS Code, to run `.sql` files from the editor.

Apple silicon: Snowflake documents a known pyOpenSSL memory issue with Snowpark on M-series Macs ("Cannot allocate write+execute memory for ffi.callback()"). If you hit it, use the x86 conda environment workaround in the [Snowpark setup guide](https://docs.snowflake.com/en/developer-guide/snowpark/python/setup).

### 4. Connection setup (key-pair, no passwords on disk)

Scripts cannot answer MFA prompts, so the Python and dbt labs use key-pair authentication. Keep the key outside this folder.

```bash
mkdir -p ~/.snowflake/keys && chmod 700 ~/.snowflake/keys
openssl genrsa 2048 | openssl pkcs8 -topk8 -inform PEM -nocrypt -out ~/.snowflake/keys/rsa_key.p8
openssl rsa -in ~/.snowflake/keys/rsa_key.p8 -pubout -out ~/.snowflake/keys/rsa_key.pub
chmod 600 ~/.snowflake/keys/rsa_key.p8
```

Register the public key in Snowsight (paste the key body without the BEGIN/END lines):

```sql
ALTER USER <your_user> SET RSA_PUBLIC_KEY = 'MIIBIjANBgkq...';
```

Create `~/.snowflake/connections.toml` (then `chmod 600` it):

```toml
[learn]
account = "myorg-myaccount"
user = "MY_USER"
authenticator = "SNOWFLAKE_JWT"
private_key_file = "/Users/you/.snowflake/keys/rsa_key.p8"
role = "LEARN_ROLE"
warehouse = "LEARN_WH"
database = "LEARN_DB"
schema = "RAW"
```

Your account identifier is under your account menu in Snowsight ("Account details"), in `orgname-accountname` form.

Test it:

```bash
snow connection test -c learn
```

Then copy `.env.example` to `.env` and fill it in (it holds no secrets, only names and the key path). The Python labs read `SNOWFLAKE_CONNECTION_NAME`; dbt reads the other three.

## Running things

- **SQL labs**: paste into a Snowsight worksheet and run statement by statement, or `snow sql -c learn -f <file>`. Run exercises one at a time - they are for reading and experimenting, not batch execution.
- **Uploading local files to a stage** (Weeks 2-3): `snow stage copy data/orders.csv @LEARN_DB.RAW.LAB_STAGE -c learn`, or in Snowsight open the stage and use "+ Files".
- **Python labs**: `python week-04-snowpark/exercises.py` from the repo root.
- **dbt lab**: see `week-05-dbt-modelling/README.md`.

## Keeping costs down

- Everything runs on the X-Small `LEARN_WH`. Do not resize it unless a lab says so.
- **Suspend tasks and dynamic tables at the end of every session** (Weeks 3, 4, 6). A task on a 5-minute schedule left running keeps waking the warehouse. Each lab ends with a clean-up block.
- The resource monitor only caps warehouse credits. Snowpipe and materialised view maintenance are serverless and billed separately; the labs that use them are marked optional and are tiny.
- Check the remaining balance tile in Snowsight's left navigation now and then.

## Status of the lab code

The SQL was written against current Snowflake documentation but **has not been executed**, because it was authored without access to a Snowflake account. Expect the occasional small fix on first run; `setup/00_setup.sql` is the first real check. The Python files compile and the dbt project parses, but neither has been run against a live account.

When finished, `setup/teardown.sql` removes everything (it is destructive - read it first).
