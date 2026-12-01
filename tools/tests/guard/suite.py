"""Reproducible guard regression cases; all generated fixtures stay under output."""
import datetime
import hashlib
import json
import os
from pathlib import Path
import signal
import subprocess as sp
import sys
import time

REPO, OUT, ADDON = Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3]
RESULTS = []


def record(name, actual, expected, extra=None):
    ok = actual == expected
    row = dict(case=name, actual=actual, expected=expected, passed=ok,
               utc=datetime.datetime.now(datetime.timezone.utc).isoformat(), extra=extra)
    RESULTS.append(row)
    with (OUT / 'results.jsonl').open('a') as f:
        f.write(json.dumps(row, ensure_ascii=False) + '\n')
    print(f"{'PASS' if ok else 'FAIL'} {name}: exit={actual} expected={expected}", flush=True)


def environment(name, **kw):
    env = os.environ.copy()
    env.update(TOME_GUARD_ROOT=str(OUT / name))
    env.update({k: str(v) for k, v in kw.items()})
    return env


def fixture(folder, name, text):
    p = OUT / folder / name
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text('#!/bin/bash\n' + text)
    p.chmod(0o755)
    return p


def run(name, args, expected, env=None):
    with (OUT / (name + '.log')).open('w') as log:
        p = sp.run(['bash', str(REPO / 'tools/guarded.sh'), *args], cwd=REPO,
                   env=env or environment(name), stdout=log, stderr=sp.STDOUT, timeout=1250)
    record(name, p.returncode, expected)
    return p.returncode


def wait_for(predicate, seconds=60):
    end = time.monotonic() + seconds
    while time.monotonic() < end:
        if predicate():
            return
        time.sleep(.05)
    raise TimeoutError('test condition did not become true')


def manifest():
    paths = list((REPO / 'tools/tests/guard').glob('*'))
    paths += [REPO / p for p in ['tools/guarded.sh', 'tools/lib/guard-supervisor.sh',
              'tools/lib/guard-worker.sh', 'wf/aos/tools/tome_guard/tool.py',
              'wf/aos/tools/tome_guard/_metainfo.json',
              'wf/aos/tools/tome_guard/_tooldef.json', 'wf/aos/tools/tome_guard/_entry.json',
              'tools/lib/deps.sh', 'tools/lib/playtest/screen.sh']]
    rows = [dict(path=str(p.relative_to(REPO)), sha256=hashlib.sha256(p.read_bytes()).hexdigest(),
                 mtime_ns=p.stat().st_mtime_ns) for p in paths if p.is_file()]
    (OUT / 'manifest.json').write_text(json.dumps(rows, indent=2))


manifest()
# Fixture cases never acquire the machine lock: lint scopes or the worker alone.
reject = fixture('reject-bin', 'systemd-run', 'echo fixture-scope-rejected; exit 42\n')
path = str(reject.parent) + ':' + os.environ['PATH']
run('scope-failure', ['lint', ADDON], 42, environment('scope-failure', PATH=path))
# Parser/root failures must happen before creating jobs or invoking a scope.
run('help-first', ['--help'], 0)
run('help-late', ['verify', ADDON, '--help'], 64)
run('bad-time', ['lint', ADDON], 64, environment('bad-time', TOME_GUARD_SECONDS='bad'))
record('bad-time-message', int('時間必須' in (OUT/'bad-time.log').read_text()), 1)
run('root-dotdot', ['lint', ADDON], 64, environment('unused', TOME_GUARD_ROOT='/tmp/../home'))
(OUT/'outside-link').symlink_to('/home', target_is_directory=True)
run('root-symlink', ['lint', ADDON], 64, environment('unused', TOME_GUARD_ROOT=OUT/'outside-link'/'guard'))
# Delay only supervisor startup before it can publish its PID, not the client.
fixture('delay-bin', 'bash', '[[ "$1" != */guard-supervisor.sh ]] || sleep 2\nexec /usr/bin/bash "$@"\n')
fixture('delay-bin', 'systemd-run', 'exit 42\n')
delay_path = str(OUT/'delay-bin')+':'+os.environ['PATH']
run('slow-publication', ['lint', ADDON], 42, environment('slow-publication', PATH=delay_path))
with (OUT/'publication-cancel.log').open('w') as log:
    p = sp.Popen(['/usr/bin/bash', str(REPO/'tools/guarded.sh'), 'lint', ADDON], cwd=REPO,
                 env=environment('publication-cancel', PATH=delay_path), stdout=log, stderr=sp.STDOUT)
    wait_for(lambda: any((OUT/'publication-cancel').glob('job.*/unit')))
    time.sleep(.2)
    p.send_signal(signal.SIGHUP)
    record('publication-cancel', p.wait(timeout=30), 129)
    delayed_job = next((OUT/'publication-cancel').glob('job.*'))
    record('publication-cancel-result', int((delayed_job/'result').read_text()), 143)
