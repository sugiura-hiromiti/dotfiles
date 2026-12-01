# media・desktopIntegration・fileAssociations の設計

**状態:** 未実装。[Feature・Program・Provider の設計](./2026-11-10-features-programs-providers-design.md) を実装した後に着手する。規則と言葉はその設計に従う。計画は、着手するときにこの文書から作る。

## 目的

media（動画・音声・画像の再生と加工）、Browser、ファイル選択、既定アプリの設定を、Feature・Program・Provider の規則で組み立て直す。

1. mpv を独立した Program にし、Browser とファイル選択の portal backend を Provider として選べるようにする。
2. 既定アプリの方針を、新しい Feature の fileAssociations にまとめる。media と desktopIntegration は既定アプリを書かない。
3. Darwin でも、Linux と同じ `handlers` で既定アプリを選べるようにする。

## 全体の形

| Feature・Program                    | 宣言する環境 | 持つもの                                                                                                                                                                                       |
| ----------------------------------- | ------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| media                               | GUI          | 子 option `mpv.enable`・`krita.enable`、`cli.{enable,packages}`、`webPlayback.enable`                                                                                                          |
| `dotfiles.programs.mpv`             | GUI          | mpv の導入と設定。Linux では画像の型の追加登録                                                                                                                                                 |
| desktopIntegration                  | GUI          | Browser の選択（`browser.provider`、`browser.selected`）。Linux の GUI でだけ: ファイル選択（`fileChooser.provider`、`fileChooser.selected`）、Portal の Provider の登録、`orgProtocol.enable` |
| `dotfiles.programs.termfilechooser` | Linux の GUI | xdg-desktop-portal-termfilechooser の導入と設定                                                                                                                                                |
| fileAssociations                    | GUI          | 既定アプリの方針（`enable`、`handlers`。Linux でだけ `mime` と `autoDefaults.enable`）                                                                                                         |
| graphicalSession                    | Linux の GUI | niri での Browser の自動起動を書く                                                                                                                                                             |

- desktopIntegration は、Feature・Program・Provider の設計を実装した時点では Linux の GUI でだけ宣言する。この設計で Browser の選択を Darwin でも使うので、GUI で宣言するように変え、Linux でしか使えない部分だけを Linux の GUI でだけ宣言する。
- NixOS の desktopIntegration はなくす（Portal の節）。
- 既定値:
  - desktopIntegration の `enable` は、宣言されている環境では既定で true（Feature・Program・Provider の設計のとおり）。`browser.provider` の既定は `"glide"`、`fileChooser.provider` の既定は `"termfilechooser"`。
  - media の `enable` は Host が選ぶ。`mpv.enable` は既定で true、`krita.enable` は Linux でだけ既定で true。
  - fileAssociations の `enable` は Linux でだけ既定で true。Darwin では、Host が `handlers` を書いたときだけ既定アプリが変わる。
- media は desktopIntegration がなくても成り立つ。media は Browser を有効にしない。

**扱わないもの:**

- 旧 option を新しい option と並べて残すこと、旧の副作用を再現すること。
- 管理していないセッションへの対応、セッションを見分ける option、実行時にセッションを推測すること。
- 領域をまたいで Provider を登録する仕組み（登録先は領域ごとの `dotfiles.<領域>Providers`）。
- mpv 以外の再生用の Program を選ぶ仕組み。
- Home Manager と NixOS の値を自動で揃える仕組み、独自の競合の解決、activation の事前の検査。
- Darwin での自動の既定アプリ。
- portals.conf を直接書く option。nixpkgs や Home Manager が提供する portal backend を Provider で包むことと、セッションの標準のポリシーを写すこと。
- Nix の module system・Home Manager・OS の動きを作り直すこと。

## media

- `media.mpv.enable` と `media.krita.enable` は、`dotfiles.programs.mpv` と `dotfiles.programs.krita` を有効にする子 option。Feature の有効化の規則（`lib.mkDefault true` で有効にし、最終的な値が false なら理由付きの assertion で止める）に従う。
- `media.cli.{enable,packages}` は今のまま（viu、imagemagick、tesseract、zbar、ffmpeg、gifski、yt-dlp）。
- 今の `media.programs`、`media.mpv.settings`、`media.firefoxIntegration`、`media.mimeApps` はなくす。
  - `media.programs` の glide は desktopIntegration の Browser の選択に、krita は `media.krita.enable` に移す。
  - `media.mpv.settings` の値は mpv の Program の設定にする。Host は設定を書かないので、Host から mpv の設定を変える option は作らない。
  - `media.firefoxIntegration` は `media.webPlayback.enable` に、`media.mimeApps` は fileAssociations に移す。

