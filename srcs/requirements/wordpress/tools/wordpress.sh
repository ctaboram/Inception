#!/bin/bash
set -e

mkdir -p /var/www/wordpress
cd /var/www/wordpress

MYSQL_PASSWORD=$(cat /run/secrets/db_password)
WP_ADMIN_PASSWORD=$(cat /run/secrets/wp_admin_password)
WP_USER_PASSWORD=$(cat /run/secrets/wp_password)

mkdir -p /run/php

attempt=0
until mysqladmin ping -h"mariadb" -u"$NAME_USER_DB" -p"$MYSQL_PASSWORD" --silent; do
    attempt=$((attempt + 1))
    if [ "$attempt" -ge 30 ]; then
        echo "MariaDB did not become ready after 60 seconds" >&2
        exit 1
    fi
    sleep 2
done

if [ ! -f "/var/www/wordpress/wp-config.php" ]; then
    wp core download --allow-root

    wp config create \
        --dbname="$NAME_DB" \
        --dbuser="$NAME_USER_DB" \
        --dbpass="$MYSQL_PASSWORD" \
        --dbhost="mariadb:3306" \
        --allow-root

    wp core install \
        --url="https://$DOMAIN_NAME" \
        --title="Inception 42" \
        --admin_user="$WP_ADMIN_USER" \
        --admin_password="$WP_ADMIN_PASSWORD" \
        --admin_email="$WP_ADMIN_EMAIL" \
        --skip-email \
        --allow-root

    wp user create "$WP_USER" "$WP_USER_EMAIL" --user_pass="$WP_USER_PASSWORD" --role=author --allow-root
fi

chown -R www-data:www-data /var/www/wordpress

exec php-fpm8.2 -F