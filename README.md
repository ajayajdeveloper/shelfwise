# Shelfwise

A multi-tenant merchandising backend built with Rails. It syncs product catalogs from many
Shopify-like stores through signed webhooks and serves merchandised collection pages quickly,
with one tenant per store.

> Status: **Milestones 0–1 complete.** Sections marked *(planned)* describe the target design
> and are filled in as each milestone lands.

## Stack

| Concern | Choice |
|---|---|
| Language / framework | Ruby 3.3, Rails 8.1 (API mode) |
| Database | PostgreSQL 16 |
| Cache, rate limits, job queue | Redis 7 |
| Background jobs | Sidekiq 8 (through ActiveJob) |
| Migration safety | `strong_migrations` |
| Tests | RSpec, FactoryBot, shoulda-matchers, WebMock |
| CI | GitHub Actions: rubocop, brakeman, bundler-audit, RSpec + migration gate |

## Run it locally

Prerequisites: Docker, and Ruby 3.3.14 (the version in `.ruby-version`, for example through `rbenv install 3.3.14`).

```bash
docker compose up -d --wait   # Postgres 16 on host port 5434, Redis 7 on 6379
bin/setup --skip-server       # installs gems, creates and migrates the databases
bin/rails db:seed             # 3 clients, 6k products, 60 collections, 200k events (wipes seeded tables)
bin/rails server              # API on http://localhost:3000
bundle exec sidekiq           # job worker, in a second terminal
```

Run the same checks CI runs:

```bash
bin/ci
```

Database and Redis settings come from `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD` and `REDIS_URL`.
The defaults match `docker-compose.yml`.

## Data model

Every table except `clients` carries `client_id`, and every composite index starts with it.
`collection_products` uses **composite foreign keys** `(client_id, collection_id)` and
`(client_id, product_id)`, so the database itself rejects linking one tenant's product into
another tenant's collection.

```mermaid
erDiagram
    clients ||--o{ products : has
    clients ||--o{ collections : has
    clients ||--o{ webhook_receipts : has
    clients ||--o{ product_events : has
    collections ||--o{ collection_products : "orders products"
    products ||--o{ collection_products : "appears in"
    products ||--o{ product_events : "is viewed / clicked"
```

Seeding (`bin/rails db:seed`, measured on an M-series MacBook with Postgres in Docker): about 8 seconds for 200,000 events, inserted with `insert_all` in batches of 20,000.

## Architecture *(planned)*

```mermaid
flowchart LR
    subgraph Stores["Fake Shopify (one per tenant)"]
        WH["products/create<br/>products/update<br/>(HMAC-signed)"]
        BULK["bulk export<br/>JSON"]
    end

    subgraph API["Rails API (Puma)"]
        RL["Rate limiter<br/>Rack middleware<br/>Redis token bucket"]
        WC["WebhooksController<br/>verify HMAC → store receipt → enqueue"]
        CC["CollectionsController<br/>keyset pagination"]
        AC["AnalyticsController<br/>raw SQL query objects"]
    end

    subgraph Workers["Sidekiq"]
        PSJ["ProductSyncJob<br/>newer-wins upsert"]
        REC["ReconcileJob (nightly)"]
        ROLL["DailyRollupJob (nightly)"]
    end

    PG[("PostgreSQL<br/>client_id on every row")]
    RD[("Redis<br/>queues · cache · buckets")]

    WH --> RL --> WC
    WC -->|webhook_receipts| PG
    WC -->|enqueue| RD
    RD --> PSJ -->|upsert products,<br/>bump catalog_version| PG
    BULK --> REC --> RD
    CC -->|cache miss| PG
    CC <-->|versioned cache keys| RD
    AC --> PG
    ROLL -->|daily_collection_stats| PG
```

## Milestones

- [x] 0. Setup: app, Docker Compose, RSpec, Sidekiq, strong_migrations, CI
- [x] 1. Schema, models, seeds
- [ ] 2. Webhook ingestion (HMAC, idempotency, newer-wins upsert)
- [ ] 3. Collection serving API (keyset pagination, versioned cache)
- [ ] 4. Per-tenant rate limiting and fair job processing
- [ ] 5. Zero-downtime column rename
- [ ] 6. Analytics with hand-written SQL
- [ ] 7. Production readiness and AI workflow
- [ ] 8. ADRs, contributing guide, polish

## Docs

- [Interview notes](docs/INTERVIEW_NOTES.md)
