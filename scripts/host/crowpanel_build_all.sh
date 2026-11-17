#!/bin/bash

# Build nightly kismet-crowpanel packages for every docker target with a
# modular platform.  A failed target does not stop the remaining targets.
#
#   crowpanel_build_all.sh [base] [crowpanel src]

if test $# -ne 2; then
    echo "Expected [base] [crowpanel src]"
    exit 1
fi

BASE_DIR=$1
CROWPANEL_SRC=$2

# Every target builds the revision the run started with
export CROWPANEL_REV=${CROWPANEL_REV:-$(git -C "${CROWPANEL_SRC}" rev-parse HEAD)}
export NCORES=$(nproc)

mkdir -p "${BASE_DIR}/logs"

BUILT=()
FAILED=()

for d in "${BASE_DIR}"/docker/*; do
    t=$(basename "${d}")

    "${BASE_DIR}/scripts/host/crowpanel_build_single.sh" "${BASE_DIR}" "${CROWPANEL_SRC}" "${t}" 2>&1 | \
        tee "${BASE_DIR}/logs/${t}.crowpanel.last"

    case ${PIPESTATUS[0]} in
        0)
            BUILT+=("${t}")
            ;;
        2)
            ;;
        *)
            FAILED+=("${t}")
            ;;
    esac
done

echo "*** kismet-crowpanel nightly build complete ***"
echo "Built:   ${BUILT[*]}"
echo "Failed:  ${FAILED[*]}"

if test ${#FAILED[@]} -ne 0; then
    exit 1
fi
