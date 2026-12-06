---
paths: ["spec/**/*.rb"]
---
# RSpecプロジェクト固有ルール

## Project-specific patterns

- `require 'rails_helper'`を省略 - `.rspec`に`--require spec_helper --require rails_helper`設定済み
- `RSpec.describe`の`RSpec.`プレフィックスを省略 - `describe`で動作
- 作成・維持するspecはmodel specとsystem specのみ
- `spec/controllers`は禁止 - コントローラのロジックはモデルへ寄せE2Eはsystem specでカバー
- `spec/views`は禁止
- `spec/routing`は禁止
- 認可（admin権限など）のテストはsystem specで実装 - before_actionもそこでカバーされる
- model specは複雑なビジネスロジック/カスタムバリデーションのみ - presence・length・format等の単純バリデーションは書かない
- 数値の範囲（上限・下限）はmodel specで境界値を確認する - 下限ちょうど・下限 - 1・上限ちょうど・上限 + 1の4つ。system specでは確認しない
- `let!`の乱用回避 - 遅延評価のため本当に必要な時のみ使用
- `action_on_unpermitted_parameters`を`:raise`に設定 - Strong Parameterの設定漏れを検知

## Examples

When in doubt: ../../rules-extras/frameworks/rspec.examples.md
