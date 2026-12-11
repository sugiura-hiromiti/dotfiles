# Media / desktopIntegration / fileAssociations リファクタリング後続計画（Phase 3–4）

**前提:** [設計仕様](../specs/2026-11-21-media-desktop-integration-design.md) を提供契約の正とし、Phase 1–2（実装済み）の後に着手する。本計画で導入する API の名前と型（fileAssociations、`handlers` の拡張点、Terminal Provider の Desktop ID、Emacs の Server 提供条件など）は着手前に本計画で確定する。

選択・要求・確かめ方は [構造による一貫性の保証](../specs/2026-12-03-structural-consistency-design.md) に従う。この計画は、その移行の 7 段で書き換えた（variant の記述を Host に、`mkDefault` による要求を要求表に、値のテストによる受入条件を構造と全実構成への検査に置き換えた）。

- 選択（Feature の有効化と Provider の選択）は Host が書く。target に依らない option は Host の `common.nix`、target 固有の option は `<target>.nix` に書く。
- Feature は、必要な Program と Feature を要求表（`requestedBy`）で要求する。Host の `enable = false` は定義の衝突なしに勝ち、要求が残っていれば、共通の assertion が要求元と理由を示して止める。
- Feature の interface は全 target で宣言し、Provider の選択肢を列挙する。Provider の Program は登録表に自分を登録するだけにする。GUI が要る Feature・Program はそれを宣言し、tty の構成では `active` が false になる。対応しない platform で有効にすると、構成子の `platforms` が理由を示して止める。
- Feature・Program・Host の option の値を確かめる手書きのテストは書かない。受入条件は、構造（型・構成子・要求表・寄与表）、全実構成への検査（build と、build 時の検証）、実際に動かして確かめること（`nix/tests/behavior/` のテストか実機）で満たす。保証するのは、実構成が使う組み合わせだけ。

## Phase 3 の前 — Phase 1–2 のレビュー対応

### `media.programs` の撤去

**結果:** 実装済み。

Phase 4 に置いていた `media.programs` の撤去を前倒しした。Darwin で効いていた要求は Glide だけだった（Krita の Program は Linux 限定で、Darwin の Krita は Homebrew cask から入る）。

- `media.programs` は宣言ごと削除した。明示設定は Linux・Darwin とも `does not exist` で止まり、「削除するオプションは宣言ごと消す」の例外がなくなった。
- Darwin の Glide は、Darwin の Host の `home.nix` が `dotfiles.programs.glide.enable` で直接有効にする。Phase 4 で `browser.provider` 経由に置き換える。
- Krita の Program は Linux だけに対応する（構成子の `platforms`）。Darwin で `media.graphics.krita.enable` を ON にすると、黙って何もしないのではなく理由付きで止まる。

実装した時は、Darwin の Glide を gui セッションの variant が `mkDefault` で要求し、Krita を Program の assertion で止め、`media.programs` がないことを値のテスト（`nix/tests/home/media.nix`）で確かめていた。構造による一貫性の保証の移行で、variant を Host に、assertion を構成子の `platforms` に置き換え、値のテストを消した。

### Terminal の Program 要求

**結果:** 実装済み。今は要求表に置き換わっている。

Terminal Feature は、選んだ Provider の Program を通常の優先度の `true` で要求していた。Host が `dotfiles.programs.kitty.enable = false` と書くと、定義衝突になっていた（Task 3 の Niri と同じ失敗）。

- Terminal Feature は、選んだ Provider の Program を要求表で要求する（`requestedBy.terminal`）。Host の `enable = false` は定義の衝突なしに勝ち、共通の assertion が要求元と理由を示して止める。
- `provider` / `selected` の形は変えていない（Phase 3 で揃える）。

実装した時は、Program を `lib.mkDefault true` で要求し、Host の false を Feature の assertion で止め、値のテスト（`terminal-home`）で確かめていた。構造による一貫性の保証の移行で、要求表とその共通の assertion に置き換え、テストを消した。

### セッションへの寄与（自動起動・キー割り当て・window rule）

Browser を選ぶと、Niri の自動起動まで決まっていた。Phase 3 で Browser の選択が既定ブラウザにも使われる前に、自動起動を選択から切り離す。あわせて、Niri が Terminal・desktopIntegration・Noctalia を直接読む結合と、Niri の連携ごとのオプション（`niri/default.nix` の TODO）を片付ける。

