# Proposal: add-ios-release-spec

## Why
- このテンプレートの本体である iOS のリリース基盤（bootstrap / 署名 / CI / 配布）に spec が無く、「仕様が正」が成り立っていない。

## What Changes
- capability `ios-release` を新設し、**現在の実装のふるまい**を要件として書き起こす。コードは変えない。

## 合意してほしい点
- ここに書いたふるまいを「仕様」として固定してよいか。特に配布の起点（タグと手動実行だけ）は、`release/ios/policies/release-policy.md` の表（main への push で TestFlight、`v*` で App Store）と違う。spec は実装に合わせた。ポリシー側を直すか、実装を変えるかは判断が必要。

## Impact
- プラットフォーム: ios
- Spec: `ios-release`（新規）
- Code / CI / 署名: 変更なし
