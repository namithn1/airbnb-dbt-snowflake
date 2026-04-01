# Airbnb Analytics — dbt + Snowflake Data Platform

End-to-end analytics engineering project that ingests raw Airbnb data from AWS S3 into Snowflake and transforms it through a medallion architecture (Bronze → Silver → Gold) into a star schema ready for BI consumption.

---

## Table of Contents

1. [Architecture Overview](#architecture-overview)
2. [Project Structure](#project-structure)
3. [Data Flow](#data-flow)
4. [Layer Reference](#layer-reference)
   - [Source (Staging)](#source-staging)
   - [Bronze](#bronze)
   - [Silver](#silver)
   - [Gold — Star Schema](#gold--star-schema)
5. [Star Schema Design](#star-schema-design)
6. [Macros](#macros)
7. [Custom Tests](#custom-tests)
8. [Snapshots (SCD Type 2)](#snapshots-scd-type-2)
9. [Packages](#packages)
10. [Setup & Quick Start](#setup--quick-start)
11. [Key Commands](#key-commands)

---

## Architecture Overview

```
AWS S3 (CSV files)
      │
      ▼
Snowflake — staging schema  (raw, unvalidated)
      │
      ▼  bronze layer  (incremental, light typing)
      │
      ▼  silver layer  (incremental merge, cleaned + enriched)
      │
      ▼  gold layer    (tables — OBT + star schema)
      │
      ▼
BI Tools (Tableau / Power BI / QuickSight)
```

**Medallion layers at a glance:**

| Layer  | Snowflake Schema | Materialisation | Purpose |
|--------|-----------------|-----------------|---------|
| Source | `staging`       | External / raw  | Raw CSVs loaded from S3 — no transformations |
| Bronze | `bronze`        | Incremental     | Light casting and deduplication of source tables |
| Silver | `silver`        | Incremental merge | Cleaning, NULL handling, derived columns, business logic |
| Gold   | `gold`          | Table           | Analytics-ready star schema and OBT for BI tools |

---

## Project Structure

```
dbt_snowflake_project1/
│
├── models/
│   ├── sources/
│   │   └── sources.yml              # Source declarations (staging schema)
│   │
│   ├── bronze/
│   │   ├── bronze_bookings.sql
│   │   ├── bronze_hosts.sql
│   │   ├── bronze_listings.sql
│   │   └── schema.yml
│   │
│   ├── silver/
│   │   ├── silver_bookings.sql
│   │   ├── silver_hosts.sql
│   │   ├── silver_listings.sql
│   │   └── schema.yml
│   │
│   └── gold/
│       ├── fact_bookings.sql        # Star schema fact table (numeric measures)
│       ├── dim_bookings.sql         # Booking descriptive attributes
│       ├── dim_listings.sql         # Listing descriptive attributes
│       ├── dim_hosts.sql            # Host descriptive attributes
│       ├── obt.sql                  # One Big Table (wide denormalised view)
│       ├── schema.yml
│       └── ephemeral/               # Ephemeral CTEs (not materialised)
│           ├── bookings.sql
│           ├── listings.sql
│           ├── hosts.sql
│           └── fact.sql
│
├── macros/
│   ├── multiply_macros.sql          # multiply() — ROUND(x * y, precision)
│   ├── tag.sql                      # tag()      — price bucket label
│   ├── trimmer.sql                  # trimmer()  — UPPER(TRIM(col))
│   └── generate_custom_schema.sql   # Schema naming override
│
├── tests/
│   ├── assert_gold_revenue_per_night_positive.sql
│   ├── assert_obt_no_orphan_bookings.sql
│   ├── assert_silver_host_response_rate_range.sql
│   ├── assert_silver_total_amount_positive.sql
│   └── assert_source_bookings_valid.sql
│
├── snapshots/
│   ├── dim_bookings.yml             # SCD Type 2 — booking history
│   ├── dim_listings.yml             # SCD Type 2 — listing history
│   └── dim_hosts.yml                # SCD Type 2 — host history
│
├── analyses/                        # Ad-hoc SQL exploration (not run by dbt)
│
├── dbt_project.yml                  # Project config, layer defaults
├── packages.yml                     # dbt package dependencies
├── profiles.yml                     # Snowflake connection (gitignored)
└── ExampleProfiles.yml              # Connection template — copy to profiles.yml
```

---

## Data Flow

```
sources.staging.bookings  ──►  bronze_bookings  ──►  silver_bookings  ──┐
sources.staging.listings  ──►  bronze_listings  ──►  silver_listings  ──┼──►  obt  ──►  fact_bookings
sources.staging.hosts     ──►  bronze_hosts     ──►  silver_hosts     ──┘         ──►  dim_bookings
                                                                                   ──►  dim_listings
                                                                                   ──►  dim_hosts
```

Each source entity (bookings, listings, hosts) flows independently through bronze and silver before being joined in the gold layer.

---

## Layer Reference

### Source (Staging)

**Location:** `airbnb.staging` (Snowflake) | **Declared in:** `models/sources/sources.yml`

Raw CSV files are loaded from AWS S3 into Snowflake's staging schema. Data at this layer is unvalidated and may contain nulls, duplicates, and type inconsistencies.

| Source Table | Grain | Key Column |
|---|---|---|
| `staging.bookings` | One row per booking | `booking_id` |
| `staging.listings` | One row per listing | `listing_id` |
| `staging.hosts`    | One row per host    | `host_id` |

---

### Bronze

**Location:** `airbnb.bronze` | **Materialisation:** Incremental

Minimal transformations — light type casting and deduplication to prepare data for silver cleaning. No business logic applied.

| Model | Source | Notes |
|---|---|---|
| `bronze_bookings` | `staging.bookings` | Incremental on `created_at` |
| `bronze_listings` | `staging.listings` | Incremental on `created_at` |
| `bronze_hosts`    | `staging.hosts`    | Incremental on `created_at` |

---

### Silver

**Location:** `airbnb.silver` | **Materialisation:** Incremental merge (unique key per entity)

Business logic, cleaning, and enrichment are applied at this layer. Each model upserts on its primary key so attribute changes are reflected on subsequent runs.

| Model | Unique Key | Key Transformations |
|---|---|---|
| `silver_bookings` | `booking_id` | Derives `total_booking_amount = (nights_booked × booking_amount) + cleaning_fee + service_fee` via the `multiply()` macro. NULLs on `booking_amount`, `nights_booked`, and `booking_date` are excluded. |
| `silver_listings` | `listing_id` | Derives `price_tag` ('low' / 'medium' / 'high') via the `tag()` macro from `price_per_night`. NULLs on `listing_id`, `host_id`, and `price_per_night` are excluded. |
| `silver_hosts`    | `host_id`    | Standardises `host_name` (spaces → underscores). Derives `response_rate_quality` ('Very Good' / 'Good' / 'Average' / 'Poor') from `response_rate`. NULLs on `host_id` excluded; `response_rate` coalesced to 0. |

---

### Gold — Star Schema

**Location:** `airbnb.gold` | **Materialisation:** Table

The gold layer exposes two access patterns:

- **Star Schema** — `fact_bookings` + three dimension tables, optimised for BI joins and aggregations.
- **OBT (One Big Table)** — single wide table for tools that prefer flat data.

---

## Star Schema Design

```
                    ┌─────────────────────┐
                    │    dim_bookings      │
                    │─────────────────────│
                    │ PK  booking_id       │
                    │     booking_date     │
                    │     booking_status   │
                    │     booking_created_at│
                    └────────┬────────────┘
                             │ booking_id
                             │
┌─────────────────┐    ┌─────┴──────────────────────────────────┐    ┌──────────────────────┐
│  dim_listings   │    │              fact_bookings              │    │     dim_hosts        │
│─────────────────│    │────────────────────────────────────────│    │──────────────────────│
│ PK listing_id   │◄───┤ FK  booking_id                         │    │ PK  host_id          │
│    host_id      │    │ FK  listing_id                         ├───►│     host_name        │
│    property_type│    │ FK  host_id                            │    │     host_since       │
│    room_type    │    │                                        │    │     is_superhost     │
│    city         │    │ [MEASURES — numeric only]              │    │     response_rate    │
│    country      │    │     nights_booked                      │    │     response_rate_   │
│    accommodates │    │     booking_amount                     │    │       quality        │
│    bedrooms     │    │     service_fee                        │    │     host_created_at  │
│    bathrooms    │    │     cleaning_fee                       │    └──────────────────────┘
│    price_tag    │    │     total_booking_amount               │
│    listing_     │    │     revenue_per_night                  │
│      created_at │    │     price_per_night                    │
└─────────────────┘    │     response_rate                      │
                       │     is_superhost_flag                  │
                       └────────────────────────────────────────┘
```

### Model Descriptions

#### `fact_bookings`
The central fact table. Grain: **one row per booking**. Contains only foreign keys linking to the three dimension tables and all numeric measures. No descriptive attributes — those live in the dims.

| Column | Type | Description |
|---|---|---|
| `booking_id` | FK | Links to `dim_bookings` |
| `listing_id` | FK | Links to `dim_listings` |
| `host_id` | FK | Links to `dim_hosts` |
| `nights_booked` | Measure | Number of nights |
| `booking_amount` | Measure | Base nightly rate |
| `service_fee` | Measure | Platform service fee |
| `cleaning_fee` | Measure | Host cleaning fee |
| `total_booking_amount` | Measure | Total cost including all fees |
| `revenue_per_night` | Derived | `total_booking_amount / nights_booked` |
| `price_per_night` | Measure | Listed nightly rate from the listing |
| `response_rate` | Measure | Host response rate percentage |
| `is_superhost_flag` | Derived | 1 = Superhost, 0 = not |

#### `dim_bookings`
Descriptive attributes of each booking. Source: `silver_bookings`.

| Column | Description |
|---|---|
| `booking_id` | Primary key |
| `listing_id` | FK to `dim_listings` |
| `booking_date` | Date the booking was placed |
| `booking_status` | `confirmed` / `cancelled` / `completed` |
| `booking_created_at` | Record creation timestamp |

#### `dim_listings`
Descriptive attributes of each listing. Source: `silver_listings`.

| Column | Description |
|---|---|
| `listing_id` | Primary key |
| `host_id` | FK to `dim_hosts` |
| `property_type` | e.g. Apartment, House, Villa |
| `room_type` | e.g. Entire home, Private room |
| `city` | City of the listing |
| `country` | Country of the listing |
| `accommodates` | Max guest capacity |
| `bedrooms` | Number of bedrooms |
| `bathrooms` | Number of bathrooms |
| `price_tag` | Price bucket: `low` (<$100) / `medium` (<$200) / `high` (≥$200) |
| `listing_created_at` | Record creation timestamp |

#### `dim_hosts`
Descriptive attributes of each host. Source: `silver_hosts`.

| Column | Description |
|---|---|
| `host_id` | Primary key |
| `host_name` | Display name (spaces replaced with underscores) |
| `host_since` | Date host joined the platform |
| `is_superhost` | Boolean — Superhost certification status |
| `response_rate_quality` | `Very Good` / `Good` / `Average` / `Poor` |
| `host_created_at` | Record creation timestamp |

#### `obt` (One Big Table)
Wide denormalised table joining all three silver entities. Grain: one row per booking. Used as the source for `fact_bookings` derived measures and as an alternative flat access pattern for tools that don't support star schema joins.

---

## Macros

| Macro | Signature | Returns | Example |
|---|---|---|---|
| `multiply` | `multiply(x, y, precision=2)` | `ROUND(x * y, precision)` | `{{ multiply('nights_booked', 'booking_amount', 2) }}` |
| `tag` | `tag(col)` | CASE expression: `'low'` / `'medium'` / `'high'` | `{{ tag('CAST(price_per_night AS INT)') }}` |
| `trimmer` | `trimmer(column_name)` | `UPPER(TRIM(col))` | `{{ trimmer('host_name') }}` |
| `generate_custom_schema` | dbt override | Schema naming with environment prefix | Auto-applied by dbt |

**`multiply` — price bucket thresholds used by `tag`:**

| Range | Label |
|---|---|
| < $100 | `low` |
| $100 – $199 | `medium` |
| ≥ $200 | `high` |

---

## Custom Tests

Singular tests live in `/tests/` and run alongside schema tests via `dbt test`.

| Test | Severity | What it checks |
|---|---|---|
| `assert_gold_revenue_per_night_positive` | ERROR | `revenue_per_night` must be > 0 for all confirmed/completed bookings |
| `assert_obt_no_orphan_bookings` | WARN | Every booking in OBT must resolve to a valid listing and host (no NULL `city` or `host_name` after joins) |
| `assert_silver_host_response_rate_range` | WARN | `response_rate` must be between 0 and 100 |
| `assert_silver_total_amount_positive` | ERROR | `total_booking_amount` must be > 0 |
| `assert_source_bookings_valid` | ERROR | Source booking records must have non-null `booking_id`, `listing_id`, and `booking_date` |

---

## Snapshots (SCD Type 2)

Snapshots track historical changes to dimension records using the **timestamp strategy** on `updated_at`. When a record changes, dbt closes the old version (`dbt_valid_to`) and inserts a new active version (`dbt_valid_to = '9999-12-31'`).

| Snapshot | Source | Unique Key | Tracks |
|---|---|---|---|
| `dim_bookings` | `silver_bookings` | `booking_id` | Booking status changes |
| `dim_listings` | `silver_listings` | `listing_id` | Price updates, attribute changes |
| `dim_hosts` | `silver_hosts` | `host_id` | Superhost status changes, response rate changes |

Run snapshots: `dbt snapshot`

---

## Packages

| Package | Version | Purpose |
|---|---|---|
| `dbt-labs/dbt_utils` | `>=1.0.0, <2.0.0` | Generic test helpers, cross-database macros, date utilities |
| `calogica/dbt_expectations` | `>=0.10.0, <1.0.0` | Great Expectations-style column-level data quality tests |

Install: `dbt deps`

---

## Setup & Quick Start

### Prerequisites

- Python 3.8+
- Snowflake account with a database named `airbnb` and schemas: `staging`, `bronze`, `silver`, `gold`
- dbt-snowflake installed

### 1. Clone and create a virtual environment

```bash
git clone <repo-url>
cd dbt_snowflake_project1
python -m venv .venv
source .venv/bin/activate      # Windows: .venv\Scripts\activate
pip install dbt-snowflake
```

### 2. Configure your Snowflake connection

Copy the example profile and fill in your credentials:

```bash
cp ExampleProfiles.yml profiles.yml
```

Set environment variables (or edit `profiles.yml` directly — do not commit credentials):

```bash
export SNOWFLAKE_ACCOUNT=<orgname-accountname>
export SNOWFLAKE_USER=<your-username>
export SNOWFLAKE_PASSWORD=<your-password>
```

`profiles.yml` structure:

```yaml
dbt_snowflake_project1:
  target: dev
  outputs:
    dev:
      type: snowflake
      account: "{{ env_var('SNOWFLAKE_ACCOUNT') }}"
      user: "{{ env_var('SNOWFLAKE_USER') }}"
      password: "{{ env_var('SNOWFLAKE_PASSWORD') }}"
      database: airbnb
      warehouse: <your-warehouse>
      schema: staging
      role: <your-role>
      threads: 4
```

### 3. Install packages and validate connection

```bash
dbt deps
dbt debug
```

### 4. Run the full pipeline

```bash
dbt build     # runs all models, tests, and snapshots
```

---

## Key Commands

```bash
# Validate connection to Snowflake
dbt debug

# Install dbt packages (run once, or after updating packages.yml)
dbt deps

# Run all models
dbt run

# Run models + tests + snapshots in one command
dbt build

# Run a specific layer
dbt run --select tag:bronze
dbt run --select tag:silver
dbt run --select tag:gold

# Run only the star schema models
dbt run --select fact_bookings dim_bookings dim_listings dim_hosts

# Full refresh — drops and recreates all incremental models from scratch
dbt run --full-refresh

# Run tests only
dbt test

# Run tests for a specific model
dbt test --select fact_bookings

# Run SCD Type 2 snapshots
dbt snapshot

# Generate and serve documentation
dbt docs generate && dbt docs serve

# Backfill from a specific date (uses the start_date variable)
dbt run --vars '{"start_date": "2024-01-01"}'
```
