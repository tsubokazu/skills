#!/usr/bin/env bash
# Claude Code オーケストレーションスキル インストーラ
# skills/ → ~/.claude/skills/、agents/ → ~/.claude/agents/ にコピーします。
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILLS_DST="$HOME/.claude/skills"
AGENTS_DST="$HOME/.claude/agents"

mkdir -p "$SKILLS_DST" "$AGENTS_DST"

for skill in "$REPO_DIR"/skills/*/; do
  name="$(basename "$skill")"
  if [ -e "$SKILLS_DST/$name" ]; then
    echo "上書き: $SKILLS_DST/$name"
  else
    echo "作成:   $SKILLS_DST/$name"
  fi
  rm -rf "$SKILLS_DST/$name"
  cp -R "$skill" "$SKILLS_DST/$name"
done

for agent in "$REPO_DIR"/agents/*.md; do
  name="$(basename "$agent")"
  if [ -e "$AGENTS_DST/$name" ]; then
    echo "上書き: $AGENTS_DST/$name"
  else
    echo "作成:   $AGENTS_DST/$name"
  fi
  cp "$agent" "$AGENTS_DST/$name"
done

echo ""
echo "完了しました。新しいClaude Codeセッションから有効になります。"
echo "Sol系スキル（/orchestrator-sol, /advisor-sol）を使う場合は、"
echo "Codex CLIのインストールとログインが必要です: https://developers.openai.com/codex"
