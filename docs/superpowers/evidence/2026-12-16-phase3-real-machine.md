# Phase 3 実機確認 — 検証記録

対象: [Phase 3–4 計画](../plans/2026-11-30-media-desktop-integration-phase3-4.md) の Phase 3 の受入条件のうち「動かして確かめる」。

## 環境

- ホスト `x86_64-linux-a`（ThinkPad X12、deployment native）、theme light、session gui、Niri 26.04。統合 Home。
- システム世代 193 `iipl5ma1…`、2026-12-16 11:02 に起動。作業コピー（`aa629bd1`）の `toplevel` を評価すると、同じパスになる。Home の配布ファイルは `mh9sm5fh…-home-manager-files`。
- mpv 0.42.0、Yazi 26.9.1、Kitty 0.51.1、Emacs 31.1（pgtk）、Glide 0.1.67a、xdg-utils 1.2.1、xdg-terminal-exec 0.14.4。`gio` は固定した nixpkgs の GLib 2.90.1。
- ホームは起動ごとに作り直される。`~/.config/emacs/elpa` は残らないので、起動後の最初の Emacs は、全パッケージ（69 個）をネットワークから入れる。
- 直した後の確認には、作業コピーから build した Home の生成物を使った（`6024vvzs…-home-manager-files`。Emacs の自動ジャンプを直した後は `mp8w2wj1…`、MIME の型を 6 つにした後は `ss1i69s2…`）。システムは切り替えていない。

## 結果

| 対象            | 確認                                                                  | 結果                                                                                 |
| --------------- | --------------------------------------------------------------------- | ------------------------------------------------------------------------------------ |
| MIME の既定     | 設定した 111 種類（直した後は 117 種類）を `xdg-mime` と GIO で照会   | 合格。すべて設定どおり                                                               |
| MIME の既定     | 競合するシステムの規則があるときの実効値                              | 合格。Home が書いた型は Home が勝つ                                                  |
| mpv             | PNG / JPEG の表示、GIO の既定・登録                                   | 合格                                                                                 |
| mpv             | 動画・音声の代表例                                                    | 合格。`xdg-open` の `.mkv`・`.mka`・`.opus` は不合格だったが、直して合格（不合格 2） |
| Emacs           | 起動後の最初の URL と、最初のファイル                                 | 不合格だったが、直して合格（不合格 1）                                               |
| Emacs           | パッケージがある状態で、Server 未起動・socket 待受中の URL とファイル | 合格                                                                                 |
| Emacs           | セッションの起動経路                                                  | 合格                                                                                 |
| Yazi            | GIO の既定・登録、Kitty の起動と子コマンド、ディレクトリの引き渡し    | 合格                                                                                 |
| Web Playback    | Browser の操作で URL が mpv に届く                                    | 対象外。確認の途中で、機能ごと消した                                                 |
| termfilechooser | `behavior-termfilechooser-wrapper`                                    | 合格（`--rebuild` でも通る）                                                         |

## 不合格 1: 起動後の最初の URL・ファイルが Emacs に届かない

原因は 2 つあり、どちらも直した。

### 原因 1: 起動の制限時間

`emacs.service` は `Type=notify` で、`TimeoutStartUSec` は既定の 90 秒。パッケージの導入に約 2 分かかるので、systemd が途中で Emacs を止めて起動し直す。待っていた `emacsclient` はそのときに終わり、渡した URL・ファイルは失われる。2 回目の起動は残りのパッケージを入れて成功する。

対応: emacs Program で `TimeoutStartSec` を 10 分にした。パッケージを起動ごとに入れ直すのは意図したものなので、変えていない。

どれも `gio open` で既定のアプリから開いた。時間は、開いてから `emacs.service` が active になるまで。

| 渡したもの                 | elpa | `TimeoutStartSec` | 時間   | 再起動 | 結果                                                           |
| -------------------------- | ---- | ----------------- | ------ | ------ | -------------------------------------------------------------- |
| `org-protocol://capture?…` | なし | 90 秒（既定）     | 124 秒 | 1 回   | 失われた（`org-stored-links` は nil、frame なし）              |
| テキストファイル           | なし | 90 秒（既定）     | 135 秒 | 1 回   | 失われた（バッファなし、`emacsclient` も終了）                 |
| テキストファイル           | なし | `infinity`        | 123 秒 | 0 回   | 届いた。ただし原因 2 の質問が約 25 秒出た                      |
| `org-protocol://capture?…` | なし | 10 分（直した後） | 130 秒 | 0 回   | 届いた。ただし原因 2 の質問が約 25 秒出た                      |
| テキストファイル           | なし | 10 分（直した後） | 135 秒 | 0 回   | **届かない**。原因 2 の質問が出たまま、約 5 分後に試験を終えた |
| `org-protocol://capture?…` | あり | 90 秒（既定）     | 10 秒  | 0 回   | 届いた                                                         |
| テキストファイル           | あり | 90 秒（既定）     | 9 秒   | 0 回   | 届いた                                                         |

