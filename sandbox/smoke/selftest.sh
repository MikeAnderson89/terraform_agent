#!/bin/sh
# Runs inside the sandbox. Usage: sh /repo/selftest.sh <gcp|azure|unmirrored>
set -u
fail=0
check() {
  name=$1; expect=$2; shift 2
  if "$@" >/tmp/step.log 2>&1; then rc=0; else rc=$?; fi
  if { [ "$expect" = ok ] && [ "$rc" -eq 0 ]; } || { [ "$expect" = fail ] && [ "$rc" -ne 0 ]; }; then
    echo "PASS  $name (exit $rc)"
  else
    echo "FAIL  $name (exit $rc, expected $expect)"; tail -n 15 /tmp/step.log; fail=1
  fi
}
cd /work/out
case "$1" in
  unmirrored)
    check "init refuses an unmirrored provider" fail terraform init -backend=false -input=false
    check "no network"                          fail python3 -c 'import socket; socket.create_connection(("1.1.1.1", 443), 3)'
    check "repo mount is read-only"             fail touch /repo/.probe
    check "root filesystem is read-only"        fail touch /home/agent/.probe
    check "runs as non-root"                    ok   sh -c '[ "$(id -u)" -ne 0 ]'
    ;;
  *)
    check "terraform init -backend=false" ok terraform init -backend=false -input=false
    check "terraform validate"            ok terraform validate -no-color
    check "checkov runs offline"          ok sh -c 'checkov -d /work/out --framework terraform --skip-download -o json >/tmp/ck.json 2>/tmp/ck.err; python3 -c "import json; d=json.load(open(\"/tmp/ck.json\")); d=d[0] if isinstance(d, list) else d; s=d.get(\"summary\", d); assert \"passed\" in s, s; print(s)"'
    cat /tmp/step.log
    ;;
esac
exit $fail
