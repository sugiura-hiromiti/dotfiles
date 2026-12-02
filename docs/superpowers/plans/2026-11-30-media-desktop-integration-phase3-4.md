# Media / desktopIntegration / fileAssociations リファクタリング後続計画（Phase 3–4）

**前提:** [設計仕様](../specs/2026-11-21-media-desktop-integration-design.md) を提供契約の正とし、[Phase 1–2 の実装計画](./2026-11-21-media-desktop-integration-refactor.md) の完了後に着手する。本計画で導入する API の名前と型（fileAssociations、`handlers` の拡張点、Terminal Provider の Desktop ID、Emacs の Server 提供条件など）は着手前に本計画で確定する。

## Phase 3 の前 — Phase 1–2 のレビュー対応

### `media.programs` の撤去

Phase 4 に置いていた `media.programs` の撤去を前倒しする。Darwin で効いていた要求は Glide だけだった（Krita の Program は Linux 限定で、Darwin の Krita は Homebrew cask から入る）。

**対象:** `nix/modules/home/features/media.nix`、`nix/modules/home/programs/krita/default.nix`、`nix/profiles/variants/desktop-integration/home.nix`、`nix/tests/home/media.nix`、`nix/tests/system/desktop-integration.nix`。

- `media.programs` を宣言ごと削除し、Linux で定義を止めていた assertion（`highestPrio` の判定）も外す。明示設定は Linux・Darwin とも `does not exist` で止まり、「削除するオプションは宣言ごと消す」の例外がなくなる。
- Darwin の Glide は、gui セッションの variant が `dotfiles.programs.glide.enable` を mkDefault で直接要求する。Phase 4 で `browser.provider` 経由に置き換える。
- Krita の Program に Linux 限定の assertion を足す。Darwin で `media.graphics.krita.enable` を ON にすると、黙って何もしないのではなく理由付きで止まる。
- `nix/tests/home/media.nix` は仮の option ではなく本物の Krita Program を読む。`media.programs` の定義を調べていたケースは、宣言が存在しないことの確認に置き換える。

**受入条件:** Home・NixOS・nix-darwin の全構成で、drvPath が変更前と一致する（Darwin の Krita の要求は何も出力していなかった）。Darwin の 4 Home は Glide を要求し、Krita を要求しない。

### Terminal の Program 要求

Terminal Feature は、選んだ Provider の Program を通常の優先度の `true` で要求していた。Host が `dotfiles.programs.kitty.enable = false` と書くと定義衝突になる。Phase 1–2 計画の「Program は `lib.mkDefault true` で要求する」の漏れで、Task 3 の Niri と同じ失敗。

**対象:** `nix/modules/home/features/terminal.nix`、`nix/tests/home/terminal.nix`（新規、`terminal-home`）、`nix/checks.nix`。

- Provider の Program を `lib.mkDefault true` で要求し、Host の通常の false には理由付き assertion で応じる。メッセージは Browser と同じく、選択・必要な Program・回避策を示す。
- `provider` / `selected` の形は変えない（Phase 3 で揃える）。

**受入条件:** Host の通常の false が勝ち、assertion が理由を示す（`terminal-home`）。全構成の drvPath が変更前と一致する（端末の Program を定義するのは各 Program と Terminal Feature だけ）。

### セッションへの寄与（自動起動・キー割り当て・window rule）

Browser を選ぶと、Niri の自動起動まで決まっていた。Phase 3 で Browser の選択が既定ブラウザにも使われる前に、自動起動を選択から切り離す。あわせて、Niri が Terminal・desktopIntegration・Noctalia を直接読む結合と、Niri の連携ごとのオプション（`niri/default.nix` の TODO）を片付ける。

設計は [セッションへの寄与の設計](../specs/2026-12-02-session-contributions-design.md)、手順は [実装計画](./2026-12-02-session-contributions.md) に置く。

**結果:** 実装済み。

