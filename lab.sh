#!/usr/bin/env bash
# ./lab.sh up | run | test | down
set -euo pipefail
cd "$(dirname "$0")"
export MSYS_NO_PATHCONV=1
case "${1:-}" in
  up)   docker compose up -d --build ;;
  run)  docker compose exec -T control ansible-playbook site.yml ;;
  test) mkdir -p evidence; bash tests/acceptance-test.sh | tee evidence/acceptance-test.txt ;;
  down) docker compose down -v ;;
  *)    echo "Usage: ./lab.sh up|run|test|down"; exit 1 ;;
esac