### Web Playback

- `media.webPlayback.enable` は、Browser で開いている URL を mpv に送れるようにする。
- 既定で true になるのは、次がすべてそろうときだけ。明示的に true にしてそろわなければ、理由付きの assertion で止める。
  - desktopIntegration の `browser.selected` が null でない。
  - その Browser に、下の表のつなぎ方がある。
  - `dotfiles.programs.mpv.enable` の最終的な値が true で、`package` が null でない。
- `media.mpv.enable` が false でも、別に有効にされた mpv の Program を使える。URL は、スクリプトを含む `programs.mpv.finalPackage` の実行ファイルに渡す。
- つなぐ設定は media が、Browser の Program の受け取る option か Home Manager の option に書く。false にしたときと Browser を切り替えたときは、media が書いた拡張・native messaging host・キー割り当てを残さない。

| Browser                      | つなぎ方                                                                                                           |
| ---------------------------- | ------------------------------------------------------------------------------------------------------------------ |
| Firefox 系（glide、firefox） | ff2mpv の native messaging host。新しいプロファイルで ff2mpv が実際に有効になり、Browser の操作で URL を送れること |
| qutebrowser                  | `,m` で今の URL を mpv に渡す（Linux・Darwin とも）                                                                |

- Program が入ること、Web Playback、既定アプリは、それぞれ別に成り立つかを判定する。たとえば Darwin の qutebrowser は既定の Browser にできない（fileAssociations の Darwin の節）が、Program と Web Playback は使える。

## Browser

- desktopIntegration の Browser の選択は、Feature・Program・Provider の設計の「1 つ選ぶ」形にする（`browser.provider`、読み取り専用の `browser.selected`）。
- Provider は desktopIntegration が `dotfiles.browserProviders.<名前>` に登録する。登録内容は `program`（Program の名前）と `command`（起動コマンド）。今は glide、firefox、qutebrowser。`command` は Program の最終的な package から作る。
- desktopIntegration が false か `browser.provider` が null なら、`browser.selected` は null。Host が直接有効にした Browser の Program と、fileAssociations の `handlers.browser` は、Browser の選択と関係なく使える。
- niri での Browser の自動起動は、graphicalSession が `browser.selected` を読み、niri の `spawnAtStartup` に書く。`browser.selected` が null なら書かない。今の niri のテンプレートにある `spawn-at-startup "glide"` はなくす。

## Portal とファイル選択（Linux の GUI）

### 持ち分

- Portal 本体、nixpkgs が提供する backend（gnome、gtk など）、セッションの標準のポリシー（default、Access、Notification、Secret など）は、NixOS の graphicalSession が niri の Provider を通して持つ（nixpkgs の `programs.niri` と `xdg.portal.*` をそのまま使う）。
- Home は、このリポジトリが提供するユーザー用の portal backend を Portal の Provider として持ち、desktopIntegration の `fileChooser.provider` で選ぶ。
- このリポジトリが提供する portal backend は、Home・NixOS を問わず Portal の Provider を通してだけ入れる。`xdg.portal.extraPortals` に直接足さない。
- NixOS の desktopIntegration（`portal.*`、`termfilechooser.package`）はなくす。Home の desktopIntegration の `portal.*`（`portal.fileChooser.backend` と、`defaultBackends`・`accessBackend`・`notificationBackend`・`secretBackend` などのポリシーの option）もなくす。

### ファイル選択

- `fileChooser.provider` は「1 つ選ぶ」形（null を許す）で、読み取り専用の `fileChooser.selected` を持つ。
  - null: OS とセッションの標準に任せる。ファイル選択のための登録・ラッパー・選択のキーを何も出さない。標準のファイル選択が動くかは NixOS の graphicalSession と nixpkgs の構成の責任で、desktopIntegration は保証しない。
  - Provider の名前（今は `termfilechooser`）: その Provider を選び、登録と選択のキーを出す。
