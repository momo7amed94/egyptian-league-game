#!/usr/bin/env bash
# Local only. Requires Dart, Python 3, Firebase CLI and its supported JVM.
set -euo pipefail
repo="$(cd "$(dirname "$0")/../.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT
mkdir -p "$work/engine/bin" "$work/engine/lib" "$work/engine/test_vectors"
cp "$repo/firestore.resolver.staging.rules" "$work/firestore.rules"
cp "$repo/tool/resolver_acceptance/accept.py" "$work/accept.py"
cp "$repo/packages/engine/"{pubspec.yaml,pubspec.lock} "$work/engine/"
cp "$repo/packages/engine/bin/pending_round.dart" "$work/engine/bin/"
cp "$repo/packages/engine/lib/"*.dart "$work/engine/lib/"
cp "$repo/packages/engine/test_vectors/"*.json "$work/engine/test_vectors/"
cd "$work"
cat > firebase.json <<'JSON'
{"firestore":{"rules":"firestore.rules"},"emulators":{"auth":{"host":"127.0.0.1","port":19099},"firestore":{"host":"127.0.0.1","port":18080},"ui":{"enabled":false}}}
JSON
# Deliberately rewrite only the endpoints of a disposable resolver copy. No
# deployed runner can redirect authentication or use these synthetic accounts.
python3 - <<'PY'
from pathlib import Path
p = Path('engine/bin/pending_round.dart')
s = p.read_text()
for old, new in (
    ("Uri.https(\n        'identitytoolkit.googleapis.com',\n        '/v1/accounts:signInWithPassword',", "Uri.http(\n        '127.0.0.1:19099',\n        '/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword',"),
    ("Uri.https('firestore.googleapis.com', '/v1/$path')", "Uri.http('127.0.0.1:18080', '/v1/$path')"),
):
    assert s.count(old) == 1, 'Review the resolver endpoint before running'
    s = s.replace(old, new)
p.write_text(s)
PY
(cd engine && dart pub get --offline)
"${FIREBASE_CLI:-firebase}" emulators:exec --project demo-egypt-resolver --only auth,firestore 'python3 accept.py'
