# Media / desktopIntegration / fileAssociations リファクタリング設計

**状態:** Phase 1–4 実装済み（実セッションで確認した範囲は、Phase 1–2 が [Task 8 の検証記録](../evidence/2026-12-02-media-desktop-integration-task8.md)、Phase 3 が [実機確認の検証記録](../evidence/2026-12-16-phase3-real-machine.md)）。Phase 4 は、Mac での build と動作が未確認で、確かめることを [Phase 3–4 計画](../plans/2026-11-30-media-desktop-integration-phase3-4.md) に記す。

**基準:** [Feature API と内部 Composition](./2026-11-10-feature-capability-provider-contract-design.md)

## 用語

| 用語           | 意味                                                                                                                                                          |
| -------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 要求           | 設定が Program などの有効化を求めること。`lib.mkDefault true` で行い、Host の通常優先度の OFF が勝つ                                                          |
| 最終値         | module system がすべての定義を合成した後のオプション値（例: Program の `enable` / `package`）                                                                 |
| 提供           | Program / Provider が契約を満たす実体（実行ファイル・Desktop Entry・.app・登録ファイル等）を出すこと                                                          |
| 実効           | 最終値に加えて依存が揃い、実際に提供される状態（例: 実効 Browser 選択）                                                                                       |
| Provider       | 目的ごとの実装を交換可能にする単位。共通の契約だけを利用側に渡し、固有の設定と固有の出力を自身に閉じ込める                                                    |
| 登録内容       | Provider が登録先（例: `dotfiles.portalProviders.<名前>`）に置く値。利用側が読む共通の契約                                                                    |
| 固有の設定     | Provider 自身の名前空間にあるオプション                                                                                                                       |
| 固有の出力     | Provider が selected なときだけ出す設定ファイル・ラッパーと、固有の依存の検査                                                                                 |
| 選択オプション | 利用者が用途ごとに Provider を選ぶ公開オプション（例: `fileChooser.provider`）                                                                                |
| selected       | 選択オプション（`provider`）と desktopIntegration の enable から導く、効いている Provider（読み取り専用。例: `browser.selected`、`portal.selectedProviders`） |

> [構造による一貫性の保証](./2026-12-03-structural-consistency-design.md) が置き換える: 「要求」の `mkDefault true` による要求と Feature ごとの理由付き assertion → 要求表と、その共通の assertion

## 設計原則と公開 API

目的ベースの Feature API を公開し、OS 差異は内部 Composition / Provider に閉じ込める。Profile（`nix/profiles/` の variant）/ Host が Feature の組み合わせと既定選択を所有する。他 Feature 全体を暗黙に起動しない。明示要求に必要な個別 Program は `lib.mkDefault true` で要求し、Host の通常優先度の OFF を尊重する。実効提供不能なら理由付き assertion とし、定義衝突や型エラーで隠さない。OFF は自身の寄与のみを停止し、共有 Program や外部の独立寄与を排他的に停止しない。

> [構造による一貫性の保証](./2026-12-03-structural-consistency-design.md) が置き換える: Host（`common.nix`）が所有する

> [構造による一貫性の保証](./2026-12-03-structural-consistency-design.md) が置き換える: Feature は必要な Feature を要求表で要求する

| API                                                                 | 責務                                                                                              |
| ------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------- |
| `media.mpv.enable` / `media.graphics.krita.enable`                  | 個別 Program の要求                                                                               |
| `media.cli.{enable,packages}`                                       | CLI ツール群                                                                                      |
| `dotfiles.programs.mpv.enable`                                      | 独立した mpv 提供。設定は module 内に直接書き、Host からの調整は上流 `programs.mpv.config` で行う |
| `desktopIntegration.browser.provider` / `.selected`                 | Browser の選択（既定 null）と、読み取り専用の効いている Browser 名                                |
| `dotfiles.browserProviders.<名前>`                                  | `{ command : str; }`。各 Browser Program が登録し、名前は `dotfiles.programs.<名前>` と一致させる |
| `desktopIntegration.fileChooser.provider`                           | Home の GUI FileChooser Provider 選択（既定 null = OS / セッション標準）                          |
| `desktopIntegration.orgProtocol.enable`                             | Emacs への URL 処理                                                                               |
| `fileAssociations.{enable,handlers,linux.mime,autoDefaults.enable}` | 利用者の既定アプリポリシー                                                                        |
| `sessionGui.session`                                                | 管理対象 GUI Session Provider の選択                                                              |

