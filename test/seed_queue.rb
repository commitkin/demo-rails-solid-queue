require_relative "../config/application"
schema = File.join(Gem.loaded_specs.fetch("solid_queue").full_gem_path,
  "lib/generators/solid_queue/install/templates/db/queue_schema.rb")
ActiveRecord::Schema.verbose = false
load schema
job = ProbeJob.perform_later
abort "enqueue failed" unless job&.successfully_enqueued?
File.write(File.join(ENV.fetch("DEMO_TMP"), "expected"), job.job_id)

