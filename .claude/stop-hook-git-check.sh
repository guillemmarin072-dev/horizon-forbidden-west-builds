#!/bin/bash




if ((BASH_VERSINFO[0] >= 5)); then
  input=
  while IFS= builtin read -r -N 65536 chunk; do
    input+="$chunk"
  done
  input+="$chunk"
else
  input=$(cat)
fi







may_be_in_git_repository() (
  [[ -n "${GIT_DIR:-}" ]] && exit 0
  builtin cd -P /proc/self/cwd 2>/dev/null || builtin cd -P . 2>/dev/null || exit 0
  dir="$PWD"

  [[ "$dir" == /* ]] || exit 0
  while [[ -n "$dir" ]]; do
    [[ -e "$dir/.git" || -L "$dir/.git" ]] && exit 0
    dir="${dir%/*}"
  done
  [[ -e /.git || -L /.git ]]
)
if ! may_be_in_git_repository; then
  exit 0
fi


stop_hook_active=$(echo "$input" | jq -r '.stop_hook_active')
if [[ "$stop_hook_active" = "true" ]]; then
  exit 0
fi







git() {
  command git -c core.fsmonitor= -c core.hooksPath=/dev/null -c safe.bareRepository=explicit -c core.attributesFile=/dev/null -c log.showSignature=false "$@"
}


if ! git rev-parse --git-dir >/dev/null 2>&1; then
  exit 0
fi






if [[ -z "$(git remote)" ]]; then
  exit 0
fi



if git rev-parse -q --verify HEAD >/dev/null 2>&1 &&
   [[ ! -e "$(git rev-parse --git-path index)" ]]; then
  exit 0
fi




branch_moved_under_checkout() {
  local head ref sha subject f unpushed
  head="$(git rev-parse -q --verify HEAD)" || return 1
  ref="$(git symbolic-ref -q HEAD)" || ref=HEAD
  read -r sha subject < <(git log -g -n 1 --no-show-signature --format='%H %gs' "$ref" -- 2>/dev/null)
  [[ "$sha" == "$head" && -z "$subject" ]] || return 1
  for f in MERGE_HEAD REVERT_HEAD CHERRY_PICK_HEAD; do
    git rev-parse -q --verify "$f" >/dev/null && return 1
  done


  unpushed="$(git rev-list -n 1 HEAD --not --remotes -- 2>/dev/null)" || return 1
  [[ -z "$unpushed" ]] || return 1
  while read -r sha subject; do
    [[ -z "$subject" ]] && continue
    if git merge-base --is-ancestor "$sha" "$head" 2>/dev/null &&
       git diff --no-ext-diff --cached --quiet "$sha" 2>/dev/null; then
      return 0
    fi
    return 1
  done < <(git log -g -n 50 --no-show-signature --format='%H %gs' HEAD -- 2>/dev/null)
  return 1
}


if ! git diff --no-ext-diff --quiet || { ! git diff --no-ext-diff --cached --quiet && ! branch_moved_under_checkout; }; then
  echo "There are uncommitted changes in the repository. Please commit and push these changes to the remote branch." >&2
  exit 2
fi


untracked_files=$(git ls-files --others --exclude-standard)
if [[ -n "$untracked_files" ]]; then
  echo "There are untracked files in the repository. Please commit and push these changes to the remote branch." >&2
  exit 2
fi

current_branch=$(git branch --show-current)
if [[ -n "$current_branch" ]]; then
  if git rev-parse "origin/$current_branch" >/dev/null 2>&1; then
    upstream="origin/$current_branch"
  else
    upstream="origin/HEAD"
  fi




  count_commits() {
    GIT_NO_LAZY_FETCH=1 GIT_ALLOW_PROTOCOL=none/// git -c fetch.bundleURI= rev-list --count "$@" -- 2>/dev/null
  }
  unpushed=$(count_commits "$upstream..HEAD") || unpushed=0
  if [[ "$unpushed" -gt 0 && "$upstream" == "origin/HEAD" ]]; then



    recount=$(count_commits "$upstream..HEAD" --not --remotes=origin) && unpushed="$recount"
  fi


  git_hosts="github.com"




  if [[ "$unpushed" -gt 0 &&
        "$(git config --get remote.origin.url)" =~ ^https://([a-z0-9.-]+)/[A-Za-z0-9._-]+/[A-Za-z0-9._-]+/?$ &&
        " $git_hosts " == *" ${BASH_REMATCH[1]} "* ]]; then



    origin_url="${BASH_REMATCH[0]}"
    head_sha=$(git rev-parse HEAD)
    remote_sha=""

    while read -r sha ref; do

      [[ ${#sha} -eq ${#head_sha} && "$sha" != *[!0123456789abcdef]* ]] || continue
      if [[ "$ref" == "refs/heads/$current_branch" ]]; then
        remote_sha="$sha"
        break
      fi
      [[ "$sha" == "$head_sha" ]] && remote_sha="$sha"
    done < <(unset GIT_COMMON_DIR
      GIT_DIR=/dev/null GIT_TERMINAL_PROMPT=0 \
        timeout -k 2 10 git -c http.followRedirects=false -c http.proxyAuthMethod=basic ls-remote --heads -- "$origin_url" 2>/dev/null |
        LC_ALL=C grep -F -e "$head_sha" -e "refs/heads/$current_branch")
    if [[ -n "$remote_sha" ]] && recount=$(count_commits "$remote_sha..HEAD"); then
      upstream="$remote_sha"
      unpushed="$recount"
    fi
  fi































  if [[ "$(git config --type=bool commit.gpgsign 2>/dev/null)" == "true" ]] &&
     git rev-parse -q --verify "origin/$current_branch" >/dev/null 2>&1; then
    local_count="$(count_commits HEAD --not --remotes "$upstream")"
    if [[ -n "$local_count" && "$local_count" -gt 0 ]]; then
      unverifiable=""
      while read -r sha ce; do
        if [[ "$ce" != "noreply@anthropic.com" ]] ||
           ! git cat-file commit "$sha" 2>/dev/null | sed '/^$/q' | grep -qE '^gpgsig(-sha256)? '; then
          unverifiable+="${sha:0:7} $ce"$'\n'
        fi
      done < <(git log --format='%H %ce' HEAD --not --remotes "$upstream" -- 2>/dev/null)
      if [[ -n "$unverifiable" ]]; then







        oldest_local="$(git rev-list HEAD --not --remotes "$upstream" -- 2>/dev/null | tail -1)"
        if git rev-parse -q --verify "$oldest_local^" >/dev/null 2>&1; then
          rebase_onto="$oldest_local^"
          range_count="$(git rev-list "$rebase_onto..HEAD" --count 2>/dev/null)"
        else
          rebase_onto="--root"
          range_count="$(git rev-list HEAD --count 2>/dev/null)"
        fi
        echo "There are commit(s) on branch '$current_branch' that GitHub will show as Unverified (missing signature, or committer email is not noreply@anthropic.com):" >&2
        printf '%s' "$unverifiable" >&2
        if [[ "$range_count" == "$local_count" ]]; then
          echo "Please run 'git config user.email noreply@anthropic.com && git config user.name Claude', then 'git commit --amend --no-edit --reset-author' for the tip commit, or 'git rebase --exec \"git commit --amend --no-edit --reset-author\" $rebase_onto' for earlier commits, then push." >&2
        else
          echo "Please run 'git config user.email noreply@anthropic.com && git config user.name Claude', then 'git commit --amend --no-edit --reset-author' for each listed commit (local history is non-linear, so a range rebase would rewrite published commits), then push." >&2
        fi
        exit 2
      fi
    fi
  fi

  if [[ "$unpushed" -gt 0 ]]; then
    if [[ "$upstream" != "origin/HEAD" ]]; then
      echo "There are $unpushed unpushed commit(s) on branch '$current_branch'. Please push these changes to the remote repository." >&2
    else
      echo "Branch '$current_branch' has $unpushed unpushed commit(s) and no remote branch. Please push these changes to the remote repository." >&2
    fi
    exit 2
  fi
fi

exit 0
