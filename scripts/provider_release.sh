#!/bin/sh
# Shared by Actions, the Docker build and the running container.
provider_fetch() {
    curl -fsSL --retry 3 --retry-delay 5 --connect-timeout 20 --max-time 600 "$@"
}

provider_tag() (
    api=https://api.github.com/repos/urnetwork/build/releases
    page=1
    while [ "$page" -le 10 ]; do
        releases=$(provider_fetch "$@" "$api?page=$page&per_page=10") || exit 1
        tag=$(printf '%s' "$releases" | jq -r '
            if type != "array" then error("Expected GitHub release list") else . end
            | first(.[] | select(any(.assets[]?; .name | startswith("urnetwork-provider-"))))
            | select(. != null)
            | .tag_name as $tag
            | ("urnetwork-provider-" + ($tag | ltrimstr("v")) + ".tar.gz") as $name
            | if ($tag | test("^v?[0-9][A-Za-z0-9._-]*$"))
                 and ([.assets[] | select(.name == $name)] | length == 1)
              then $tag else error("Expected one combined archive " + $name) end
        ') || exit 1
        if [ -n "$tag" ]; then
            echo "$tag"
            exit 0
        fi
        printf '%s' "$releases" | jq -e 'length == 10' >/dev/null || break
        page=$((page + 1))
    done
    echo "No provider release found through page $page" >&2
    exit 1
)

provider_archive() (
    tag=$1
    file="urnetwork-provider-${tag#v}.tar.gz"
    echo "Downloading $file" >&2
    provider_fetch "https://github.com/urnetwork/build/releases/download/$tag/$file" -o "$2" || exit 1
    tar --warning=no-unknown-keyword -tzf "$2" linux/amd64/provider linux/arm64/provider >/dev/null || {
        echo "Invalid $file or missing Linux amd64/arm64 provider" >&2
        exit 1
    }
)

provider_extract() {
    tar --warning=no-unknown-keyword -xOzf "$1" "linux/$2/provider" > "$3" &&
        test -s "$3" && chmod +x "$3"
}
