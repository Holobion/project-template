#!/usr/bin/env bash
#
# Tests init.sh on copies of the working tree. Needs Git, Perl, jq and Helm.

set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
WORKSPACE=$(mktemp -d)
readonly ROOT WORKSPACE
trap 'rm -rf "$WORKSPACE"' EXIT

failures=0

check() {
  local description=$1
  shift
  if "$@" >"$WORKSPACE/output" 2>&1; then
    echo "ok   - $description"
  else
    echo "FAIL - $description"
    sed 's/^/       /' "$WORKSPACE/output"
    failures=$((failures + 1))
  fi
}

copy_template() {
  local destination=$1
  mkdir -p "$destination"
  (cd "$ROOT" && git ls-files -z --cached --others --exclude-standard | tar --null --files-from=- -cf -) |
    tar -xf - -C "$destination"
}

has_no_placeholder() { ! grep -rnEi 'my.project|is_template' "$1"; }
has_no_template_file() { [[ ! -e $1/template && ! -e $1/.github/workflows/template.yml ]]; }
file_contains() { grep -qF -- "$2" "$1"; }
has_release_type() { [[ $(jq -r '.packages["."]["release-type"]' "$1/release-please-config.json") == "$2" ]]; }

skips_the_release_pull_request() {
  local workflow missing=0
  for workflow in "$1"/.github/workflows/*.yml; do
    if file_contains "$workflow" "pull_request:" &&
      ! file_contains "$workflow" "!startsWith(github.head_ref, 'release-please--')"; then
      echo "${workflow##*/}: runs on the Release PR"
      missing=1
    fi
  done
  return "$missing"
}

has_valid_links() {
  local document target broken=0
  while IFS= read -r document; do
    while IFS= read -r target; do
      if [[ ! -e $(dirname "$document")/$target ]]; then
        echo "${document#"$1"/}: broken link to $target"
        broken=1
      fi
    done < <(grep -oE '\]\([^)#]+' "$document" | sed 's/^](//' | grep -vE '^[a-z]+:')
  done < <(find "$1" -name '*.md' -not -path '*/charts/*' -not -path '*/template/*')
  return "$broken"
}

has_valid_chart() {
  helm dependency build "$1/helm" &&
    helm lint "$1/helm" --strict &&
    helm template "$2" "$1/helm" >"$WORKSPACE/manifests" &&
    file_contains "$WORKSPACE/manifests" "image: \"ghcr.io/holobion/$2:0.0.0\""
}

test_valid_project() {
  local name=$1 release_type=$2 slug=$3
  local project=$WORKSPACE/$name
  copy_template "$project"

  echo "# $name ($release_type)"
  check "initialisation succeeds" "$project/template/init.sh" "$name" "$release_type"
  check "no placeholder is left" has_no_placeholder "$project"
  check "template files are removed" has_no_template_file "$project"
  check "the README is the one of the project" file_contains "$project/README.md" "# $name"
  check "the repository keeps its case" file_contains "$project/helm/Chart.yaml" "https://github.com/Holobion/$name"
  check "the chart uses the lowercase name" file_contains "$project/helm/Chart.yaml" "name: $slug"
  check "the release type is set" has_release_type "$project" "$release_type"
  check "the checks skip the Release PR" skips_the_release_pull_request "$project"
  check "documentation links are valid" has_valid_links "$project"
  check "the chart is valid" has_valid_chart "$project" "$slug"
}

is_rejected_without_changes() {
  local project=$WORKSPACE/rejected
  rm -rf "$project"
  copy_template "$project"
  cp -R "$project" "$project.before"
  local rejected=1
  "$project/template/init.sh" "$@" && rejected=0
  diff -r "$project.before" "$project" || rejected=0
  rm -rf "$project.before"
  ((rejected == 1))
}

test_invalid_arguments() {
  echo "# invalid arguments"
  check "rejects missing arguments" is_rejected_without_changes
  check "rejects a missing release type" is_rejected_without_changes "Krynon"
  check "rejects an empty name" is_rejected_without_changes "" "rust"
  check "rejects an underscore" is_rejected_without_changes "my_app" "rust"
  check "rejects a slash" is_rejected_without_changes "Holobion/app" "rust"
  check "rejects a leading digit" is_rejected_without_changes "3d-app" "rust"
  check "rejects a trailing hyphen" is_rejected_without_changes "app-" "rust"
  check "rejects a name over 50 characters" is_rejected_without_changes "$(printf 'a%.0s' {1..51})" "rust"
  check "rejects an unknown release type" is_rejected_without_changes "app" "cobol"
  check "rejects an empty release type" is_rejected_without_changes "app" ""
  check "rejects several release types" is_rejected_without_changes "app" "rust node"
}

echo "# template"
check "documentation links are valid" has_valid_links "$ROOT"
test_valid_project "Krynon" "rust" "krynon"
test_valid_project "web-app2" "node" "web-app2"
test_invalid_arguments

if ((failures > 0)); then
  echo "$failures check(s) failed"
  exit 1
fi
echo "All checks passed"
