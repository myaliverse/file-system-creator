#!/usr/bin/env bash
# Claude Code 전용 PostToolUse(Bash) 훅.
# Bash 명령이 구조 변경(mkdir/mv/cp/rm/rmdir)일 때만 STRUCTURE.md 재생성기를 돌린다.
# (Antigravity·Codex는 이 훅을 읽지 않음 — 그쪽은 AGENTS.md 규칙으로 스크립트를 직접 실행)
input=$(cat)
cmd=$(printf '%s' "$input" | python3 -c "import sys,json
try:
    print(json.load(sys.stdin).get('tool_input',{}).get('command',''))
except Exception:
    pass" 2>/dev/null)

if printf '%s' "$cmd" | grep -qE '(^|[;&| ])(mkdir|rmdir|mv|cp|rm)([ ]|$)'; then
  bash "${CLAUDE_PROJECT_DIR:-.}/update-structure.sh" >/dev/null 2>&1
fi
exit 0
