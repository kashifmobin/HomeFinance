#!/usr/bin/env bash
# Regenerates the Dart API client (packages/home_ledger_api) from shared/openapi.yaml.
# Never edit the generated package by hand: change the contract, then run this from mobile/:
#   bash tool/gen_api.sh
# Needs Node (npx) and Java 11+. The generator version is pinned in tool/openapitools.json.
# Kept by hand in the package (see its .openapi-generator-ignore): pubspec.yaml and
# analysis_options.yaml.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=packages/home_ledger_api

# Remove the previous output (except the hand-kept files) so deleted schemas don't linger.
find "$OUT" -mindepth 1 -maxdepth 1 \
  ! -name '.openapi-generator-ignore' ! -name 'analysis_options.yaml' ! -name 'pubspec.yaml' \
  -exec rm -rf {} +

# No spaces inside argument values: on Windows npx re-splits them.
(cd tool && npx -y @openapitools/openapi-generator-cli@2.42.2 generate \
  -i ../../shared/openapi.yaml \
  -g dart-dio \
  -o "../$OUT" \
  --type-mappings=date=String \
  --additional-properties=pubName=home_ledger_api,serializationLibrary=json_serializable,nullableFields=true \
  >/dev/null)

cd "$OUT"
dart pub get >/dev/null
# build_runner exits 0 even when a generator fails, so check its log for error lines.
log=$(dart run build_runner build 2>&1) || { echo "$log"; exit 1; }
if grep -qE '^E ' <<<"$log"; then
  echo "$log"
  echo "build_runner reported errors (see above)" >&2
  exit 1
fi
dart format . >/dev/null
echo "Generated $OUT from shared/openapi.yaml"