- Linux の GUI 10 構成（単独の Home 4、NixOS に埋め込んだ Home 6）で、差し込む行を正規化した集合、Niri 以外の配布ファイル、パッケージが変更前と一致した。
- x86_64 の GUI 4 構成では、config.kdl 全体を正規化して変更前と一致し、`niri validate` を通った。aarch64 は build できないので、差し込む行だけを比べた。
- tty の Home と NixOS、Darwin の 18 構成は、drvPath が変更前と一致した。
- `nix flake check --no-update-lock-file path:.` が通った。

## Phase 3 — 独立 fileAssociations Feature と Linux adapters

**対象:** `nix/modules/home/features/media.nix`、`nix/modules/home/features/file-associations/`（新規、内部 Linux adapter 含む）、`desktop-integration/{mime-apps,portal,termfilechooser}.nix`、Feature の import / variant 構成、Browser 共通設定、関連テスト、`nix/modules/home/programs/{yazi,mpv}/default.nix`、`nix/modules/home/features/terminal.nix` と Terminal Provider。

### 実装・移行

- fileAssociations と Linux adapter を追加し、gui セッションの Linux Home の既定として独立に mkDefault 有効化する（置き場所の variant は着手時に決める。Darwin では有効化しない）。旧 media.mimeApps / desktopIntegration.mimeApps と管理対象 Host の利用者向け直接指定を一括移行。詳細 API 型を確定し、設計の合成順と提供条件を適用する。
- mpv Program に画像 MIME 追加登録を実装し、固定版 Desktop Entry・表示確認に基づく有限の対応型集合を明示・自動双方に使用。
- `fileAssociations.handlers` と `autoDefaults.enable` の description に、明示 handler が Program を要求し、その Program の提供で他カテゴリの自動既定にも波及すること（止めるには autoDefaults OFF）を明記する。
- Terminal と FileChooser の選択 API を、[契約の設計書](../specs/2026-11-10-feature-capability-provider-contract-design.md) の「Provider の選択 API」（Browser の形）に揃える。
  - Terminal は、`provider` を `str` から、各 Terminal Program が名前を足す enum にする（`null` は許さない）。`selected` は Provider の属性セットから名前に変え、無効時は `null` にする。Provider の情報は `terminalProviders.${selected}` で引くように、利用側（`termfilechooser.nix`、Terminal Feature のセッションへの寄与、テスト）を書き換える。
  - FileChooser は、読み取り専用の `fileChooser.selected` を足す。`portal.selectedProviders` は Portal 用のまとめとして残す。
- Terminal Provider の Desktop ID を xdg.terminal-exec に渡し、Yazi Provider の enable 要求を mkDefault にする。Emacs の Server 提供条件を Org Protocol と textEditor で共有する。
- Browser 別 Web Playback adapter を実装し、Linux の旧 media.firefoxIntegration を移行。Darwin 旧経路は Phase 4 まで維持。

### 受入条件

**独立構成:** Media-only（TTY / Terminal OFF 含む）、desktopIntegration-only、fileAssociations-only、gui セッションの既定、個別 Program ON/OFF の評価で依存循環・暗黙の他 Feature 要求がないこと。desktopIntegration OFF で provider=glide が残っても Browser 由来の自動4種・Web Playback が停止し、独立 Glide と明示 Browser handler は成立。Browser null も確認。明示 `handlers.browser` が `browser.provider` と異なる場合（例: provider=glide、handlers.browser=qutebrowser）は、明示 handler がその Program を mkDefault で要求して既定 Browser になり、Host の通常 false では理由付き assertion に到達すること。

**選択 API:** Terminal・Browser・FileChooser の `provider` / `selected` が契約の形（enum・名前・無効時 `null`）になっていること。Terminal の知らない名前は型エラーで止まり、Terminal OFF で `selected` が `null` になる。`fileChooser.selected` は desktopIntegration OFF または provider = null で `null` になる。

**mpv:** Linux GUI・自動既定 ON・競合なしの Fixture を共通前提とする。

| 構成                           | 既定結果                       |
| ------------------------------ | ------------------------------ |
| media.mpv OFF + 明示 video=mpv | video 明示、audio / image 自動 |
| 独立 mpv ON                    | 3カテゴリ自動                  |
| 最終 OFF / package null        | 自動なし、明示要求はエラー     |
| autoDefaults OFF + 明示 video  | 動画のみ                       |

