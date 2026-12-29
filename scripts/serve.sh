#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

if command -v hugo >/dev/null 2>&1; then
    hugo_bin=$(command -v hugo)
elif [ -x /tmp/blog-hugo/hugo ]; then
    hugo_bin=/tmp/blog-hugo/hugo
else
    echo 'Hugo is missing. Install it with: brew install hugo' >&2
    exit 1
fi

exec "$hugo_bin" server --bind 127.0.0.1 --port 1313 --renderToMemory --disableFastRender "$@"
