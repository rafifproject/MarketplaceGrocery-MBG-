#!/usr/bin/env bash
set -e

cd /app

# Recreate firebase-credentials.json from Railway env var if provided
if [ -n "$FIREBASE_CREDENTIALS_JSON" ]; then
    mkdir -p storage/app
    printf '%s' "$FIREBASE_CREDENTIALS_JSON" > storage/app/firebase-credentials.json
fi

# Use fast local file session/cache inside container to avoid extra cross-region DB roundtrips
export SESSION_DRIVER="${SESSION_DRIVER:-file}"
export CACHE_STORE="${CACHE_STORE:-file}"

# Create storage symlink
php artisan storage:link || true

# Run database migrations
php artisan migrate --force

# Auto-seed products, buyers, and realistic activity if stores/products are empty
STORE_COUNT=$(php -r "
require 'vendor/autoload.php';
\$app = require 'bootstrap/app.php';
\$app->make(Illuminate\Contracts\Console\Kernel::class)->bootstrap();
echo \App\Models\Store::count();
" 2>/dev/null || echo "0")

if [ "$STORE_COUNT" = "0" ]; then
    echo "Empty catalog detected, running all seeders..."
    php artisan db:seed --force
    php artisan db:seed --class=ProductSeeder --force
    php artisan db:seed --class=BuyerSeeder --force
    php artisan db:seed --class=RealisticActivitySeeder --force
fi

# Cache config, routes, and Blade views for fast responses
php artisan config:cache
php artisan route:cache
php artisan view:cache

# Start multi-worker PHP server on Railway assigned PORT
export PHP_CLI_SERVER_WORKERS=4
exec php -S 0.0.0.0:"${PORT:-8080}" -t public
