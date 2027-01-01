#!/usr/bin/env bash
#
# Turns a fresh copy of the template into a project, then removes the files
# that only serve the template.
#
# Usage: ./template/init.sh <repository-name> <release-type>
# Fails without changing anything when an argument is not valid.

set -euo pipefail

readonly RELEASE_TYPES="rust node python simple"
readonly MAX_NAME_LENGTH=50

fail() {
  echo "Error: $1" >&2
  echo "Usage: ./template/init.sh <repository-name> <release-type>" >&2
  echo "Release types: $RELEASE_TYPES" >&2
  exit 1
}

validate_repository_name() {
  local name=$1
  [[ $name =~ ^[A-Za-z]([A-Za-z0-9-]*[A-Za-z0-9])?$ ]] ||
    fail "the name '$name' must start with a letter, end with a letter or a digit, and contain only letters, digits and hyphens"
  ((${#name} <= MAX_NAME_LENGTH)) ||
    fail "the name '$name' is longer than $MAX_NAME_LENGTH characters"
}

validate_release_type() {
  local release_type=$1
  [[ " $RELEASE_TYPES " == *" $release_type "* && $release_type != *" "* && -n $release_type ]] ||
    fail "unknown release type '$release_type'"
}

replace_placeholders() {
  local repository_name=$1 slug=$2
  # shellcheck disable=SC2016
  grep -rlI --null --exclude-dir=.git --exclude-dir=template -e 'my-project' -e 'My Project' . |
    REPOSITORY_NAME=$repository_name SLUG=$slug xargs -0 perl -pi -e '
      s{Holobion/my-project}{Holobion/$ENV{REPOSITORY_NAME}}g;
      s{My Project}{$ENV{REPOSITORY_NAME}}g;
      s{my-project}{$ENV{SLUG}}g;
    '
}

set_release_type() {
  RELEASE_TYPE=$1 perl -pi -e 's{"release-type": "simple"}{"release-type": "$ENV{RELEASE_TYPE}"}' release-please-config.json
}

remove_template_files() {
  perl -ni -e 'print unless /is_template/' .github/workflows/release.yml
  mv template/README.md README.md
  rm -r template .github/workflows/template.yml
}

main() {
  (($# == 2)) || fail "expected 2 arguments, got $#"
  local repository_name=$1 release_type=$2
  validate_repository_name "$repository_name"
  validate_release_type "$release_type"

  cd "$(dirname "${BASH_SOURCE[0]}")/.."
  local slug
  slug=$(tr '[:upper:]' '[:lower:]' <<<"$repository_name")

  remove_template_files
  replace_placeholders "$repository_name" "$slug"
  set_release_type "$release_type"

  echo "Holobion/$repository_name is ready. Review the changes with 'git diff', then commit them."
}

main "$@"
