#!/usr/bin/env bash
# Acceptance test: rebuilds the lab, runs Ansible and checks the result.
set -uo pipefail
cd "$(dirname "$0")/.."
export MSYS_NO_PATHCONV=1
pass=0; fail=0

check() { # check "name" command...
  local name=$1; shift
  if "$@" >/dev/null 2>&1; then pass=$((pass+1)); echo "passed  $name"
  else fail=$((fail+1)); echo "FAILED  $name"; fi
}
ctl()  { docker compose exec -T control "$@"; }
node() { docker compose exec -T "$@"; }
has()  { grep -q -- "$2" <<<"$1"; }
play() { ctl ansible-playbook site.yml 2>&1; }

docker compose down -v >/dev/null 2>&1
docker compose up -d --build >/dev/null 2>&1 || { echo "FAILED: lab does not start"; exit 1; }
for h in web1 web2; do
  for _ in $(seq 30); do ctl ssh -o StrictHostKeyChecking=accept-new "ansible@$h" true >/dev/null 2>&1 && break; sleep 1; done
done

echo "== 1. Setup"
first=$(play); rc=$?
[ $rc -eq 0 ] || echo "$first"
check "playbook runs without errors" test $rc -eq 0

echo "== 2. Idempotence"
second=$(play)
for h in web1 web2; do
  check "$h: second run changes nothing" grep -Eq "^$h .*changed=0 +unreachable=0 +failed=0 " <<<"$second"
done

echo "== 3. Webserver"
for h in web1 web2; do
  page=$(ctl curl -s -i "http://$h/")
  check "$h: page answers with 200"            has "$page" "200 OK"
  check "$h: page shows the server name"        has "$page" "Server: $h<"
  check "$h: server header without version"  bash -c 'grep -qi "^Server: nginx" <<<"$0" && ! grep -qi "^Server: nginx/" <<<"$0"' "$page"
  check "$h: X-Content-Type-Options set"     has "$page" "X-Content-Type-Options: nosniff"
  check "$h: X-Frame-Options set"            has "$page" "X-Frame-Options: SAMEORIGIN"
done

echo "== 4. SSH"
for h in web1 web2; do
  check "$h: itadmin can log in with a key" ctl ssh -o BatchMode=yes "itadmin@$h" true
  root=$(ctl ssh -o BatchMode=yes "root@$h" true 2>&1)
  check "$h: root login refused"        has "$root" "Permission denied (publickey)"
  offered=$(ctl ssh -o PubkeyAuthentication=no -o BatchMode=yes "ansible@$h" true 2>&1)
  check "$h: no password login"        has "$offered" "Permission denied (publickey)"
done

echo "== 5. Self-repair after a manual change"
node web1 sh -c 'rm /var/www/html/index.html; service nginx stop' >/dev/null 2>&1
down=$(ctl curl -sS http://web1/ 2>&1)
check "web1: page is gone after the damage"  has "$down" "Connection refused\|Failed to connect\|Could not connect"
repair=$(play)
check "Ansible reports changes on web1"    grep -Eq "^web1 .*changed=[1-9]" <<<"$repair"
check "web2 stays unchanged"               grep -Eq "^web2 .*changed=0 +unreachable=0 +failed=0 " <<<"$repair"
check "web1: page is reachable again"     ctl curl -sf http://web1/

echo
echo "$pass of $((pass+fail)) checks passed"
[ $fail -eq 0 ]
