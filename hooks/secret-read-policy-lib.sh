#!/usr/bin/env bash

credential_store_verdict() {
  case "$1" in
    *-generic-password*|*-internet-password*|*dump-keychain*|*keychain-password*|*security\ export*)
      printf '%s\n' "deny Refusing this command: it touches the macOS Keychain. Reading one would put a credential in the transcript, and storing one is a step for a person to run in their own shell, not for the agent."
      ;;
    *secret-tool\ lookup*|*secret-tool\ search*|*secret-tool\ store*|*secret-tool\ clear*)
      printf '%s\n' "deny Refusing this command: it touches the Secret Service keyring. Reading one would put a credential in the transcript, and storing one is a step for a person to run in their own shell, not for the agent."
      ;;
    *keyctl\ print*|*keyctl\ pipe*|*keyctl\ read*|*keyctl\ add*|*keyctl\ padd*)
      printf '%s\n' "deny Refusing this command: it touches the kernel keyring. Reading one would put a credential in the transcript, and storing one is a step for a person to run in their own shell, not for the agent."
      ;;
  esac
}

secret_read_verdict() {
  local command="$1" said first residue exempt pattern
  said="$(credential_store_verdict "$command")"
  if [ -n "$said" ]; then printf '%s\n' "$said"; return 0; fi

  first="$(first_word "$(command_after_cd "$command")")"
  setting_lists "$first" UNCOVERED_COMMANDS || return 0

  residue="$(printf '%s' "$command" | sed -E "s/'[^']*'//g; s/\"[^\"]*\"//g")"
  while IFS= read -r exempt; do
    residue="${residue//"$exempt"/}"
  done < <(setting_words ENV_FILE_EXEMPTIONS)

  while IFS= read -r pattern; do
    case "$residue" in
      *"$pattern"*)
        printf 'deny Refusing Bash `%s`: it names a secret file (%s). Unlike cat, head, tail and sed, this command is not one the permission deny rules recognise, so it would read the file past them. Use the Read tool, or change the deny rules if this is a false positive.\n' \
          "$first" "$pattern"
        return 0
        ;;
    esac
  done < <(setting_words SECRET_PATHS)
}
