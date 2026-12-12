# Reproduce the shutdown checks

Use macOS or Linux with Ruby 4.0.7, Python 3, Git and build tools for native gems. Run from the root of this consumer checkout. Install the locked dependencies once.

```sh
gem install bundler -v 4.0.23
bundle _4.0.23_ install
```

To repeat the released 8.1.0 case, download the platform-independent source gem and pass its published SHA-256. The runner installs it in a temporary gem home, verifies the cached archive, and checks the gem directory that Bundler selected. The original lockfile stays in place.

```sh
scratch=$(mktemp -d)
curl -fsSL https://rubygems.org/downloads/puma-8.1.0.gem -o "$scratch/puma.gem"
ruby replay/gem.rb "$scratch/puma.gem" 86337ed8a60eb3f246c287b7ffd7cbb81dee5a2408b745e2c33e77760b7c2ac7
```

The expected failure includes `SHUTDOWN_RESULT=master_and_plugin_still_running`. A successful release or fix prints `SHUTDOWN_RESULT=clean`. The test prints a digest of the installed bytes of all packaged files by name. Full source revisions, payload digests and all three release archive digests appear in the [macOS matrix](local.md).

To test the merged #4001 revision from its original producer, build with the upstream gemspec. The following commands check the payload before running the test. Substitute another revision and its corresponding expected payload digest to repeat the other source controls.

```sh
scratch=$(mktemp -d)
git clone -q https://github.com/puma/puma.git "$scratch/source"
git -C "$scratch/source" checkout --detach aef89221e4d729c3133c723844382331ba3bbbd9
(cd "$scratch/source" && gem build puma.gemspec --output "$scratch/candidate.gem")
test "$(ruby replay/payload.rb "$scratch/candidate.gem")" = e35cb7590677ca1561c333151758ccd57e5b2311bbca93f293272e1aebba377c
ruby replay/gem.rb "$scratch/candidate.gem" "$(ruby -rdigest -e 'puts Digest::SHA256.file(ARGV[0]).hexdigest' "$scratch/candidate.gem")"
```

The separate `Merged Puma fix control` workflow runs `sh replay/control.sh` with the same frozen consumer and Linux AMD64 Ruby image as the production comparison. Each test seeds a disposable database from Solid Queue's installed schema, verifies a real job, and cleans up its own process group before returning.