`infinity` は `$XDG_RUNTIME_DIR/systemd/user` の一時的な drop-in で、10 分は build した `emacs.service` を `$XDG_RUNTIME_DIR/systemd/user.control` に一時的に置いて試し、どちらも確認の後に消した。

### 原因 2: パッケージの警告への自動ジャンプ

`init-core.el` の `compilation-auto-jump-to-first-error` は `t` で、パッケージを入れるときの警告の一覧 `*Compile-Log*` にも効く。最初の window が出ると、Emacs は警告のあるファイルへ飛ぼうとし、見つからないので `Find this error in (default vc-jj-tests.el):` と場所を聞く。質問は URL・ファイルを受け取る処理の途中で開くので、答えるまで処理が進まない。`C-g` で取り消すと、`emacsclient` は `*ERROR*: Quit` で終わり、URL・ファイルは失われる。

実際のセッションの 3 回のうち 2 回は、質問が約 25 秒で閉じて、URL・ファイルが届いた。`auto-dark` は最初の frame で D-Bus を同期で呼び、その待ちは既定の 25 秒で打ち切られる。質問がその待ちの中で開くと、一緒に閉じる。これはコードを読んだ説明で、直接は確かめていない。

直し方は、使い捨てのホーム・runtime directory・headless の sway で、elpa なしから比べた。session bus はない。時間は、最初の window が出てから。

| `init-core.el`                                                                   | ファイル                                  | URL                                       |
| -------------------------------------------------------------------------------- | ----------------------------------------- | ----------------------------------------- |
| 直す前（`t`）                                                                    | 60 秒後も質問が出たまま。`C-g` で失われた | 60 秒後も質問が出たまま。`C-g` で失われた |
| a. `'if-location-known` にする                                                   | 1.4 秒で開いた                            | 2.2 秒で CAPTURE バッファが出た           |
| b. `emacs-lisp-compilation-mode-hook` で、`*Compile-Log*` だけ自動ジャンプを切る | 1.5 秒で開いた                            | 2.2 秒で CAPTURE バッファが出た           |

- a は 1 語の変更。場所が分かるエラーへは、`t` と同じように飛ぶ。`M-x compile` でも、場所が分からないときは質問せず、エラーの行で止まる。
- b は `M-x compile` の動作を変えない。hook は最初のパッケージを入れる前に置く必要がある。元の設定と同じ場所に置くと、`*Compile-Log*` が先にできているので効かなかった。

対応: a にした。

直した後の確認: 実際のセッションで、`elpa` なしから `gio open` で開いた。`emacs.service` には一時的な drop-in で、build した unit の制限時間（10 分）と、build した Emacs の設定の写し（`--init-directory`）を使わせ、確認の後に消した。どちらも質問は出なかった。

| 渡したもの                 | `emacs.service` が active になるまで | 再起動 | 結果                                        |
| -------------------------- | ------------------------------------ | ------ | ------------------------------------------- |
| `org-protocol://capture?…` | 131 秒                               | 0 回   | active の 2.3 秒後に CAPTURE バッファが出た |
| テキストファイル           | 130 秒                               | 0 回   | active の 1.0 秒後に開いた                  |

## 不合格 2: `xdg-open` で `.mkv`・`.mka`・`.opus` が開けない

shared-mime-info では `video/x-matroska`・`audio/x-matroska` は別名で、正式名は `video/matroska`・`audio/matroska`。`.opus` は `audio/x-opus+ogg` になる。mpv の一覧（`nix/modules/home/programs/mpv/mime-types.nix`）は mpv.desktop の `MimeType` から写したので、どれも入っていない。GIO は別名と親の型をたどって mpv を選ぶが、`xdg-mime query default` は空を返し、`xdg-open` は Browser を探して失敗する。

- Phase 3 で入った後退。`a10acfac`（fileAssociations）の直前の `67cebbf1` では `video/*`・`audio/*` の展開に含まれ、3 種類とも `mpv.desktop` だった。
- Yazi 26.9.1 の標準の `play` は `xdg-open` を使い、`yazi.toml` は `play` を上書きしていない。Yazi から開くときも同じ経路になる。

対応: 一覧に 3 つの型を足し、計画と設計書の「mpv.desktop の `MimeType` にある型」という規則も直した。その後、同じ理由で開けなかった `.m4b`（`audio/x-m4b`）・`.spx`（`audio/x-speex+ogg`）・`.mk3d`（`video/matroska-3d`）も足した。

直した後の確認: build した `mimeapps.list` を `XDG_CONFIG_HOME` で読ませた。Default Applications の 117 行は、`xdg-mime` と GIO の両方で設定どおり（違いは 0 件）。`xdg-open` で開いた MKV・MKA・Opus・M4B・Speex・MK3D は、6 つとも mpv の window が開き、ファイルを開いていて、PipeWire のストリームが再生中だった。