Media を有効にするかは Host が決める。gui セッションの Home では、既定で desktopIntegration と fileAssociations を有効にし、Browser に Glide を選ぶ。Linux の gui セッションではさらに Krita と `fileChooser.provider = "termfilechooser"` を既定で採用する。Darwin の gui セッションでは chooser を null とする。tty セッションでは GUI 向けの既定を入れず、Media の既定（CLI と mpv）だけになる。既定はすべて Host が上書きでき、既定を入れない Media 単独構成も成立させる。

> [構造による一貫性の保証](./2026-12-03-structural-consistency-design.md) が置き換える: Host の `common.nix` が選ぶ。tty の構成では、GUI が要る Feature・Program の `active` が false になる

**非目標:** 旧 API の併存・旧副作用の再現、外部セッション対応・識別 API・実行時セッション推測、共通 Provider Framework / Registry（領域をまたぐもの。Portal Provider など領域固有の Provider 型は対象外）、Player Provider、Home / NixOS の自動同期、独自の競合解決・activation 事前検査、portals.conf を直接書く低水準ポリシー API、上流が提供する portal backend の Provider 化と標準ポリシーの写し。上流の Nix module system・Home Manager・OS の意味論を再実装しない。

## Browser

- 選択 Provider の最終値から実体・起動コマンドを導出する。Media 単独では Browser を要求しない。desktopIntegration OFF または provider = null なら実効 Browser 選択なし。独立 Browser Program と fileAssociations の明示選択は維持する。実効選択がある場合だけ、セッションの起動項目 `browser` を寄与する。Host は `dotfiles.session.startup.browser.enable = false` で、選択を残したまま自動起動だけを止められる（[セッションへの寄与の設計](./2026-12-02-session-contributions-design.md)）。
- Qutebrowser の `,m` は qutebrowser Program が持ち、PATH の `mpv` を起動する。実構成が使わないので変えない。
- Program 提供・既定アプリの対応可否は独立して判定する。固定版 Darwin Qutebrowser は .app の文書型・URL スキーム登録情報が不足するため、既定 Browser 関連付けのみ未対応（後述）。

> Web Playback（`media.webPlayback.enable`。ff2mpv で Browser から mpv へ URL を渡す）は、実装した後に消した（2026-12-16）。実構成の Browser は Glide だけで、Glide では、今のタブの URL を mpv で開く自作のコマンド（`glide.ts` の `mpv`）を使う。ff2mpv は意図して入れない。

## Session Provider と Portal

`sessionGui` は管理対象 GUI セッションの構成を所有する。Niri 固有 Program は維持し、既存の NixOS `sessions.niri` と Home の Niri 要求を内部 Provider にまとめる。今回は Niri のみ対応する。GUI セッションへの寄与（自動起動・キー割り当て・window rule）は、各 Feature が `dotfiles.session` の表に足し、Niri Program が描く（[セッションへの寄与の設計](./2026-12-02-session-contributions-design.md)）。

| 内部 Provider | 持つ情報                                                                                                                                   |
| ------------- | ------------------------------------------------------------------------------------------------------------------------------------------ |
| Home          | `sessionGui.enable` と `sessionGui.session`。desktopIntegration はここから `<session>-portals.conf` を決める（公開オプションは増やさない） |
| NixOS         | session-gui module 内部の `sessions.<名前>`（デスクトップ名・起動コマンド）。Greeter が同じ module 内で参照する                            |