設計は [セッションへの寄与の設計](../specs/2026-12-02-session-contributions-design.md) に置く。

**結果:** 実装済み。

- Linux の GUI 10 構成（単独の Home 4、NixOS に埋め込んだ Home 6）で、差し込む行を正規化した集合、Niri 以外の配布ファイル、パッケージが変更前と一致した。
- x86_64 の GUI 4 構成では、config.kdl 全体を正規化して変更前と一致し、`niri validate` を通った。aarch64 は build できないので、差し込む行だけを比べた。
- tty の Home と NixOS、Darwin の 18 構成は、drvPath が変更前と一致した。
- `nix flake check --no-update-lock-file path:.` が通った。

## Phase 3 — 独立 fileAssociations Feature と Linux adapters

**対象:** `nix/modules/home/features/media.nix`、fileAssociations Feature（新規。interface は `nix/modules/shared/features/file-associations.nix`、実装は `nix/modules/home/features/file-associations.nix` と、内部 Linux adapter を含む `file-associations/`）、`desktop-integration/{mime-apps,file-chooser}.nix`、termfilechooser Program、Browser 共通設定、`nix/modules/home/programs/{yazi,mpv}/default.nix`、Terminal Feature（`nix/modules/{shared,home}/features/terminal.nix`）と Terminal Provider、Host の `common.nix`・`home.nix`（fileAssociations と Terminal の選択）。

### 実装・移行

- 独立の fileAssociations Feature と Linux adapter を追加する。Feature は GUI が要ることを宣言し（tty の構成では `active` が false）、`platforms` は Linux にする（Darwin は Phase 4 で足す）。Linux の Host が `common.nix` で有効にする。旧 media.mimeApps / desktopIntegration.mimeApps と管理対象 Host の利用者向け直接指定を一括移行。詳細 API 型を確定し、設計の合成順と提供条件を適用する（外部の独立した寄与は消さない）。
- mpv Program に画像 MIME 追加登録を実装し、固定版 Desktop Entry・表示確認に基づく有限の対応型集合を明示・自動双方に使用。
- `fileAssociations.handlers` と `autoDefaults.enable` の description に、明示 handler が Program を要求し、その Program の提供で他カテゴリの自動既定にも波及すること（止めるには autoDefaults OFF）を明記する。
- Terminal と FileChooser の選択 API を、[契約の設計書](../specs/2026-11-10-feature-capability-provider-contract-design.md) の「Provider の選択 API」（Browser の形）に揃える。選択肢は、各 Provider が足すのではなく、Feature の interface が列挙する。
  - Terminal は、`provider` を `str` から enum にする（`null` は許さない）。enum は interface（`nix/modules/shared/features/terminal.nix`）で宣言するので、Host は選択を `home.nix` から `common.nix` に移す。知らない名前は型が止めるので、`unknown terminal provider` の assertion を消す。`selected` は Provider の属性セットから名前に変え、無効時は `null` にする。Provider の情報は `terminalProviders.${selected}` で引くように、利用側（`file-chooser.nix` が termfilechooser Program に渡す Terminal のコマンド、Terminal Feature のセッションへの寄与）を書き換える。
  - FileChooser は、読み取り専用の `fileChooser.selected` を足す。Portal の選択は、今までどおり session の portal の寄与表（`dotfiles.session.portals`）に入る。
- Terminal Provider の Desktop ID を xdg.terminal-exec に渡す。Yazi が要る選択（FileChooser の termfilechooser、fileAssociations の directory の handler）をした Feature は、yazi Program を要求表で要求する（desktopIntegration は移行でそうなった）。`inode/directory` と `text/uri-list` の自動規則は、Yazi を提供する構成でだけ作る（今は desktopIntegration が常に書いている。旧動作からの変更）。Emacs の Server 提供条件を Org Protocol と textEditor で共有する。
- Browser 別 Web Playback adapter を新しく作る。旧 `media.firefoxIntegration` は、構造による一貫性の保証の移行で移さずに消した。今は firefox Program が ff2mpv の拡張と native host（`ff2mpv-rust`）を自分で入れ、実構成の Glide には ff2mpv がない。firefox Program の ff2mpv を adapter に移すかは、API の名前と型と一緒に決める。Darwin では、Phase 4 で Browser を選べるようになってから効く。

### 受入条件