直した後の設定で、shared-mime-info の動画・音声の型 101 種類をすべて照会した。同じ理由で `xdg-open` から mpv が開かない型は、あと 5 つある。どれもまれな形式で、足していない。

- `audio/x-flac+ogg`: FLAC の入った `.oga`・`.ogg`
- `audio/x-m4r`: `.m4r`
- `audio/x-ms-asx`: `.asx`・`.wax`・`.wvx`・`.wmx`
- `video/x-javafx`: `.fxm`
- `video/x-mjpeg`: `.mjpg`・`.mjpeg`

`.spx` の型には `audio/x-speex` もある。Ogg に入っていない Speex のことで、ffmpeg が読めないので足していない。

## 確認の内容

### MIME の既定

- `mimeapps.list` の Default Applications 111 行を、`xdg-mime query default` と `gio mime` の両方で照会し、違いは 0 件だった。動画 39・音声 62 の型は、mpv.desktop の `video/*`・`audio/*` と一致した。
- この実機には、システム側の `mimeapps.list` がない。`XDG_CONFIG_DIRS` と `XDG_DATA_DIRS` の先頭に、競合する `mimeapps.list` と `niri-mimeapps.list` を足して照会した。Home が書いた 8 種類（PNG、JPEG、テキスト、ディレクトリ、MP4、MP3、HTML、org-protocol）は Home の既定のままで、Home が書いていない `image/gif` だけが足した規則になった。
- PNG・JPEG 以外の画像（WebP・GIF・BMP）の実効の既定は `dev.noctalia.Noctalia.Annotator.desktop`。Phase 3 で `image/*` を PNG・JPEG に狭めたため（計画どおり）。

### mpv

- GIO: PNG・JPEG とも、既定は mpv、登録は mpv・Noctalia Annotator・Krita。四隅の色が違う画像を `gio open` で開き、画面の画素で 4 色を確かめた。
- `gio open`: MP4・MKV・WebM・AVI・MOV・OGV と MP3・FLAC・Ogg・Opus・WAV・M4A・MKA で、mpv の window の題名、開いているファイル、PipeWire の再生中のストリームを確かめた。音声は無音。
- `xdg-open`: MP4・WebM・AVI・MOV・MP3・FLAC・Ogg・WAV・M4A・PNG は開いた。MKV・MKA・Opus は不合格 2。

### Emacs

- 届いた URL は、テンプレート `p` の CAPTURE バッファに、URL・日本語の題名・本文が入った。Server 起動後の URL も届いた。バッファは保存せずに捨て、`feed.org`・`inbox.org`・`journal.org` のハッシュと更新時刻が変わらないことを確かめた。
- 届いたファイルは、空白と日本語を含む名前のまま、新しい frame で開いた。
- `emacs.socket` は `sockets.target` から 11:02:40 に待受を始め、Niri（11:02:42）より早い。`emacs.service` は最初の要求まで起動しない。

### Yazi

- GIO: `inode/directory` の既定は yazi、登録は `kitty-open.desktop` と yazi。
- 空白と日本語を含むディレクトリを `gio open` で開くと、xdg-terminal-exec が `kitty.desktop` を選び、`kitty -- yazi <ディレクトリ>` が動いた。Yazi の作業ディレクトリと表示も、そのディレクトリだった。
- Kitty の Desktop Entry は、単独でも `gio launch` で起動し、シェルが開いた。`xdg-terminal-exec` に渡した子コマンドは、空白と引用符を含む引数と作業ディレクトリのまま Kitty の中で動き、終わると window が閉じた。
- 端末の外からの `xdg-open <ディレクトリ>` は失敗する。xdg-utils が `Terminal=true` を見ずに Yazi を直接起動するため。受入条件（GIO）の外で、既定は Phase 3 の前から同じ。

### Web Playback

Browser の操作を確かめる前に、機能ごと消した。実構成の Browser は Glide だけで、Glide の ff2mpv は `09f903d6`（2026-12-05）で意図して外していた。Web Playback の既定（`6594b452`）が、それを再び入れていた。理由は設計書の「Browser」にある。

消した後に build した Home の生成物を前の build と比べると、なくなったのは ff2mpv の拡張、native host の manifest（`.glide-browser` ごと）、`ff2mpv-rust.json` の 3 つだけで、ほかのファイルは同じだった。

## 直した変更の影響

確認の途中で入れた変更（Emacs の 2 件、MIME の 6 種類、Web Playback の削除）の前後で、全 28 構成の drvPath を比べた。Darwin のシステム 4 構成は一致した。変わった 24 構成は、種類ごとの代表を `nix-diff` で比べ、違いは次のものだけだった。

- `init-core.el`: すべての Home（Darwin を含む）と、Home を埋め込んだ NixOS。
- `emacs.service`: Linux の構成。
- `mimeapps.list`、ff2mpv の拡張・native host の manifest・`ff2mpv-rust.json`: GUI の Linux の構成。
