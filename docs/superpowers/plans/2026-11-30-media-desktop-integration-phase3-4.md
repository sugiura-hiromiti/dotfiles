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

### API の名前と型

**状態:** 2026-12-12 に確定した。設計書の食い違う箇所には、この節への置き換えを書いた。

#### 構造で決まること

設計書は構造による一貫性の保証より前に書いたので、次の 4 点は今の構造に合わせて読み替える。

- **提供条件は Program の `active` で表す。** Host は `dotfiles` しか書けず、上流の `programs.mpv`・`programs.yazi`・`services.emacs` を書くのはそれぞれの Program だけになった。Program は active なら、mpv.desktop、Yazi、Emacs の Server（Linux では socket activation）を必ず出す。設計書が提供条件に挙げる「package が null」や「Emacs のサービス・client・起動経路を個別に変えた構成」は、今の構造では作れない。そのため、条件のための option は新しく作らない。
- **Feature は上流を読まない。** 設計書の「`programs.yazi.package` / `xdg.terminal-exec.package` が非 null であることを確認」は、Program の `active` を読むことに置き換える。
- **既定値は、要求する先の `active` を読めない。** 要求先の `active` は `enable` を読み、`enable` の既定値は要求表を通って元の既定値を読むので、評価が循環する。設計書の「Org Protocol は URL 処理可能な場合だけ既定 ON」と「Web Playback の既定 ON は実効 mpv が揃う場合のみ」は、この形では書けない。
- **依存不足を assertion では止めない。** Feature・Program の値を確かめる assertion は書かない（AGENTS.md）。設計書の「明示 ON で依存不足なら理由付きエラー」は、要求表で満たす。明示した handler は Program を要求し、Host がその Program を `false` にすると要求表の assertion が止める。tty の構成では、GUI が要る Feature の `active` が false になる。

#### fileAssociations

| option                               | 型                                                         | 既定           | 宣言する所  |
| ------------------------------------ | ---------------------------------------------------------- | -------------- | ----------- |
| `enable`                             | `mkFeature`（`gui = true`、`platforms = [ "linux" ]`）     | 要求があるとき | interface   |
| `handlers.video`・`.audio`・`.image` | `nullOr (enum [ "mpv" ])`                                  | `null`         | interface   |
| `handlers.browser`                   | `nullOr (enum [ "firefox" "glide" "qutebrowser" ])`        | `null`         | interface   |
| `handlers.directory`                 | `nullOr (enum [ "yazi" ])`                                 | `null`         | interface   |
| `handlers.textEditor`                | `nullOr (enum [ "emacs" ])`                                | `null`         | interface   |
| `autoDefaults.enable`                | `bool`                                                     | `true`         | interface   |
| `linux.mime`                         | MIME 型から Desktop ID の候補のリストへ（`str` は 1 要素） | `{ }`          | Home の実装 |

- handler の値は Program の名前にする。明示した handler は、その Program を要求表で要求する（`dotfiles.programs.<名前>.requestedBy."fileAssociations.<分類>"`）。directory を選ぶと、interface の要求で terminal Feature も要求する（端末起動経路）。
- Host は `enable` と handlers を `common.nix` に、`linux.mime` を `home.nix` に書く。
- 合成は、自動既定 → handlers → `linux.mime` の順で、MIME 型ごとに右を優先して置き換える（候補は連結しない）。結果は base の寄与表 `dotfiles.mimeApps.defaultApplications` に足す。`linux.mime` の Desktop ID から Program を推測しない（要求しない）。
- org-protocol は handler にしない。選べる値が 1 つで、`desktopIntegration.orgProtocol.enable` が選択を兼ねるため。fileAssociations は、Org Protocol が有効なときに `x-scheme-handler/org-protocol` を `org-protocol.desktop` にする。Org Protocol を有効にすること自体が明示の選択にあたるので、autoDefaults を OFF にしてもこの既定は足す。

自動既定は次の条件で作る。MIME 型は、その Program の登録（次項）から引く。

| 分類         | 条件                                                   | 引く登録                         |
| ------------ | ------------------------------------------------------ | -------------------------------- |
| video・audio | mpv が active                                          | mpv の `video`・`audio`          |
| image        | mpv が active                                          | mpv の `image`（確認した型だけ） |
| browser      | `desktopIntegration.browser.selected` が `null` でない | その Browser の `browser`        |
| directory    | yazi と terminal-exec（下記）が active                 | yazi の `directory`              |
| textEditor   | emacs が active                                        | emacs の `textEditor`            |

#### handlers の拡張点

