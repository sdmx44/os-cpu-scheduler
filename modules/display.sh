#!/bin/bash
# display.sh — WellnessVision module
# Member 3: Display module
# Purpose: Print visual wellness / posture analysis output nicely.

set -euo pipefail

usage() {
    echo "Usage: ./display.sh <message-or-file> [more messages/files...]"
}

display_all() {
    local arg
    for arg in "$@"; do
        if [ -f "$arg" ]; then
            cat "$arg"
            echo
        else
            echo "$arg"
        fi
    done
}

if [ $# -eq 0 ]; then
    usage
    exit 1
fi

display_all "$@"
