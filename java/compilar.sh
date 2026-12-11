#!/bin/bash
set -e
cd "$(dirname "$0")"
rm -rf build dist
mkdir -p build/driver dist
(cd build/driver && jar xf ../../lib/mariadb-java-client-2.7.6.jar && rm -rf META-INF/*.SF META-INF/*.RSA META-INF/*.DSA META-INF/MANIFEST.MF)

compilar() {
  nombre=$1; main=$2; driver=$3
  out=build/$nombre
  mkdir -p $out
  javac --release 21 -encoding UTF-8 -cp lib/mariadb-java-client-2.7.6.jar -d $out \
    $(find comun/src $nombre/src -name "*.java")
  [ "$driver" = "si" ] && cp -r build/driver/* $out/
  jar --create --file dist/$nombre.jar --main-class $main -C $out .
  echo "dist/$nombre.jar"
}

compilar auth-service   mx.rutatlax.auth.AuthService       si
compilar ventas-service mx.rutatlax.ventas.VentasService   si
compilar gateway        mx.rutatlax.gateway.Gateway        no
