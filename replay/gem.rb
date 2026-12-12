# Run from the consumer root with an original Puma .gem and its expected digest.
require "rubygems/package"
require "tmpdir"
require "digest"
require "json"
require "fileutils"

archive = File.expand_path(ARGV.fetch(0))
expected = ARGV.fetch(1)
raise "unexpected artifact" unless Digest::SHA256.file(archive).hexdigest == expected
spec = Gem::Package.new(archive).spec
raise "unexpected package" unless spec.name == "puma"

Dir.mktmpdir("puma-gem-") do |install|
  system("gem", "install", "--install-dir", install, "--local", "--no-document",
    "--ignore-dependencies", archive, exception: true)
  cached = File.join(install, "cache", spec.file_name)
  raise "installed archive mismatch" unless Digest::SHA256.file(cached).hexdigest == expected
  root = File.join(install, "gems", spec.full_name)
  File.write(File.join(root, "puma.gemspec"), spec.to_ruby)
  manifest = File.join(install, "Gemfile")
  File.write(manifest, <<~GEMS)
    eval_gemfile #{File.expand_path("Gemfile").dump}
    dependencies.reject! { |dep| dep.name == "puma" }
    gem "puma", path: #{root.dump}
  GEMS
  FileUtils.cp("Gemfile.lock", manifest + ".lock")
  env = { "BUNDLE_GEMFILE" => manifest }
  system(env, "bundle", "install", "--local", exception: true)
  verify = <<~'RUBY'
    require "digest"
    require "json"
    target = Gem.loaded_specs.fetch("puma")
    abort "Bundler selected wrong Puma" unless File.realpath(target.full_gem_path) == File.realpath(ARGV.fetch(0))
    deps = Bundler.load.specs.reject { |s| s.name == "puma" }.map(&:full_name).sort
    puts "NON_TARGET_SPECS #{Digest::SHA256.hexdigest(JSON.generate(deps))} #{deps.join(" ")}"
  RUBY
  system(env, "bundle", "exec", "ruby", "-e", verify, root, exception: true)
  puts "ARCHIVE #{spec.full_name} sha256=#{expected} installed=#{Digest::SHA256.file(cached).hexdigest}"
  $stdout.flush
  system(env, "bundle", "exec", "rake", "test")
  exit $?.exitstatus
end

