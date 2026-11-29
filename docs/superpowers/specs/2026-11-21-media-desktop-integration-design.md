# Media / desktopIntegration / fileAssociations リファクタリング設計

**状態:** Draft

**基準:** [Feature API と内部 Composition](./2026-11-10-feature-capability-provider-contract-design.md)

## 用語

| 用語 | 意味 |
| --- | --- |
| 要求 | 設定が Program などの有効化を求めること。`lib.mkDefault true` で行い、Host の通常優先度の OFF が勝つ |
| 最終値 | module system がすべての定義を合成した後のオプション値（例: Program の `enable` / `package`） |
| 提供 | Program / Provider が契約を満たす実体（実行ファイル・Desktop Entry・.app・登録ファイル等）を出すこと |
| 実効 | 最終値に加えて依存が揃い、実際に提供される状態（例: 実効 Browser 選択） |
| Provider | 目的ごとの実装を交換可能にする単位。共通の契約だけを Consumer に渡し、固有の設定と配線を自身に閉じ込める |
| 提供情報 | Provider が登録先（例: `dotfiles.portalProviders.<名前>`）に置く attrset。Consumer が読む共通の契約 |
| 固有の設定 | Provider 自身の名前空間にあるオプション |
| 配線 | Provider が active なときだけ寄与する設定 |
| capability API | 利用者が目的で Provider を選ぶ公開オプション（例: `fileChooser.selected`） |
| active | capability API で選ばれている Portal Provider の状態 |

## 設計原則と公開 API

目的ベースの Feature API を公開し、OS 差異は内部 Composition / Provider に閉じ込める。Profile / Host が Feature の組み合わせと既定選択を所有する。他 Feature 全体を暗黙に起動しない。明示要求に必要な個別 Program は `lib.mkDefault true` で要求し、Host の通常優先度の OFF を尊重する。実効提供不能なら理由付き assertion とし、定義衝突や型エラーで隠さない。OFF は自身の寄与のみを停止し、共有 Program や外部の独立寄与を排他的に停止しない。

| API | 責務 |
| --- | --- |
| `media.mpv.enable` / `media.graphics.krita.enable` | 個別 Program の要求 |
| `media.cli.{enable,packages}` | CLI ツール群 |
| `media.webPlayback.enable` | Browser から mpv への URL 転送 |
| `dotfiles.programs.mpv.*` | 独立した mpv 提供と固有設定 |
| `desktopIntegration.browser.selected` | Browser 選択（既定 null） |
| `desktopIntegration.fileChooser.selected` | Home の GUI FileChooser Provider 選択（既定 null = OS / セッション標準） |
| `desktopIntegration.orgProtocol.enable` | Emacs への URL 処理 |
| `fileAssociations.{enable,handlers,linux.mime,autoDefaults.enable}` | 利用者の既定アプリポリシー |
| `sessionGui.session` | 管理対象 GUI Session Provider の選択 |

GUI Profile は Media・desktopIntegration を個別に有効化し、Linux では fileAssociations も有効化する。Glide、mpv、Linux の Krita、Linux の `fileChooser.selected = "termfilechooser"` を既定採用する。選択・有効化の既定要求は Host が上書きできる。Darwin の chooser は null とし、Darwin GUI Profile は fileAssociations を有効化しない。TTY Profile は CLI と mpv を採用し、GUI 基盤を要求しない。Profile なしの Media 単独構成も成立させる。

**非目標:** 旧 API の併存・旧副作用の再現、外部セッション対応・識別 API・実行時セッション推測、共通 Provider Framework / Registry（領域をまたぐもの。Portal Provider など領域固有の Provider 型は対象外）、Player Provider、Home / NixOS の自動同期、独自の競合解決・activation 事前検査、Darwin の自動既定（全カテゴリ）、portals.conf を直接書く低水準ポリシー API、上流が提供する portal backend の Provider 化と標準ポリシーの写し。上流の Nix module system・Home Manager・OS の意味論を再実装しない。

## Browser と Web Playback

