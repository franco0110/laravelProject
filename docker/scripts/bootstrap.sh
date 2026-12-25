#!/usr/bin/env bash
set -Eeuo pipefail

APP_DIR="${APP_DIR:-/var/www/html}"
cd /var/www

echo "==> Checking Laravel application..."

if [[ ! -f "${APP_DIR}/artisan" ]]; then
    EXISTING="$(find "${APP_DIR}" -mindepth 1 -maxdepth 1 \
        ! -name .gitkeep ! -name vendor ! -name node_modules \
        -print -quit 2>/dev/null || true)"
    if [[ -n "${EXISTING}" ]]; then
        echo "ERROR: ${APP_DIR} contains files but no artisan file."
        echo "Move the existing files or choose an empty application directory."
        exit 1
    fi

    echo "==> Scaffolding official Laravel React starter kit..."
    TEMP_ROOT="$(mktemp -d /tmp/laravel-scaffold.XXXXXX)"
    trap 'rm -rf "${TEMP_ROOT}"' EXIT

    laravel new "${TEMP_ROOT}/app" \
        --react \
        --pest \
        --database=pgsql \
        --no-node \
        --no-boost \
        --no-interaction

    cp -a "${TEMP_ROOT}/app/." "${APP_DIR}/"
    rm -f "${APP_DIR}/.gitkeep"
fi
cd "${APP_DIR}"

if [[ ! -f .env ]]; then
    cp .env.example .env
fi

echo "==> Installing PHP dependencies..."
composer install --no-interaction --prefer-dist

if ! composer show laravel/horizon >/dev/null 2>&1 || \
   ! composer show laravel/reverb >/dev/null 2>&1; then
    composer require laravel/horizon laravel/reverb --no-interaction
fi

if [[ ! -f config/horizon.php ]]; then
    php artisan horizon:install --no-interaction
fi

if [[ ! -f routes/channels.php ]] || ! grep -q 'configureEcho' resources/js/app.tsx; then
    php artisan install:broadcasting --reverb --without-node --no-interaction
fi

if [[ ! -f config/reverb.php ]]; then
    php artisan reverb:install --no-interaction
fi

if ! grep -q '^APP_KEY=base64:' .env; then
    php artisan key:generate --force
fi

echo "==> Installing frontend dependencies..."
if [[ -f package-lock.json ]]; then
    npm ci --no-audit --no-fund
else
    npm install --no-audit --no-fund
fi

echo "==> Installing React Echo dependencies..."
npm install --save-dev laravel-echo pusher-js @laravel/echo-react \
    --ignore-scripts --no-audit --no-fund

echo "==> Building frontend assets..."
npm run build

echo "==> Waiting for PostgreSQL..."
until php -r '
$host=getenv("DB_HOST") ?: "postgres";
$port=(int)(getenv("DB_PORT") ?: 5432);
$s=@fsockopen($host,$port,$errno,$errstr,2);
if (!$s) exit(1);
fclose($s);
'; do
    sleep 2
done

echo "==> Running database migrations..."
php artisan migrate --force

echo "==> Clearing stale cached configuration..."
php artisan optimize:clear

if [[ "${LOCAL_UID:-}" =~ ^[0-9]+$ && "${LOCAL_GID:-}" =~ ^[0-9]+$ ]]; then
    chown "${LOCAL_UID}:${LOCAL_GID}" "${APP_DIR}"
    find "${APP_DIR}" -mindepth 1 -maxdepth 1 \
        ! -name vendor ! -name node_modules \
        -exec chown -R "${LOCAL_UID}:${LOCAL_GID}" {} +
    chown -R "${LOCAL_UID}:www-data" "${APP_DIR}/storage" "${APP_DIR}/bootstrap/cache"
    chmod -R g+rwX "${APP_DIR}/storage" "${APP_DIR}/bootstrap/cache"
fi

echo "==> Bootstrap completed successfully."