base に登録表 `dotfiles.handlerProviders.<名前>` を足す。handler に選べる Program は、Provider と同じく `always` で自分を登録する。名前は `dotfiles.programs.<名前>` と同じにする。

| 項目        | 型                     | 意味                                            |
| ----------- | ---------------------- | ----------------------------------------------- |
| `desktopId` | `str`                  | 既定にする Desktop Entry（例: `mpv.desktop`）   |
| `mimeTypes` | `attrsOf (listOf str)` | 分類ごとに、その Program を既定にできる MIME 型 |

- Program を足すときは、登録と interface の enum の両方を直す（Provider と同じ）。
- mpv は有限の型を登録する。`video`・`audio` は固定版の mpv.desktop の `MimeType` にある型、`image` は表示を確かめた型（PNG・JPEG から）にする。`video/*` のようなワイルドカードは使わない。Home Manager は、ワイルドカードを shared-mime-info が知るすべての型に展開するため。型の一覧は Nix に書く（IFD は使わない）。一覧は mpv.desktop と照らさないので、mpv の更新で mpv.desktop の型が変わっても、手で直すまで一覧は変わらない。mpv Program は `image` の型を `xdg.mimeApps.associations.added` に書く。

代案（採らない）: Program ごとの読み取り専用 option（`dotfiles.programs.mpv.desktopId` など）。共通の宣言がないので、Program ごとに形が揃う保証がない。

代案（採らない）: Home Manager の `xdg.mimeApps.defaultApplicationPackages`。build 時に Desktop Entry の `MimeType` を読むので、型を書かずに済む。ただし、パッケージ単位なので video と audio を分けて選べない。また、パッケージ由来の候補を明示した候補の後ろに連結するので、設計書の右優先置換と合わない。

#### Terminal の Desktop ID と端末起動経路

- `dotfiles.terminalProviders.<名前>.desktopId`（`str`）を足す。kitty は `kitty.desktop`。
- `xdg.terminal-exec` は、新設する terminal-exec Program（Home、`gui = true`、`platforms = [ "linux" ]`）が書く。この Program は option `desktopIds`（`listOf str`）を持ち、`xdg.terminal-exec.enable` と `settings.default` に書く。
- Terminal Feature は、Linux で terminal-exec Program を要求し、選んだ Terminal の `desktopId` を `desktopIds` に書く。tty の構成では terminal-exec の `active` が false になるので、設計書の「TTY では要求しない」は構造で満たせる。

代案（採らない）: base の option にする。terminal-exec はパッケージを入れるものなので、Program に置く。

#### Emacs の Server 提供条件

- 新しい option は作らない。Org Protocol と textEditor は、`dotfiles.programs.emacs.active` を共通の条件として読む（「構造で決まること」）。
- Org Protocol の既定は今のまま、ON で emacs を要求する。設計書の「URL 処理可能な場合だけ既定 ON」は循環するので、この形に置き換える。

#### Web Playback

- `dotfiles.features.media.webPlayback.enable`（interface、`bool`、既定 `true`）。`desktopIntegration.browser.selected` が adapter のある Browser のときだけ効き、そのとき mpv を要求表で要求する（`media.webPlayback`）。
- adapter は Browser Program の option にする。firefox と glide に `ff2mpv.enable`（既定 `false`）と `ff2mpv.player`（mpv の実行ファイル）を足し、Program が拡張と native host（`ff2mpv-rust`）を入れる。media は、選ばれた Browser のこの option を書く。`player` には、mpv Program に新設する読み取り専用の `package`（`programs.mpv.finalPackage`）を渡す。ff2mpv-rust は、`$XDG_CONFIG_HOME/ff2mpv-rust.json`（未設定なら `~/.config/ff2mpv-rust.json`）の `player_command` と `player_args` で player を起動する。Browser Program はこの file に `player` の実行ファイルの store path を書き、引数は ff2mpv-rust の既定（`--no-terminal --`）のままにする。file は text でなく path で書く。text だと、2 つの Browser が書いたときに 2 つの文書がつながり、ff2mpv-rust は黙って既定に戻る。path なら、上流の値の書き手の検査が 2 つ目の書き手を止める。
- adapter のある Browser（firefox・glide）は、media の実装が列挙する。
- firefox Program が今いつも入れている ff2mpv は、この adapter に移す。Web Playback を OFF にしたり Browser を切り替えたりすると、拡張と native host が消える（設計書の「OFF / Browser 切替後は…残さない」）。
- Qutebrowser の `,m` は、実構成が使わないので変えない。

### 実装・移行

