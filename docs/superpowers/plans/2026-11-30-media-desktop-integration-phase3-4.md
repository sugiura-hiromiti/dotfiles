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
- Darwin の Glide は、Darwin の Host の `home.nix` が `dotfiles.programs.glide.enable` で直接有効にした。Phase 4 で `browser.provider` 経由に置き換えた。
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

**状態:** 2026-12-12 に確定した。設計書の食い違う箇所には、この節への置き換えを書いた。Darwin の分と、それに合わせて変えた形（`handlerProviders` を OS ごとに分けるなど）は、「API の名前と型（Phase 4）」に書く。

#### 構造で決まること

設計書は構造による一貫性の保証より前に書いたので、次の 4 点は今の構造に合わせて読み替える。

- **提供条件は Program の `active` で表す。** Host は `dotfiles` しか書けず、上流の `programs.mpv`・`programs.yazi`・`services.emacs` を書くのはそれぞれの Program だけになった。Program は active なら、mpv.desktop、Yazi、Emacs の Server（Linux では socket activation）を必ず出す。設計書が提供条件に挙げる「package が null」や「Emacs のサービス・client・起動経路を個別に変えた構成」は、今の構造では作れない。そのため、条件のための option は新しく作らない。
- **Feature は上流を読まない。** 設計書の「`programs.yazi.package` / `xdg.terminal-exec.package` が非 null であることを確認」は、Program の `active` を読むことに置き換える。
- **既定値は、要求する先の `active` を読めない。** 要求先の `active` は `enable` を読み、`enable` の既定値は要求表を通って元の既定値を読むので、評価が循環する。設計書の「Org Protocol は URL 処理可能な場合だけ既定 ON」は、この形では書けない。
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
- mpv は有限の型を登録する。`video`・`audio` は固定版の mpv.desktop の `MimeType` にある型に、`video/matroska`・`video/matroska-3d`・`audio/matroska`・`audio/x-m4b`・`audio/x-opus+ogg`・`audio/x-speex+ogg` を足したもの、`image` は表示を確かめた型（PNG・JPEG から）にする。足す 6 つは、shared-mime-info が `.mkv`・`.mk3d`・`.mka`・`.m4b`・`.opus`・`.spx` に付ける型名で、mpv.desktop にはない。GIO は別名と親の型をたどって mpv を見つけるが、`xdg-open` はたどらない。`video/*` のようなワイルドカードは使わない。Home Manager は、ワイルドカードを shared-mime-info が知るすべての型に展開するため。型の一覧は Nix に書く（IFD は使わない）。一覧は mpv.desktop と照らさないので、mpv の更新で mpv.desktop の型が変わっても、手で直すまで一覧は変わらない。mpv Program は `image` の型を `xdg.mimeApps.associations.added` に書く。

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
- emacs Program は、サービスの起動の制限時間を 10 分に延ばす。Emacs のパッケージは OS の起動ごとに入れ直すので（意図したもので、`elpa` は永続化しない）、最初の起動に約 2 分かかる。systemd の既定の 90 秒では途中で止められ、client が渡そうとしている URL・ファイルが失われる。
- Emacs の設定は、`compilation-auto-jump-to-first-error` を `'if-location-known` にする。`t` だと、パッケージを入れるときの警告にも効く。Emacs は見つからないファイルの場所を質問し、最初の URL・ファイルの処理がそこで止まる。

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
- Browser 別 Web Playback adapter は、作った後に消した（2026-12-16）。Firefox の ff2mpv の拡張と native host も消した。理由は設計書の「Browser」にある。旧 `media.firefoxIntegration` は、構造による一貫性の保証の移行で移さずに消した。

### 受入条件

保証するのは実構成が使う組み合わせだけで、次の 3 つで満たす。実構成が使わない組み合わせの構成（Media だけを選んだ構成、desktopIntegration を有効にして Browser を選ばない構成、desktopIntegration なしで Browser を選んだ構成、Alacritty・WezTerm・Qutebrowser、mpv・Yazi・terminal-exec の package null、明示カスタム・overlay の mpv、Emacs のサービス・client・起動経路を個別に変えた構成、Program を個別に ON/OFF した構成、外部の寄与（Radicle など）や `defaultApplicationPackages` との共存など）は確かめない。合成の規則（自動既定と、明示 handler・外部の寄与・`defaultApplicationPackages` との合成）も、実構成の組み合わせを動かして確かめるだけにし、偽の入力で確かめるテストは足さない。