保証するのは実構成が使う組み合わせだけで、次の 3 つで満たす。実構成が使わない組み合わせの構成（Media だけを選んだ構成、desktopIntegration を有効にして Browser を選ばない構成、desktopIntegration なしで Browser を選んだ構成、Alacritty・WezTerm・Qutebrowser、mpv・Yazi・terminal-exec の package null、明示カスタム・overlay の mpv、Emacs のサービス・client・起動経路を個別に変えた構成、Program を個別に ON/OFF した構成、外部の寄与（Radicle など）や `defaultApplicationPackages` との共存など）は確かめない。合成の規則（自動既定と、明示 handler・外部の寄与・`defaultApplicationPackages` との合成）も、実構成の組み合わせを動かして確かめるだけにし、偽の入力で確かめるテストは足さない。

**構造:**

- Feature は、必要な Program と Feature を要求表で要求する。明示 handler は、`browser.provider` と違う Program でも（例: provider=glide、handlers.browser=qutebrowser）、その Program を要求して既定にする。directory の handler の Yazi、Web Playback の mpv も同じ。Host の `enable = false` は、共通の assertion が要求元と理由を示して止める。
- Feature は `enable` を書けない（層の包み方が止める）ので、要求はすべて要求表を通り、暗黙の要求はない。要求は循環させない。循環は、Host が循環のどの Feature の `enable` も書かない構成の評価を infinite recursion で止めるが、どれかを書いた構成では止めない（その `enable` が要求から既定値を取らないため）。
- Terminal・Browser・FileChooser の `provider` は、Feature の interface が選択肢を列挙する enum（Browser と FileChooser は `null` も許す）で、知らない名前は型が止める。`selected` は名前で、無効時は `null`。
- fileAssociations は上流の `xdg.mimeApps` を書けない（層の包み方が止める）ので、base の MIME の寄与表（`dotfiles.mimeApps.defaultApplications`）に寄与する（仕様の「Feature が触れてよい上流」）。
- Program の追加登録（Added Associations）は Program が書く。Program は `dotfiles.features` を読めない（層の包み方が止める）ので、追加登録は fileAssociations と autoDefaults に依らない。

**全実構成への検査:**

- 全実構成を build する（`build-*`）。mpv Program は、生成した `mpv.conf` を build 時に mpv に読ませる。
- 足す生成物の検証（mpv の標準の最終パッケージの `bin/mpv` と `mpv.desktop` など）は、その Program の build に入れ、全実構成の build で走らせる。
- 振る舞いを変えない変更は、前後の drvPath を比べて、違いをすべて説明する。

**動かして確かめる:** `nix/tests/behavior/` のテスト（VM、偽のコマンドでのスクリプト実行）か実機で、実構成の組み合わせを確かめる。

- mpv: Added Associations / Default Applications、GIO の既定・登録の照会と、実際の PNG / JPEG の表示、対応する動画・音声の代表例。
- MIME の既定: 競合するシステムの規則があるときの実効値は、OS / XDG が適用した結果として確かめる。
- Emacs: Server 未起動のときと socket 待受中に、生成した Desktop Entry から URL が Org handler に届くこと、初回の実ファイルが Emacs のバッファに届くことを、別々に確かめる。セッションの起動経路も確かめる。
- Yazi: Kitty の Desktop Entry と子コマンドの起動、GIO の既定・登録、実際のディレクトリの引き渡し。
- Web Playback: 録画用の偽の mpv（契約を満たす `finalPackage`）へ URL が届くこと。Firefox 系の Browser（実構成では Glide）の新規プロファイルで ff2mpv が有効になり、Browser の操作で送れること（native host の直接呼び出しだけでは不可）。
- termfilechooser のラッパーのテスト（`behavior-termfilechooser-wrapper`）を維持する。

## Phase 4 — Darwin adapters と旧経路撤去

**対象:** desktopIntegration Feature（`nix/modules/{shared,home}/features/desktop-integration.nix`。interface の `platforms` を含む）、`desktop-integration/org-protocol.nix`、fileAssociations の Darwin adapter と既定設定ノードの書き手（base か新設の Program）、FileChooser の内部 adapter、`nix/modules/home/programs/emacs/darwin-app.nix`、Darwin の Host の `common.nix`・`home.nix`、`media.nix`、Browser Program、`nix/ci/default.nix`。