slow = fixture('fixtures', 'slow-lua', 'sleep 60\n')
fail = fixture('fixtures', 'fail-lua', 'exit 1\n')
run('ordinary-failure', ['lint', ADDON], 1, environment('ordinary-failure', LUA_BIN=fail))
run('timeout', ['lint', ADDON], 124, environment('timeout', LUA_BIN=slow, TOME_GUARD_SECONDS=2))
net = fixture('fixtures', 'network-lua', 'mkdir -p "$TMPDIR/.hidden"; echo profiles.te4.org > "$TMPDIR/.hidden/run.log"\n')
run('hidden-network', ['lint', ADDON], 76, environment('hidden-network', LUA_BIN=net))
bad_rg = fixture('rg-error-bin', 'rg', 'echo fixture-rg-error >&2; exit 2\n')
run('cleanup-rg-error', ['lint', ADDON], 74,
    environment('cleanup-rg-error', PATH=str(bad_rg.parent)+':'+os.environ['PATH']))
for name, sig, code in [('term', signal.SIGTERM, 143), ('int', signal.SIGINT, 130), ('hup', signal.SIGHUP, 129)]:
    with (OUT / (name + '.log')).open('w') as log:
        p = sp.Popen(['bash', str(REPO / 'tools/guarded.sh'), 'lint', ADDON], cwd=REPO,
                     env=environment(name, LUA_BIN=slow), stdout=log, stderr=sp.STDOUT,
                     start_new_session=True, restore_signals=True,
                     preexec_fn=lambda: signal.signal(signal.SIGINT, signal.SIG_DFL))
        wait_for(lambda: any((OUT / name).glob('job.*/worker.log')))
        time.sleep(.3)
        p.send_signal(sig)
        record(name, p.wait(timeout=40), code)
# Simulate kill refusal followed by a stopped scope. No actual scope is controlled.
count = OUT / 'cleanup-count'
fixture('cleanup-bin', 'systemd-run', 'exit 0\n')
ctl = fixture('cleanup-bin', 'systemctl', f'''case " $* " in
 *" is-active "*) n=0; [[ ! -f '{count}' ]] || read -r n < '{count}'; echo $((n+1)) > '{count}'; (( n < 2 )) && exit 0; exit 3;;
 *" kill "*) exit 1;;
esac
exit 0
''')
run('cleanup-failure', ['lint', ADDON], 70, environment('cleanup-failure', PATH=str(ctl.parent)+':'+os.environ['PATH']))
# Dead supervisor and inactive scope: recover the old session, then reject new scope.
stale = OUT / 'stale'
old = stale / 'job.old'
old.mkdir(parents=True)
(stale / 'session').write_text(str(old))
(old / 'supervisor').write_text('99999999 0\n')
(old / 'unit').write_text('fixture-nonexistent.scope\n')
(old / 'ready').touch()
run('stale-probe', ['playtest', 'probe', 'state'], 69, environment('stale'))
# Mock flock here: no lock is acquired, but supervisor still opens the shared lock file.
fixture('stale-bin', 'flock', 'exit 0\n')
fixture('stale-bin', 'systemctl', 'exit 3\n')
fixture('stale-bin', 'systemd-run', 'exit 42\n')
run('stale-recover', ['playtest', 'start', ADDON], 42,
    environment('stale', PATH=str(OUT/'stale-bin')+':'+os.environ['PATH']))
record('stale-preserved', int((old/'result').read_text()), 69)
# Real broker with a fake playtest subordinate, inside a light scope, no game/lock.
fake = OUT / 'broker-root'
(fake/'tools').mkdir(parents=True)
(fake/'tools/playtest.sh').write_text('''#!/bin/bash
if [[ "$1" == start ]]; then mkdir -p "$TOME_PLAYTEST_STATE"; touch "$TOME_PLAYTEST_STATE/run.log"; fi
if [[ "$1" == do ]]; then touch "$TOME_PLAYTEST_STATE/EXECUTED"; fi
exit 0
''')
job = OUT/'broker-job'
job.mkdir()
(job/'args').write_bytes(b'start\0fixture\0')
with (OUT/'broker.log').open('w') as log:
    broker = sp.Popen(['systemd-run', '--user', '--scope', '--collect', '-p', 'MemoryMax=2G',
                      '-p', 'CPUQuota=100%', '-p', 'TasksMax=64', '--', 'bash',
                      str(REPO/'tools/lib/guard-worker.sh'), str(fake), str(job), 'playtest'],
                     stdout=log, stderr=sp.STDOUT)
    wait_for(lambda: (job/'ready').exists())
    req = job/'request.stale'
    req.mkdir()
    (req/'client').write_text('99999999')
    (req/'args').write_bytes(b'do\0dead\0key\0Return\0')
    (req/'pending').touch()
    wait_for(lambda: (req/'result').exists())
    record('dead-client', int((req/'result').read_text()), 69)
    record('dead-client-not-executed', int((job/'playtest/EXECUTED').exists()), 0)
    with (job/'playtest/run.log').open('a') as f:
        f.write('fixture profiles.te4.org\n')
    record('broker-network', broker.wait(timeout=30), 76)
