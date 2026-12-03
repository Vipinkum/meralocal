#!/bin/sh
set -e
cd /app
case "$APP_KEY" in base64:*) ;; *) export APP_KEY="base64:$APP_KEY" ;; esac
php artisan config:clear
php artisan migrate --force --seed
exec php artisan serve --host=0.0.0.0 --port=${PORT:-10000}
