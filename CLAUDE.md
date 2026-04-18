# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this app does

MEPA is a Rails 8.1 app for tracking points of interest in the Arroios parish (Junta de Freguesia de Arroios, Lisbon) that require council intervention. Users submit geolocated points with photos, descriptions, themes, and portfolios. A public map shows all points; authenticated users manage their own points via a dashboard; admins see all points.

## Commands

```bash
bin/dev                          # Start development server
bin/rails test                   # Run unit/integration tests
bin/rails test:system            # Run system tests (Capybara)
bin/rails test path/to/test.rb   # Run a single test file
bin/rails test path/to/test.rb:42  # Run a specific test by line number
bin/rails db:test:prepare test   # Prepare test DB and run tests (CI style)
bundle exec standardrb           # Lint (auto-fixes with --fix)
bin/brakeman --no-pager          # Security scan
bin/bundler-audit                # Gem vulnerability check
bin/importmap audit              # JS dependency audit
```

Environment variables are managed via `mise` — copy `.mise.toml.example` to `.mise.toml` (gitignored) and fill in values.

## Architecture

### Domain model

```
Portfolio → Theme → Point ← User
```

- **Portfolio**: top-level grouping (e.g. "Espaço Público", "Habitação"). Has many themes and points.
- **Theme**: belongs to a portfolio (e.g. "Pavimentação" under "Espaço Público"). Has many points.
- **Point**: core entity — geolocated issue needing intervention. Belongs to user, theme, and portfolio. Has many photos (Active Storage). `intervention_type` is `operational` or `planning`. `resolved_at` timestamp marks resolution. URL identity uses an 8-char opaque slug via the `OpaqueId` gem (stored in `slug` column).

Points validate that their theme belongs to their portfolio, and that both theme and portfolio are active.

### Two surfaces

1. **Public map** (`/`) — `HomeController` renders a MapLibre map. `PointsController#index` serves all points as JSON (jbuilder); `PointsController#overview` serves a Turbo partial for the sidebar when a point is selected.
2. **Dashboard** (`/dashboard`) — authenticated users manage their own points via `Dashboard::PointsController`. Admins see all points. CSV export at `GET /dashboard/points/download`.

### Admin

Avo (`/avo`) is used for the admin interface. Resources are in `app/avo/resources/`. Access requires `user.admin?`. Custom Avo filters in `app/avo/filters/` (portfolio, theme, resolved status).

### Authentication

Devise with Devise Invitable — users are invited (no self-registration). Custom invitations controller at `app/controllers/custom_invitations_controller.rb`. After sign-in, users are redirected to `/dashboard`.

### Photos

Photos are attached via Active Storage with rich metadata stored on the blob: `photo_context` (`before`/`after` intervention), `position` (for ordering), and upload timestamps. `Point#photos_sorted` orders by context (`after` first, then `before`) then by position. Photo management in the form is handled by several Stimulus controllers (`photo_preview`, `photo_removal`, `photo_context`, `photo_reorder`, `photo_modal`).

### Maps

MapLibre GL is used for all maps, loaded via importmap. `MAPTILER_API_KEY` env var is required for tile layers. Stimulus controllers: `maplibre_controller` (base), `points_map_controller` (public index), `map_form_controller` + `geolocation_controller` + `address_search_controller` (point form).

### Infrastructure

- **Database**: SQLite (multiple: main, cache, queue, cable via Solid Queue/Cache/Cable)
- **Backup**: Litestream → Hetzner Object Storage (continuous replication)
- **File storage**: Active Storage → Hetzner Object Storage (S3-compatible)
- **Deployment**: Kamal 2 on a Hetzner Cloud VM; CI (GitHub Actions) auto-deploys `main` after all checks pass
- **Error tracking**: Sentry

### Linter

StandardRB (Ruby) with `standard-rails` plugin. Config in `.standard.yml`. `fix: true` means `bundle exec standardrb` auto-fixes.
