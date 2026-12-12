class ProbeJob < ActiveJob::Base
  def perform
    File.write(File.join(ENV.fetch("DEMO_TMP"), "performed"), "#{job_id} #{Process.pid}")
  end
end

