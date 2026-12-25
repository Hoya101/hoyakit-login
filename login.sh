#!/bin/bash
# ─────────────────────────────────────────────────────────────
#  호야 계정 바꾸기 — macOS 판. 이미 깔린 도구의 로그인 계정만 바꾼다. 아무것도 설치하지 않는다.
#  대상: Claude Code · GitHub · Vercel · Supabase · Codex(ChatGPT) 중 이 Mac 에 깔린 것
#  옵션  --dry-run   지금 계정만 보여 주고 아무것도 바꾸지 않음
#  로그인은 각 도구의 공식 명령(브라우저 승인)으로 한다. 비밀번호·토큰을 보거나 저장하지 않고, 기록 파일도 만들지 않는다.
#  macOS 기본 bash 3.2 에서 동작하도록 짠다.
# ─────────────────────────────────────────────────────────────
DRYRUN=0
case "${1:-}" in '') ;; --dry-run|-n) DRYRUN=1 ;; *) echo "모르는 옵션: $1"; exit 2 ;; esac
TTY="${HOYA_TTY:-/dev/tty}"   # 시험할 때만 바꾼다

if [ -t 1 ]; then G=$'\033[32m'; Y=$'\033[33m'; R=$'\033[31m'; C=$'\033[36m'; D=$'\033[90m'; N=$'\033[0m'; else G=''; Y=''; R=''; C=''; D=''; N=''; fi
say()  { printf '%s\n' "$*"; }
ok()   { printf '    %s✔ %s%s\n' "$G" "$*" "$N"; }
warn() { printf '    %s! %s%s\n' "$Y" "$*" "$N"; }
bad()  { printf '    %s✖ %s%s\n' "$R" "$*" "$N"; }
info() { printf '      %s\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }
ANS=''
ask() {  # 대답은 키보드에서 읽는다 — curl 로 받은 스크립트도 묻고 답할 수 있게
  printf '%s ' "$1"
  IFS= read -r ANS <&3 || { echo; echo '  키보드 입력을 읽을 수 없어 멈춥니다. 터미널 앱에서 직접 실행해 주세요.' >&2; exit 1; }
}
ask_yn() {  # ask_yn "질문" y|n
  ask "    $1 [$([ "$2" = y ] && echo Y/n || echo y/N)]"
  [ -z "$ANS" ] && { [ "$2" = y ]; return; }
  case "$ANS" in y|Y|yes|예|네|응|ㅛ|ㅇ) return 0 ;; *) return 1 ;; esac
}