- 選択の option と D-Bus のインターフェースの対応は desktopIntegration が持つ（今は `fileChooser` → `org.freedesktop.impl.portal.FileChooser`）。選択の option は、このリポジトリの backend を選ぶ必要が出たインターフェースにだけ足し、そのときは同じ形の `provider` と `selected` を足す。

### Portal の Provider

- 1 つの Provider は、Home が入れる portal backend 1 つ（.portal 1 つ）。
- desktopIntegration が `dotfiles.portalProviders.<名前>` に登録する。登録内容は `program`（Program の名前）と `package`。名前は .portal のファイル名（portals.conf に書く名前）。どのインターフェースを実装するかはパッケージの .portal が宣言するので、登録内容には書かない。
- 選ばれた Provider ごとに、次の 3 つを XDG のユーザーディレクトリに置く。この設計では、これを「backend を入れる」とする。パッケージはこの参照で Home の世代に入るので、`home.packages` には入れない。
  - .portal: `${package}/share/xdg-desktop-portal/portals/<名前>.portal` を `$XDG_DATA_HOME/xdg-desktop-portal/portals/` に置く。
  - D-Bus のサービス定義: Home Manager の `dbus.packages` で `$XDG_DATA_HOME/dbus-1/services/` に置く。
  - systemd の user unit: `${package}/share/systemd/user/` から `$XDG_CONFIG_HOME/systemd/user/` に置く。
    - nixpkgs の stdenv は fixup で `lib/systemd/user` の中身を `share/systemd/user` に移し、`lib/systemd/user` をリンクとして残す。
    - Home Manager の `systemd.user.packages` は `$XDG_DATA_HOME/systemd/user` に置くが、systemd はそこを `/etc/systemd/user`（NixOS の `systemd.packages` の置き場所）より後に探す。そのため、同じ名前の unit がシステムにあると Home 側が負ける。`$XDG_CONFIG_HOME/systemd/user` は `/etc/systemd/user` より先に探される。
    - テスト用のスタブは `runCommand` で作ると fixup が走らないので、unit を最初から `share/systemd/user` に置く。
- Home Manager は存在しない参照先にもリンクを作るので、登録は検査用の派生を通す。.portal と D-Bus のサービス定義があること、D-Bus の定義が `SystemdService=` で名指しする unit があることをビルド時に確かめ、なければビルドを失敗させる（評価時の `pathExists` や IFD は使わない）。D-Bus の定義と unit は、パッケージごとに重複を除く。
- Home Manager の `xdg.portal` は使わない。
  - Portal 本体も Home に入れ、空の `extraPortals` を拒むなど、Home が portal 全体を持つ前提で作られていて、上の持ち分と合わない。
  - 今の版では、設定する `NIX_XDG_DESKTOP_PORTAL_DIR` を xdg-desktop-portal 1.22.1 が読まない。backend の登録も `home.packages` に入れるだけで、D-Bus と systemd には登録しない。
  - NixOS に組み込んだ Home では `xdg.portal.enable = false` のままにし、Portal 本体を二重に入れない。
- Provider が選ばれているとき、desktopIntegration は次を理由付きの assertion で止める。
  - NixOS に組み込んだ Home で、同じパッケージが `osConfig.xdg.portal.extraPortals` にもある（二重に入る）。
  - Home Manager の `xdg.portal.enable` が true（portals.conf と Portal 本体が重なる）。
  - Home Manager の `xdg.portal.config` が空でない（`xdg.portal.enable` が false だと出力されず、黙って無視される）。

### 選択のキー（portals.conf）

- Home が出すのは選択のキーだけ。今はファイル選択だけで、`fileChooser.selected` が null でないとき、`[preferred]` の下に `org.freedesktop.impl.portal.FileChooser=<名前>` を 1 行出す（グループがないと xdg-desktop-portal はファイルを無視する）。
- `default` やほかのインターフェースの行は出さない。Home の `default` は、そこに挙げた backend が実装するインターフェースについて、システム側の個別の指定より優先されるため。たとえば `useNautilus = false` の構成で Home に `default=gnome;gtk` を書くと、FileChooser が gnome になり、NixOS の niri の `FileChooser=gtk` を飛び越える。
- ファイルは、graphicalSession の `selected` にある各セッションについて 1 つずつ出す。名前は、そのセッションの Provider の登録内容にあるデスクトップ名から作る（niri なら `$XDG_CONFIG_HOME/xdg-desktop-portal/niri-portals.conf`）。xdg-desktop-portal は、同じディレクトリにデスクトップ別のファイルがあると `portals.conf` を読まないので、共通の `portals.conf` は出さない。Home Manager の `xdg.portal.enable` が false でも、`xdg.configFile` で置く。
- 層をまたいだ優先順位（`$XDG_CONFIG_HOME` → `/etc/xdg` → データディレクトリ）と backend の解決は、xdg-desktop-portal に任せる。

