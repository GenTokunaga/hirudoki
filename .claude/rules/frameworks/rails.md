---
paths: ["app/**/*.rb"]
---
# Rails Rules

## Principles

- 許可リスト優先(`skip_before_action`等は`except`でなく`only` / アクション追加時の設定漏れ防止)
- DB側で処理(列値取得は`map`より`pluck` / 集計は`group`・`count` / 一覧取得は必ず`order`を付与)
- 関連はpreload (`eager_load`でなく`preload` / preload済みに`exists?`・`count`でなく`present?`・`size`)
- bangメソッドで失敗を顕在化(`create!`/`update!`/`destroy!` / seed・スクリプトも`create!`)
- 大量データは`find_each` (メモリ枯渇防止)
- 安全なデータ取得(オブジェクト取得はログインユーザー起点 / 権限チェック漏れはPundit等で検知)
- DBレベルの整合性(NOT NULL制約・ユニークインデックス / 複数レコード更新はトランザクションで囲む)
- コントローラは薄く(リクエスト処理とレスポンス準備に限定 / データ操作のロジックはモデルへ委譲)
- namespaceで責務分離(ユーザー種別ごとにnamespaceを分け権限分岐を減らす / 基底コントローラ`Admins::ApplicationController`を継承)
- RESTfulルーティング(`resources` / ユーザーから単一のリソースは単数`resource`でidなしURL / ネストは`module`オプションで配置と対応)
- ビューはロジックを持たない(ActionViewヘルパー / Model / Decorator / ViewComponentへ移動 / コンポーネントのルート要素は1つ・マージンは親側)
- 日時は`I18n.l`でフォーマット(表記揺れ・国際化対応)
- 環境依存値は外部化(`Rails.env`分岐でなく環境変数 / `credentials.yml.enc`)
- YAGNIと単一責任(将来予測の過剰実装を避ける / 抽象的な`check_xxx`でなく結果が分かる具体名)

## Examples

詳細なRailsレビュー観点は`.claude/rules/review/rails.md`を参照。