KEYS='claude github vercel supabase codex'
name_of() { case "$1" in claude) echo 'Claude Code' ;; github) echo GitHub ;; vercel) echo Vercel ;; supabase) echo Supabase ;; codex) echo 'Codex (ChatGPT)' ;; esac; }
exe_of()  { case "$1" in github) echo gh ;; *) echo "$1" ;; esac; }
site_of() { case "$1" in claude) echo claude.ai ;; github) echo github.com ;; vercel) echo vercel.com ;; supabase) echo supabase.com ;; codex) echo chatgpt.com ;; esac; }
# 이 환경 변수가 있으면 도구가 로그인 대신 그 열쇠를 써서 계정을 바꿔도 소용이 없다
env_of()  { case "$1" in claude) echo 'ANTHROPIC_API_KEY ANTHROPIC_AUTH_TOKEN CLAUDE_CODE_OAUTH_TOKEN' ;; github) echo 'GH_TOKEN GITHUB_TOKEN' ;; vercel) echo VERCEL_TOKEN ;; supabase) echo SUPABASE_ACCESS_TOKEN ;; esac; }
hint_of() {
  case "$1" in
    claude)   echo '브라우저가 저절로 열려요 → Claude 계정으로 승인. 코드가 나오면 이 창에 붙여 넣고 Enter.' ;;
    github)   echo '브라우저가 저절로 열려요 → 코드는 이미 복사돼 있으니 붙여 넣고(⌘+V) 승인.' ;;
    vercel)   echo '브라우저가 저절로 열려요 → Continue with GitHub 등으로 로그인 → 승인.' ;;
    supabase) echo 'Enter 한 번 → 브라우저가 열리면 로그인 → 나온 확인 코드를 이 창에 붙여 넣고 Enter.' ;;
    codex)    echo '브라우저가 저절로 열려요 → ChatGPT 계정으로 로그인.' ;;
  esac
}
open_first_url() {  # 로그인 명령이 찍는 첫 https 주소를 브라우저로 대신 연다
  local line u opened=0
  while IFS= read -r line; do
    line=$(printf '%s' "$line" | sed $'s/\x1b\\[[0-9;?]*[A-Za-z]//g')
    printf '%s\n' "$line"
    if [ $opened = 0 ]; then
      u=$(printf '%s' "$line" | grep -oE 'https://[^[:space:]"<>]+' | head -1)
      if [ -n "$u" ]; then
        opened=1
        if open "$u" >/dev/null 2>&1; then ok '브라우저를 열었습니다. 브라우저에서 승인하세요.'; else warn '브라우저를 못 열었습니다. 위 주소를 직접 여세요.'; fi
      fi
    fi
  done
  return 0
}
is_in() {
  case "$1" in
    claude)   claude auth status 2>/dev/null | grep -q '"loggedIn": *true' ;;
    github)   gh api user --hostname github.com ;;   # auth status 는 안 쓰는 다른 계정이 만료돼도 실패로 나온다
    vercel)   vercel whoami ;;
    supabase) supabase projects list ;;
    codex)    codex login status ;;
  esac </dev/null >/dev/null 2>&1
}
account_of() {  # 지금 계정 이름. 알려 주지 않는 도구(Supabase·Codex)는 빈 글자
  local a
  case "$1" in
    claude) claude auth status </dev/null 2>/dev/null | sed -n 's/.*"email": *"\([^"]*\)".*/\1/p' | head -1 ;;
    github) a=$(gh api user --hostname github.com --jq .login </dev/null 2>/dev/null) && printf '%s\n' "$a" ;;
    vercel) vercel whoami </dev/null 2>/dev/null | tail -1 ;;
  esac
}
log_out() {  # log_out 도구 지금계정
  case "$1" in
    claude)   claude auth logout ;;
    github)   set -- "$2" $(gh auth logout --help 2>/dev/null | grep -o -e '--no-revoke' | head -1)   # 이 Mac 의 로그인만 지우고 다른 컴퓨터는 그대로
              gh auth logout --hostname github.com ${1:+--user "$1"} $2 ;;
    vercel)   vercel logout ;;
    supabase) supabase logout --yes ;;
    codex)    codex logout ;;
  esac </dev/null >/dev/null 2>&1
}
log_in() {
  case "$1" in
    claude)   claude auth login <&3 ;;
    github)   printf '\n' | gh auth login --hostname github.com --git-protocol https --web --clipboard 2>&1 | open_first_url ;;
    vercel)   vercel login </dev/null 2>&1 | open_first_url ;;
    supabase) supabase login <&3 ;;
    codex)    codex login <&3 ;;
  esac
}
git_identity() {  # git 이 새 GitHub 로그인을 쓰게 잇고, 커밋에 남는 이름은 묻고 바꾼다
  local login id mail n m
  have git || return 0
  gh auth setup-git --hostname github.com >/dev/null 2>&1 || warn 'git 과 GitHub 로그인을 잇지 못했습니다. 푸시가 안 되면 gh auth setup-git 을 실행하세요.'
  login=$(gh api user --hostname github.com --jq .login 2>/dev/null); id=$(gh api user --hostname github.com --jq .id 2>/dev/null)
  case "$login" in ''|*[!A-Za-z0-9_-]*) return 0 ;; esac
  case "$id" in ''|*[!0-9]*) return 0 ;; esac
  mail="$id+$login@users.noreply.github.com"
  n=$(git config --global --get user.name); m=$(git config --global --get user.email)
  [ "$n" = "$login" ] && [ "$m" = "$mail" ] && return 0
  if [ -n "$n$m" ]; then
    info "커밋에 남는 이름·이메일: $n <$m>"
    ask_yn '이것도 새 GitHub 계정으로 바꿀까요? (본인 것이 맞으면 n)' n || return 0
  fi
  git config --global user.name "$login"; git config --global user.email "$mail"
  ok '커밋에 남는 이름·이메일의 기본값을 새 계정으로 바꿨습니다.'
  info '프로젝트 폴더에 따로 정해 둔 이름이 있으면 그 폴더에서는 그 이름이 그대로 쓰입니다.'
}
switch_account() {  # switch_account 도구 로그인됨(1/0) 예전계정
  local k="$1" old="$3" v left now
  say ''; say "${C}    [$(name_of $k)]${N}"
  for v in $(env_of $k); do
    [ -n "${!v}" ] && { bad "환경 변수 $v 가 설정돼 있어 계정을 바꿔도 소용이 없습니다. 그 변수를 지운 뒤 다시 하세요. (바꾸지 않았습니다)"; return; }
  done
  if [ "$2" = 1 ]; then
    log_out $k "$old" || { bad '로그아웃이 안 됐습니다. 계정을 바꾸지 않았습니다.'; return; }
    ok '예전 계정을 로그아웃했습니다. 이제 새 계정으로 로그인하세요.'
  fi
  left=$(account_of $k)   # GitHub 는 계정을 여러 개 담을 수 있어, 로그아웃해도 다른 계정이 남을 수 있다
  info "$(hint_of $k)"
  log_in $k
  if [ $k = codex ] && ! is_in codex; then
    warn '브라우저 로그인이 안 됐습니다. 코드 입력 방식으로 다시 합니다 (화면의 주소·코드를 브라우저에 입력).'
    codex login --device-auth </dev/null 2>&1 | open_first_url
  fi
  is_in $k || { bad '로그인이 확인되지 않습니다. 지금은 로그아웃된 상태이니 목록에서 다시 고르세요.'; return; }
  now=$(account_of $k)
  if [ -n "$now" ] && [ "$now" = "$old" ]; then warn "아까와 같은 계정입니다. 브라우저에서 $(site_of $k) 를 로그아웃한 뒤 다시 고르세요."; return; fi
  if [ -n "$now" ] && [ "$now" = "$left" ]; then warn "새 로그인이 안 되고, 전에 담아 둔 다른 계정($now)으로 이어져 있습니다. 다시 고르세요."; return; fi
  if [ -n "$now" ]; then ok "로그인 완료 — 지금 계정: $now"
  else ok '로그인 완료'; info '이 도구는 계정 이름을 알려 주지 않습니다. 브라우저에서 승인한 계정이 맞는지 확인하세요.'; fi
  [ $k = github ] && git_identity
  return 0
}