### termfilechooser

- xdg-desktop-portal-termfilechooser は Program `dotfiles.programs.termfilechooser` にし、今の desktopIntegration の `termfilechooser.*` を移す。
  - 持つもの: `package`（既定 `pkgs.xdg-desktop-portal-termfilechooser`）、設定ファイル（`xdg-desktop-portal-termfilechooser/config`）、Yazi のラッパー、`fileManager.package`、端末のコマンドを受け取る option（名前は termfilechooser の設定に合わせる）。
  - 受け取る option の既定値は、Program だけを有効にしても使える値にする（`fileManager.package` は `pkgs.yazi`）。
  - `fileManager.package` は、`bin/yazi` が `--chooser-file` と `--cwd-file` に対応していればよい。null を許し、null なら理由付きの assertion で止め、ラッパーは null でないときだけ作る（今の `types.package` は、Home Manager の `programs.yazi.package` が null のとき型エラーになる）。
- `termfilechooser` の Provider が選ばれたとき、desktopIntegration は次を行う。
  - terminal の Feature の `selected.mkCommand`（`wait = true`、`withCommand = true`）から端末のコマンドを作り、termfilechooser の Program の受け取る option に書く。
  - `fileManager.package` に `programs.yazi.package` を `lib.mkDefault` で書く。`programs.yazi.enable` は求めない。
  - 次のどれかが欠けていれば、理由付きの assertion で止める。graphicalSession の `selected` が空でない。NixOS に組み込んだ Home では `osConfig.xdg.portal.enable` が true。terminal の Feature の `selected` が null でない。
- NixOS に組み込まない Home では、ホスト側の Portal 本体・起動の仕組み・標準の backend と、ユーザーのデータディレクトリの .portal を探す xdg-desktop-portal（1.22.1 は探す）を前提とし、そのことを description に書く。
- ファイル選択が null か desktopIntegration が false なら、これらを何も求めない。GTK を前提にした依存も作らない。

### 保証する範囲

- 保証するのは、管理しているとおりに構成した環境だけ。外部の設定を入れたときの結果は保証しない。
- 新しい構成は、OS の再起動の後に効けばよい。すぐに反映すること、独自の再読み込み、自動の再起動、サービスを個別に反映する手順は扱わない。
- Home の backend が D-Bus と systemd から正しい `ExecStart` で起動し、GUI のアプリにファイルを返すことを保証する。OpenFile の直前に止まっていることや、特定のクライアントが最初に起動することは求めない。
- Portal と D-Bus は systemd の user の環境から探すので、`XDG_DATA_HOME` を既定から変えるときは、systemd の user の環境にも同じ値を渡す。

## Org Protocol（Linux の GUI）

- `desktopIntegration.orgProtocol.enable` は、URL を Emacs に渡す。Darwin では宣言しない。
- 既定で true になるのは、URL を処理できるときだけ。明示的に true にして処理できなければ、理由付きの assertion で止める。Desktop Entry があるだけでは、処理できるとみなさない。
- 処理できる条件は、fileAssociations の textEditor と同じ Emacs の Program の server の条件（fileAssociations の節）。今の server と Org Protocol の読み込みを使い、新しい server の管理の仕組みは作らない。

## fileAssociations

### 持ち分と合成

