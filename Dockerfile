FROM php:8.3-cli

RUN apt-get update && apt-get install -y --no-install-recommends git unzip libpq-dev libzip-dev \
    && docker-php-ext-install pdo_pgsql zip \
    && rm -rf /var/lib/apt/lists/*

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

WORKDIR /app
RUN composer create-project laravel/laravel . --no-interaction --prefer-dist \
    && php artisan install:api --without-migration-prompt --no-interaction \
    && sed -i 's/->withMiddleware(function (Middleware \$middleware)\(.*\){/&\n        $middleware->trustProxies(at: "*");/' bootstrap/app.php

# Mera Local overlay on top of the fresh Laravel project
COPY meralocal-api/ /app/

RUN composer dump-autoload --optimize \
    && chmod -R 777 storage bootstrap/cache && rm -f .env

COPY start.sh /start.sh
RUN chmod +x /start.sh
EXPOSE 10000
CMD ["/start.sh"]