- 選択 Provider の最終値から実体・起動コマンドを導出する。Media 単独では Browser を要求しない。desktopIntegration OFF または selected = null なら実効 Browser 選択なし。独立 Browser Program と fileAssociations の明示選択は維持する。Niri の自動起動は実効選択がある場合だけ寄与する。
- Web Playback の既定 ON は GUI・実効 Browser・対応 adapter・実効 mpv が揃う場合のみ。明示 ON で依存不足なら理由付きエラー。Media の mpv 要求が OFF でも独立 mpv を利用できる。URL はスクリプトを含む `programs.mpv.finalPackage` の実行ファイルへ渡す。
- Firefox 系の新規プロファイルで ff2mpv が実際に有効になり、Browser 操作から URL を転送できること。Qutebrowser の `,m` は Linux / Darwin とも同じ最終 mpv を利用する。OFF / Browser 切替後は Media 由来の拡張・native host・キー割り当てを残さない。
- Program 提供・Web Playback・既定アプリの対応可否は独立して判定する。固定版 Darwin Qutebrowser は .app の文書型・URL スキーム登録情報が不足するため、既定 Browser 関連付けのみ未対応（後述）。

## Session Provider と Portal

`sessionGui` は管理対象 GUI セッションの構成を所有する。Niri 固有 Program は維持し、既存の NixOS `sessions.niri` と Home の Niri 要求を内部 Provider にまとめる。今回は Niri のみ対応する。

| 内部 Provider | 提供情報 |
| --- | --- |
| Home | ユーザー設定・実効提供状態・Portal のセッション固有出力先 |
| NixOS | システム側提供状態・セッション名・起動コマンド・Portal 出力先 |

Greeter / Portal は選択 Provider の情報を参照し、Consumer に Niri 固有条件を分散させない。sessionGui OFF なら実効 Provider なし。独立した Niri Program や既定の session 値から選択を推測しない。NixOS Niri の enable 要求にも共通の既定優先度・assertion 契約を適用する。

### FileChooser

**所有境界:** NixOS / Session Provider が Portal 本体・標準 backend・セッション固有 backend と標準ポリシーを提供する（上流 NixOS `xdg.portal.*` と `programs.niri` を維持）。Home はユーザー固有 backend を Portal Provider として提供し、capability API で選択する。高水準選択 API は Home のみ。

| `fileChooser.selected` | 契約 |
| --- | --- |
| null（既定） | OS / セッション標準へ委譲する。chooser 固有の寄与（backend 登録・ラッパー・選択キー）を出さない。標準 chooser の存在と動作は Session Provider / 上流構成の責務であり、本 Feature は保証しない |
| Portal Provider 名（例: `termfilechooser`） | その Provider を active にし、登録と FileChooser の選択キーを出力する。Darwin では理由付き未対応エラー |

`selected` の型は拡張可能な enum とする。中核が `types.nullOr (types.enum [ ])` を宣言し、各 Portal Provider が同じオプションを `type` だけで再宣言して自身の名前を足す（module system が値を合併する。`default` と `description` は中核だけが持つ）。未知の名前は入力の誤りとして型エラーになり（依存不足による提供不能は従来どおり理由付き assertion）、選択肢はドキュメントとエラーに列挙される。Provider を追加しても中核は変更しない。

Linux GUI Profile は `fileChooser.selected = lib.mkDefault "termfilechooser"` とし、現行の端末 chooser を維持する。Host は null で上書きできる。Darwin の null は OS・アプリ標準動作への委譲であり、ネイティブダイアログを強制しない。Terminal Feature や TTY Media を有効化しただけでは chooser を要求しない。

### Portal Provider

Portal Provider の単位は、Home が提供するユーザー固有 portal backend 1つ（.portal 1つ）である。このリポジトリが提供する portal backend は、Home・NixOS を問わず Portal Provider を通してのみ提供し、リポジトリのコードから `xdg.portal.extraPortals` へ直接追加しない。上流が提供する backend（gnome / gtk / gnome-keyring 等）は Provider として包まない。

| 面 | 内容 |
| --- | --- |
| 提供情報 | `dotfiles.portalProviders.<名前> = { package; }`。名前は .portal のファイル名（portals.conf に書く名前）。実装するインターフェースはパッケージの .portal が宣言し、提供情報には重複させない |
| 固有の設定 | Provider 自身の名前空間（termfilechooser は既存の `termfilechooser.*`）。不要な Provider は持たない |
| 配線 | active なときだけ寄与する設定ファイル・ラッパー・固有依存の assertion |

中核は capability API の選択から active な Provider を求め、読み取り専用の `portal.activeProviders` として公開する。提供情報は選択に関係なく定義し、active の算出は選択値と Provider 名だけに依存させる。capability と D-Bus インターフェースの対応は中核が持つ（現在は `fileChooser` → `org.freedesktop.impl.portal.FileChooser`）。