- 既定アプリの方針は、fileAssociations だけが持つ。media と desktopIntegration は既定アプリを書かない。
- GUI で宣言する。`enable` は Linux でだけ既定で true。
- `handlers` は、video、audio、image、browser、directory、textEditor などの論理的な選択。選べる値は OS ごとに決め、その OS で使えない値は宣言しない（Darwin の節）。
- `mime`（Linux でだけ宣言する）は、任意の MIME 型に順序付きの Desktop ID の候補を足したり、一部を上書きしたりする option。型と名前の細部は計画で決める。知らない Desktop ID から Program を推測しない。
- `autoDefaults.enable`（Linux でだけ宣言する。既定で true）は、使える Program から既定アプリを自動で決める。カテゴリごとに止める option は作らない。
- 評価の順は、明示の `handlers` → その Program の有効化 → Program の最終的な値 → 自動の既定。
  - 明示の handler は、その Program を Feature の有効化の規則で有効にする。Host が Program を false にしていれば、理由付きの assertion で止まる。
  - 自動の既定から Program を有効にしない。誰が Program を有効にしたかは区別しない。
  - 明示の handler は、`autoDefaults.enable` が false でも効く。
- Feature の中での合成は、自動の既定 → `handlers` → `mime` の順に、同じ入力のキーごとに右が勝つ置き換えにする（候補の一覧はつなげない）。Linux では 1 つの `xdg.mimeApps.defaultApplications` の定義にする。Nix が定義を合わせ、Home Manager がワイルドカードの展開・具体的な MIME 型の優先・候補の順・mimeapps.list の生成を行い、OS と XDG が最終的な解決を行う。
- Program 固有の MimeType や専用のスキーム（Radicle など）の既定と、`xdg.mimeApps.defaultApplicationPackages` は一緒に使える。後者は、明示の候補の末尾にパッケージ由来の候補を足し、指定のない型も補う（Home Manager の動き）。
- fileAssociations や `autoDefaults.enable` を false にしても、外からの定義は止めない。fileAssociations を false にして止めるのは自分の出力だけで、共有の `xdg.mimeApps.enable` を false にはしない。option に値があることと、ファイルが実際に作られることは別。

### handler が使える条件（Linux）

| handler             | 使える条件と対象                                                                                                                                                     |
| ------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| video・audio・image | mpv の Program が使える（下）。対象は mpv が対応する MIME 型                                                                                                         |
| browser             | 明示: 指定した Browser の Program（`browser.provider` とは別に判定する）。自動: desktopIntegration の `browser.selected` の Program。対象は HTML・XHTML・HTTP・HTTPS |
| directory           | Yazi と、GUI の端末の起動経路が使える（下）。対象は inode/directory と text/uri-list                                                                                 |
| textEditor          | Emacs の Program の server の条件と emacsclient.desktop。対象は text/plain                                                                                           |
| org-protocol        | desktopIntegration の `orgProtocol.enable`                                                                                                                           |

- **mpv:**
  - Linux では `bin/mpv` と mpv.desktop、Darwin では実行ファイルと、動画・音声に対応した .app と Bundle ID があること。
  - 最終的な `enable` が false か `package` が null なら使えない（自動の既定なし、明示はエラー）。
  - 自動の既定は Program の最終的な状態に従う。たとえば明示の video で mpv が有効になれば、audio と image の自動の既定にも広がる。止めるには `autoDefaults.enable` を false にするか、明示で選ぶ。この広がりと止め方を、`handlers` と `autoDefaults.enable` の description に書く。
  - null でないパッケージは、標準・スクリプト付きのラッパー・明示のカスタム・overlay のどれでも信頼する。登録の情報と起動の動きはパッケージを作る側が保ち、管理している標準の構成はビルド時と nixpkgs の更新時に確かめる。mpv.desktop がない CLI だけの差し替えのように条件を満たさないものは、差し替えた人が整合を取る。評価時の `pathExists` や IFD、由来の追跡、専用のメタデータ、利用側での登録の補いは作らない。
  - Linux では mpv の Program が `xdg.mimeApps.associations.added` に、確かめた画像の型（少なくとも PNG と JPEG）を足す。動画・音声は標準の Desktop Entry を、画像はこの有限の集合を、明示と自動の両方で使う。確かめていないワイルドカード全体は扱わない。この追加は、fileAssociations や `autoDefaults.enable` が false でも残す。
- **Yazi:**
  - terminal の Feature が、Linux で、選んだ terminal の Provider の Desktop ID を Home Manager の `xdg.terminal-exec` に渡し、GUI で `Terminal=true` のアプリを起動できるようにする。terminal の Provider の登録内容に Desktop ID を足す。
  - directory が使えるのは、Yazi（`enable` と、null でない `programs.yazi.package`）と `xdg.terminal-exec`（`enable` と、null でない `package`）の両方がそろうとき。Yazi の `finalPackage` は null でないときだけ読む。null でない互換パッケージは信頼する。
  - そろわなければ自動の既定は作らず、明示はエラーにする。任意の外部のものを探すこと、kitty だけの分岐、directory 専用のラッパーは作らない。
