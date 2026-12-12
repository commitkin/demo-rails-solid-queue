require "minitest/autorun"
require "digest"
require "open3"

require_relative "../replay/payload"

class ShutdownTest < Minitest::Test
  def test_cluster_and_queue_stop_cleanly
    puma = Gem.loaded_specs.fetch("puma")
    puts "RUNTIME #{RUBY_DESCRIPTION} Puma=#{puma.version} Rails=#{Gem.loaded_specs.fetch("rails").version} SolidQueue=#{Gem.loaded_specs.fetch("solid_queue").version} sqlite3=#{Gem.loaded_specs.fetch("sqlite3").version}"
    puts "PUMA_PATH #{puma.full_gem_path}"
    puts "PUMA_PAYLOAD files=#{puma.files.size} sha256=#{payload_digest(puma.files, puma.full_gem_path)}"
    %w[lib/puma/launcher.rb lib/puma/cluster.rb].each do |file|
      puts "SOURCE #{file} #{Digest::SHA256.file(File.join(puma.full_gem_path, file)).hexdigest}"
    end
    output, status = Open3.capture2e("python3", "test/lifecycle.py")
    puts output
    unless status.success? && output.match?(/^SHUTDOWN_RESULT=(clean|master_and_plugin_still_running)$/)
      warn "Fixture setup, control or cleanup failed. See lifecycle output."
      $stdout.flush
      exit! 2
    end
    assert_equal "clean", output.lines.last.chomp.delete_prefix("SHUTDOWN_RESULT="),
      "Puma master and Solid Queue still running 10 seconds after acknowledged stop"
  end
end