**構造:**

- Feature は、必要な Program と Feature を要求表で要求する。明示 handler は、`browser.provider` と違う Program でも（例: provider=glide、handlers.browser=qutebrowser）、その Program を要求して既定にする。directory の handler の Yazi も同じ。Host の `enable = false` は、共通の assertion が要求元と理由を示して止める。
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
- termfilechooser のラッパーのテスト（`behavior-termfilechooser-wrapper`）を維持する。

**結果（2026-12-16）:** 実機で確かめた（[検証記録](../evidence/2026-12-16-phase3-real-machine.md)）。不合格が 2 件あり、どちらも直して確かめ直した。`xdg-open` で `.mkv`・`.mka`・`.opus` が開けない件は、mpv の型の一覧に足した。同じ理由で開けなかった `.mk3d`・`.m4b`・`.spx` も足した。起動後の最初の URL・ファイルが Emacs に届かない件は、起動の制限時間を延ばし、パッケージの警告への自動ジャンプが質問を開かないようにした。

## Phase 4 — Darwin adapters と旧経路撤去

**対象:** desktopIntegration・fileAssociations の interface（`nix/modules/shared/features/{desktop-integration,file-associations}.nix`）、`desktop-integration/org-protocol.nix`、fileAssociations の adapter（`nix/modules/home/features/file-associations/`。Darwin は新規）、base の登録表（`nix/modules/home/base/providers.nix`）と既定アプリの表（新規。`launch-services.nix`）、handler に選べる Program（`nix/modules/home/programs/{emacs,firefox,glide,mpv,qutebrowser,yazi}/`）、Darwin の Host の `common.nix`・`home.nix`。

### API の名前と型（Phase 4）

**状態:** 2026-12-16 に確定した。設計書の食い違う箇所には、この節への置き換えを書いた。

#### 構造で決まること

- **アプリの登録と既定の設定は、base だけが書く。** 上流の `home.activation` は型が `dagOf` なので、書き手の検査は全体を 1 つの値と数える。emacs Program の `registerEmacsApp` を残したまま、別の module が既定の設定を書くと、評価が止まる。Feature は上流を書けない。そこで、base に表を置き、Feature が表に足し、base が activation を書く。`registerEmacsApp` は消す。検査は変えず、テストも足さない。
- **Darwin で対応しない選択は、型が止める。** 選択肢の enum を OS ごとに変える。エラーには選べる値だけが出るので、理由は option の description に書く。設計書の「理由付き未対応エラー」には、値を確かめる assertion が要る（AGENTS.md）ので、やめる。
- **Bundle ID は書かない。** Program は `.app` の path を登録し、build が `Info.plist` から Bundle ID を読む。path の誤りと、Bundle ID のないアプリは、build を止める。
- **自動既定の規則は 1 つにする。** 分類ごとの Program と条件（Phase 3 の自動既定の表）は、Linux と Darwin の adapter が同じ定義を読む。Program が、その OS の登録にその分類を持たなければ、既定は作られない。

#### base の既定アプリの表

`dotfiles.launchServices` を足す。fileAssociations の Darwin adapter が足し、base が使う。

| option    | 型                    | 意味                                                                       |
| --------- | --------------------- | -------------------------------------------------------------------------- |
| `types`   | `attrsOf pathInStore` | ファイルの種類（点で始まる拡張子か UTI）から、既定にする `.app` の path へ |
| `schemes` | `attrsOf pathInStore` | URL スキームから、既定にする `.app` の path へ                             |

表が空でなければ、base は次の 2 つを書く。

- activation の `registerApps`。表のアプリを `lsregister` で macOS に登録する。macOS が知らないアプリは既定にできないので、アプリを写す `copyApps` の後、`onChange` を実行する `onFilesChange` の前に置く。
- 設定ファイル `~/.config/duti/default-apps`。内容が変わったときだけ、Home Manager の `onChange` が `duti` に読ませる。

