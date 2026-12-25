# ProjectOne Laravel + React Docker Boilerplate

Docker-first Laravel 13 + official React starter kit with PostgreSQL, Redis,
Horizon, Reverb, Vite, Nginx, isolated tests, Dev Container and OCI CI/CD templates.

## Requirements

- Docker Engine and Docker Compose v2
- Git
- VS Code (optional; Dev Containers extension recommended)

No host PHP, Composer, Node.js or npm installation is required.

## First-time setup

```bash
cp .env.example .env
# Edit .env and set a non-default DB_PASSWORD.
chmod +x scripts/*.sh docker/scripts/*.sh
./scripts/setup.sh
```

The explicitly invoked one-shot `setup` service creates `src/` with the official
React starter kit, installs Composer/npm dependencies, installs Horizon and Reverb,
builds frontend assets, waits for PostgreSQL and applies migrations. It uses the
`bootstrap` Compose profile, so ordinary `docker compose up -d` does not rerun
scaffolding or dependency installation. Reverb/Echo setup is non-interactive;
generated source remains owned by the invoking host user, with Laravel runtime
directories writable by PHP-FPM.

Open http://localhost:8080.

## Daily development

```bash
./scripts/dev.sh
docker compose logs -f app
docker compose ps
```

- Laravel/Nginx: http://localhost:8080
- Vite HMR: http://localhost:5173
- Reverb: ws://localhost:6001

## Tests

Tests use separate PostgreSQL and Redis services and do not use the development
database:

```bash
./scripts/test.sh
```

## Production image build

Run after `src/` has been scaffolded and its lockfiles are committed:

```bash
./scripts/build.sh
```

The production PHP image contains PHP-FPM and production Composer dependencies.
The separate Nginx image contains only public assets and the Nginx configuration.
Pass `VITE_REVERB_APP_KEY` and `VITE_REVERB_HOST` (and optionally the other
`VITE_REVERB_*` settings) as build arguments for production. These values are
public client configuration and are compiled into the frontend; do not pass
Reverb secrets as Vite variables.

## OCI deployment preparation

1. Provision a separate production database/Redis strategy or use the included
   Compose services for a small single-VM deployment.
2. Copy `.env.production.example` to `/opt/projectone/.env.production` on the VM
   and fill every placeholder. Never commit the real file.
3. Set Laravel `APP_KEY`, `APP_ENV=production`, `APP_DEBUG=false`,
   `APP_URL`, database credentials, Redis settings, and Reverb credentials.
4. Configure GitHub repository variables `VITE_REVERB_APP_KEY` and
   `VITE_REVERB_HOST` for the public WebSocket client. Configure OCI/GHCR
   Actions secrets:
   `OCI_HOST`, `OCI_USER`, `OCI_APP_DIR`, `OCI_SSH_PRIVATE_KEY`,
   `OCI_KNOWN_HOSTS`, `GHCR_READ_TOKEN`.
5. Set GitHub branch protection for `main` and configure a protected
   `production` Environment with required reviewers. The deploy workflow only
   runs after a successful `Docker CI` push workflow on `main`.
6. On the VM, restrict `.env.production` to mode `600` or `400`. Configure
   `TRUSTED_PROXIES` to the actual edge proxy IPs/CIDRs,
   `REVERB_ALLOWED_ORIGINS` to the application hostname, an actual production
   mail transport, and `HORIZON_ADMIN_EMAILS` if operators need Horizon access.
   The example disables public registration and enables secure session cookies.
7. Ensure the VM has Docker Engine/Compose, outbound GHCR access, a firewall,
   and TLS at a trusted edge. Do not publish PostgreSQL or Redis ports publicly.

After CI succeeds on `main`, the deployment workflow builds and publishes
commit-SHA-tagged images with SBOM/provenance, then deploys the exact Buildx
image digests. It copies the Compose file and release helper scripts to the VM.
The helper creates and archive-checks a local PostgreSQL dump, runs migrations
using the new image, updates the stack, waits for health checks, and restores
the prior app/Nginx images if rollout health fails. It does not reverse database
migrations. A local dump is not an off-host backup: schedule encrypted off-host
copies and test restores before production use.

## Important operational rules

- Commit `src/`, `composer.lock`, and `package-lock.json` to Git after the first
  successful scaffold. Do not regenerate the starter kit on every deployment.
- After a successful deployment, `bash scripts/backup-production.sh` uses the
  private, ignored `.deploy-images` state file to create an archive-checked
  local PostgreSQL backup. Configure secure off-host retention and include
  uploaded files; regularly exercise a restore.
- Do not use `docker compose down -v` unless you intend to delete named data volumes.
- Docker base/service images and GitHub Actions are digest/SHA pinned and
  Dependabot is configured to propose updates. Review and test those updates.
- The deploy job requires the repository's `production` Environment to be
  configured with approval/branch protection; workflow YAML cannot create those
  repository-level controls.
- For zero-downtime releases, use a deployment platform/orchestrator or a
  blue-green strategy; basic Compose replacement is not zero downtime.
- Reverb is routed through the Nginx production configuration at `/app/` and
  `/apps/`. Validate the public WebSocket URL and TLS/Cloudflare settings.
- Horizon and Reverb require their respective Laravel packages/configuration,
  installed during the bootstrap step.

## Troubleshooting

```bash
./scripts/diagnose.sh
docker compose logs -f setup
docker compose logs -f postgres redis
docker compose exec app php artisan about
docker compose exec app php artisan migrate:status
```

If you need to reset only the app dependencies, remove the `composer_vendor`
or `node_modules` volume deliberately. Do not remove `postgres_data` or
`redis_data` to solve dependency problems.
