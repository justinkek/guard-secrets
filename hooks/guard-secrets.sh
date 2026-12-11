#!/usr/bin/env bash

payload="$(cat)"

. "$(dirname "$0")/lib/tool.sh"
. "$(dirname "$0")/lib/permission.sh"

patterns="$(setting_value SECRET_FILES | tr ':' ' ')"

refusals=""
refuse() {
  refusals="${refusals}
  - ${1}
    ${2}"
}

# Whether a path's own name is one a credential lives in. The patterns are
# globs, tried on the whole path and on its last part, so .env matches
# config/.env and *.pem matches keys/server.pem.
secret_file() {
  local path="$1" pattern
  for pattern in $patterns; do
    # Unquoted on purpose: the pattern is a glob.
    # shellcheck disable=SC2053
    if [ "$path" = "$pattern" ] || [ "${path##*/}" = "$pattern" ] ||
      [[ "$path" == $pattern ]] || [[ "${path##*/}" == $pattern ]]; then
      return 0
    fi
  done
  return 1
}

# The paths a git add names, flags left out.
added_paths() {
  printf '%s\n' "$1" | awk '{ gsub(/\$\(|`|\)|&&|\|\||[;|&]/, "\n"); print }' |
    sed -e 's/^[[:space:]]*//' | grep '^git[[:space:]]\+add\b' |
    awk '{ for (i = 3; i <= NF; i++) if ($i !~ /^-/) print $i }' |
    tr -d "\"'"
}

while IFS= read -r entry; do
  [ -n "$entry" ] || continue
  kind="$(jq --raw-output '.kind // empty' <<< "$entry")"
  file="$(jq --raw-output '.file // empty' <<< "$entry")"
  command="$(jq --raw-output '.command // empty' <<< "$entry")"

  case "$kind" in
  bash)
    while IFS= read -r path; do
      [ -n "$path" ] || continue
      secret_file "$path" &&
        refuse "$path" "is a file a credential lives in, and one is never staged"
    done <<EOF
$(added_paths "$command")
EOF
    ;;
  *)
    [ -n "$file" ] || continue
    secret_file "$file" &&
      refuse "$file" "is a file a credential lives in, and one is never written by an agent"
    ;;
  esac
done <<EOF
$(tool_entries "$payload")
EOF

[ -n "$refusals" ] || exit 0

hook_permission deny "This breaks a rule $(plugin_folder rules)/guard-secrets.md states:${refusals}

Read that file. Where the value is genuinely needed, ask for it through the
credential prompt rather than putting it in the repository."
exit 0
