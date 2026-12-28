#!/bin/sh
set -eu
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp scripts/provider_release.sh "$work/"
sed "s|^APP_DIR=.*|APP_DIR=\"$work\"|" scripts/provider_common.sh > "$work/common.sh"
. "$work/common.sh"
A_SYS_ARCH=amd64
PROVIDER_NAME=urnetwork_amd64_nightly
echo old > "$VERSION_FILE"
echo original > "$work/$PROVIDER_NAME"
assets='[{"tag_name":"v1","assets":[{"name":"urnetwork-provider-1-linux-amd64.tar.gz"},
{"name":"urnetwork-provider-1.tar.gz"},{"name":"urnetwork-provider-1.x86_64.rpm"}]}]'
provider_fetch() {
    case "$1" in
        *releases\?*) echo "$assets" ;;
        */v1/urnetwork-provider-1.tar.gz) cp "$work/test.tgz" "$3" ;;
        *) return 1 ;;
    esac
}
test "$(provider_tag)" = v1
if (assets=$(echo "$assets" | jq 'del(.[0].assets[1])'); provider_tag); then exit 1; fi
if (assets=$(echo "$assets" | jq '.[0].assets += [.[0].assets[1]]'); provider_tag); then exit 1; fi
mkdir -p "$work/linux/amd64" "$work/linux/arm64"
echo updated > "$work/linux/amd64/provider"
echo corrupt > "$work/test.tgz"
for mode in corrupt partial complete; do
    case "$mode" in
        partial) tar -czf "$work/test.tgz" -C "$work" linux/amd64 ;;
        complete) echo arm > "$work/linux/arm64/provider"
                  tar -czf "$work/test.tgz" -C "$work" linux ;;
    esac
    func_check_update
    if [ "$mode" != complete ]; then
        test "$(cat "$VERSION_FILE")" = old
        test "$(cat "$work/$PROVIDER_NAME")" = original
    fi
done
test "$(cat "$VERSION_FILE")" = 1
test "$(cat "$work/$PROVIDER_NAME")" = updated
test -x "$work/$PROVIDER_NAME"
