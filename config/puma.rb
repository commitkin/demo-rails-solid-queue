dir = ENV.fetch("DEMO_TMP")
workers 2
threads 1, 1
bind "tcp://127.0.0.1:0"
state_path File.join(dir, "puma.state")
activate_control_app "unix://#{dir}/control.sock", { auth_token: "disposable" }
plugin :solid_queue
after_stopped { File.write(File.join(dir, "stopped"), Process.pid.to_s) }

