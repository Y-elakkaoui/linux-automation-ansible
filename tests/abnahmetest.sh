#!/usr/bin/env bash
# Abnahmetest: baut das Lab neu auf, führt Ansible aus und prüft das Ergebnis.
set -uo pipefail
cd "$(dirname "$0")/.."
export MSYS_NO_PATHCONV=1
pass=0; fail=0

check() { # check "Name" Befehl...
  local name=$1; shift
  if "$@" >/dev/null 2>&1; then pass=$((pass+1)); echo "bestanden  $name"
  else fail=$((fail+1)); echo "FEHLER     $name"; fi
}
ctl()  { docker compose exec -T control "$@"; }
node() { docker compose exec -T "$@"; }
has()  { grep -q -- "$2" <<<"$1"; }
play() { ctl ansible-playbook site.yml 2>&1; }

docker compose down -v >/dev/null 2>&1
docker compose up -d --build >/dev/null 2>&1 || { echo "FEHLER: Lab startet nicht"; exit 1; }
for h in web1 web2; do
  for _ in $(seq 30); do ctl ssh -o StrictHostKeyChecking=accept-new "ansible@$h" true >/dev/null 2>&1 && break; sleep 1; done
done

echo "== 1. Einrichtung"
first=$(play); rc=$?
[ $rc -eq 0 ] || echo "$first"
check "Playbook läuft ohne Fehler" test $rc -eq 0

echo "== 2. Idempotenz"
second=$(play)
for h in web1 web2; do
  check "$h: zweiter Lauf ändert nichts" grep -Eq "^$h .*changed=0 +unreachable=0 +failed=0 " <<<"$second"
done

echo "== 3. Webserver"
for h in web1 web2; do
  page=$(ctl curl -s -i "http://$h/")
  check "$h: Seite antwortet mit 200"            has "$page" "200 OK"
  check "$h: Seite nennt den Servernamen"        has "$page" "Server: $h<"
  check "$h: Server-Header ohne Versionsnummer"  bash -c 'grep -qi "^Server: nginx" <<<"$0" && ! grep -qi "^Server: nginx/" <<<"$0"' "$page"
  check "$h: X-Content-Type-Options gesetzt"     has "$page" "X-Content-Type-Options: nosniff"
  check "$h: X-Frame-Options gesetzt"            has "$page" "X-Frame-Options: SAMEORIGIN"
done

echo "== 4. SSH"
for h in web1 web2; do
  check "$h: Anmeldung als itadmin mit Schlüssel" ctl ssh -o BatchMode=yes "itadmin@$h" true
  root=$(ctl ssh -o BatchMode=yes "root@$h" true 2>&1)
  check "$h: Anmeldung als root abgelehnt"        has "$root" "Permission denied (publickey)"
  offered=$(ctl ssh -o PubkeyAuthentication=no -o BatchMode=yes "ansible@$h" true 2>&1)
  check "$h: keine Anmeldung mit Passwort"        has "$offered" "Permission denied (publickey)"
done

echo "== 5. Selbstheilung nach Änderung von Hand"
node web1 sh -c 'rm /var/www/html/index.html; service nginx stop' >/dev/null 2>&1
down=$(ctl curl -sS http://web1/ 2>&1)
check "web1: Seite ist nach der Störung weg"  has "$down" "Connection refused\|Failed to connect\|Could not connect"
repair=$(play)
check "Ansible meldet Änderungen auf web1"    grep -Eq "^web1 .*changed=[1-9]" <<<"$repair"
check "web2 bleibt unverändert"               grep -Eq "^web2 .*changed=0 +unreachable=0 +failed=0 " <<<"$repair"
check "web1: Seite ist wieder erreichbar"     ctl curl -sf http://web1/

echo
echo "$pass von $((pass+fail)) Prüfungen bestanden"
[ $fail -eq 0 ]
