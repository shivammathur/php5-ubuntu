install_pkg() {
  pkg_dir=$1
  (
    cd "$pkg_dir" || exit 1
    fix_config_files
    sudo ./configure --prefix=/usr
    sudo make -j"$(nproc)"
    sudo make install DESTDIR="$DESTDIR"
  )
}

add_icu() {
  cp /backport-downloads/icu.tgz /tmp/icu.tgz
  tar -xzf /tmp/icu.tgz -C /tmp
  install_pkg /tmp/icu/source
}

add_bison() {
  cp /backport-downloads/bison.tar.gz /tmp/bison.tar.gz
  echo "de2d15dfdcfc24405464cb95acc9d5ef31fb2e5be4aca6a530ec59bb57c30e5d  /tmp/bison.tar.gz" | sha256sum -c -
  tar -xzf /tmp/bison.tar.gz -C /tmp
  install_pkg /tmp/bison-2.6.4
}

add_openssl() {
  cp /backport-downloads/openssl.tar.gz /tmp/openssl.tar.gz
  tar -xzf /tmp/openssl.tar.gz -C /tmp
  (
    cd /tmp/openssl-1.0.2u || exit 1
    fix_config_files
    ./config --prefix=/usr --openssldir=/etc/ssl --libdir=lib/openssl-1.0 shared zlib-dynamic
    make depend
    sudo make -j"$(nproc)"
    sudo make install INSTALL_PREFIX="$DESTDIR"
  )
}

fix_config_files() {
  for conf_file in config.guess config.sub; do
    find . -name "$conf_file" -exec cp /usr/share/automake-*/"$conf_file" {} \;
  done
}

mode="${1:-all}"
DESTDIR="${2:-}"

packages=(icu bison openssl)
if [ "$mode" = "all" ]; then
  for package in "${packages[@]}"; do
    add_"${package}"
  done
else
  add_"${mode}"
fi
