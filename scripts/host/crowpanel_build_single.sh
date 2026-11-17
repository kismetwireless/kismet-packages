#!/bin/bash

# Build the kismet-crowpanel package for one docker target, in the target's
# modular build container, from the kismet-crowpanel tree.
#
#   crowpanel_build_single.sh [base] [crowpanel src] [docker]
#
# Nightly builds build CROWPANEL_REV when it is set (crowpanel_build_all.sh
# pins it per run), and are skipped when that revision already built for the
# target's arch.  A release build sets CROWPANEL_TAG and VERSION.
#
# The package goes to an incoming directory first and is install tested
# (install_test.sh, INSTALL_TEST_KIND=crowpanel) before it replaces the
# target's kismet-crowpanel packages; INSTALL_TEST=0 skips the test.  A
# docker image waiting on a REGENERATE marker is used as it is; the kismet
# build regenerates it.  Each build appends a type=crowpanel record to the
# build log.
#
# Exit codes:
#   0   built, or no build needed
#   1   failed
#   2   no modular platform for this target

if test $# -ne 3; then
    echo "Expected [base] [crowpanel src] [docker]"
    exit 1
fi

export BASE_DIR=$1
# The compose files mount SRC_DIR at /kismet; point it at the crowpanel tree
# too, so nothing from the kismet tree is mounted
export SRC_DIR=$2
CROWPANEL_SRC=$(cd "$2" && pwd) || exit 1
TARGET=$(basename "$3")

if test "${NCORES}"x = "x"; then
    export NCORES=$(nproc)
fi

IFS=. read -r DISTRO RELEASE TARGET_ARCH <<< "${TARGET}"
PLATFORM="${DISTRO}_${RELEASE}"
SCRIPTS="${BASE_DIR}/scripts/modular-build"

if ! test -d "${BASE_DIR}/docker/${TARGET}"; then
    echo "*** Unknown docker target ${TARGET} ***"
    exit 1
fi

. "${BASE_DIR}/scripts/host/buildlog"
. "${BASE_DIR}/scripts/host/platform"

BUILD_START=$(date +%s)
BUILD_OUT=$(mktemp) || exit 1
INCOMING_DIR=""

_BUILDLOG_SET ts "$(date -d @${BUILD_START} -Iseconds)"
_BUILDLOG_SET type crowpanel
test "${BUILDLOG_RUN}"x != "x" && _BUILDLOG_SET run "${BUILDLOG_RUN}"
_BUILDLOG_SET target "${TARGET}"
_BUILDLOG_SET status unknown
_BUILDLOG_SET duration_s 0

_BUILD_FINISH() {
    local rc=$? status

    case ${rc} in
        0)
            if grep -q "no build required" "${BUILD_OUT}"; then
                status=unchanged
            else
                status=built
            fi
            ;;
        2)
            status=skipped
            ;;
        *)
            status=failed
            _BUILDLOG_SET reason "$(grep -a -m 1 -E '\*\*\* .*FAILED|[Ee]rror:|Error [0-9]+|Error response from daemon' "${BUILD_OUT}" | cut -c 1-200)"
            ;;
    esac

    _BUILDLOG_SET status ${status}
    _BUILDLOG_SET rc ${rc}
    _BUILDLOG_SET duration_s $(($(date +%s) - BUILD_START))
    _BUILDLOG_ADD_STATS "${BUILD_OUT}"
    _BUILDLOG_WRITE

    rm -f "${BUILD_OUT}"

    if test "${INCOMING_DIR}"x != "x"; then
        rm -rf "${INCOMING_DIR}"
    fi
}

trap _BUILD_FINISH EXIT

if ! test -f "${SCRIPTS}/platforms/${PLATFORM}"; then
    echo "*** No modular platform ${PLATFORM} for ${TARGET}, skipping ***"
    exit 2
fi

if test "${CROWPANEL_TAG}"x != "x"; then
    if test "${VERSION}"x = "x"; then
        echo "*** Release builds need VERSION ***"
        exit 1
    fi

    CHECKOUT="${CROWPANEL_TAG}"
else
    CHECKOUT="HEAD"
    VERSION=""
fi

case "${TARGET_ARCH}" in
    amd64|i386)
        CROSS=0
        ;;
    *)
        CROSS=1
        ;;
esac

