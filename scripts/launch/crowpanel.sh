#!/bin/bash -e

# Launch the kismet-crowpanel build inside a modular build container.  It
# always uses the live scripts; kismet release tags don't freeze it.

if test "${BUILD_PLATFORM}"x = "x"; then
    echo "*** BUILD_PLATFORM not set ***"
    exit 1
fi

export BUILD_SCRIPT_ROOT=/scripts/modular-build
export MODULAR_BUILD_REF="${MODULAR_BUILD_REF:-master}"

exec "${BUILD_SCRIPT_ROOT}/crowpanel-build" "$@"
