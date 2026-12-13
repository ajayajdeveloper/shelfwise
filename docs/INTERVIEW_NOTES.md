# Interview notes

Short notes per milestone: what I built, the trade-off I made, and a likely question with a short answer.

## Milestone 0: setup

- **Built:** Rails 8.1 API app, Postgres 16 + Redis 7 in Docker Compose, RSpec, Sidekiq through ActiveJob, `strong_migrations`, and GitHub Actions (rubocop, brakeman, bundler-audit, RSpec with a fresh-DB migration gate). `bin/ci` runs the same checks locally.
- **Trade-off:** I started on Rails 7.2, but Brakeman flagged it as end-of-life (support ended 2026-08-09). I regenerated on 8.1 before writing any features, because upgrading later costs more than starting on a supported version. Only the infrastructure runs in Docker. The app runs on the host for a faster edit-and-reload loop.
- **Q: Why does CI run `db:migrate` on an empty DB instead of only loading `schema.rb`?**
  A: `schema.rb` is just the end state. Running every migration is what triggers `strong_migrations`, so an unsafe migration in a PR fails CI. The `git diff --exit-code db/schema.rb` step catches a migration that was committed without its schema update.
