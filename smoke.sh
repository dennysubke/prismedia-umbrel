#!/usr/bin/env bash
set -euo pipefail
image=${1:?image required}
arch=${2:?architecture required}
[[ $(docker image inspect -f '{{.Os}}/{{.Architecture}}' "$image") == "linux/$arch" ]]
tmp=$(mktemp -d)
trap 'if [[ -s $tmp/cid ]]; then docker rm -fv "$(<"$tmp/cid")" >/dev/null 2>&1 || :; fi; sudo rm -rf -- "${tmp:?}"' EXIT
trap 'echo "Smoke test failed at line $LINENO" >&2' ERR
mkdir "$tmp/data" "$tmp/media"
sudo chown 1000:1000 "$tmp/data"
docker run -d --cidfile "$tmp/cid" --name prism-test --cap-drop ALL --security-opt no-new-privileges -p 127.0.0.1:18008:8008 -v "$tmp/data:/data" -v "$tmp/media:/media:ro" "$image"
for phase in fresh restart; do
  if [[ $phase == restart ]]; then docker restart -t 45 prism-test; fi
  if ! curl -fsS --retry 45 --retry-all-errors --retry-delay 2 --max-time 5 http://127.0.0.1:18008/api/health -o "$tmp/check"; then
    docker logs --tail 100 prism-test 2>&1 | grep -Ei 'error|failed|fatal|exception|denied|not found' | cut -c1-150 || :
    exit 1
  fi
  python3 -c 'import sys,json; h=json.load(open(sys.argv[1])); assert h["version"]=="4.0.0" and h["status"]=="ok"' "$tmp/check"
  # Prismedia's SPA fallback requires an explicit HTML request, like a browser navigation.
  curl -fsS -H 'Accept: text/html' http://127.0.0.1:18008/ -o "$tmp/page"
  grep -qi 'content="Prismedia"' "$tmp/page"
  docker exec prism-test sh -ec 'test "$(id -u)" = 1000 && test -s /data/.prismedia-secret && test -s /data/postgres/PG_VERSION && pg_isready -h 127.0.0.1 -U postgres -d prismedia && ffmpeg -version >/dev/null && audiowaveform --version'
  if [[ $phase == fresh ]]; then docker exec prism-test psql -U postgres -d prismedia -v ON_ERROR_STOP=1 -c 'CREATE TABLE smoke_sentinel (id integer); INSERT INTO smoke_sentinel VALUES(73);'; else
    test "$(docker exec prism-test psql -U postgres -d prismedia -Atc 'SELECT id FROM smoke_sentinel')" = 73
  fi
  echo "$arch: $phase passed"
done
