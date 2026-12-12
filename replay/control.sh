#!/bin/sh
set -eu
# Run from the consumer root. The source SHA is #4135 as merged into upstream main.
ref=f1b226c1e497c5a6b949eb73e2c365449c2ef6c9
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
git -C "$dir" init -q
git -C "$dir" fetch -q --depth 1 https://github.com/puma/puma.git "$ref"
git -C "$dir" checkout -q --detach FETCH_HEAD
test "$(git -C "$dir" rev-parse HEAD)" = "$ref"
(cd "$dir" && gem build puma.gemspec --output "$dir/fix.gem")
printf 'Puma #4135 merged source %s\n' "$ref"
ruby replay/gem.rb "$dir/fix.gem" "$(sha256sum "$dir/fix.gem" | cut -d' ' -f1)"

