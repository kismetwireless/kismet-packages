#!/bin/bash

# Fetch the pinned Go toolchain into [base]/toolchains, once, checked against
# its sha256, and print the directory holding it.  The crowpanel builds mount
# it into the build containers at /opt/go.
#
#   fetch_go.sh [base]
#
# To update Go, change GO_VERSION and GO_SHA256 (from
# https://go.dev/dl/?mode=json, linux-amd64 archive).

GO_VERSION=1.27.4
GO_SHA256=7226736c2339719cda28fbf3a54d71aa63bcefe376e98cef00034268dab24840

if test $# -ne 1; then
    echo "Expected [base]" >&2
    exit 1
fi

GO_DIR="$1/toolchains/go-${GO_VERSION}"

if test -x "${GO_DIR}/bin/go"; then
    echo -n "${GO_DIR}"
    exit 0
fi

mkdir -p "$1/toolchains" || exit 1

TMP=$(mktemp -d "$1/toolchains/.fetch-XXXXXX") || exit 1
trap 'rm -rf "${TMP}"' EXIT

TARBALL="go${GO_VERSION}.linux-amd64.tar.gz"

echo "*** Fetching Go ${GO_VERSION} ***" >&2

curl -fsSL -o "${TMP}/${TARBALL}" "https://go.dev/dl/${TARBALL}" || { echo "*** Fetching ${TARBALL} failed ***" >&2; exit 1; }
echo "${GO_SHA256}  ${TMP}/${TARBALL}" | sha256sum -c --quiet - >&2 || { echo "*** ${TARBALL} checksum mismatch ***" >&2; exit 1; }

tar -C "${TMP}" -xzf "${TMP}/${TARBALL}" || exit 1
mv "${TMP}/go" "${GO_DIR}" || exit 1

echo -n "${GO_DIR}"