REF="master"
if git -C "${BASE_DIR}" rev-parse --short HEAD > /dev/null 2>&1; then
    REF="master-$(git -C "${BASE_DIR}" rev-parse --short HEAD)"
fi

GO_DIR=$("${BASE_DIR}/scripts/host/fetch_go.sh" "${BASE_DIR}") || exit 1

echo "*** kismet-crowpanel build ${TARGET}: platform ${PLATFORM} checkout ${CHECKOUT} ref ${REF} ***"

_BUILDLOG_SET platform "${PLATFORM}"
_BUILDLOG_SET arch "${TARGET_ARCH}"
_BUILDLOG_SET kind "$(test "${CROWPANEL_TAG}"x != "x" && echo release || echo nightly)"
_BUILDLOG_SET checkout "${CHECKOUT}"
_BUILDLOG_SET packaging "${REF}"

cd "${BASE_DIR}/docker/${TARGET}" || exit 1

_PLATFORM_LOAD "${SCRIPTS}/platforms/${PLATFORM}"
PKG_ARCH=$(_PLATFORM_PKG_ARCH "${PLATFORM_FORMAT}" "${TARGET_ARCH}")

HOST_PKG_DIR=$(_PLATFORM_COMPOSE_PKG_DIR "${BASE_DIR}" docker-compose.yaml)
_PLATFORM_MAKE_PKG_DIR "${BASE_DIR}" docker-compose.yaml || exit 1

INCOMING=".incoming-crowpanel-${TARGET_ARCH}"
INCOMING_DIR="${HOST_PKG_DIR}/${INCOMING}"

rm -rf "${INCOMING_DIR}"
mkdir "${INCOMING_DIR}" || exit 1

docker compose run --rm \
    -v "${CROWPANEL_SRC}:/crowpanel:ro" \
    -v "${GO_DIR}:/opt/go:ro" \
    -e DPKG_INCOMING="${INCOMING}" \
    -e NCORES \
    -e CHECKOUT="${CHECKOUT}" \
    -e CROWPANEL_REV="${CROWPANEL_REV}" \
    -e VERSION="${VERSION}" \
    -e BUILD_PLATFORM="${PLATFORM}" \
    -e BUILD_CROSS="${CROSS}" \
    -e MODULAR_BUILD_REF="${REF}" \
    kismet-build /scripts/launch/crowpanel.sh 2>&1 | tee -a "${BUILD_OUT}"

test ${PIPESTATUS[0]} -eq 0 || exit 1

if grep -q "no build required" "${BUILD_OUT}"; then
    exit 0
fi

if ! compgen -G "${INCOMING_DIR}/*.${PLATFORM_FORMAT}" > /dev/null; then
    echo "*** No kismet-crowpanel package in ${INCOMING} ***"
    exit 1
fi

if test "${INSTALL_TEST}" = "0" -o "${PLATFORM_TEST_IMAGE}"x = "x"; then
    echo "*** Skipping the install test ***"
    _BUILDLOG_SET install_test skipped
else
    INSTALL_TEST_KIND=crowpanel "${BASE_DIR}/scripts/host/install_test.sh" "${PLATFORM_TEST_IMAGE}" \
        "${PLATFORM_FORMAT}" "${TARGET_ARCH}" "${INCOMING_DIR}" 2>&1 | tee -a "${BUILD_OUT}"

    if test ${PIPESTATUS[0]} -ne 0; then
        _BUILDLOG_SET install_test failed
        echo "*** Keeping the previous ${TARGET} kismet-crowpanel packages ***"
        exit 1
    fi

    _BUILDLOG_SET install_test ok
fi

if test "${CHECKOUT}"x = "HEADx"; then
    echo "*** Cleaning old kismet-crowpanel git packages ***"
    _PLATFORM_REMOVE_GIT_PACKAGES "${HOST_PKG_DIR}" "${PLATFORM_FORMAT}" "${PKG_ARCH}" crowpanel
fi

mv -vf "${INCOMING_DIR}"/*.${PLATFORM_FORMAT} "${HOST_PKG_DIR}"/ || exit 1

if test -f "${INCOMING_DIR}/.crowpanel_rev"; then
    rm -f "${HOST_PKG_DIR}/last_crowpanel_git_${TARGET_ARCH}"
    cp "${INCOMING_DIR}/.crowpanel_rev" "${HOST_PKG_DIR}/last_crowpanel_git_${TARGET_ARCH}" || exit 1
fi
