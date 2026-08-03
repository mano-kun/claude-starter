#!/usr/bin/env bash
# 環境診断。読み取り専用、何も変更しない。
# 使い方: ./scripts/doctor.sh （どこから実行してもOK、リポジトリのルートを自動で見つける）

set -uo pipefail

OK="✅"
WARN="⚠️ "
NG="❌"
INFO="ℹ️ "

pass_count=0
warn_count=0
fail_count=0

report() {
  local icon="$1" msg="$2"
  echo "${icon} ${msg}"
}

ok()   { report "$OK" "$1"; pass_count=$((pass_count + 1)); }
warn() { report "$WARN" "$1"; warn_count=$((warn_count + 1)); }
fail() { report "$NG" "$1"; fail_count=$((fail_count + 1)); }
info() { report "$INFO" "$1"; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "=== doctor.sh ($(date '+%Y-%m-%d %H:%M:%S')) ==="
echo

# --- Node.js ---
if command -v node >/dev/null 2>&1; then
  ok "Node.js: $(node --version)"
else
  fail "Node.js: 未インストール（Claude Code CLIのインストールに必要）"
fi

# --- Claude Code CLI ---
if command -v claude >/dev/null 2>&1; then
  ok "Claude Code CLI: インストール済み"
else
  fail "Claude Code CLI: 未インストール（npm install -g @anthropic-ai/claude-code）"
fi

# --- Git ---
if command -v git >/dev/null 2>&1; then
  ok "Git: インストール済み ($(git --version))"
else
  fail "Git: 未インストール"
fi

if command -v git >/dev/null 2>&1 && [ -d "$REPO_ROOT/.git" ]; then
  if [ -z "$(git -C "$REPO_ROOT" status --porcelain 2>/dev/null)" ]; then
    ok "Git: 作業ツリーはclean"
  else
    warn "Git: 未コミットの変更がある"
  fi
  if git -C "$REPO_ROOT" remote get-url origin >/dev/null 2>&1; then
    ok "Git: リモート(origin)が設定済み"
  else
    info "Git: リモート未設定（GitHubにリポジトリを作ってpushする場合はoriginを設定する）"
  fi
else
  warn "Git: このフォルダはまだgitリポジトリではない（git init が必要）"
fi

# --- 自動ログイン設定（一般的にはセキュリティ上非推奨。見つかった時だけ警告）---
autologin_found=""
for conf in /etc/lightdm/lightdm.conf /etc/lightdm/lightdm.conf.d/*.conf /etc/gdm3/custom.conf /etc/gdm/custom.conf; do
  [ -f "$conf" ] || continue
  if grep -qiE '^\s*autologin-user\s*=\s*\S|^\s*AutomaticLoginEnable\s*=\s*true' "$conf" 2>/dev/null; then
    autologin_found="$conf"
    break
  fi
done
if [ -n "$autologin_found" ]; then
  warn "自動ログイン: 有効になっている（設定ファイル: ${autologin_found}）。共有PCや外部からアクセスできる環境では無効化を検討する"
fi

echo
echo "=== 結果: ${OK} ${pass_count}  ${WARN}${warn_count}  ${NG} ${fail_count} ==="