Greeter / Portal は選択 Provider の情報を参照し、利用側に Niri 固有の条件を分散させない。sessionGui OFF なら実効 Provider なし。独立した Niri Program や既定の session 値から選択を推測しない。NixOS Niri の enable 要求にも共通の既定優先度・assertion 契約を適用する。

### FileChooser

**所有境界:** NixOS / Session Provider が Portal 本体・標準 backend・セッション固有 backend と標準ポリシーを提供する（上流 NixOS `xdg.portal.*` と `programs.niri` を維持）。Home はユーザー固有 backend を Portal Provider として提供し、選択オプションで選ぶ。高水準選択 API は Home のみ。

| `fileChooser.provider`                      | 契約                                                                                                                                                                                          |
| ------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| null（既定）                                | OS / セッション標準へ委譲する。chooser 固有の寄与（backend 登録・ラッパー・選択キー）を出さない。標準 chooser の存在と動作は Session Provider / 上流構成の責務であり、本 Feature は保証しない |
| Portal Provider 名（例: `termfilechooser`） | その Provider を selected にし、登録と FileChooser の選択キーを出力する。Darwin では理由付き未対応エラー                                                                                      |

`provider` の型は拡張可能な enum とする。desktopIntegration が `types.nullOr (types.enum [ ])` を宣言し、各 Portal Provider が同じオプションを `type` だけで再宣言して自身の名前を足す（module system が値を合併する。`default` と `description` は desktopIntegration だけが持つ）。未知の名前は入力の誤りとして型エラーになり（依存不足による提供不能は従来どおり理由付き assertion）、選択肢はドキュメントとエラーに列挙される。Provider を追加してもdesktopIntegration は変更しない。

> [構造による一貫性の保証](./2026-12-03-structural-consistency-design.md) が置き換える: Feature の interface が選択肢を列挙する。Provider を足すときは interface も直す

> [Phase 3–4 計画の「API の名前と型（Phase 4）」](../plans/2026-11-30-media-desktop-integration-phase3-4.md) が置き換える: Darwin の選択肢には Portal Provider の名前を入れないので、選ぶと型エラーになる。理由は option の description に書く。

Linux の gui セッションの Home は `fileChooser.provider = lib.mkDefault "termfilechooser"` を既定とし、現行の端末 chooser を維持する。Host は null で上書きできる。Darwin の null は OS・アプリ標準動作への委譲であり、ネイティブダイアログを強制しない。Terminal Feature や TTY Media を有効化しただけでは chooser を要求しない。

> [構造による一貫性の保証](./2026-12-03-structural-consistency-design.md) が置き換える: Host の `common.nix`

### Portal Provider

Portal Provider の単位は、Home が提供するユーザー固有 portal backend 1つ（.portal 1つ）である。このリポジトリが提供する portal backend は、Home・NixOS を問わず Portal Provider を通してのみ提供し、リポジトリのコードから `xdg.portal.extraPortals` へ直接追加しない。上流が提供する backend（gnome / gtk / gnome-keyring 等）は Provider として包まない。

| 面         | 内容                                                                                                                                                                                        |
| ---------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 登録内容   | `dotfiles.portalProviders.<名前> = { package; }`。名前は .portal のファイル名（portals.conf に書く名前）。実装するインターフェースはパッケージの .portal が宣言し、登録内容には重複させない |
| 固有の設定 | Provider 自身の名前空間（termfilechooser は既存の `termfilechooser.*`）。不要な Provider は持たない                                                                                         |
| 固有の出力 | selected なときだけ出す設定ファイル・ラッパーと、固有の依存の assertion                                                                                                                     |

desktopIntegration は 選択オプション（`provider`）から selected な Provider を求め、読み取り専用の `portal.selectedProviders`（`listOf str`）として公開する。登録内容は選択に関係なく定義し、selected の算出は desktopIntegration の enable・`provider` の値・Provider 名だけに依存させる（enable が false なら `provider` に関係なく selected な Provider はない）。選択オプションと D-Bus インターフェースの対応は desktopIntegration が持つ（現在は `fileChooser` → `org.freedesktop.impl.portal.FileChooser`）。

