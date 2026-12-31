#!/bin/sh
set -eu

REQUIRED_COMMANDS="cpio gzip grub-mkrescue xorriso"
MISSING=0

for cmd in $REQUIRED_COMMANDS; do

    # check if command exists
    if command -v "$cmd" >/dev/null 2>&1; then
        # print ok if exists and
        printf '\r\033[K[ok] %-24s' "$cmd"
    else
        # print missing if it doesn't exist
        printf '\r\033[K[missing] %s\n' "$cmd" >&2
        MISSING=$((MISSING + 1))
    fi
done

# clear last line
printf '\r\033[K'

# print failed if missing greater than 0 and exit
if [ "$MISSING" -gt 0 ]; then
    printf 'Check failed: %d required command(s) missing.\n' "$MISSING" >&2
    exit 1
fi
