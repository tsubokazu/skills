# Claude Code Orchestration Skills

Claude Code 用のマルチモデル・オーケストレーションスキル集です。
「頭脳は最高のモデルに、実行は手頃なモデルに」という plan-big-execute-small の考え方を、スラッシュコマンド一発で使えるようにします。

## 収録スキル

| スキル | 頭脳（指揮・相談） | 実行 | 役割 |
|---|---|---|---|
| `/orchestrator` | Claude Fable | セッションモデル | Fable が計画・分解・統合し、Worker が実行、Verifier が独立検証 |
| `/orchestrator-sol` | GPT-5.6 Sol (Codex) | セッションモデル | Sol が司令塔。Claude は伝令に徹し、実行と検証はセッションモデル |
| `/advisor-sol` | GPT-5.6 Sol (Codex) | セッションモデル | 普段どおり作業しつつ、重要な判断の前に Sol へ相談する相談役モード |

構造は「相談役 か 司令塔 か」×「頭脳が Claude か GPT か」の 2×2 です。標準の `/advisor`（Claude 系相談役）と合わせて 4 象限が埋まります。

共通のサブエージェントとして次の 2 つが付属します。モデルを指定していないため、**そのセッションのモデル**（例: Sonnet）を継承します。

- `orchestrator-worker` — 範囲と完了条件が明確な作業を実行する実行専用 Worker
- `orchestrator-verifier` — 実装結果を完了条件と照合する読み取り専用の独立検証担当

## インストール

```bash
git clone https://github.com/tsubokazu/skills.git
cd skills
./install.sh
```

`install.sh` は `skills/` 配下を `~/.claude/skills/` へ、`agents/` 配下を `~/.claude/agents/` へコピーするだけです。手動でコピーしても同じです。

インストール後、**新しい Claude Code セッション**から有効になります。

### 必要なもの

| スキル | 必要条件 |
|---|---|
| `/orchestrator` | Claude Code（Fable が使えるプラン） |
| `/orchestrator-sol` `/advisor-sol` | 上記 + [Codex CLI](https://developers.openai.com/codex)（`codex login` 済み、GPT-5.6 Sol が使えるプラン） |

## 使い方

### /orchestrator — 大きめタスクの主力

```
/orchestrator 決済モジュールのStripe SDKをv12からv16に移行して。
破壊的変更の調査→影響箇所の洗い出し→段階的な書き換え→テストまで
```

そのターンだけ Fable が Coordinator になり、タスクを分解して Worker（セッションモデル）へ並列委譲、実装後は別の Verifier が完了条件と照合します。ターンが終わると通常のセッションモデルに戻ります。

```
/orchestrator on    # 常駐モード（以後の開発タスクを自動的にこの方式で処理）
/orchestrator off   # 解除
```

### /orchestrator-sol — 判断が難所のタスク

```
/orchestrator-sol このモノリスから通知機能を切り出したい。
切り出し境界の設計から実装計画、段階的な移行まで指揮して
```

GPT-5.6 Sol が Codex セッション上で計画・合否判断・完了判断を行い、Claude は指示を改変せず Worker へ中継します。実装（Claude）と司令塔（GPT）がベンダー分離されるのが特徴です。

### /advisor-sol — GPT の視点が欲しいときの相談役

```
/advisor-sol on                          # 常駐モード
/advisor-sol このマイグレーション計画にリスクある？   # ワンショット相談
/advisor-sol off                         # 解除
```

常駐モードでは、実装アプローチの決定前・元に戻しにくい操作の前・同じ失敗が続いたとき・完了判断のときに、作業前に Sol へ相談してから進みます。Codex セッションを `resume` で継続するため、Sol は経緯を覚えたまま助言します。

## 使い分けの目安

```
普段の作業                     → 標準の /advisor fable（常時on）
GPTの視点で一度聞きたい         → /advisor-sol <質問>
大きくて分割できる作業           → /orchestrator（このとき /advisor off）
判断が難所 / Claudeで詰まった    → /orchestrator-sol（同上）
```

## 運用上の注意

- **orchestrator 系を使うときは `/advisor off` を推奨。** サブエージェントはセッションの Advisor 設定を継承するため、Worker 全員が Advisor に相談してコストが膨らみます。
- **`CLAUDE_CODE_SUBAGENT_MODEL` は設定しないでください。** Worker/Verifier の「セッションモデル継承」より優先されてしまいます。
- Sol 系のコストは GPT-5.6 Sol（$5 input / $30 output per 1M tokens）＋ Claude 側のトークンです。`/orchestrator-sol` は往復が多く最も重いので、判断が本当に難しいタスクに絞るのがおすすめです。
- Coordinator のモデルは SKILL.md の frontmatter で静的に決まります（Claude Code の仕様上、呼び出し時の引数では変更できません）。別のモデルにしたい場合は `skills/orchestrator/SKILL.md` の `model:` を書き換えるか、コピーして姉妹スキルを作ってください。
- 常駐モード（on/off）は会話コンテキスト内の指示で実現しています。セッションが非常に長くなると効きが弱まることがあるので、その場合は `on` を再実行してください。

## リポジトリ構成

```
skills/
├── orchestrator/SKILL.md        # Fable 指揮のオーケストレーター
├── orchestrator-sol/SKILL.md    # GPT-5.6 Sol 指揮のオーケストレーター
└── advisor-sol/SKILL.md         # GPT-5.6 Sol の相談役モード
agents/
├── orchestrator-worker.md       # 実行専用 Worker（セッションモデル継承）
└── orchestrator-verifier.md     # 独立検証担当（読み取り専用）
install.sh                       # ~/.claude/ へのコピースクリプト
```

## License

MIT