**登録:** active な Provider ごとに次の3点を XDG ユーザーディレクトリへ配置する。これを本設計でのインストールとし、パッケージはこの参照によって Home の世代に含まれる（`home.packages` には入れない）。

- .portal: `${package}/share/xdg-desktop-portal/portals/<名前>.portal` を `$XDG_DATA_HOME/xdg-desktop-portal/portals/` へ置く。
- D-Bus サービス定義: 上流 Home Manager の `dbus.packages` で `$XDG_DATA_HOME/dbus-1/services/` へ置く。
- systemd user unit: nixpkgs の慣例どおり `${package}/lib/systemd/user/` から `$XDG_CONFIG_HOME/systemd/user/` へ置く（上流の `systemd.user.packages` は `share/systemd/user` だけを扱うため使わない）。

Home Manager は存在しない参照先にもリンクを作るため、登録は検査用の派生を通す。.portal と D-Bus サービス定義の存在、および D-Bus 定義が `SystemdService=` で名指しする unit の存在をビルド時に確認し、欠けていればビルドを失敗させる（評価時 pathExists / IFD は使わない）。D-Bus と unit はパッケージ単位で重複を除く。

**上流 Home Manager `xdg.portal` は使わない:** 同モジュールは Portal 本体も Home に導入し、空の `extraPortals` を拒否するなど、Home が portal 全体を所有する前提であり、所有境界と合わない。固定版では、設定する `NIX_XDG_DESKTOP_PORTAL_DIR` を xdg-desktop-portal 1.22.1 が読まず、backend の登録も `home.packages` だけで D-Bus / systemd へは登録しない。管理対象 NixOS Home では `xdg.portal.enable = false` を維持し、Portal 本体を重複提供しない。

**共通の検査:** Provider が active なとき、統合 Home で同じパッケージが `osConfig.xdg.portal.extraPortals` にもあれば理由付き assertion とする（層をまたいだ二重提供の防止）。上流 Home Manager の `xdg.portal.enable = true` と、空でない `xdg.portal.config` も理由付き assertion とする（前者は portals.conf と Portal 本体を重複させ、後者は Home Portal OFF では出力されず黙って無視されるため）。

**termfilechooser の依存契約（Provider の配線が検査する）:**

- 実効 Home Session Provider、ホスト側 Portal Service、選択 Terminal Provider の待機・子コマンド起動経路、Yazi 互換ファイルマネージャーが必要。統合 Home では NixOS 実効 `osConfig.xdg.portal.enable` 等を確認する。独立 Home では、ホスト側の本体・起動基盤・標準 backend 提供と、ユーザーデータディレクトリの .portal を探索する xdg-desktop-portal（固定版 1.22.1 は探索する）を前提として文書化する。選択が null または desktopIntegration OFF ならこれらを要求せず、GTK 固定の依存も設けない。
- 既存 `termfilechooser.fileManager.package` は `programs.yazi.package` を既定とし、互換パッケージの明示指定を尊重する。契約は `bin/yazi` と `--chooser-file` / `--cwd-file` 対応であり、programs.yazi.enable は必須ではない。実効値を nullable として扱い、null なら理由付き assertion、ラッパー生成は非 null の場合だけ行う。現行の `types.package` は、上流で nullable な `programs.yazi.package` が null のとき型エラーになる既存の不具合でもある。
- 新構成の実効状態は OS 再起動後に保証する。即時反映・独自再読込・自動再起動・個別サービスの手動反映手順は対象外。Home backend の D-Bus / systemd 起動と正しい ExecStart、GUI アプリへのファイル返却を保証するが、OpenFile 直前の停止や特定クライアントによる最初の起動は要求しない。Portal と D-Bus は systemd user の環境から探索するため、`XDG_DATA_HOME` を既定から変える場合は systemd user 環境にも同じ値を渡す。

### Portal ポリシー

Home が出力するのは capability API の選択キーだけである。現在は FileChooser だけで、`selected` が Provider のとき `org.freedesktop.impl.portal.FileChooser=<名前>` を1行出力する。`default` や他インターフェースの行は生成しない。Home の `default` は、そこに挙げた backend が実装するインターフェースについてシステム側の個別指定より優先されるためである（例: `useNautilus = false` の構成で Home に `default=gnome;gtk` を置くと、FileChooser が gnome に解決され、NixOS Niri の `FileChooser=gtk` を飛び越える）。

