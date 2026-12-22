#!/usr/bin/env sh
set -e
DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT
MIRROR=https://github.com/kptdev/kpt/releases/download

# https://github.com/kptdev/kpt/releases/download/v1.0.1/checksums.txt
# https://github.com/kptdev/kpt/releases/download/v1.0.1/kpt_linux_amd64-1.0.1.tar.gz
# from 1.1.x the CLI is released under the cli/v<ver> tag (v<ver> has no assets):
# https://github.com/kptdev/kpt/releases/download/cli/v1.1.1/checksums.txt

tag() {
    case "$1" in
        0.*|1.0.*) printf 'v%s' "$1" ;;
        *) printf 'cli/v%s' "$1" ;;
    esac
}

dl() {
    ver=$1
    lchecksums=$2
    os=$3
    arch=$4
    archive_type=${5:-tar.gz}
    platform="${os}_${arch}"
    file="kpt_${platform}-${ver}.${archive_type}"
    url="${MIRROR}/$(tag "$ver")/${file}"
    sum=$(awk -v f="$file" '$2 == f || $2 == "*" f {print $1}' "$lchecksums")
    if ! printf '%s' "$sum" | grep -Eq '^[0-9a-f]{64}$'; then
        echo "no valid sha256 for ${file} in ${MIRROR}/$(tag "$ver")/checksums.txt" >&2
        exit 1
    fi
    printf "    # %s\n" "$url"
    printf "    %s: sha256:%s\n" "$platform" "$sum"
}

dl_ver() {
    ver=$1
    url="${MIRROR}/$(tag "$ver")/checksums.txt"
    lchecksums="${DIR}/kpt_${ver}_checksums.txt"
    curl -fsSL --proto '=https' --tlsv1.2 -o "$lchecksums" "$url"

    printf "  # %s\n" "$url"
    printf "  '%s':\n" "$ver"
    dl "$ver" "$lchecksums" linux amd64
    dl "$ver" "$lchecksums" linux arm64
    dl "$ver" "$lchecksums" darwin amd64
    dl "$ver" "$lchecksums" darwin arm64
}

for v in "${@:-1.1.1}"; do
    dl_ver "$v"
done
