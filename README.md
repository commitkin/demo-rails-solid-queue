# Puma shutdown with Rails and Solid Queue

This disposable Rails 8.1.4.1 application checks whether two clustered Puma workers and the default Solid Queue 1.7.2 fork-mode plugin shut down together. It runs on Ruby 4.0.7 and uses a separate SQLite database, process group and Unix control socket for every attempt.

Run `bundle install` and `bundle exec rake test` on macOS or Linux with Ruby 4.0.7, Python 3 and `ps`. The job writes its Active Job ID and worker PID. The harness verifies the ID and the worker's supervisor before sending `pumactl stop`. Once Puma acknowledges the command, the master has ten seconds to exit successfully, fire its shutdown hook and leave no live member of its process group. The harness separately reports readiness, control and cleanup errors.

Solid Queue’s supervisor start hook records its PID in fork mode. The harness checks that the live job worker is its child, that the supervisor is Puma’s child and that all three share Puma’s process group. This works even when process emulation hides Ruby’s process title. A timeout counts as this regression only if the same chain remains live and the shutdown hook never fired.

The producer replays [Puma #4001](https://github.com/puma/puma/pull/4001). The [original report](https://github.com/puma/puma/issues/4133#issuecomment-6889299439) and [merged fix](https://github.com/puma/puma/pull/4135) describe the shutdown ordering. This focused fixture exercises the normal control-socket stop with a real job.