- **Emacs:**
  - textEditor と Org Protocol は、Emacs の Program の同じ server の条件を見る。管理している新しいセッションでは、サービスが有効で、さらに socket activation かユーザーセッションでの起動が必要。両方 false なら、サービスと client が true でも使えない。
  - 明示の textEditor も上の条件を求め、満たさなければエラーにする。

### Darwin

- Program は .app と Bundle ID、Launch Services へのアプリの登録を持つ。fileAssociations の Darwin 側が、UTI と URL スキームの既定を 1 つの activation の経路で設定する。XDG の MIME は使わない。

| handler            | 対象                                                       |
| ------------------ | ---------------------------------------------------------- |
| textEditor = emacs | public.plain-text、public.source-code、public.shell-script |
| video・audio = mpv | public.movie と public.video、public.audio                 |
| browser            | 対応する Browser の HTML・XHTML・HTTP・HTTPS               |

- Darwin で宣言する handler と値は、上の表のものだけ。image = mpv（mpv の .app に画像の登録がない）、browser = qutebrowser（今の版の .app に文書型と URL スキームの登録がない）、directory などは宣言しない。
- Darwin では自動の既定を作らない（`autoDefaults.enable` を宣言しない）。fileAssociations は既定で有効にしないので、既定アプリは Host が `handlers` を書いたときだけ変わる。
- Emacs の `registerEmacsApp` は登録だけにし、今の `duti -s` を fileAssociations の Darwin 側に移す。Emacs だけでは既定を変えない。新しいユーザーで fileAssociations が false か未指定なら、旧の既定を再現せず、今ある OS の設定も消さない。
- activation の順は、Home Manager の `copyApps`（Glide・mpv などの .app を置く）→ `registerEmacsApp`（今の `writeBoundary` の後から `copyApps` の後へ移す）→ 既定を設定する新しいノード。独自の登録ノードを持つ Provider を足したら、そのノードも既定を設定するノードの依存に加える。
- Browser・Emacs・mpv の最初の activation で出す変更の依頼と、OS の同意が要るときの承認後の照会を分ける。利用者の承認を正常な流れとし、未承認や拒否は成功としない。独自の状態管理や再試行は作らない。
- 使えない関連付けがあっても、Program と Web Playback は成り立たせる。登録の情報が足りないときは、nixpkgs か Program の package の override で直すことを優先する。Darwin の mpv の画像の Info.plist の補いと、qutebrowser の登録の補いは、この設計ではしない。Neovim は将来の候補で、Neovide などの実装と本番の選択肢は扱わない。

## 移行

- 旧 option は宣言ごと消し、明示の設定は module system の「option がない」エラーで止める。
- 移行の途中で、旧 option が一部の OS でだけ意味を持つ間は、その OS でだけ宣言する（例: Linux を移してから Darwin を移すまでの `media.programs` は Darwin でだけ）。
- 旧の MIME の対応表をまるごと置き換えることや、旧の候補の順を完全に再現することは求めない。意図した変更は記録する。
- 進める順:
  1. mpv の Program。
  2. Browser の選択と niri での自動起動、Portal の Provider と termfilechooser の Program、media の Linux 側（`media.krita.enable`）、NixOS の desktopIntegration の撤去。
  3. fileAssociations と Linux 側、mpv の画像の型の追加、terminal の Desktop ID と `xdg.terminal-exec`、Emacs の server の条件の共有、Browser ごとの Web Playback。
  4. Darwin 側と、旧の経路（`media.programs`、`media.firefoxIntegration`）の撤去。
- 各段階で、管理している構成が成り立つようにする。

## 受け入れの条件

