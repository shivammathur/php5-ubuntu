#!/bin/bash -eu

[ ! -d ~/php-build ] || return 0

git clone -b php5 https://github.com/shivammathur/php-build ~/php-build
if [ -n "${PHP_BUILD_REF:-}" ]; then
  git -C ~/php-build checkout --detach "$PHP_BUILD_REF"
  test "$(git -C ~/php-build rev-parse HEAD)" = "$PHP_BUILD_REF"
fi
cd ~/php-build && sudo ./install.sh
