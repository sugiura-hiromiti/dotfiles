# Feature API と内部 Composition — 設計原則（Draft）

**目的:** Host・Account・Profile 等が Feature の公開 API を構成し、Feature が内部の実装を自由に組み合わせられるようにする。

## 原則

1. **公開 API は利用側が設定するためのもの。** Host 等による上書きは正規の利用方法であり、Nix module の通常の優先順位で合成される。Feature は最終的な API 値に従う。
2. **Feature は目的と振る舞いを公開し、実装詳細を隠す。** 公開された選択肢を利用するために、Host が内部の `programs.*` や `services.*` を直接編集する必要はない。
3. **内部実装は合成・交換可能にする。** 同じ役割を果たせる実装が複数ある場合、Feature は選択可能な Provider を利用してよい。ただし Provider Registry や用途の階層は必須ではない。実際の交換可能性がないなら直接 Program を使用してよい。
4. **公開 API の意味と実効構成を一致させる。** Feature がある能力の提供を約束するなら、選ばれた実装がその能力を満たす必要がある。矛盾を検出する方法は各 Feature で決める。自動フォールバックは要求しない。
   > [構造による一貫性の保証](./2026-12-03-structural-consistency-design.md) が置き換える: 共通の仕組み（構成子・要求表・寄与表）が報告する
5. **Feature の無効化は、共有 Program の排他的な無効化ではない。** `feature.enable = false` は原則としてその Feature からの構成を停止する。他の利用者が同じ Program を使うことを妨げない。個別の子オプションの `false` が何を禁止・停止するかは、その API の説明で明示する。

## 適用時の確認事項

- 利用者は公開 API だけで、意図した構成差分を表現できるか。
- Feature が要求する振る舞いと、内部の有効な構成は一致しているか。
- Provider を導入する場合、その役割と必要な操作が明確で、代替可能性を説明できるか。
- 無効化時、他の Feature が共有する Program を不必要に壊さないか。
- Feature が権限を制御する場合、どの権限を管理するかと、`false` の保証範囲が明示されているか。

## Provider の選択 API

Feature が利用者に Provider を選ばせる場合は、選択 API を次の形に揃える。基準は desktopIntegration の Browser とする。

- **`provider`:** 各 Provider が自分の名前を足していく enum にする。宣言側は `enum [ ]` とし、各 Provider は型だけを再宣言して名前を足す。知らない名前は型エラーで止まる。
  > [構造による一貫性の保証](./2026-12-03-structural-consistency-design.md) が置き換える: Feature の interface が選択肢を列挙する
- **`selected`:** 読み取り専用の名前にする。Feature が無効なら `null` になる。
- **Provider の情報:** `dotfiles.<種類>Providers.<名前>` に登録し、利用側は `selected` で引く。Provider が Program なら、名前を `dotfiles.programs.<名前>` と一致させる。
- **Program の要求:** 選んだ Provider の Program は `lib.mkDefault true` で要求する。Host が通常の優先度で `false` と書いたら、選択・必要な Program・回避策を示す理由付き assertion で止める。
  > [構造による一貫性の保証](./2026-12-03-structural-consistency-design.md) が置き換える: `mkDefault true` による要求と Feature ごとの理由付き assertion → 要求表と、その共通の assertion
- **`null`:** `provider` に `null` を許すかは Feature ごとに決める。Feature の一部として選ぶもの（Browser・FileChooser）は、`null` で「選ばない」を表す。自分の `enable` を持つ Feature（Terminal）は `null` を許さない。`enable = true` のまま `null` を許しても、`enable = false` と同じ意味にしかならないため。

既存の Terminal と FileChooser は Phase 3 でこの形に揃える（[Phase 3–4 計画](../plans/2026-11-30-media-desktop-integration-phase3-4.md)）。

## この文書で決めないこと

共通 Provider Framework、全 Program の単一所有者、全 Feature の API 形状（上の「Provider の選択 API」を除く）、ターゲット間の設定同期方式、具体的な移行順序は決めない。Home Manager と NixOS は別々に評価されるため、同名オプションを持つことだけで同期されるとはみなさない。

この文書は**設計判断の基準**であり、既存 Nix コードの変更や一律の移行手順を指示するものではない。
