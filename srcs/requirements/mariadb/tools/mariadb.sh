#!/bin/bash
set -e

DB_PASSWORD=$(tr -d '\r\n' < /run/secrets/db_password)
DB_ROOT_PASSWORD=$(tr -d '\r\n' < /run/secrets/db_root_password)

# Inicializar tablas del sistema si el volumen está vacío
if [ ! -d "/var/lib/mysql/mysql" ]; then
    mysql_install_db --user=mysql --datadir=/var/lib/mysql
fi

# Configurar base de datos y usuarios solo la primera vez
if [ ! -d "/var/lib/mysql/${NAME_DB}" ]; then
    service mariadb start

    until mysqladmin ping --silent; do
        sleep 1
    done

    mysql -u root <<EOF
CREATE DATABASE IF NOT EXISTS \`${NAME_DB}\`;
CREATE USER IF NOT EXISTS '${NAME_USER_DB}'@'%' IDENTIFIED BY '${DB_PASSWORD}';
GRANT ALL PRIVILEGES ON \`${NAME_DB}\`.* TO '${NAME_USER_DB}'@'%';
ALTER USER 'root'@'localhost' IDENTIFIED BY '${DB_ROOT_PASSWORD}';
FLUSH PRIVILEGES;
EOF

    mysqladmin -u root -p"${DB_ROOT_PASSWORD}" shutdown
fi

exec mysqld_safe --bind-address=0.0.0.0