#!/bin/sh
# Tests of the paint rules and the level files.
set -e
cd "$(dirname "$0")/.."
mkdir -p build/tests
fpc -Criot -gl -ve0 -l- -Fusrc -FUbuild/tests -FEbuild/tests tests/tests.lpr
build/tests/tests