- **mpv:** 標準の package で `bin/mpv` と mpv.desktop（Darwin では .app の Bundle ID と動画・音声の登録）があることを、ビルドで確かめる。
- **niri:** Browser の起動コマンドに空白や引用符が入っても、niri の設定で 1 つのコマンドとして正しく引用される。
- **Portal:**
  - `xdg.configHome`・`xdg.dataHome` を既定以外にした Home で、登録の 3 つと選択のキーがその場所に出る。
  - Provider の .portal の `DBusName` を持つ D-Bus の定義がなければ、ビルドが失敗する。
  - 実機の NixOS と niri で、OS の再起動を挟み、`fileChooser.provider` を null → `termfilechooser`（D-Bus のサービスのディレクトリがまだない初回を含む）→ null と切り替える。
  - `termfilechooser` を選んでいるとき、Home の .portal・D-Bus の定義・unit が解決され、D-Bus と systemd から起動する。`systemctl --user show` の `FragmentPath` が `~/.config/systemd/user/` を、`ExecStart` と実際のプロセスが Home のパッケージを指す。
  - GTK のアプリの OpenFile で、kitty 上の Yazi で選んだ空白入りのファイルの URI が返る。D-Bus のサービス定義がない隔離した負の例と、設定を外した負の構成で、`UseIn` によるフォールバックで偽の成功にならないことも確かめる。選択のログだけでは合格にしない。
  - null に戻したとき、Home の登録の 3 つ・選択のキー・ラッパーが消える。標準のファイル選択の動きは記録するが、保証の外なので合格の条件に含めない。
  - NixOS に組み込んだ Home は、システムの切り替え 1 回で両側を更新する。組み込まない Home は、システム側の旧 backend と登録を外してから Home を更新する。どちらも OS の再起動で反映し、世代が混ざった状態は保証しない。
- **組み合わせ:** media だけ（terminal が false の場合を含む）、desktopIntegration だけ、fileAssociations だけ、既定の構成、Program を個別に true・false にした構成で、依存の循環と、ほかの Feature の暗黙の有効化がない。
  - desktopIntegration が false で `browser.provider = "glide"` が残っていても、Browser からの自動の既定 4 種と Web Playback が止まり、Host が直接有効にした glide と明示の `handlers.browser` は成り立つ。`browser.provider` が null の場合も確かめる。
  - 明示の `handlers.browser` が `browser.provider` と違うとき（例: `browser.provider = "glide"`、`handlers.browser = "qutebrowser"`）、明示の handler がその Program を有効にして既定の Browser になり、Host が Program を false にしていれば理由付きの assertion で止まる。
- **mpv の既定アプリ:** Linux、GUI、`autoDefaults.enable` が true、競合なしの構成で次を確かめる。

| 構成                                            | 結果                                |
| ----------------------------------------------- | ----------------------------------- |
| `media.mpv.enable = false` と明示の video = mpv | video は明示、audio と image は自動 |
| mpv の Program だけを有効にする                 | 3 つとも自動                        |
| 最終的な `enable` が false か `package` が null | 自動なし、明示はエラー              |
| `autoDefaults.enable = false` と明示の video    | 動画だけ                            |

- 上に加えて、IFD を使わずに、標準・条件を満たす明示のカスタム・overlay が同じに扱われることを確かめる。Web Playback の録画用のテスト構成も条件を満たす。mpv の Program の `[Added Associations]` は、fileAssociations や `autoDefaults.enable` が false でも残る。`[Added Associations]` と `[Default Applications]`、GIO の既定と登録の照会、実際の PNG と JPEG の表示、対応する動画・音声の代表例を確かめる。
- **合成と共存:** 外からの定義がない構成と、共存の構成を分けて確かめる。

