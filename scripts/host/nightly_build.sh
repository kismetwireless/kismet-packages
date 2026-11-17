#!/bin/bash 

if test $# -ne 2; then
    echo "Expected [base] [src]"
	exit
fi

export BASE_DIR=$1
export SRC_DIR=$2

if test -e ${BASE_DIR}/pause; then
    echo "Paused"
    exit
fi

. ${BASE_DIR}/scripts/host/buildlog
_BUILDLOG_RUN_START nightly ${SRC_DIR}

${BASE_DIR}/scripts/host/rebuild_all_git.sh $*

# kismet-crowpanel builds from its own tree, beside the kismet tree unless
# CROWPANEL_SRC says otherwise; its failures don't hold up publishing
CROWPANEL_SRC=${CROWPANEL_SRC:-$(dirname ${SRC_DIR})/kismet-crowpanel}

if test -d ${CROWPANEL_SRC}/.git; then
    ${BASE_DIR}/scripts/host/crowpanel_build_all.sh ${BASE_DIR} ${CROWPANEL_SRC}
else
    echo "*** No kismet-crowpanel tree at ${CROWPANEL_SRC}, skipping it ***"
fi

${BASE_DIR}/scripts/host/aptly_update_repos.sh $1
PUBLISH_RC=$?

_BUILDLOG_RUN_END ${PUBLISH_RC}
exit ${PUBLISH_RC}

