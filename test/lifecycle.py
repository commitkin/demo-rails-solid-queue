"""Exercise the installed bundle. Only a confirmed shutdown result reaches Minitest."""
import os
from pathlib import Path
import signal
import subprocess
import tempfile
import time

CLOCK = time.monotonic
STOP_SECONDS = 10


def processes(group):
    output = subprocess.check_output(["ps", "-axo", "pid=,ppid=,pgid=,stat=,command="], text=True)
    rows = {}
    for line in output.splitlines():
        pid, parent, pgid, state, cmd = line.split(None, 4)
        if int(pgid) == group and not state.startswith("Z"):
            rows[int(pid)] = (int(parent), cmd)
    return rows


def signal_group(group, sig):
    try:
        os.killpg(group, sig)
    except ProcessLookupError:
        pass


def attempt(tmp):
    env = dict(os.environ, DEMO_TMP=str(tmp), RAILS_ENV="test", RACK_ENV="test")
    subprocess.run(["bundle", "exec", "ruby", "test/seed_queue.rb"], env=env, check=True, timeout=90)
    log = tmp / "puma.log"
    with log.open("w") as stream:
        master = subprocess.Popen(["bundle", "exec", "puma", "-C", "config/puma.rb"],
                                  env=env, stdout=stream, stderr=subprocess.STDOUT, start_new_session=True)
    try:
        boot_until = CLOCK() + 75
        while CLOCK() < boot_until:
            if master.poll() is not None:
                raise RuntimeError("Puma exited during boot")
            marker = tmp / "performed"
            if marker.exists() and "Worker 1 " in log.read_text() and "Worker 0 " in log.read_text():
                record = marker.read_text().split()
                if len(record) == 2 and record[0] == (tmp / "expected").read_text():
                    break
            time.sleep(0.05)
        else:
            raise RuntimeError("boot/job readiness timed out before stop")
        before = processes(master.pid)
        worker = int(record[1])
        supervisor = int((tmp / "supervisor").read_text())
        if (master.pid not in before or supervisor not in before or worker not in before
                or before[worker][0] != supervisor or before[supervisor][0] != master.pid):
            raise RuntimeError("job process is outside the forked Solid Queue supervisor")
        print(f"JOB id={record[0]} master={master.pid} supervisor={supervisor} job_worker={worker}", flush=True)
        control = subprocess.run(["bundle", "exec", "pumactl", "-S", str(tmp / "puma.state"), "stop"],
                                 env=env, text=True, capture_output=True, timeout=15)
        print(control.stdout, control.stderr, flush=True)
        if control.returncode or "Command stop sent success" not in control.stdout:
            raise RuntimeError("pumactl did not acknowledge stop")
        start = CLOCK()
        while True:
            status = master.poll()
            remaining = processes(master.pid)
            elapsed = CLOCK() - start
            if (status is not None and not remaining) or elapsed >= STOP_SECONDS:
                break
            time.sleep(0.05)
        hook = tmp / "stopped"
        hook_ran = hook.exists() and hook.read_text() == str(master.pid)
        print(f"STOP elapsed={elapsed:.3f}s exit={status} after_stopped={hook_ran} remaining={remaining}", flush=True)
        if status == 0 and hook_ran and not remaining and elapsed < STOP_SECONDS:
            return "clean"
        if (status is None and master.pid in remaining and supervisor in remaining and worker in remaining
                and remaining[worker][0] == supervisor and remaining[supervisor][0] == master.pid
                and not hook.exists()):
            return "master_and_plugin_still_running"
        raise RuntimeError("unexpected shutdown outcome, see STOP evidence")
    finally:
        if processes(master.pid):
            signal_group(master.pid, signal.SIGTERM)
            until = CLOCK() + 3
            while CLOCK() < until and processes(master.pid):
                master.poll()
                time.sleep(0.05)
            if processes(master.pid):
                signal_group(master.pid, signal.SIGKILL)
        master.wait(timeout=5)
        until = CLOCK() + 5
        while processes(master.pid):
            if CLOCK() >= until:
                raise RuntimeError("fixture process group survived cleanup")
            time.sleep(0.05)
        print(log.read_text(), flush=True)


with tempfile.TemporaryDirectory(prefix="sq-", dir="/tmp") as directory:
    outcome = attempt(Path(directory))
print("SHUTDOWN_RESULT=" + outcome)

