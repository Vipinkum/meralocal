#!/bin/sh
set -e
cd /app
php artisan config:clear
php artisan migrate --force --seed
exec php artisan serve --host=0.0.0.0 --port=${PORT:-10000}