# ═══ 시작 ═══
if [ "$(uname -s)" != Darwin ] && [ -z "${HOYA_TTY:-}" ]; then echo '  macOS 전용입니다. 윈도우는 login.ps1 을 쓰세요.'; exit 1; fi
for p in "$HOME/.local/bin" /opt/homebrew/bin /usr/local/bin; do case ":$PATH:" in *":$p:"*) ;; *) [ -d "$p" ] && PATH="$PATH:$p" ;; esac; done
export PATH
if [ $DRYRUN = 0 ]; then
  { exec 3<"$TTY"; } 2>/dev/null || { echo '  키보드 입력을 읽을 수 없어 멈춥니다. 터미널 앱에서 직접 실행해 주세요.' >&2; exit 1; }
fi
say ''
say "${G}  ═══ 호야 계정 바꾸기 (Mac) ═══${N}"
say "${D}  로그인 계정만 바꿉니다. 프로그램·설정·작업 파일은 건드리지 않습니다.${N}"
say "${Y}  열려 있는 Claude·Codex 창은 먼저 닫아 주세요.${N}"

while :; do
  say ''; say "${D}  지금 계정을 확인하는 중… (몇 초 걸려요)${N}"; say ''
  LK=(); LI=(); LA=()
  for k in $KEYS; do
    have "$(exe_of $k)" || continue
    if is_in $k; then i=1; a=$(account_of $k); s="${a:-로그인됨 (계정 이름은 안 보임)}"; else i=0; a=''; s='로그인 안 됨'; fi
    LK+=("$k"); LI+=("$i"); LA+=("$a")
    printf '    %d. %-16s %s\n' "${#LK[@]}" "$(name_of $k)" "$s"
  done
  [ ${#LK[@]} -gt 0 ] || { warn '바꿀 도구가 없습니다. 설치 키트로 먼저 설치하세요.'; break; }
  say ''
  [ $DRYRUN = 1 ] && { say "${C}  [미리보기] 아무것도 바꾸지 않았습니다.${N}"; break; }
  ask '  바꿀 번호 (여러 개는 1 3, 전부는 a, 끝내려면 Enter):'
  a=$(printf '%s' "$ANS" | tr ',' ' ' | sed 's/^ *//; s/ *$//')
  [ -n "$a" ] || break
  PICK=()
  case "$a" in
    a|A|ㅁ|전부) PICK=("${!LK[@]}") ;;
    *[!1-9\ ]*) ;;
    *) seen=' '
       for n in $(printf '%s' "$a" | tr -d ' ' | sed 's/./& /g'); do
         [ "$n" -le ${#LK[@]} ] || { PICK=(); break; }
         case "$seen" in *" $n "*) ;; *) PICK+=($((n-1))); seen="$seen$n " ;; esac
       done ;;
  esac
  [ ${#PICK[@]} -gt 0 ] || { warn '목록에 있는 번호만 넣어 주세요.'; continue; }

  say ''
  warn '먼저 브라우저에서 아래 사이트를 로그아웃하세요. 안 하면 예전 계정으로 또 연결됩니다.'
  social=0
  for i in "${PICK[@]}"; do info "· $(site_of ${LK[$i]})"; case "${LK[$i]}" in vercel|supabase) social=1 ;; esac; done
  [ $social = 1 ] && info '· 구글·GitHub 버튼으로 로그인한다면 그쪽 계정도 확인하세요.'
  ask_yn '로그아웃했으면 Enter (그만두려면 n)' y || continue
  for i in "${PICK[@]}"; do switch_account "${LK[$i]}" "${LI[$i]}" "${LA[$i]}"; done
done
say ''
say "${G}  끝났습니다. Herdr·VS Code 는 완전히 껐다가 다시 열어야 새 계정이 적용됩니다.${N}"