出力は1ファイルとし、ファイル名を Session Provider から導出する（Niri なら `$XDG_CONFIG_HOME/xdg-desktop-portal/niri-portals.conf`）。xdg-desktop-portal は同じディレクトリにデスクトップ固有ファイルがあると `portals.conf` を読まないため、Home は共通 `portals.conf` を生成しない。上流 Home Portal が OFF でも `xdg.configFile` で実ファイルを配置する。層をまたいだ優先順位（`$XDG_CONFIG_HOME` → `/etc/xdg` → データディレクトリ）と backend の解決は Portal に委譲する。

セッションの標準ポリシー（default / Access / Notification / Secret 等）は Session Provider と上流（NixOS Niri の `xdg.portal.config.niri`）が所有し、Home では指定しない。portals.conf を直接書く低水準 API は設けない。capability API は、Home が提供する backend の選択肢や、そのインターフェース固有の特別値（例: Secret の `none`）が必要になったインターフェースにだけ追加する。追加時は capability と D-Bus インターフェースの対応と、同じ形の `selected` を足す。

保証は適切に構成した管理対象環境に限定し、任意の外部設定での実効値は保証しない。

## fileAssociations

### 所有と合成

利用者向け既定ポリシーは独立 fileAssociations のみが所有し、Media / desktopIntegration は直接書かない。主 API の handlers は video / audio / image / browser / directory / textEditor 等の論理選択。Linux の `linux.mime` は任意 MIME 型と順序付き Desktop ID 候補を追加・部分上書きする escape hatch とし、型・名称の詳細は実装前に確定する。未知の Desktop ID から Program を推測しない。

明示 handlers → 個別 Program 要求 → Program の実効状態 → 自動既定の順で評価する。自動既定から Program 要求へ逆参照せず、要求元を区別しない。明示 handler は autoDefaults OFF でも適用する。自動既定は Linux GUI で有効な場合に導出し（Darwin は非目標）、カテゴリ別停止 API は設けない。

Feature 内の合成は 自動既定 → handlers → linux.mime の同一入力キー単位の右優先置換（候補リストの連結なし）。Linux adapter は一つの `xdg.mimeApps.defaultApplications` 寄与へ変換する。Nix が定義合成、Home Manager がワイルドカード展開・具体 MIME 優先・候補順・mimeapps.list 生成、OS / XDG が実効解決を担当する。

Program 固有 MimeType・専用スキーム（Radicle 等）の既定寄与と `xdg.mimeApps.defaultApplicationPackages` は共存可能。後者は明示候補の末尾にパッケージ由来候補を追加し、未指定型も補完する upstream の契約に従う。fileAssociations OFF / autoDefaults OFF は外部寄与を停止しない。fileAssociations OFF では自身の出力要求だけを停止し、共有 `xdg.mimeApps.enable` を強制 OFF にしない。外部設定値の存在と実ファイル生成は別である。

### 提供契約と自動既定

| handler | Linux の提供条件・対応範囲 |
| --- | --- |
| video / audio / image | 実効 mpv と対応 MIME 型（下記） |
| browser | 明示は指定 Browser Program の実効状態、自動は実効 Browser 選択から HTML / XHTML / HTTP / HTTPS。明示 handler はその Program を `lib.mkDefault true` で要求し、`browser.selected` とは独立に判定する |
| directory | 実効 Yazi と GUI 端末起動経路から inode/directory / text/uri-list |
| textEditor | Emacs Program・サービス・client・Server 起動経路と emacsclient.desktop から text/plain |
| org-protocol | desktopIntegration / orgProtocol の実効有効化と URL 処理契約（次節） |

**mpv:** Linux は bin/mpv と mpv.desktop、Darwin は実行ファイルと動画・音声対応 .app / Bundle ID を提供する。最終 Program OFF / package null は未提供（自動既定なし、明示要求エラー）。GUI の自動既定は最終提供状態に従い、例えば明示 video 要求で mpv が提供されれば対応する audio / image にも波及する。自動既定 OFF または明示選択で制御する。この波及と止め方（autoDefaults OFF）を `fileAssociations.handlers` と `autoDefaults.enable` の description に明記する。

非 null のパッケージは、標準・スクリプト付きラッパー・明示カスタム・overlay のいずれでも提供契約を満たすものとして信頼する。登録情報と起動動作はパッケージ提供者が維持し、管理対象の標準構成はビルド時と Nixpkgs 更新時に検証する。mpv.desktop を欠く CLI 専用の差し替えのように契約を満たさない差し替えは、変更者が整合性を管理する（fileAssociations OFF だけでの整合は保証しない）。評価時の pathExists / IFD、由来追跡、専用メタデータや宣言 API、Consumer による登録補完は導入しない。

