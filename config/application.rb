require "bundler/setup"
require "rails"
require "active_record/railtie"
require "active_job/railtie"
require "action_controller/railtie"
require "solid_queue"

class QueueDemo < Rails::Application
  config.root = File.expand_path("..", __dir__)
  config.load_defaults 8.1
  config.eager_load = false
  config.secret_key_base = "disposable-demo-secret-" * 4
  config.active_job.queue_adapter = :solid_queue
  config.logger = Logger.new($stdout)
  config.log_level = :warn
end

QueueDemo.initialize!

SolidQueue.on_start do |supervisor|
  raise "expected fork mode" unless supervisor.mode.fork?
  File.write(File.join(ENV.fetch("DEMO_TMP"), "supervisor"), Process.pid.to_s)
end