- 独立の fileAssociations Feature と Linux adapter を追加する。Feature は GUI が要ることを宣言し（tty の構成では `active` が false）、`platforms` は Linux にする（Darwin は Phase 4 で足す）。Linux の Host が `common.nix` で有効にする。旧 media.mimeApps / desktopIntegration.mimeApps と管理対象 Host の利用者向け直接指定を一括移行。API の名前と型（上記）に従い、設計の合成順と提供条件を適用する（外部の独立した寄与は消さない）。
  - **結果:** 実装済み。旧 `media.mimeApps` と `desktopIntegration.mimeApps` は消した（管理対象 Host は直接指定していなかった）。drvPath が変わったのは Linux の 20 構成で、違いはどれも Home の mimeapps.list だった。GUI の構成では、mpv の動画・音声が `video/*`・`audio/*` から mpv.desktop の型（動画 39、音声 62）に、画像が `image/*` から PNG・JPEG に変わり、Added Associations に PNG・JPEG が入った。Browser・Yazi・emacsclient・Org Protocol の既定は変わらない。tty の構成では mimeapps.list がなくなった（旧 `media.mimeApps` は tty でも書いていた）。Darwin の 8 構成は一致した。
- mpv Program に画像 MIME 追加登録を実装し、固定版 Desktop Entry・表示確認に基づく有限の対応型集合を明示・自動双方に使用。
  - **結果:** 実装済み（fileAssociations と同じ変更）。型の一覧は `nix/modules/home/programs/mpv/mime-types.nix` に書いた。Added Associations は Linux の GUI の構成でだけ書く。
  - **結果（build 時の検証）:** mpv Program の build が、最終パッケージに mpv.desktop があることを確かめる（受入条件の「足す生成物の検証」）。`bin/mpv` は、mpv.conf の検査が実行して確かめる。どちらも Linux の構成でだけ走る。名前を変えた Desktop ID で build が止まることを 1 回確かめた。drvPath が変わったのは Linux の 20 構成で、違いはどれも Home の世代に加わった `mpv-desktop-entry-check` だった。Darwin の 8 構成は一致した。
- `fileAssociations.handlers` と `autoDefaults.enable` の description に、明示 handler が Program を要求し、その Program の提供で他カテゴリの自動既定にも波及すること（止めるには autoDefaults OFF）を明記する。
  - **結果:** 実装済み（fileAssociations と同じ変更）。
- Terminal と FileChooser の選択 API を、[契約の設計書](../specs/2026-11-10-feature-capability-provider-contract-design.md) の「Provider の選択 API」（Browser の形）に揃える。選択肢は、各 Provider が足すのではなく、Feature の interface が列挙する。
  - Terminal は、`provider` を `str` から enum にする（`null` は許さない）。enum は interface（`nix/modules/shared/features/terminal.nix`）で宣言するので、Host は選択を `home.nix` から `common.nix` に移す。知らない名前は型が止めるので、`unknown terminal provider` の assertion を消す。`selected` は Provider の属性セットから名前に変え、無効時は `null` にする。Provider の情報は `terminalProviders.${selected}` で引くように、利用側（`file-chooser.nix` が termfilechooser Program に渡す Terminal のコマンド、Terminal Feature のセッションへの寄与）を書き換える。
  - FileChooser は、読み取り専用の `fileChooser.selected` を足す。Portal の選択は、今までどおり session の portal の寄与表（`dotfiles.session.portals`）に入る。
  - **結果:** 実装済み。全 28 構成の drvPath が変更前と一致した。Host が知らない名前を書くと、型の誤りとして評価が止まり、Host の file と値が示される（`provider = "foo"` で 1 回確かめた）。
- Terminal Provider の Desktop ID を xdg.terminal-exec に渡す。Yazi が要る選択（FileChooser の termfilechooser、fileAssociations の directory の handler）をした Feature は、yazi Program を要求表で要求する（desktopIntegration は移行でそうなった）。`inode/directory` と `text/uri-list` の自動規則は、Yazi を提供する構成でだけ作る（今は desktopIntegration が常に書いている。旧動作からの変更）。Emacs の Server 提供条件を Org Protocol と textEditor で共有する。
  - **結果（端末起動経路）:** 実装済み。Terminal Feature が Linux で terminal-exec Program を要求し、選んだ Terminal の Desktop ID を渡す。drvPath が変わったのは GUI の Linux 10 構成で、違いはどれも Home の `xdg-terminal-exec` のパッケージと `xdg-terminals.list` だった。tty と Darwin の構成は一致した。
  - **結果（Yazi と Emacs）:** 実装済み（fileAssociations と同じ変更）。directory の自動既定は、Yazi と terminal-exec がともに active な構成でだけ作る。textEditor と Org Protocol の既定は、`dotfiles.programs.emacs.active` を読む。
