FROM php:8.3-apache

COPY --from=composer /usr/bin/composer /usr/bin/composer

# Get PHP installer
ADD --chmod=0755 https://github.com/mlocati/docker-php-extension-installer/releases/latest/download/install-php-extensions /usr/local/bin/

RUN install-php-extensions mysqli xdebug gd intl soap calendar ldap pdo_mysql sockets xsl zip
