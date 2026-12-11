# GUI セッションへの寄与 — 設計

**状態:** 実装済み。[Phase 3–4 計画](../plans/2026-11-30-media-desktop-integration-phase3-4.md) の「Phase 3 の前」で実装した。検証の結果は Phase 3–4 計画に記す。手順を記した実装計画（`docs/superpowers/plans/2026-12-02-session-contributions.md`）は、実装の後に消した。commit `cf12ece1` で読める。

**基準:** [Feature API と内部 Composition](./2026-11-10-feature-capability-provider-contract-design.md)、[Media / desktopIntegration / fileAssociations リファクタリング設計](./2026-11-21-media-desktop-integration-design.md)

## 問題

- Browser を選ぶと、Niri の自動起動まで決まる。選択を残したまま自動起動だけを止める方法がない。Phase 3 では同じ選択が既定ブラウザにも使われるので、「既定ブラウザは Glide、ただし自動起動はしない」が書けなくなる。
- Niri Program が Terminal Feature・desktopIntegration・上流の `programs.noctalia` を直接読む。Feature が Program を使うのではなく、Program が Feature を読む向きになっている。Niri だけを評価するテストにも、desktopIntegration の import が要る。
- Niri に連携ごとのオプションがある（`terminal.*` が 4 つ、`noctalia.*` が 2 つ）。どれも既定値が寄与元に連動するだけで、Host は使っていない（`niri/default.nix` の TODO「このへん色々なくせそう」）。

## 方針

GUI セッションへの寄与を、名前付きの項目の表 `dotfiles.session` に集める。

- 各 Feature は、自分の寄与を表に足す。足すかどうかは Feature が決める（Browser なら実効選択があるときだけ）。
- Niri Program は表だけを読んで config.kdl に描く。寄与元を知らない。
- Host は項目ごとに止めるか（`enable = false`）、値を上書きする。寄与がない項目に `enable = false` を書いても何も起きないので、Browser を選ばない構成でも同じ Host 設定を使える。

表は Feature ではない。`enable` を持たず、`dotfiles.<種類>Providers` と同じく、寄与する側と描く側をつなぐ共有の場所とする。Home の base module で宣言し、NixOS には置かない。

## API

`dotfiles.session` の 3 つの表は、どれも `attrsOf submodule`（既定 `{ }`）とする。項目は共通に `enable`（既定 `true`）を持つ。

| 表                   | 項目のフィールド                                                                                                   | Niri での形            |
| -------------------- | ------------------------------------------------------------------------------------------------------------------ | ---------------------- |
| `startup.<名前>`     | `command`                                                                                                          | `spawn-at-startup`     |
| `binds.<名前>`       | `key`、`command`、`title`（`nullOr str`、既定 `null`）、`repeat`（既定 `true`）、`allowWhenLocked`（既定 `false`） | `binds` の中の `spawn` |
| `windowRules.<名前>` | `appId`、`floating`（`nullOr bool`、既定 `null`）、`width`・`height`（`nullOr float`、既定 `null`）                | `window-rule`          |

- `command` は、シェルを通さない argv（空でない文字列のリスト）とする。シェルが要る寄与は、自分で `[ "sh" "-lc" コマンド ]` にする。
- `key` は Niri の表記（例: `Mod+T`）をそのまま使う。対応するセッションが Niri だけのため。別のセッションを足すときに見直す。
- `appId` は完全一致で比べる。正規表現にするのは描く側とする。`width`・`height` は出力に対する割合で、`default-column-width` と `default-window-height` になる。
- 寄与する側は、各フィールドを `lib.mkDefault` で定義する。これで Host は通常の優先度で上書きできる。`command` はリストなので、両方が通常の優先度だと連結されてしまう。
- 項目は名前順に描く。Niri の window rule は後のものが先のものを上書きするので、同じ window に当たる rule の優先順も名前で決まる。
- 有効な 2 つの項目が同じ `key` を使うと、Niri は設定ファイル全体を読み込まない。Niri Program は、重複したキーと項目名を示す理由付き assertion で、評価時に止める。

  > [構造による一貫性の保証](./2026-12-03-structural-consistency-design.md) が置き換える: 重複は、表を宣言する base が寄与表の共通の仕組みで報告する

## 寄与

| 寄与元                        | 項目                            | 条件                                                                          |
| ----------------------------- | ------------------------------- | ----------------------------------------------------------------------------- |
| Terminal Feature              | `startup.terminal`              | Terminal が有効                                                               |
| Terminal Feature              | `binds.terminal`                | Terminal が有効                                                               |
| Terminal Feature              | `windowRules.terminal-floating` | Terminal が有効                                                               |
| Browser（desktopIntegration） | `startup.browser`               | 実効 Browser 選択がある                                                       |
| noctaliaShell Feature         | `startup.noctalia`              | Feature が有効、`programs.noctalia.enable`、上流の systemd service を使わない |
| noctaliaShell Feature         | `binds.noctalia-*`（10 個）     | Feature が有効、`programs.noctalia.enable`                                    |

> [構造による一貫性の保証](./2026-12-03-structural-consistency-design.md) が置き換える: noctaliaShell の寄与の条件は、Feature が有効なことだけになる。Feature は上流を読まない。noctalia Program を要求するので、Feature が有効なら `programs.noctalia.enable` も有効で、上流の systemd service を使う option は Program にない