| 入力                                                                                                  | 結果                                                                                                                |
| ----------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------- |
| `handlers.browser = "glide"` と `mime."text/html" = [ "reader.desktop" "fallback.desktop" ]`          | HTML は reader → fallback、XHTML・HTTP・HTTPS は glide                                                              |
| `video/*` を `lib.mkForce "chosen.desktop"`、外から `video/mp4` を `lib.mkDefault "external.desktop"` | WebM は chosen、MP4 は external（text/* と text/html も確かめる）                                                   |
| HTML を chosen にし、HTML と PDF を持つ `defaultApplicationPackages`                                  | HTML は chosen → パッケージ由来、PDF はパッケージ由来。複数のパッケージの末尾の順も確かめる                         |
| Radicle を有効にし、fileAssociations を false                                                         | rad の設定の値は残る。ほかに出力を求めるものがなければファイルは作られず、`xdg.mimeApps.enable = true` なら作られる |

- 競合するシステムの規則の結果は、OS と XDG で実際に適用されるかで確かめる。外からの独立した定義は消さない。
- **Emacs:** media と desktopIntegration を false、Emacs を true にし、fileAssociations の true と false で評価する。
  - 作られていない org-protocol.desktop への自動の規則がない。
  - サービスだけ・client だけ・両方 true と、server の起動経路の有無を比べ、text/plain の条件を確かめる。明示の textEditor は `autoDefaults.enable` が false でも効き、依存を明示的に false にすると理由付きのエラーになる。サービスと client が true で、socket activation とユーザーセッションでの起動の両方が false の場合も負の例にする。
  - Org Protocol: server が起動していない状態と socket で待っている状態で、作った Desktop Entry から URL が Org の handler に届くことと、最初の実ファイルが Emacs のバッファに届くことを、別々に確かめる。セッションの起動経路も確かめる。
- **Yazi:** GUI の端末の経路があるときの明示の directory = yazi で Program が有効になり、Host が false にしていれば理由付きの assertion で止まる。Yazi がなければ inode/directory と text/uri-list の自動の規則はない（今からの変更）。Yazi と `xdg.terminal-exec` の `enable = true`・`package = null` を、個別と両方で確かめる。外から入れていなければ自動の既定はなく、明示はエラーになる（型エラーで隠さない）。kitty・alacritty・wezterm の Desktop Entry と子コマンドの起動、GIO の既定・登録・実際のディレクトリの受け渡しを確かめる。
- **Web Playback:** Browser なし・つなぎ方なし・mpv なしでは既定で false になり、明示の true はエラーになる。別に有効にした mpv で成り立つ。条件を満たす録画用の `finalPackage` に URL が届くこと、false にしたときと Browser を切り替えたときに設定が残らないことを確かめる。Firefox の新しいプロファイルで ff2mpv が有効になり、Browser の操作で送れること（native messaging host を直接呼ぶだけでは合格にしない）。qutebrowser は `,m` で今の URL を mpv に渡す。
- **Darwin:**

| 対象                                            | 確かめること                                                                                                                                                                             |
| ----------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Emacs だけで、fileAssociations が未指定か false | 新しいユーザーで旧の 3 つの UTI を設定しない                                                                                                                                             |
| fileAssociations が true で `handlers` が未指定 | 既定を変えない                                                                                                                                                                           |
| 明示の textEditor = emacs                       | 最初の activation で依頼し、承認後に 3 つの UTI を個別に照会する                                                                                                                         |
| Emacs が true で、別のエディタを選ぶ            | テスト用の構成で `handlers.textEditor = "test-editor"` から登録済みのテスト用アプリを選び、activation をやり直しても 3 つとも別の Bundle ID のまま。テスト用の Provider は本番に混ぜない |
| Browser の切り替え                              | 明示の `handlers.browser` を切り替え、HTML・XHTML・HTTP・HTTPS をそれぞれ承認後に照会する                                                                                                |
| mpv                                             | 明示の video と audio の既定を設定する                                                                                                                                                   |
| qutebrowser                                     | Web Playback を true にし、`,m` から `finalPackage` の実行ファイルに URL が届く。関連付けを選ばない場合やほかの Browser を選ぶ場合も、Program と Web Playback は使える                   |
| glide                                           | 4 つの Darwin の Home すべてで、Glide.app と使うプロファイルの ff2mpv があり、manifest の `allowed_extensions` と拡張の ID が一致し、URL が mpv に届く                                   |

- Darwin で宣言しない option と値（`fileChooser.provider`、`orgProtocol.enable`、`autoDefaults.enable`、image = mpv、browser = qutebrowser）を書くと、評価が「option がない」か型のエラーで止まる。
- テスト用のエディタは、実ファイルを受け取れる登録済みのアプリを使う。qutebrowser の文書型・URL スキームの登録と、OS 経由での URL の受け取りは、将来の関連付けの対応のときに確かめる。
- **CI:** `nix/ci/default.nix` の macos-14 を macos-latest にしてワークフローを作り直し、実際のジョブが aarch64-darwin であることを確かめる。Darwin を移す PR では、aarch64-darwin-a と aarch64-darwin-hiromichisugiura の、テーマ light と dark の 4 つの Home のビルドを macOS の runner で必須にする。ビルドの生成物の確認と、macOS の実機での操作は、別の受け入れの条件として扱う。runner の image の更新は許し、Nix の inputs の固定とは区別する。