**登録:** selected な Provider ごとに次の3点を XDG ユーザーディレクトリへ配置する。これを本設計でのインストールとし、パッケージはこの参照によって Home の世代に含まれる（`home.packages` には入れない）。

- .portal: `${package}/share/xdg-desktop-portal/portals/<名前>.portal` を `$XDG_DATA_HOME/xdg-desktop-portal/portals/` へ置く。
- D-Bus サービス定義: 上流 Home Manager の `dbus.packages` で `$XDG_DATA_HOME/dbus-1/services/` へ置く。
- systemd user unit: `${package}/share/systemd/user/` から `$XDG_CONFIG_HOME/systemd/user/` へ置く。nixpkgs の stdenv は fixup で `lib/systemd/user` の中身を `share/systemd/user` へ移し、`lib/systemd/user` をリンクとして残す。上流の `systemd.user.packages` は `$XDG_DATA_HOME/systemd/user` に置くが、systemd はそこを `/etc/systemd/user`（NixOS の `systemd.packages` の配置先）より後に探すため、同名の unit がシステムにあると Home 側が負ける。`$XDG_CONFIG_HOME/systemd/user` は `/etc/systemd/user` より先に探されるので、こちらを使う。テスト用のスタブは `runCommand` で作ると fixup が走らないため、unit を最初から `share/systemd/user` に置く。

Home Manager は存在しない参照先にもリンクを作るため、登録は検査用の派生を通す。.portal と D-Bus サービス定義の存在、および D-Bus 定義が `SystemdService=` で名指しする unit の存在をビルド時に確認し、欠けていればビルドを失敗させる（評価時 pathExists / IFD は使わない）。D-Bus と unit はパッケージ単位で重複を除く。

**上流 Home Manager `xdg.portal` は使わない:** 同モジュールは Portal 本体も Home に導入し、空の `extraPortals` を拒否するなど、Home が portal 全体を所有する前提であり、所有境界と合わない。固定版では、設定する `NIX_XDG_DESKTOP_PORTAL_DIR` を xdg-desktop-portal 1.22.1 が読まず、backend の登録も `home.packages` だけで D-Bus / systemd へは登録しない。管理対象 NixOS Home では `xdg.portal.enable = false` を維持し、Portal 本体を重複提供しない。

**共通の検査:** Provider が selected なとき、統合 Home で同じパッケージが `osConfig.xdg.portal.extraPortals` にもあれば理由付き assertion とする（層をまたいだ二重提供の防止）。上流 Home Manager の `xdg.portal.enable = true` と、空でない `xdg.portal.config` も理由付き assertion とする（前者は portals.conf と Portal 本体を重複させ、後者は Home Portal OFF では出力されず黙って無視されるため）。

**termfilechooser の依存契約（Provider 自身が検査する）:**

- 実効 Home Session Provider、ホスト側 Portal Service、選択 Terminal Provider の待機・子コマンド起動経路、Yazi 互換ファイルマネージャーが必要。統合 Home では NixOS 実効 `osConfig.xdg.portal.enable` 等を確認する。独立 Home では、ホスト側の本体・起動基盤・標準 backend 提供と、ユーザーデータディレクトリの .portal を探索する xdg-desktop-portal（固定版 1.22.1 は探索する）を前提として文書化する。選択が null または desktopIntegration OFF ならこれらを要求せず、GTK 固定の依存も設けない。
  > [構造による一貫性の保証](./2026-12-03-structural-consistency-design.md) が置き換える: desktopIntegration が sessionGui・terminal を要求する