- Terminal は、tiled role の端末を `sh -lc` で起動する行と、同じ端末を開く `Mod+T`（title「Open a Terminal」）を足す。window rule は、floating role の app ID の window を floating で開き、幅 0.8・高さ 0.6 にする。
- Browser は、`browserProviders.<選択>.command` を `sh -lc` で起動する行を足す。
- Noctalia は、`noctalia` を起動する行と、IPC のキー割り当て 10 個を足す。名前は `noctalia-launcher`・`noctalia-clipboard`・`noctalia-session`・`noctalia-notification-clear`・`noctalia-volume-up`・`noctalia-volume-down`・`noctalia-mic-volume-up`・`noctalia-mic-volume-down`・`noctalia-brightness-up`・`noctalia-brightness-down` とする。キーと IPC の内容は、今の Niri の設定と同じにする。

寄与は Niri が有効かどうかを見ない。Niri がなければ表は読まれず、出力も変わらない。

## Niri Program

- 読むのは `dotfiles.session` と自分のオプションだけにする。`dotfiles.features.*`・`dotfiles.browserProviders`・`programs.noctalia` は読まない。
- 有効なら、sessionGui の有無にかかわらず表を描く。単独で有効にした Niri にも、Terminal と Browser の寄与は今までどおり入る。
- config.kdl の置き換え 6 つ（`@browserStartup@` など）を、起動行・window rule・キー割り当ての 3 つにまとめる。置く場所は今と同じにする。
- 消すオプションは、`terminal.enable`・`terminal.startup.enable`・`terminal.floatingWindowRule.enable`・`terminal.keybind.enable`・`noctalia.enable`・`noctalia.startup.enable`。「`noctalia.enable` には `programs.noctalia.enable` が要る」の assertion も消す。どれも宣言ごと消し、明示設定は `does not exist` に任せる。
- 残すのは、`enable`・`absoluteInputOutput` と、設定の配布が無効にされたときの assertion。

  > [構造による一貫性の保証](./2026-12-03-structural-consistency-design.md) が置き換える: 設定の配布を見る assertion は、書き込みの制限で不要になり、消す

## 移行

消すオプションを書いている Host はない（書いているのはテストだけ）。書き換えは次のとおり（`dotfiles.` は省略）。

| 旧                                                         | 新                                                                             |
| ---------------------------------------------------------- | ------------------------------------------------------------------------------ |
| `programs.niri.terminal.startup.enable = false`            | `session.startup.terminal.enable = false`                                      |
| `programs.niri.terminal.keybind.enable = false`            | `session.binds.terminal.enable = false`                                        |
| `programs.niri.terminal.floatingWindowRule.enable = false` | `session.windowRules.terminal-floating.enable = false`                         |
| `programs.niri.terminal.enable = false`                    | 上の 3 つ。端末そのものが要らないなら `features.terminal.enable = false`       |
| `programs.niri.noctalia.startup.enable = false`            | `session.startup.noctalia.enable = false`                                      |
| `programs.niri.noctalia.enable = false`                    | `session.startup.noctalia` と `session.binds.noctalia-*` の各 `enable = false` |

## 振る舞いの変化

- 上流の `programs.noctalia.enable` だけを直接有効にした構成（noctaliaShell Feature なし）では、Niri に Noctalia の起動行とキー割り当てが入らなくなる。Noctalia とセッションの連携は noctaliaShell Feature の振る舞いとし、上流の Program を直接使う構成はその連携を受けない。管理対象の Host は Feature を使うので、変わらない。
- 「`noctalia.enable` には `programs.noctalia.enable` が要る」の assertion は、オプションと一緒になくなる。
- config.kdl の中身は同じだが、空行、`binds` の中の順序（名前順になり、Noctalia が Terminal より前に来る）、字下げと桁揃えの空白が変わる。そのため GUI の構成の drvPath は変わる。

## 受入条件

- **設定は同じ:** すべての Linux の GUI 構成（単独の Home と NixOS に組み込まれた Home）で、Niri Program が差し込む行を正規化して比べると、変更前と一致する。正規化では、行頭と行末の空白を除き、連続する空白を 1 つにし、空行を除き、行を並べ替える。x86_64-linux の構成では、config.kdl 全体を同じ正規化で比べ、`niri validate` も通す。
- **ほかの出力は変わらない:** GUI の構成で、Niri 以外の `home.file`（`xdg.configFile`・`xdg.dataFile` を含む）の source と `home.packages` が変わらない。tty の構成と Darwin の構成は、drvPath が変わらない。
- **自動起動だけを止められる:** `session.startup.browser.enable = false` のとき、`browser.selected` は残り、Browser の起動行だけがなくなる。
- **項目ごとに止められる・上書きできる:** Terminal の 3 項目と Noctalia の各項目を、ほかの項目に影響せずに止められる。Host が通常の優先度で `key` などを書くと、その値が使われる。
- **描き方:** 空白・引用符・バックスラッシュを含む argv、`title`・`repeat`・`allowWhenLocked` の組み合わせ、`floating` と割合の有無を正しく描き、`niri validate` が通る。同じキーを使う 2 項目は評価時に止まる。
- **結合がない:** Niri の module が `dotfiles.features`・`browserProviders`・`programs.noctalia` を参照しない。Niri を評価するテストが desktopIntegration を import しない。

## 非目標

- Niri 以外のセッション（Darwin の OmniWM など）での描画と、セッション間で共通のキー表記。
- `spawn` 以外の Niri の action と、任意の KDL を足す手段。表にない設定は、今までどおり config.kdl に書く。
- config.kdl に直接書かれたキー割り当てと、表のキーとの重複の、評価時の検出（テストの `niri validate` に任せる）。
  > [構造による一貫性の保証](./2026-12-03-structural-consistency-design.md) が置き換える: 全構成の build で、niri Program が生成した設定を `niri validate` で検証する
- NixOS 側の表と、Home と NixOS の同期。
