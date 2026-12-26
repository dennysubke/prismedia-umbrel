#!/usr/bin/env bash
set -euo pipefail
src=${1:?pass an empty output directory}
rev=b841cdcccba737cd757002adf88b3952847dc5ab
mkdir "$src"
git -C "$src" init -q
git -C "$src" fetch --quiet --depth=1 https://github.com/pauljoda/Prismedia.git "$rev"
git -C "$src" checkout --quiet --detach FETCH_HEAD
test "$(git -C "$src" rev-parse HEAD)" = "$rev"
cmp LICENSE "$src/LICENSE"
cp README.md "$src/UMBREL-NOTICE.md"
# Run the bundled database, API and worker without root, chown, gosu or capabilities.
python3 - "$src/infra/docker/entrypoint.sh" <<'PY'
from pathlib import Path
import sys
p=Path(sys.argv[1]); s=p.read_text()
assert s.count('gosu postgres ')==5 and s.count('chown -R postgres:postgres')==1
s=s.replace('gosu postgres ', '').replace('chown -R postgres:postgres "$PGDATA" /run/postgresql','test "$(id -u)" = 1000 && test -w "$PGDATA" || exit 1')
p.write_text(s)
PY
sh -n "$src/infra/docker/entrypoint.sh"