- Darwin の Host も、`common.nix` で desktopIntegration を有効にし、Browser に Glide を選ぶ（desktopIntegration の `platforms` に Darwin を足し、Darwin の Host の `home.nix` から Glide の直接の有効化を消す。fileAssociations は有効にしない）。FileChooser の null は無寄与、Provider の指定は理由付きエラー。Org Protocol は既定 OFF、明示 ON はエラー。`fileAssociations.autoDefaults.enable` は Darwin で既定 OFF、明示 ON は理由付き未対応エラー。mpv の画像の明示も理由付き未対応エラー。XDG Portal / MIME / Desktop Entry を生成しない。
- Darwin fileAssociations adapter と activation DAG を導入し、registerEmacsApp（emacs Program）の duti -s を既定設定ノード（新規）へ移す。Feature は上流の `home.activation` を書けないので、adapter は既定設定を入口（base の寄与表か、新設の Program の option。着手時に決める）に足し、ノードはその読み手が書く。`copyApps` → `registerEmacsApp` → 既定設定ノードの順と、独自の登録ノードを持つ Provider があればその依存は、activation の DAG（`entryAfter`・`entryBefore`）で表す。新規ユーザーで初回要求・必要な OS 同意の承認後の実効値確認を分け、未承認・拒否を成功扱いしない。

### 実機・生成物の受入条件

実構成（Darwin の 4 Home）の組み合わせで確かめる。Darwin の Host は fileAssociations を有効にしないので、Darwin adapter と `handlers` の既定設定は実構成が使わない。確かめるなら、どの Darwin の Host が fileAssociations と handlers を選ぶかを着手時に決め、その構成で確かめる（表の「選んだ Host」）。

| 対象                                             | 確認                                                                                                                                                             |
| ------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Emacs 単独、fileAssociations 未指定 / OFF        | 新規ユーザーで旧3種 UTI を設定しない                                                                                                                             |
| 選んだ Host の fileAssociations、handlers 未指定 | 既定設定を変更しない（自動既定なし）                                                                                                                             |
| 選んだ Host の明示 textEditor=emacs              | 初回 activation で要求、承認後に3種 UTI を個別照会                                                                                                               |
| 選んだ Host の明示 `handlers.browser`            | HTML / XHTML / HTTP / HTTPS をそれぞれ承認後に実効照会                                                                                                           |
| mpv                                              | 標準 .app の Bundle ID と動画・音声登録を、mpv Program の build 時に検証する（全実構成の build で走る）。選んだ Host では、明示 video/audio の既定設定も確かめる |
| Glide                                            | 4 Home 全件で Glide.app、使用プロファイルの ff2mpv、manifest allowed_extensions と拡張 ID の一致、URL が最終 mpv へ到達                                          |

実構成が使わない組み合わせ（別の editor を選んだ Fixture、Browser の切り替え、Qutebrowser、`autoDefaults.enable` の明示 ON）は確かめない。旧経路のうち、`media.firefoxIntegration` は構造による一貫性の保証の移行で、`media.programs` は Phase 3 の前に撤去済み。

### 必須 Darwin Home ビルド

nix/ci/default.nix の通常 PR・全体ビルドの Darwin の runner は、Phase 3 の前に `macos-14` から `macos-latest`（macOS 26、arm64）に変え、ワークフローを再生成した。`macos-14` は 2026-11-02 に GitHub Actions から廃止され、Darwin のジョブは runner を得られずに止まっていた。生成したジョブは `checks.aarch64-darwin` を build する。実際のジョブで通ることは、次の push で確かめる。移行 PR は代表1件でなく以下の4件を macOS runner で必須とする。

```sh
nix build --no-update-lock-file \
  '.#checks.aarch64-darwin.build-home-aarch64-darwin-a--account-a--theme-light' \
  '.#checks.aarch64-darwin.build-home-aarch64-darwin-a--account-a--theme-dark' \
  '.#checks.aarch64-darwin.build-home-aarch64-darwin-hiromichisugiura--account-hiromichisugiura--theme-light' \
  '.#checks.aarch64-darwin.build-home-aarch64-darwin-hiromichisugiura--account-hiromichisugiura--theme-dark'
```

4件の生成物検証と macOS 実機操作は別の受入条件。runner image 更新は許容し Nix inputs の固定と区別する。

## 完了条件

全実構成の build と全体の check（`nix flake check`）が通る。動かして確かめるテストは `nix/tests/behavior/` に置く。directory の file がそのまま check になるので、`nix/checks.nix` に並べない。Feature・Program の値のテストと、合成の規則を偽の入力で確かめるテストは置かない。
