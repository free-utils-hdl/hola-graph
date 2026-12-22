#!/bin/bash
#
# setup.sh - Download and build the adaptagrams aksem dependency
#
set -e  # Exit on error

CWD="$(pwd)"
NAME="adaptagrams"
THIRDPARTY="${CWD}/thirdparty"
PREFIX="${THIRDPARTY}/${NAME}"
SRC="${CWD}/build/${NAME}"

get_adaptagrams() {
    echo "Fetching ${NAME} (aksem branch)..."
    mkdir -p build "${THIRDPARTY}"
    if [ ! -d "${SRC}/.git" ]; then
        git -c core.autocrlf=false clone --depth 1 --branch aksem \
            https://github.com/free-utils-hdl/adaptagrams.git "${SRC}"
    fi
    if [ ! -f "${SRC}/cola/libdialect/nodeplacement.cpp" ]; then
        echo "Existing ${SRC} is not the expected adaptagrams aksem checkout." >&2
        exit 1
    fi
    cmake -S "${SRC}/cola" -B "${SRC}/build" \
        -DCMAKE_BUILD_TYPE=Release \
        -DBUILD_SHARED_LIBS=OFF \
        -DCMAKE_INSTALL_LIBDIR=lib \
        -DCMAKE_INSTALL_INCLUDEDIR=include
    cmake --build "${SRC}/build" --config Release --parallel
    cmake --install "${SRC}/build" --config Release --prefix "${PREFIX}"
}

main() {
    get_adaptagrams
    echo "Done. Adaptagrams installed to ${PREFIX}"
}

main
