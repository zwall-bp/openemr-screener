#!/bin/bash

BRANCH_MASTER=master
BRANCH_STABLE=v7_0_3_4

# Check to see if we have OpenEMR's repo
if [ ! -d openemr ]; then
    git clone https://github.com/openemr/openemr.git
fi

if [ "$1" = "clean" ]; then
    echo Refreshing websites and cleaning databases
    # Removing stable website
    rm -rf open-emr-stable/* open-emr-stable/.*
    # Removing master website
    rm -rf open-emr-master/* open-emr-master/.*

    cd openemr
    # Checkout stable branch
    git --work-tree="../open-emr-stable" checkout $BRANCH_STABLE -- .
    # Checkout master branch
    git --work-tree="../open-emr-master" checkout $BRANCH_MASTER -- .
    
    cd ..

    # Composer
    echo Downloading Composer Dependencies

    docker compose up -d web-master web-stable && sleep 10

    # Composer Stable
    docker compose exec \
        -it \
        --user=$(id -u) \
        web-stable \
        composer install

    # Composer Master
    docker compose exec \
        -it \
        --user=$(id -u) \
        web-master \
        composer install

    docker compose down web-stable web-master

    # NPM
    echo Building NPM Dependencies

    # Stable
    docker run \
        -it --rm \
        -v ./open-emr-stable:/app \
        -w /app \
        --user=$(id -u) \
        node sh -c "npm install && npm run build"

    # Master
    docker run \
        -it --rm \
        -v ./open-emr-master:/app \
        -w /app \
        --user=$(id -u) \
        node sh -c "npm install && npm run build"

    # Remove databases
    docker compose up -d db-master db-stable && sleep 10
    # Refresh stable DB
    docker compose exec \
        -it \
        db-stable \
        mariadb -uopen-emr -popen-emr -e 'DROP DATABASE IF EXISTS open-emr; CREATE DATABASE "open-emr";'
    # Refresh master DB
    docker compose exec \
        -it \
        db-master \
        mariadb -uopen-emr -popen-emr -e 'DROP DATABASE IF EXISTS open-emr; CREATE DATABASE "open-emr";'

    docker compose down db-stable db-master

    exit 0
fi

echo Setting up OpenEMR sites!

# Create website directories

cd openemr
# Stable site
if [ ! -d ../open-emr-stable ]; then
    echo Setting up Stable web directory
    mkdir ../open-emr-stable
    git --work-tree="../open-emr-stable" checkout $BRANCH_STABLE -- .
fi

# Master site
if [ ! -d ../open-emr-master ]; then
    echo Setting up Master web directory
    mkdir ../open-emr-master
    git --work-tree="../open-emr-master" checkout $BRANCH_STABLE -- .
fi

cd ..

# Composer
echo Downloading Composer Dependencies

docker compose up -d web-master web-stable && sleep 10

# Composer Stable
docker compose exec \
    -it \
    --user=$(id -u) \
    web-stable \
    composer install

# Composer Master
docker compose exec \
    -it \
    --user=$(id -u) \
    web-master \
    composer install

docker compose down web-stable web-master

# NPM
echo Building NPM Dependencies

# Stable
docker run \
    -it --rm \
    --user=$(id -u) \
    -v ./open-emr-stable:/app \
    -w /app \
    node sh -c "npm install && npm run build"

# Master
docker run \
    -it --rm \
    --user=$(id -u) \
    -v ./open-emr-master:/app \
    -w /app \
    node sh -c "npm install && npm run build"

echo -e "All done! Run \033[1mdocker compose up -d\033[0m to start the websites!"