Linux では mpv Program が `xdg.mimeApps.associations.added` で確認済み画像型（最低 PNG / JPEG）を追加登録し、必要な共有出力を要求できる。fileAssociations は既定選択のみを所有する。動画・音声は標準 Desktop Entry、画像は追加登録の有限の対応型集合を明示・自動双方で利用する。未確認の wildcard 全体は対象外。追加登録は fileAssociations / autoDefaults OFF でも独立して維持する。

**Yazi:** Terminal Feature が選択 Terminal Provider の Desktop ID を upstream `xdg.terminal-exec` に渡し、GUI の Terminal=true 起動経路を提供する（TTY では要求しない）。directory の提供条件は、実効 Yazi と端末起動経路の両方である。実効の判定では enable に加えて `programs.yazi.package` / `xdg.terminal-exec.package` が非 null であることを確認し、Yazi の finalPackage は非 null のときだけ参照する。非 null の互換パッケージは信頼する。条件を満たさなければ自動既定を生成せず、明示要求は理由付きエラーとする。任意の外部実体の探索、Kitty 固定の分岐、directory 専用ラッパーは設けない。

### Emacs / Org Protocol

Linux の Org Protocol と textEditor は Emacs Program の同じ内部 Server 提供条件を参照する。管理対象の新規セッションではサービス有効に加え socket activation またはユーザーセッション起動が必要。両方 OFF ならサービス・client ON でも未提供とする。既存の Server / Org Protocol ロードを利用し、新しい Server 管理機構は導入しない。

Org Protocol は URL 処理可能な場合だけ既定 ON とし、明示 ON で依存不足はエラー。Desktop Entry の存在だけでは成功としない。textEditor の明示選択も上表の条件を要求し、満たさなければエラー。Darwin の Org Protocol は既定 OFF・明示 ON は理由付き未対応エラー、XDG Desktop Entry は生成しない。

### Darwin の関連付け

Program は .app / Bundle ID と Launch Services のアプリ登録を所有し、独立 fileAssociations の Darwin adapter が UTI・URL スキームの既定設定を一度の activation 経路で適用する。XDG MIME を流用しない。

| handler | 対応 |
| --- | --- |
| textEditor = emacs | 明示選択で public.plain-text / public.source-code / public.shell-script |
| video / audio = mpv | 明示選択で public.movie / public.video、public.audio |
| image = mpv | 未対応（明示選択は理由付きエラー） |
| browser | 明示選択で対応 Provider の HTML / XHTML / HTTP / HTTPS。Qutebrowser の明示選択は理由付きエラー |

Darwin では自動既定を導出しない（非目標）。`fileAssociations.autoDefaults.enable` は Darwin で既定 OFF とし、明示 ON は理由付き未対応エラーとする。Darwin GUI Profile は fileAssociations を有効化せず、既定アプリは Host が handlers を明示した場合だけ変更する。

Emacs の registerEmacsApp は登録のみに限定し、旧 duti -s を adapter へ移す。Emacs 単独では既定設定を変更しない（自動既定がないため）。新規ユーザーで fileAssociations OFF / 未指定なら旧既定を再現せず、既存 OS 設定も無条件消去しない。activation DAG は、上流 Home Manager の `copyApps`（Glide・mpv 等の .app を配置する）→ `registerEmacsApp`（現行の `writeBoundary` 後から `copyApps` 後へ移す）→ Darwin adapter の既定設定ノード（新規）の順とする。独自の登録ノードを持つ Provider を追加した場合は、そのノードも既定設定ノードの依存に加える。

Browser・Emacs・mpv の初回 activation における変更要求と、OS 同意が必要な場合の承認後の実効照会を区別する。利用者の承認を正常系とし、未承認・拒否は成功ではない。独自の状態管理・再試行は設けない。

未対応の関連付けがあっても、Program の提供と Web Playback は成立させる。登録情報の不足は Nixpkgs で、必要なら Program の package override で直すことを優先する。Darwin mpv の画像 Info.plist 補完と Qutebrowser の登録情報補完は本設計では行わない。Neovim は将来の候補とし、Neovide 等の実装と本番の選択肢は範囲外とする。

## 移行と完了条件

旧設定を新 API に直接移し、意図的な変更を記録する。旧 MIME マップ全置換・旧候補順の完全再現は要求しない。各 Phase の管理対象構成を成立させる。具体的な移行順・検証は [実装計画](../plans/2026-11-21-media-desktop-integration-refactor.md) を正とする。
