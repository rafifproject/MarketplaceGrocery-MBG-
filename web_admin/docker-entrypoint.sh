#!/usr/bin/env bash
set -e

cd /app

# Recreate firebase-credentials.json from Railway env var if provided
if [ -n "$FIREBASE_CREDENTIALS_JSON" ]; then
    mkdir -p storage/app
    printf '%s' "$FIREBASE_CREDENTIALS_JSON" > storage/app/firebase-credentials.json
fi

# Create storage symlink
php artisan storage:link || true

# Cache config/routes/views cleanly
php artisan config:clear
php artisan route:clear
php artisan view:clear

# Run database migrations
php artisan migrate --force

# Auto-seed once on fresh empty database
USER_COUNT=$(php -r "
require 'vendor/autoload.php';
\$app = require 'bootstrap/app.php';
\$app->make(Illuminate\Contracts\Console\Kernel::class)->bootstrap();
echo \App\Models\User::count();
" 2>/dev/null || echo "0")

if [ "$USER_COUNT" = "0" ]; then
    echo "Empty database detected, running initial seeders..."
    php artisan db:seed --force
    php artisan db:seed --class=RealisticActivitySeeder --force
fi

# Start Laravel server on Railway assigned PORT
exec php artisan serve --host=0.0.0.0 --port="${PORT:-8080}"
