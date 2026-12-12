require "digest"
require "json"

# Digest every packaged file by its relative name and bytes, independent of tar timestamps.
def payload_digest(files, directory)
  Digest::SHA256.hexdigest(JSON.generate(files.sort.map { |file|
    [file, Digest::SHA256.file(File.join(directory, file)).hexdigest]
  }))
end

if $PROGRAM_NAME == __FILE__
  require "rubygems/package"
  require "tmpdir"
  package = Gem::Package.new(ARGV.fetch(0))
  Dir.mktmpdir do |dir|
    package.extract_files(dir)
    puts payload_digest(package.spec.files, dir)
  end
end