- 既存 `termfilechooser.fileManager.package` は `programs.yazi.package` を既定とし、互換パッケージの明示指定を尊重する。契約は `bin/yazi` と `--chooser-file` / `--cwd-file` 対応であり、programs.yazi.enable は必須ではない。実効値を nullable として扱い、null なら理由付き assertion、ラッパー生成は非 null の場合だけ行う。現行の `types.package` は、上流で nullable な `programs.yazi.package` が null のとき型エラーになる既存の不具合でもある。
  > [Phase 3–4 計画の「API の名前と型」](../plans/2026-11-30-media-desktop-integration-phase3-4.md) が置き換える: `fileManager.package` は、yazi Program の読み取り専用の `package` を既定にする。上流の `programs.yazi` を書くのは yazi Program だけなので null にはならず、null の assertion は要らない
- 新構成の実効状態は OS 再起動後に保証する。即時反映・独自再読込・自動再起動・個別サービスの手動反映手順は対象外。Home backend の D-Bus / systemd 起動と正しい ExecStart、GUI アプリへのファイル返却を保証するが、OpenFile 直前の停止や特定クライアントによる最初の起動は要求しない。Portal と D-Bus は systemd user の環境から探索するため、`XDG_DATA_HOME` を既定から変える場合は systemd user 環境にも同じ値を渡す。

### Portal ポリシー

Home が出力するのは 選択オプションに対応する選択キーだけである。現在は FileChooser だけで、selected な FileChooser Provider があるとき、`[preferred]` グループの下に `org.freedesktop.impl.portal.FileChooser=<名前>` を1行出力する（グループがないと xdg-desktop-portal はファイルを無視する）。`default` や他インターフェースの行は生成しない。Home の `default` は、そこに挙げた backend が実装するインターフェースについてシステム側の個別指定より優先されるためである（例: `useNautilus = false` の構成で Home に `default=gnome;gtk` を置くと、FileChooser が gnome に解決され、NixOS Niri の `FileChooser=gtk` を飛び越える）。

出力は1ファイルとし、ファイル名を Session Provider から導出する（Niri なら `$XDG_CONFIG_HOME/xdg-desktop-portal/niri-portals.conf`）。xdg-desktop-portal は同じディレクトリにデスクトップ固有ファイルがあると `portals.conf` を読まないため、Home は共通 `portals.conf` を生成しない。上流 Home Portal が OFF でも `xdg.configFile` で実ファイルを配置する。層をまたいだ優先順位（`$XDG_CONFIG_HOME` → `/etc/xdg` → データディレクトリ）と backend の解決は Portal に委譲する。

セッションの標準ポリシー（default / Access / Notification / Secret 等）は Session Provider と上流（NixOS Niri の `xdg.portal.config.niri`）が所有し、Home では指定しない。portals.conf を直接書く低水準 API は設けない。選択オプションは、Home が提供する backend の選択肢や、そのインターフェース固有の特別値（例: Secret の `none`）が必要になったインターフェースにだけ追加する。追加時は 選択オプションと D-Bus インターフェースの対応と、同じ形の `provider` を足す。

保証は適切に構成した管理対象環境に限定し、任意の外部設定での実効値は保証しない。

## fileAssociations

### 所有と合成

利用者向け既定ポリシーは独立 fileAssociations のみが所有し、Media / desktopIntegration は直接書かない。主 API の handlers は video / audio / image / browser / directory / textEditor 等の論理選択。Linux の `linux.mime` は任意 MIME 型と順序付き Desktop ID 候補を追加・部分上書きする escape hatch とし、型・名称の詳細は実装前に確定する。未知の Desktop ID から Program を推測しない。

> [Phase 3–4 計画の「API の名前と型」](../plans/2026-11-30-media-desktop-integration-phase3-4.md) が置き換える: handlers・`linux.mime`・`autoDefaults.enable` の型と名前は、その節で確定した

明示 handlers → 個別 Program 要求 → Program の実効状態 → 自動既定の順で評価する。自動既定から Program 要求へ逆参照せず、要求元を区別しない。明示 handler は autoDefaults OFF でも適用する。自動既定は gui セッションで有効な場合に導出し、カテゴリ別停止 API は設けない。