# Broker scan errors fail closed, using the same real worker and fake subordinate.
job_error = OUT/'broker-error-job'
job_error.mkdir()
(job_error/'args').write_bytes(b'start\0fixture\0')
with (OUT/'broker-error.log').open('w') as log:
    p = sp.run(['systemd-run', '--user', '--scope', '--collect', '-p', 'MemoryMax=2G',
                '-p', 'CPUQuota=100%', '-p', 'TasksMax=64', '--', 'bash',
                str(REPO/'tools/lib/guard-worker.sh'), str(fake), str(job_error), 'playtest'],
               env=environment('broker-error', PATH=str(bad_rg.parent)+':'+os.environ['PATH']),
               stdout=log, stderr=sp.STDOUT, timeout=30)
    record('broker-rg-error', p.returncode, 74)
# --help is forwarded to the subordinate, not a top-level help shortcut.
(OUT/'help-session').mkdir()
job_help = OUT/'help-session/job.help'
job_help.mkdir()
(job_help/'ready').touch()
(OUT/'help-session/session').write_text(str(job_help))
pid = os.getpid()
token = Path(f'/proc/{pid}/stat').read_text().split()[21]
(job_help/'supervisor').write_text(f'{pid} {token}\n')
with (OUT/'do-help-literal.log').open('w') as log:
    p = sp.Popen(['bash', str(REPO/'tools/guarded.sh'), 'playtest', 'do', 'literal', 'type', '--help'],
                 env=environment('help-session'), stdout=log, stderr=sp.STDOUT)
    wait_for(lambda: any(job_help.glob('request.*/pending')))
    request = next(job_help.glob('request.*'))
    record('do-help-args', int(b'type\0--help\0' in (request/'args').read_bytes()), 1)
    (request/'output').write_text('fixture command executed\n')
    (request/'result').write_text('0\n')
    record('do-help-literal', p.wait(timeout=30), 0)
# A failed output sink must not replace the HUP cancellation status.
with open('/dev/full', 'w') as log:
    p = sp.Popen(['/usr/bin/bash', str(REPO/'tools/guarded.sh'), 'lint', ADDON], cwd=REPO,
                 env=environment('hup-output-error', PATH=delay_path), stdout=log, stderr=sp.STDOUT)
    wait_for(lambda: any((OUT/'hup-output-error').glob('job.*/unit')))
    time.sleep(.2)
    p.send_signal(signal.SIGHUP)
    record('hup-output-error', p.wait(timeout=30), 129)
if len(sys.argv) > 4 and sys.argv[4] == '--fixtures-only':
    (OUT/'summary.json').write_text(json.dumps(RESULTS, ensure_ascii=False, indent=2))
    sys.exit(int(any(not r['passed'] for r in RESULTS)))
# Real game rows: guarded.sh acquires the shared lock and enforces game scope limits.
run('lint', ['lint', ADDON], 0)
run('verify', ['verify', ADDON], 0)
# Inject only after selfchecks, not before the engine truncates its logfile.
with (OUT/'verify-network.log').open('w') as log:
    p = sp.Popen(['bash', str(REPO/'tools/guarded.sh'), 'verify', ADDON], cwd=REPO,
                 env=environment('verify-network'), stdout=log, stderr=sp.STDOUT)
    while p.poll() is None:
        for f in (OUT/'verify-network').glob('job.*/**/run.log'):
            if 'selfcheck' in f.read_text(errors='replace'):
                with f.open('a') as stream:
                    stream.write('\nfixture profiles.te4.org\n')
        time.sleep(.01)
    record('verify-network', p.returncode, 76)
run('playtest-start', ['playtest', 'start', ADDON, '--cheat', '--birth', 'default'], 0,
    environment('playtest', TOME_GUARD_SECONDS=180))
run('probe', ['playtest', 'probe', 'state'], 0, environment('playtest'))
run('lock-busy', ['verify', ADDON], 75, environment('lock-busy', TOME_GUARD_WAIT=0))
with (OUT/'startup-cancel.log').open('w') as log:
    p = sp.Popen(['bash', str(REPO/'tools/guarded.sh'), 'verify', ADDON], cwd=REPO,
                 env=environment('startup-cancel'), stdout=log, stderr=sp.STDOUT)
    wait_for(lambda: any((OUT/'startup-cancel').glob('job.*/supervisor')))
    p.terminate()
    record('startup-cancel', p.wait(timeout=30), 143)
# No stop: let the same real session reach its deadline.
job = Path((OUT/'playtest/session').read_text().strip())
wait_for(lambda: (job/'result').exists(), 220)
record('no-stop', int((job/'result').read_text()), 124)
unit = (job/'unit').read_text().strip()
active = sp.run(['systemctl', '--user', 'is-active', '--quiet', unit]).returncode
record('scope-inactive', int(active != 0), 1)
(OUT/'summary.json').write_text(json.dumps(RESULTS, ensure_ascii=False, indent=2))
sys.exit(int(any(not r['passed'] for r in RESULTS)))