IFD 禁止で標準・契約を満たす明示カスタム・overlay の同等性を評価。標準最終パッケージの bin/mpv と mpv.desktop をビルド検査する。録画用 Web Playback Fixture も提供契約を満たす。Program の Added Associations は fileAssociations / autoDefaults OFF でも維持。Added Associations / Default Applications、GIO 既定・登録照会と実際の PNG / JPEG 表示、対応動画・音声の代表例を検証する。

**合成・共存:** 外部寄与なしの Fixture と共存 Fixture を区別する。

| 入力                                                                                    | 期待結果                                                                        |
| --------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------- |
| handlers.browser=glide + linux.mime."text/html" = ["reader.desktop" "fallback.desktop"] | HTML は reader → fallback、XHTML・HTTP・HTTPS は Glide                          |
| video/* = mkForce "chosen.desktop" + 外部 video/mp4 = mkDefault "external.desktop"      | WebM は chosen、MP4 は external（text/* と text/html も確認）                   |
| HTML chosen + HTML/PDF を提供する defaultApplicationPackages                            | HTML は chosen → from-package、PDF は from-package。複数 package の末尾順も確認 |
| Radicle ON + fileAssociations OFF                                                       | rad の設定値保持。他の出力要求なしは生成なし、xdg.mimeApps.enable=true なら生成 |

競合するシステム規則の実効値は OS / XDG の適用確認として検証。外部独立寄与を削除しない。

**Emacs:** 通常 Home 入口で Media / desktopIntegration OFF・Emacs ON と fileAssociations ON/OFF を評価。未生成 org-protocol.desktop への自動規則なし。サービスのみ / client のみ / 両方 ON と Server 起動経路の有無を比較し、text/plain の条件を検証。明示 textEditor は autoDefaults OFF でも適用、依存の明示 OFF で理由付きエラー。サービス・client ON かつ socketActivation / startWithUserSession 両方 OFF も負例。Org Protocol の既定 OFF / 明示エラーを確認。Server 未起動・socket 待受中に生成 Desktop Entry から URL が Org handler に届くこと、初回の実ファイルが Emacs バッファに届くことを別々に検証。セッション起動経路も確認する。

**Yazi:** GUI 端末経路ありの明示 directory= yazi から Program が提供され、Host の通常 false で理由付き assertion に到達すること。Yazi 未提供なら inode/directory / text/uri-list 自動規則なし（旧動作からの変更）。Yazi と terminal-exec の enable=true / package=null を個別・両方で検証し、外部提供なしなら自動既定なし・明示エラー（型エラーで隠さない）。Kitty / Alacritty / WezTerm の Desktop Entry・子コマンド起動、GIO の既定・登録・実際のディレクトリ引き渡しを検証する。

**Web Playback:** Browser なし / adapter なし / mpv なしで既定 OFF・明示 ON エラー、独立 mpv で成立。契約を満たす録画用 finalPackage への URL 到達、OFF / Browser 切替後の設定撤去を検証する。Firefox 新規プロファイルで ff2mpv が有効となり Browser 操作で送信できること（native host 直接呼出しのみでは不可）。Qutebrowser は `,m` で現在 URL を最終 mpv へ渡す。Phase 2 Portal / wrapper の回帰テストを維持。

## Phase 4 — Darwin adapters と旧経路撤去

**対象:** `desktop-integration.nix`、`desktop-integration/org-protocol.nix`、独立 `file-associations/` の Darwin adapter、FileChooser の内部 adapter、`nix/modules/home/programs/emacs/darwin-app.nix`、`nix/profiles/variants/desktop-integration/home.nix`、`media.nix`、Browser Program、Darwin Home テスト、`nix/tests/home/media.nix`、`nix/ci/default.nix`。

- gui セッションの Darwin Home でも、既定で desktopIntegration を有効にし Browser に Glide を選ぶ（`variants/desktop-integration/home.nix` の Linux 限定条件を外し、Darwin の Glide の直接要求を消す。fileAssociations は有効化しない）。FileChooser の null は無寄与、Provider の指定は理由付きエラー。Org Protocol は既定 OFF、明示 ON はエラー。`fileAssociations.autoDefaults.enable` は Darwin で既定 OFF、明示 ON は理由付き未対応エラー。XDG Portal / MIME / Desktop Entry を生成しない。
- Darwin fileAssociations adapter と activation DAG を導入し、registerEmacsApp の duti -s を移す。`copyApps` → `registerEmacsApp` → 既定設定ノード（新規）の順と、独自の登録ノードを持つ Provider があればその依存を、生成 activation で確認する。新規ユーザーで初回要求・必要な OS 同意の承認後の実効値確認を分け、未承認・拒否を成功扱いしない。

### 実機・生成物の受入条件

| 対象                                      | 確認                                                                                                                                                                                |
| ----------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Emacs 単独、fileAssociations 未指定 / OFF | 新規ユーザーで旧3種 UTI を設定しない                                                                                                                                                |
| fileAssociations ON + handlers 未指定     | 既定設定を変更しない（自動既定なし）                                                                                                                                                |
| `autoDefaults.enable` を明示 ON           | 理由付き未対応エラー                                                                                                                                                                |
| 明示 textEditor=emacs                     | 初回 activation で要求、承認後に3種 UTI を個別照会                                                                                                                                  |
| Emacs ON + 別 editor                      | Fixture の公開 handlers.textEditor="test-editor" から登録済みテストアプリを選択、再 activation 後も3種が別 Bundle ID のまま。テスト Provider は本番に混ぜない                       |
| Browser 切替                              | 明示 `handlers.browser` を切り替え、HTML / XHTML / HTTP / HTTPS をそれぞれ承認後に実効照会                                                                                          |
| mpv                                       | 標準 .app の Bundle ID と動画・音声登録をビルド検証。明示 video/audio の既定設定、画像の明示は理由付き未対応エラー                                                                  |
| Qutebrowser                               | 独立 Fixture の選択と Web Playback ON、,m から finalPackage の実行ファイルへ URL 到達。明示選択は理由付きエラー、関連付け OFF / 他 Provider 選択でも Program と Web Playback は維持 |
| Glide                                     | 4 Home 全件で Glide.app、使用プロファイルの ff2mpv、manifest allowed_extensions と拡張 ID の一致、URL が最終 mpv へ到達                                                             |

テスト用 editor は実ファイルを受け取れる登録済みアプリを用いる。Qutebrowser の文書型・URL スキーム登録と OS 経由の URL 受け取りは将来の関連付け対応時に検証する。Darwin 切替と同時に media.firefoxIntegration の旧経路を撤去する（`media.programs` は Phase 3 の前に撤去済み）。

### 必須 Darwin Home ビルド

nix/ci/default.nix の通常 PR・全体ビルドの macos-14 を macos-latest へ変更し、ワークフローを再生成する。実ジョブが aarch64-darwin であることを確認する（着手前に独立実施可）。移行 PR は代表1件でなく以下の4件を macOS runner で必須とする。

```sh
nix build --no-update-lock-file \
  '.#checks.aarch64-darwin.build-home-aarch64-darwin-a--account-a--theme-light' \
  '.#checks.aarch64-darwin.build-home-aarch64-darwin-a--account-a--theme-dark' \
  '.#checks.aarch64-darwin.build-home-aarch64-darwin-hiromichisugiura--account-hiromichisugiura--theme-light' \
  '.#checks.aarch64-darwin.build-home-aarch64-darwin-hiromichisugiura--account-hiromichisugiura--theme-dark'
```

4件の生成物検証と macOS 実機操作は別の受入条件。runner image 更新は許容し Nix inputs の固定と区別する。

## 完了条件

`nix/tests/home/desktop-integration-mime.nix`（移行後の独立 Feature テストを追加）と Darwin テストを更新して `nix/checks.nix` に登録する。
