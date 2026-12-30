# Interview notes

Short notes per milestone: what I built, the trade-off I made, and a likely question with a short answer.

## Milestone 0: setup

- **Built:** Rails 8.1 API app, Postgres 16 + Redis 7 in Docker Compose, RSpec, Sidekiq through ActiveJob, `strong_migrations`, and GitHub Actions (rubocop, brakeman, bundler-audit, RSpec with a fresh-DB migration gate). `bin/ci` runs the same checks locally.
- **Trade-off:** I started on Rails 7.2, but Brakeman flagged it as end-of-life (support ended 2026-08-09). I regenerated on 8.1 before writing any features, because upgrading later costs more than starting on a supported version. Only the infrastructure runs in Docker. The app runs on the host for a faster edit-and-reload loop.
- **Q: Why does CI run `db:migrate` on an empty DB instead of only loading `schema.rb`?**
  A: `schema.rb` is just the end state. Running every migration is what triggers `strong_migrations`, so an unsafe migration in a PR fails CI. The `git diff --exit-code db/schema.rb` step catches a migration that was committed without its schema update.

## Milestone 1: schema, models, seeds

- **Built:** 6 tables with `client_id` on every row and on the front of every composite index; NOT NULL, unique, CHECK constraints and foreign keys in Postgres; models with associations, string-backed enums, scopes and validations; 40 specs; deterministic seeds (200k events in about 8s with `insert_all`).
- **Trade-off 1: validations *and* constraints.** Validations give friendly errors, but two concurrent requests can both pass a uniqueness check before either saves. Only the unique index is race-proof. Specs prove each constraint holds with validations skipped.
- **Trade-off 2: composite foreign keys for tenant isolation.** `collection_products(client_id, product_id) → products(client_id, id)` makes a cross-tenant link impossible at the DB level. Cost: an extra unique index `(client_id, id)` on products and collections.
- **Trade-off 3: no FKs on `product_events.product_id`.** An append-only, high-write table: an FK adds a lookup on every insert and complicates monthly partitioning. Accepted risk: an orphan event for a deleted product, which analytics can ignore.
- **strong_migrations caught a real issue:** a separate `add_foreign_key` locks the *referenced* table (`products`) while it validates. Declaring the FKs inside `create_table` avoids that.
- **CI caught two bugs right after Milestone 1 (good debugging story):**
  1. *Flaky schema check.* Postgres rewrites `plan IN ('a','b')` on a varchar column into a cast-heavy form, and re-parsing that form gives a different variant. Fix: write the constraint in its normalized `plan::text = ANY (ARRAY['a'::text, ...])` form, which survives the round trip unchanged. Verified with migrate, then load, then dump.
  2. *A safety gate that never ran.* Digging into (1) showed that on an empty database Rails 8's `db:migrate` loads `schema.rb` **instead of** running migrations, so the "strong_migrations gate" in CI had never checked anything. Fix: delete `schema.rb` before migrating in CI. I proved the fix by adding an unsafe `rename_column`, watching the job fail, then removing it.
  Lesson: **test the safety net itself.** A check that has never failed may not be checking anything.
- **Q: Why string enums instead of integer enums or a Postgres ENUM type?**
  A: Strings stay readable in raw SQL and logs, and a CHECK constraint guards the values. Integer enums break silently if someone reorders the list. A Postgres ENUM type needs a migration to add a value, while changing a CHECK constraint is cheap.
- **Q: How do you stop one tenant from reading another tenant's data?**
  A: Today, at the data layer: `client_id` everywhere plus composite FKs. In the API (Milestone 3), every query starts from the authenticated client (`current_client.collections.find_by!(handle:)`), never from `Collection.find`. A next step at larger scale would be Postgres row-level security.

## Rails for Node devs (running cheat sheet)

| Rails | Node/Express equivalent |
|---|---|
| `has_many :products` / `belongs_to :client` | Sequelize `hasMany` / `belongsTo`; gives `client.products` |
| `scope :tagged, ->(tag) { where(...) }` | a reusable query-builder function |
| `->(x) { ... }` (lambda) | `(x) => { ... }` |
| `enum :plan, {...}, validate: true` | a constant list + validator + `isGrowth()` helpers |
| `has_secure_token :webhook_secret` | `crypto.randomBytes(...)` in a `beforeCreate` hook |
| `insert_all!(rows)` | one multi-row `INSERT` (no per-row hooks or validation) |
| `save(validate: false)` / `update_column` | raw write that skips model checks (used in specs to test DB constraints) |
| `%w[a b c]` | `["a", "b", "c"]` |
| `bin/rails runner 'code'` / `bin/rails console` | `node -e` / a REPL with all your models loaded |
