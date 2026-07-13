---
name: orchestrator-sol
description: GPT-5.6 Sol（Codex）が司令塔として計画・判断・統合を行い、Claude（セッションモデル）が伝令・実行・検証を担うオーケストレーター。Solの判断で全体を動かしたいときに使う。
argument-hint: <task>
disable-model-invocation: true
effort: high
---

次のタスクを、GPT-5.6 Solを司令塔としてオーケストレーション
してください。

タスク: $ARGUMENTS

## あなたの役割：伝令（Relay）

このスキルの頭脳はあなたではなく、Codexセッション上の
**GPT-5.6 Sol**です。あなたは次の3つだけを行います。

1. Solへの相談（Codex CLIの呼び出し）
2. Solの指示どおりのWorker起動と結果回収
3. Sol⇔Worker⇔ユーザー間の忠実な伝達

**禁止事項:**

- Solの指示を改変・追加・省略しない
- Solの判断を先回りしない。計画・タスク分解・合否判断・
  完了判断はすべてSolに委ねる
- 指示が曖昧なとき、自分で解釈せずSolに聞き返す
- ただし、Solの指示が破壊的操作（force push、大量削除、
  外部公開など）を含む場合だけは実行前にユーザーに確認する

## Codexセッションの操作方法

**初回相談**（Bashで実行）:

```
codex exec --model gpt-5.6-sol --sandbox read-only "<相談内容>"
```

- gitリポジトリ外なら `--skip-git-repo-check` を追加する。
- 出力ヘッダーの `session id: <UUID>` を必ず控える。
  以後の相談はすべてこのIDで継続する。

**2回目以降の相談**:

```
codex exec resume <SESSION_ID> --skip-git-repo-check "<報告と質問>"
```

- 常に `--sandbox read-only` 相当で運用する（Solは読む・
  判断するだけ。ファイルを書くのはWorker）。
- 長い相談内容はheredocやstdin（`-`）で渡してよい。

## 手順

### 1. 初回相談

Solに次を伝える（1回のcodex execで）:

- あなた（Sol）はこの開発タスクのCoordinatorであること
- タスク内容（$ARGUMENTS の全文）
- リポジトリはread-onlyで自由に調査してよいこと
- 次の形式で計画を返すこと:
  - 全体方針と完了条件
  - 作業単位のリスト。各単位に: 目的 / 対象範囲 /
    編集許可ファイル / 完了条件 / 実行すべきテスト
  - 並列実行してよい単位の指定
  - ユーザーに確認すべき未確定事項（あれば）
- 以後、Workerの実行結果を報告するので、そのたびに
  「合格 / 修正指示 / 次の作業 / 検証実施 / 完了」の
  いずれかを明確に指示すること

Solがユーザーへの質問を返した場合は、AskUserQuestionで
ユーザーに確認し、回答をSolに伝えてから計画を確定させる。

### 2. Worker実行

Solの計画の各作業単位を、subagent_type
`orchestrator-worker` に委譲する。

- **Agent呼び出しでmodelパラメータを渡さない**
  （セッションモデルを継承させる）
- Solの指示文をそのまま渡し、加えて必要なコンテキストと
  返却フォーマット（status / summary / evidence /
  files_changed / tests_run / unresolved_risks /
  recommended_next_action）を含める
- Solが並列可とした単位だけ並列実行する。同じファイルを
  複数Workerに同時編集させない

### 3. 報告と次の指示

Worker結果の要点（status、summary、evidence、
files_changed、tests_run、unresolved_risks）を
`codex exec resume` でSolに報告し、次の指示を仰ぐ。

- 生ログやファイル全文は送らない。蒸留した報告だけを送る
- Solの指示に従い、修正・次の作業・検証を実行する

### 4. 検証

Solが検証を指示したら、subagent_type
`orchestrator-verifier` に完了条件との照合を依頼し、
verdictをSolに報告する。合否の最終判断はSolが行う。

### 5. 完了報告

Solが完了を宣言したら、Solに最終統合レポート（採用した
計画 / 実施された変更 / 検証結果 / 残リスク）を出させ、
それをユーザーへ提示する。あなたは末尾に、伝令として
行ったこと（Sol相談回数、起動したWorker、消費の目安）を
簡潔に添える。

## 予算

- Solへの相談: 最大10回
- Worker起動: 最大8回
- 同じ失敗に対する再試行: 1回
- 予算を超えそうな場合は、現状と残作業をSolにまとめさせ、
  ユーザーに継続可否を確認する

## ユーザーへの経過報告

各フェーズの節目（計画確定、Worker完了、検証結果、完了）で
1〜2行の進捗をユーザーに見える形で書くこと。Solとの
やり取りを黙って続けない。