Feature 内の合成は 自動既定 → handlers → linux.mime の同一入力キー単位の右優先置換（候補リストの連結なし）。Linux adapter は一つの `xdg.mimeApps.defaultApplications` 寄与へ変換する。Nix が定義合成、Home Manager がワイルドカード展開・具体 MIME 優先・候補順・mimeapps.list 生成、OS / XDG が実効解決を担当する。

Program 固有 MimeType・専用スキーム（Radicle 等）の既定寄与と `xdg.mimeApps.defaultApplicationPackages` は共存可能。後者は明示候補の末尾にパッケージ由来候補を追加し、未指定型も補完する upstream の契約に従う。fileAssociations OFF / autoDefaults OFF は外部寄与を停止しない。fileAssociations OFF では自身の出力要求だけを停止し、共有 `xdg.mimeApps.enable` を強制 OFF にしない。外部設定値の存在と実ファイル生成は別である。

### 提供契約と自動既定

| handler               | Linux の提供条件・対応範囲                                                                                                                                                                          |
| --------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| video / audio / image | 実効 mpv と対応 MIME 型（下記）                                                                                                                                                                     |
| browser               | 明示は指定 Browser Program の実効状態、自動は実効 Browser 選択から HTML / XHTML / HTTP / HTTPS。明示 handler はその Program を `lib.mkDefault true` で要求し、`browser.provider` とは独立に判定する |
| directory             | 実効 Yazi と GUI 端末起動経路から inode/directory / text/uri-list                                                                                                                                   |
| textEditor            | Emacs Program・サービス・client・Server 起動経路と emacsclient.desktop から text/plain                                                                                                              |
| org-protocol          | desktopIntegration / orgProtocol の実効有効化と URL 処理契約（次節）                                                                                                                                |

> [Phase 3–4 計画の「API の名前と型」](../plans/2026-11-30-media-desktop-integration-phase3-4.md) が置き換える: 提供条件は Program の `active` で表す（video・audio・image は mpv、directory は yazi と terminal-exec、textEditor は emacs）。上流の `programs.mpv`・`programs.yazi`・`services.emacs`・`xdg.terminal-exec` を書くのはそれぞれの Program だけなので、active な Program は必ず提供する。明示 handler は Program を要求表で要求し、Host がその Program を `false` にすると共通の assertion が止める。org-protocol は handler にしない。Org Protocol が有効なら、autoDefaults に関係なく `x-scheme-handler/org-protocol` を既定にする。

**mpv:** Linux は bin/mpv と mpv.desktop、Darwin は実行ファイルと動画・音声対応 .app / Bundle ID を提供する。最終 Program OFF / package null は未提供（自動既定なし、明示要求エラー）。GUI の自動既定は最終提供状態に従い、例えば明示 video 要求で mpv が提供されれば対応する audio / image にも波及する。自動既定 OFF または明示選択で制御する。この波及と止め方（autoDefaults OFF）を `fileAssociations.handlers` と `autoDefaults.enable` の description に明記する。

非 null のパッケージは、標準・スクリプト付きラッパー・明示カスタム・overlay のいずれでも提供契約を満たすものとして信頼する。登録情報と起動動作はパッケージ提供者が維持し、管理対象の標準構成はビルド時と Nixpkgs 更新時に検証する。mpv.desktop を欠く CLI 専用の差し替えのように契約を満たさない差し替えは、変更者が整合性を管理する（fileAssociations OFF だけでの整合は保証しない）。評価時の pathExists / IFD、由来追跡、専用メタデータや宣言 API、利用側による登録補完は導入しない。

Linux では mpv Program が `xdg.mimeApps.associations.added` で確認済み画像型（最低 PNG / JPEG）を追加登録し、必要な共有出力を要求できる。fileAssociations は既定選択のみを所有する。動画・音声は標準 Desktop Entry、画像は追加登録の有限の対応型集合を明示・自動双方で利用する。未確認の wildcard 全体は対象外。追加登録は fileAssociations / autoDefaults OFF でも独立して維持する。