表が変わらない switch は、既定を要求しない。macOS 26.4 から、既定の変更は型 1 つごとに[確認の画面が出る](https://scriptingosx.com/2026/03/macos-26-4-brings-more-default-app-confirmation-prompts/)ため。断った既定は、自動では要求し直さない。要求し直すには `nix run nixpkgs#duti -- ~/.config/duti/default-apps` を実行する。

#### handlers の登録

`dotfiles.handlerProviders.<名前>` を OS ごとに分ける。`linux` と `darwin` の既定は `null` で、その Program がその OS で既定にならないことを表す。

| 項目              | 型                     | 意味                                                  |
| ----------------- | ---------------------- | ----------------------------------------------------- |
| `linux.desktopId` | `str`                  | Phase 3 の `desktopId`                                |
| `linux.mimeTypes` | `attrsOf (listOf str)` | Phase 3 の `mimeTypes`                                |
| `darwin.app`      | `pathInStore`          | 既定にする `.app` の path                             |
| `darwin.types`    | `attrsOf (listOf str)` | 分類ごとに、その Program を既定にできるファイルの種類 |
| `darwin.schemes`  | `attrsOf (listOf str)` | 分類ごとに、その Program を既定にできる URL スキーム  |

Darwin の登録は次のとおり。

| Program        | 分類       | 登録                                                             |
| -------------- | ---------- | ---------------------------------------------------------------- |
| mpv            | video      | `.mp4`・`.mov`・`.m4v`                                           |
| mpv            | audio      | `.mp3`・`.m4a`・`.wav`                                           |
| firefox・glide | browser    | URL スキーム `http`                                              |
| emacs          | textEditor | `public.plain-text`・`public.source-code`・`public.shell-script` |

- mpv は、開きたい形式だけを拡張子で書く。`duti` は、拡張子を macOS の型に読み替えてから設定する。設計書の `public.movie` のような大きな分類だけでは、mp4 や mp3 の既定は変わらない可能性が高い（[IINA](https://github.com/iina/iina/blob/develop/iina/SettingsPageUtilities.swift) も、型を 1 つずつ設定している）。
- Browser は `http` だけを要求する。macOS は、[`https` と HTML の既定も一緒に変える](https://github.com/scriptingosx/utiluti)。
- emacs が登録するのは、動いている Emacs でファイルを開く `Emacs.app`。ほかのアプリと同じく `home.packages` に入れ、Emacs のパッケージにある `Emacs.app` に優先させる。
- アプリがその種類を本当に開けるかは、build では分からないので、Mac で確かめる。

#### Darwin の選択肢

| option                                    | Darwin の選択肢 | ほかを選べない理由                                              |
| ----------------------------------------- | --------------- | --------------------------------------------------------------- |
| `handlers.video`・`.audio`                | mpv             | —                                                               |
| `handlers.image`                          | なし            | mpv の `.app` は画像を宣言しない                                |
| `handlers.browser`                        | firefox・glide  | Qutebrowser の `.app` は、書類の種類も URL スキームも宣言しない |
| `handlers.directory`                      | なし            | Yazi は、xdg-terminal-exec を通して Terminal で開く             |
| `handlers.textEditor`                     | emacs           | —                                                               |
| `desktopIntegration.fileChooser.provider` | なし            | Provider は XDG Portal の backend                               |

- `desktopIntegration.browser.provider` の選択肢は、Linux と同じ。Darwin で Qutebrowser を選ぶと、入るだけで、既定の Browser にはならない。
- Org Protocol は、Linux でだけ既定 ON にする。Darwin で ON にすると、Home Manager の `xdg.desktopEntries` が、対応しない platform だと示して評価を止める。

#### 代案（採らない）

- 既定の設定だけをする Program。入れるパッケージがないので、有効化と要求が増えるだけになる。
- Home Manager の `programs.infat`。Viewer の役割しか設定しない。Chromium は、[Viewer だけでは Finder のダブルクリックで開くとは限らない](https://chromium.googlesource.com/chromium/src/+/refs/tags/138.0.7204.157/chrome/browser/shell_integration_mac.mm#200)として、全部の役割を設定している。`duti` も全部の役割を設定する。
- 書き手の検査を、`dagOf` の鍵ごとに数える形に変える。emacs Program が登録を持ち続けられるが、検査の変更とそのテストが要る。
- Bundle ID を Nix に書く。誤りが、Mac で動かすまで分からない。
- switch のたびに既定を設定する（旧 `registerEmacsApp`）。`duti` は今の既定と比べないので、確認の画面が毎回出るおそれがある。

### 実装・移行

- Darwin の Host も、`common.nix` で desktopIntegration と fileAssociations を有効にし、Browser に Glide を選ぶ（desktopIntegration と fileAssociations の `platforms` の制限をなくし、Darwin の Host の `home.nix` から Glide の直接の有効化を消す）。FileChooser の null は無寄与。XDG Portal / MIME / Desktop Entry を生成しない。
  - **結果:** 実装済み。drvPath が変わったのは Darwin の 4 つの Home だけで、Linux の Home、NixOS、nix-darwin の 24 構成は一致した。Darwin の Home の違いは、activation（`registerEmacsApp` がなくなり、`registerApps` と `onChange` が入った）、`~/.config/duti/default-apps`、`home.packages` に入った Emacs の `.app` だけだった。Glide は、4 つとも Browser の選択が要求して入る。選べない値（画像の mpv、directory の yazi、Browser の qutebrowser、termfilechooser）と、Org Protocol の ON で、評価が止まることを 1 回ずつ確かめた。
- base の 2 つの表と Darwin の adapter を導入し、emacs Program の `registerEmacsApp` を消す。`copyApps` → `registerApps` → `onFilesChange` の順は、activation の DAG で表す。初回の要求と、必要な OS 同意の承認後の実効値の確認を分け、未承認・拒否を成功扱いしない。
  - **結果:** 実装済み（上と同じ変更）。順序は 4 つの Home で確かめ、`nix flake check` も通った。Linux では Darwin の構成を build できないので、build は CI の macOS の runner で、動作は Mac の実機で確かめた（結果は下の 2 つの節）。

### 実機・生成物の受入条件

実構成（Darwin の 4 Home）の組み合わせで確かめる。Darwin の Host も fileAssociations を有効にするので、Darwin adapter と自動既定は実構成が使う。明示 `handlers` は、Darwin の Host が選んだ場合だけ、その構成で確かめる（表の「選んだ Host」）。

| 対象                          | 確認                                                                                                                                                                                                                                  |
| ----------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 自動既定（handlers 未指定）   | 初回の switch で、textEditor=emacs の 3 種の UTI、video / audio=mpv の 6 つの拡張子、browser=Glide の `http` を要求する。OS の承認が要るものは承認後に、それぞれ実効照会する。`https`・HTML・XHTML も、Glide に変わったことを照会する |
| 選んだ Host の明示 `handlers` | 明示した handler を同じく要求し、OS の承認が要るものは承認後に実効照会                                                                                                                                                                |
| 2 回目の switch               | 表が変わらなければ、確認の画面が出ない                                                                                                                                                                                                |
| mpv                           | 6 つの形式のファイルが mpv で開く                                                                                                                                                                                                     |
| Emacs                         | テキストが、動いている Emacs で開く。「このアプリケーションで開く」に Emacs が 2 つ並ばないか（元の `Emacs.app` を登録から外す処理は、`registerEmacsApp` と一緒になくなる）                                                           |
| Glide                         | 4 Home 全件で Glide.app                                                                                                                                                                                                               |

実構成が使わない組み合わせ（別の editor を選んだ Fixture、Browser の切り替え、Qutebrowser、fileAssociations か `autoDefaults.enable` を OFF にした構成）は確かめない。旧経路のうち、`media.firefoxIntegration` は構造による一貫性の保証の移行で、`media.programs` は Phase 3 の前に撤去済み。

**結果（2026-12-16）:** Mac の実機で確かめた（利用者による確認。項目ごとの出力は残していない）。

### 必須 Darwin Home ビルド

nix/ci/default.nix の通常 PR・全体ビルドの Darwin の runner は、Phase 3 の前に `macos-14` から `macos-latest`（macOS 26、arm64）に変え、ワークフローを再生成した。`macos-14` は 2026-11-02 に GitHub Actions から廃止され、Darwin のジョブは runner を得られずに止まっていた。生成したジョブは `checks.aarch64-darwin` を build する。実際のジョブは、2026-12-16 の push（`26b2b12a`）で通った。このとき build したのは、代表の Home 1 件（`aarch64-darwin-a` の light）と nix-darwin の 1 構成で、残りの Home 3 件は毎日の Full build が build する。移行 PR は代表1件でなく以下の4件を macOS runner で必須とする。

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