- Browser 別 Web Playback adapter を新しく作る。旧 `media.firefoxIntegration` は、構造による一貫性の保証の移行で移さずに消した。今は firefox Program が ff2mpv の拡張と native host（`ff2mpv-rust`）を自分で入れ、実構成の Glide には ff2mpv がない。firefox Program の ff2mpv は、この adapter に移す（API の名前と型）。Darwin では、Phase 4 で Browser を選べるようになってから効く。
  - **結果:** 実装済み。player は ff2mpv-rust の設定 file で渡す（API の名前と型）。drvPath が変わったのは GUI の Linux 10 構成で、違いはどれも Home の、Glide のプロファイルの ff2mpv の拡張、`~/.glide-browser/native-messaging-hosts` の ff2mpv-rust の manifest、`~/.config/ff2mpv-rust.json` だった。manifest の `allowed_extensions` は、拡張の ID（`ff2mpv@yossarian.net`）と一致した。tty と Darwin の構成は一致した。実構成は Firefox を使わないので、firefox Program から ff2mpv を外しても、どの構成も変わらない。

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

**対象:** desktopIntegration Feature（`nix/modules/{shared,home}/features/desktop-integration.nix`。interface の `platforms` を含む）、`desktop-integration/org-protocol.nix`、fileAssociations Feature（interface の `platforms`）と Darwin adapter、既定設定ノードの書き手（base か新設の Program）、FileChooser の内部 adapter、`nix/modules/home/programs/emacs/darwin-app.nix`、Darwin の Host の `common.nix`・`home.nix`、`media.nix`、Browser Program、`nix/ci/default.nix`。

- Darwin の Host も、`common.nix` で desktopIntegration と fileAssociations を有効にし、Browser に Glide を選ぶ（desktopIntegration と fileAssociations の `platforms` に Darwin を足し、Darwin の Host の `home.nix` から Glide の直接の有効化を消す）。FileChooser の null は無寄与、Provider の指定は理由付きエラー。Org Protocol は既定 OFF、明示 ON はエラー。自動既定は Linux と同じ規則で導出する。mpv の画像は自動既定を導出せず、明示は理由付き未対応エラー。XDG Portal / MIME / Desktop Entry を生成しない。
- Darwin fileAssociations adapter と activation DAG を導入し、registerEmacsApp（emacs Program）の duti -s を既定設定ノード（新規）へ移す。Feature は上流の `home.activation` を書けないので、adapter は既定設定を入口（base の寄与表か、新設の Program の option。着手時に決める）に足し、ノードはその読み手が書く。`copyApps` → `registerEmacsApp` → 既定設定ノードの順と、独自の登録ノードを持つ Provider があればその依存は、activation の DAG（`entryAfter`・`entryBefore`）で表す。新規ユーザーで初回要求・必要な OS 同意の承認後の実効値確認を分け、未承認・拒否を成功扱いしない。

### 実機・生成物の受入条件

実構成（Darwin の 4 Home）の組み合わせで確かめる。Darwin の Host も fileAssociations を有効にするので、Darwin adapter と自動既定は実構成が使う。明示 `handlers` は、Darwin の Host が選んだ場合だけ、その構成で確かめる（表の「選んだ Host」）。

| 対象                          | 確認                                                                                                                                                                                   |
| ----------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 自動既定（handlers 未指定）   | 初回 activation で、textEditor=emacs の3種 UTI、video / audio=mpv の動画・音声、browser=Glide の HTML / XHTML / HTTP / HTTPS を要求し、OS の承認が要るものは承認後に、それぞれ実効照会 |
| 選んだ Host の明示 `handlers` | 明示した handler を同じく要求し、OS の承認が要るものは承認後に実効照会                                                                                                                 |
| mpv                           | 標準 .app の Bundle ID と動画・音声登録を、mpv Program の build 時に検証する（全実構成の build で走る）                                                                                |
| Glide                         | 4 Home 全件で Glide.app、使用プロファイルの ff2mpv、manifest allowed_extensions と拡張 ID の一致、URL が最終 mpv へ到達                                                                |

実構成が使わない組み合わせ（別の editor を選んだ Fixture、Browser の切り替え、Qutebrowser、fileAssociations か `autoDefaults.enable` を OFF にした構成）は確かめない。旧経路のうち、`media.firefoxIntegration` は構造による一貫性の保証の移行で、`media.programs` は Phase 3 の前に撤去済み。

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