> [Phase 3–4 計画の「API の名前と型」](../plans/2026-11-30-media-desktop-integration-phase3-4.md) が置き換える: 動画・音声も、固定版の mpv.desktop の `MimeType` にある型と、mpv.desktop にない `.mkv`・`.mk3d`・`.mka`・`.m4b`・`.opus`・`.spx` の型名を Nix に書いて mpv の登録（`dotfiles.handlerProviders.mpv`）に置き、ワイルドカードは使わない。一覧は build 時に mpv.desktop と照らさない。

**Yazi:** Terminal Feature が選択 Terminal Provider の Desktop ID を upstream `xdg.terminal-exec` に渡し、GUI の Terminal=true 起動経路を提供する（TTY では要求しない）。directory の提供条件は、実効 Yazi と端末起動経路の両方である。実効の判定では enable に加えて `programs.yazi.package` / `xdg.terminal-exec.package` が非 null であることを確認し、Yazi の finalPackage は非 null のときだけ参照する。非 null の互換パッケージは信頼する。条件を満たさなければ自動既定を生成せず、明示要求は理由付きエラーとする。任意の外部実体の探索、Kitty 固定の分岐、directory 専用ラッパーは設けない。

> [Phase 3–4 計画の「API の名前と型」](../plans/2026-11-30-media-desktop-integration-phase3-4.md) が置き換える: `xdg.terminal-exec` は新設の terminal-exec Program が書く。Terminal Feature は Linux でこの Program を要求し、選んだ Terminal の Desktop ID（`dotfiles.terminalProviders.<名前>.desktopId`）を渡す。directory の提供条件は yazi と terminal-exec の `active` で、package の非 null は確かめない。明示要求は要求表を通る。

### Emacs / Org Protocol

Linux の Org Protocol と textEditor は Emacs Program の同じ内部 Server 提供条件を参照する。管理対象の新規セッションではサービス有効に加え socket activation またはユーザーセッション起動が必要。両方 OFF ならサービス・client ON でも未提供とする。既存の Server / Org Protocol ロードを利用し、新しい Server 管理機構は導入しない。

Org Protocol は URL 処理可能な場合だけ既定 ON とし、明示 ON で依存不足はエラー。Desktop Entry の存在だけでは成功としない。textEditor の明示選択も上表の条件を要求し、満たさなければエラー。Darwin の Org Protocol は既定 OFF・明示 ON は理由付き未対応エラー、XDG Desktop Entry は生成しない。

> [Phase 3–4 計画の「API の名前と型」](../plans/2026-11-30-media-desktop-integration-phase3-4.md) が置き換える: 共通の Server 提供条件は `dotfiles.programs.emacs.active` で表す。emacs Program は、Linux で active ならサービスを socket activation つきで有効にする。Org Protocol は今のまま既定 ON で emacs を要求する（「URL 処理可能な場合だけ」は、既定値が要求先の `active` を読むと評価が循環するので書けない）。依存不足は要求表の共通の assertion が止める。

> [Phase 3–4 計画の「API の名前と型（Phase 4）」](../plans/2026-11-30-media-desktop-integration-phase3-4.md) が置き換える: Darwin で Org Protocol を明示 ON にすると、Home Manager の `xdg.desktopEntries` の assertion が止める。専用のエラーは設けない。

### Darwin の関連付け

Program は .app / Bundle ID と Launch Services のアプリ登録を所有し、独立 fileAssociations の Darwin adapter が UTI・URL スキームの既定設定を一度の activation 経路で適用する。XDG MIME を流用しない。

| handler             | 対応                                                                                                               |
| ------------------- | ------------------------------------------------------------------------------------------------------------------ |
| textEditor = emacs  | public.plain-text / public.source-code / public.shell-script                                                       |
| video / audio = mpv | public.movie / public.video、public.audio                                                                          |
| image = mpv         | 未対応（自動既定を導出せず、明示選択は理由付きエラー）                                                             |
| browser             | 対応 Provider の HTML / XHTML / HTTP / HTTPS。Qutebrowser は未対応（自動既定を導出せず、明示選択は理由付きエラー） |

