#!/bin/bash

set -e

# Check if parameter was provided
if [ -z "$1" ]; then
    echo "Usage: $0 <source-directory>"
    echo "Example: $0 ~/RisingOS"
    exit 1
fi

source="$(readlink -f -- "$1")"
rising_patches="$source/patches-rising"

# Check if the patch directory exists
if [ ! -d "$rising_patches" ]; then
    echo "Error: Patch directory not found at $source/patches-rising/"
    exit 1
fi

printf "\n### APPLYING RISING PATCHES ###\n"
sleep 1.0
for path in $(cd "$rising_patches" && echo *); do
    tree="$(tr _ / <<<"$path" | sed -e 's;platform/;;g')"
    printf "\n| $path ###\n"
    [ "$tree" == build ] && tree=build/make
    [ "$tree" == vendor/hardware/overlay ] && tree=vendor/hardware_overlay
    [ "$tree" == treble/app ] && tree=treble_app
    [ "$tree" == vendor/partner/gms ] && tree=vendor/partner_gms

    if [ ! -d "$tree" ]; then
        printf "### DIRECTORY NOT FOUND: $tree - SKIPPING ###\n"
        continue
    fi

    pushd "$tree" >/dev/null

    for patch in "$rising_patches/$path"/*.patch; do
        [ -f "$patch" ] || continue

        # Check if patch is already applied
        if patch -f -p1 --dry-run -R < "$patch" >/dev/null 2>&1; then
            printf "### ALREADY APPLIED: $patch \n"
            continue
        fi

        if git apply --check "$patch" 2>/dev/null; then
            git am "$patch"
        elif patch -f -p1 --dry-run < "$patch" >/dev/null 2>&1; then
            git am "$patch" || true
            patch -f -p1 < "$patch"
            git add -u
            git am --continue
        else
            printf "### FAILED TO APPLY: $patch \n"
            $SHELL
        fi
    done

    popd >/dev/null
done

echo "All patches applied successfully!"
