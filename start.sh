#!/bin/sh
set -e
cd /app
case "$APP_KEY" in base64:*) ;; *) export APP_KEY="base64:$APP_KEY" ;; esac
export SESSION_DRIVER=cookie CACHE_STORE=array PHP_CLI_SERVER_WORKERS=4
php artisan config:clear
php artisan migrate --force --seed
exec php artisan serve --host=0.0.0.0 --port=${PORT:-10000}