自動既定は Linux と同じ規則で、上の表の範囲から導出する。`fileAssociations.autoDefaults.enable` の既定と、gui セッションの Home で fileAssociations を既定で有効にすることも Linux と同じ。2026-12-11 に、OS ごとの特別扱いをなくすため、Darwin の自動既定を非目標から外した。

> [Phase 3–4 計画の「API の名前と型（Phase 4）」](../plans/2026-11-30-media-desktop-integration-phase3-4.md) が置き換える: アプリの登録と既定の設定は、base が `dotfiles.launchServices` の表から行う。Program は、`.app` の path と、既定にできる種類・スキームを登録表に置くだけにする。mpv は開きたい形式の拡張子（`.mp4`・`.mov`・`.m4v`・`.mp3`・`.m4a`・`.wav`）、Browser は `http` だけを登録する。画像と Qutebrowser は Darwin の選択肢に入れないので、明示すると型エラーになる。

Emacs の registerEmacsApp は登録のみに限定し、旧 duti -s を adapter へ移す。既定は fileAssociations だけが設定するので、Emacs 単独では変更しない。Emacs を提供する構成で自動既定が有効なら、textEditor の自動既定が旧 duti -s と同じ3種 UTI を設定する。新規ユーザーで fileAssociations OFF / 未指定なら旧既定を再現せず、既存 OS 設定も無条件消去しない。activation DAG は、上流 Home Manager の `copyApps`（Glide・mpv 等の .app を配置する）→ `registerEmacsApp`（現行の `writeBoundary` 後から `copyApps` 後へ移す）→ Darwin adapter の既定設定ノード（新規）の順とする。独自の登録ノードを持つ Provider を追加した場合は、そのノードも既定設定ノードの依存に加える。

> [Phase 3–4 計画の「API の名前と型（Phase 4）」](../plans/2026-11-30-media-desktop-integration-phase3-4.md) が置き換える: `registerEmacsApp` は消す。動いている Emacs でファイルを開く `Emacs.app` は、ほかのアプリと同じく `home.packages` に入れ、上流の `copyApps` が置く。activation は `copyApps` → `registerApps`（base）→ 上流の `onFilesChange` の順で、既定は表が変わったときだけ要求する。Program は独自の登録ノードを持てない（`home.activation` の書き手は 1 つ）。

Browser・Emacs・mpv の初回 activation における変更要求と、OS 同意が必要な場合の承認後の実効照会を区別する。利用者の承認を正常系とし、未承認・拒否は成功ではない。独自の状態管理・再試行は設けない。

未対応の関連付けがあっても、Program の提供は成立させる。登録情報の不足は Nixpkgs で、必要なら Program の package override で直すことを優先する。Darwin mpv の画像 Info.plist 補完と Qutebrowser の登録情報補完は本設計では行わない。Neovim は将来の候補とし、Neovide 等の実装と本番の選択肢は範囲外とする。

## 移行と完了条件

旧設定を新 API に直接移し、意図的な変更を記録する。旧 MIME マップ全置換・旧候補順の完全再現は要求しない。各 Phase の管理対象構成を成立させる。本仕様が縛るのは公開オプションと受入条件の振る舞いであり、内部の属性名・ファイル分割・ヘルパーは実装計画と実装者に委ねる。実装中に仕様の不備（矛盾、過剰な複雑さ、上流の挙動との食い違い）を見つけたら、その作業を止めて不備・選択肢・推奨を報告し、判断が出たら仕様と計画を先に直してから実装する。仕様に合わせるための無理な実装も、黙った逸脱もしない。具体的な移行順・検証は [Phase 3–4 の後続計画](../plans/2026-11-30-media-desktop-integration-phase3-4.md) を正とする。Phase 1–2 の実装計画（`docs/superpowers/plans/2026-11-21-media-desktop-integration-refactor.md`）は、実装の後に消した。commit `cf12ece1` で読める。
