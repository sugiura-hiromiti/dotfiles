# Task 8 実セッション完了ゲート — 検証記録

対象: Phase 1–2 の実装計画（`docs/superpowers/plans/2026-11-21-media-desktop-integration-refactor.md`。実装の後に消した。commit `cf12ece1` で読める）の Task 8。手順は [`2026-12-02-task8-portal-check.sh`](./2026-12-02-task8-portal-check.sh)（`files` / `iso p0|n1|n2` / `p1` / `std`）で再現できる。

## 環境と反映方法

- ホスト `x86_64-linux-a`（ThinkPad X12、deployment native）、theme light、session gui、Niri 26.04。統合 Home（NixOS の Home Manager module）。
- xdg-desktop-portal 1.22.1、xdg-desktop-portal-termfilechooser 1.5.0、xdg-desktop-portal-gtk 1.15.3、Kitty 0.51.1、Yazi 26.9.1。ユーザーバスは dbus-broker 37。
- ホームは起動ごとに作り直される（`~/.local/share/dbus-1` などの作成時刻が起動直後）。`home-manager-a.service` は `systemd-user-sessions.service` より前に Home を配置し、ユーザーバスはその後のログインで起動する。各再起動が「D-Bus サービスディレクトリ未作成の初回」に当たる。
- 段階2・3 は次のコマンドで反映し、OS 再起動後に確認する。`--no-update-lock-file` で段階1と同じ lock を使い、段階間の差を provider だけにする。

  ```sh
  sudo nixos-rebuild switch --no-update-lock-file \
    --flake path:.#x86_64-linux-a--deployment-native--theme-light--session-gui
  ```

## 段階

| 段階               | 構成                                                                                           | システム世代                             | 確認           |
| ------------------ | ---------------------------------------------------------------------------------------------- | ---------------------------------------- | -------------- |
| 1. termfilechooser | Task 7 のコミット `9e6f3236` と、`u` が更新した flake.lock（のちのコミット `56ab6b4a`）        | 144 `06ilm7fs…`、2026-12-02 17:34 に起動 | Step 2・3 合格 |
| 2. null            | 段階1 と、Host の一時上書き `desktopIntegration.fileChooser.provider = null`（コミットしない） | 145 `kzkb1sbx…`、2026-12-02 18:01 に起動 | Step 4 合格    |
| 3. termfilechooser | 一時上書きを外す（variant の既定に戻す）                                                       | 146 `06ilm7fs…`、2026-12-02 18:38 に起動 | Step 2・3 合格 |

段階1の世代は、`9e6f3236` に同じ flake.lock を置いた木で `toplevel` を評価し、`/run/current-system` と同じパスになることを確認した。段階2の世代も、一時上書きのある作業コピーで同じ確認をした。一時上書きを外した作業コピーの `toplevel` は段階1と同じ `06ilm7fs…` に戻り、段階3で反映した世代 146 もこのパスを指す。段階3の確認を終えた時点の作業コピーでも、同じパスになることを確認した（文書の変更は `toplevel` に影響しない）。

## 段階1: termfilechooser（Task 7 のデプロイ）

### Step 2

- 登録3点は Home の世代（`abr0sgvx…-home-manager-files`）を経て、選択パッケージ `l4pcmza1…-xdg-desktop-portal-termfilechooser-1.5.0` の .portal・D-Bus 定義・unit に解決される。選択キーは `~/.config/xdg-desktop-portal/niri-portals.conf` の2行だけで、`portals.conf` はない。
- `systemctl --user show` の `FragmentPath` は `~/.config/systemd/user/xdg-desktop-portal-termfilechooser.service`。`ExecStart` と MainPID 9408 の実行ファイルは、同じパッケージの `libexec/xdg-desktop-portal-termfilechooser`。
- unit は `UnitFileState=linked` で、`WantedBy` / `RequiredBy` は空。起動経路は D-Bus 定義の `SystemdService=` だけで、xdg-desktop-portal の起動（17:34:57）の2秒後に起動した。
- NixOS 側には termfilechooser の .portal・D-Bus 定義・unit がない（システムの portal は gnome-keyring・gnome・gtk）。システムの `niri-portals.conf` は `FileChooser=gtk` を含む上流 Niri の構成のまま。

### Step 3

正例（P1、実セッション）: zenity 4.2.2（GTK 4。`GDK_DEBUG=portals` で Portal を使わせる）の OpenFile から、Kitty 上の Yazi で `space name test.txt` を選んだ。zenity は `…/files/space name test.txt` を出力し、終了コード 0。プロセスの親子は、unit の MainPID 9408（termfilechooser）→ Home のラッパーが実行する上流 `yazi-wrapper.sh` → 選択 Terminal の Kitty → Yazi。

この段階では Response の URI そのものは記録できていない。Response は呼び出し元宛てのシグナルで、`gdbus monitor` では受け取れないため。スクリプトを `busctl --user monitor` に直し、段階3で記録した。

隔離 D-Bus: `dbus-run-session` で、gtk backend と（P0・N2 では）Home の D-Bus ディレクトリだけを知るバスを作る。そこで Portal を `--verbose` で起動し、`busctl` で OpenFile を呼ぶ。実セッションの document portal などは二重に起動しない。

| ケース  | 条件                               | 結果                                                                                                                                                                                     |
| ------- | ---------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| P0 対照 | Home の D-Bus 定義と選択キーがある | Portal が Home の `niri-portals.conf` から termfilechooser を選び、バスが Home のパッケージを起動した。ラッパー → Kitty → Yazi まで到達                                                  |
| N1      | Home の D-Bus 定義がない           | 選択は termfilechooser のまま、`Backend call failed: The name …termfilechooser was not provided by any .service files`、Response は code 2。Kitty / Yazi は起動しない                    |
| N2      | Home の選択キーがない              | `.portal`（`UseIn=…;niri`）と D-Bus 定義はあるが、Portal はシステムの `FileChooser=gtk` を選び、gtk backend がダイアログを作った。termfilechooser は起動しない（UseIn による偽陽性なし） |

Portal は `$XDG_CONFIG_HOME`・`/etc/xdg`・Niri パッケージのデータディレクトリの順に `niri-portals.conf` を3つ読んだ。FileChooser には、Home の指定があればそれが（P0・P1）、なければシステムの `FileChooser=gtk` が使われた（N2）。

## 段階2: null（Host の一時上書き）

Home の世代は `ys5qcbky…-home-manager-generation`（`home-files` は `99man1jb…`）。

### Step 4

- Home の登録3点（.portal・D-Bus 定義・unit）、選択キー（`niri-portals.conf`）、`portals.conf`、termfilechooser の config はどれもない。
- unit は `LoadState=not-found`、`MainPID=0`。ユーザーバスにも termfilechooser の名前はない（所有者がなく、起動可能な名前にもない）。
- 実行中システムのクロージャ（Home の世代を含む）に、名前に termfilechooser を含むパスはない。ラッパー（`termfilechooser-yazi-wrapper`）も消えた。
- システムの portal（gnome-keyring・gnome・gtk）と `niri-portals.conf`（`FileChooser=gtk`）は段階1と同じ。

### 標準 chooser（記録のみ。ゲートに含めない）

`std` で zenity（`GDK_DEBUG=portals`）から OpenFile を呼んだ。xdg-desktop-portal（`:1.19`、pid 9215）は `org.freedesktop.impl.portal.FileChooser.OpenFile` を gtk backend（`:1.23`、pid 9285、xdg-desktop-portal-gtk 1.15.3）へ送り、gtk backend がタイトル「Task 8 std chooser」のダイアログ（app_id `xdg-desktop-portal-gtk`）を作った。zenity を終了するとダイアログは閉じた。ファイルの返却は確認していない。

## 段階3: termfilechooser（variant の既定に戻す）

Home の世代は `83gjq0h3…-home-manager-generation`（`home-files` は段階1と同じ `abr0sgvx…`）。起動（18:38:21）の後、ホームは 18:38:24 に、`~/.local/share/dbus-1` は 18:38:27 に作られた（`stat` の作成時刻）。

### Step 2

- 登録3点・選択キー・termfilechooser の config は、段階1と同じく Home の `abr0sgvx…` を経て選択パッケージ `l4pcmza1…` に解決される。選択キーは2行だけで、`portals.conf` はない。
- `FragmentPath` は `~/.config/systemd/user/xdg-desktop-portal-termfilechooser.service`。`ExecStart` と MainPID 10832 の実行ファイルは、`l4pcmza1…` の `libexec/xdg-desktop-portal-termfilechooser`。
- unit は `UnitFileState=linked` で、`WantedBy` / `RequiredBy` は空。逆依存は、停止を伝えるだけの `PartOf=graphical-session.target` しかない。起動経路は D-Bus 定義の `SystemdService=` だけで、xdg-desktop-portal のプロセス開始（18:40:49）の 1.2 秒後に起動した。ユーザーのジャーナルは権限がなく読めなかったので、起動経路は unit の依存関係と起動時刻から判断した。
- システムの portal（gnome-keyring・gnome・gtk）と `niri-portals.conf`（`FileChooser=gtk`）は段階1・2と同じ。`nix why-depends --all` で見ると、実行中システムから termfilechooser のパッケージ・ラッパー・config への経路は、どれも `home-manager-a.service` の unit と Home の世代を通る。

### Step 3

正例（P1、実セッション）: 段階1と同じく zenity（`GDK_DEBUG=portals`）の OpenFile から、Kitty 上の Yazi で `space name test.txt` を選んだ。zenity は `…/p1/files/space name test.txt` を出力し、終了コード 0。プロセスの親子は MainPID 10832（termfilechooser）→ 上流 `yazi-wrapper.sh` → Kitty → Yazi。`busctl --user monitor` で、xdg-desktop-portal 1.22.1（`:1.19`、pid 10693）から zenity（`:1.64`）への FileChooser の Response を受け取った。

```text
Path=/org/freedesktop/portal/desktop/request/1_64/gtk1042126767  Member=Response
UINT32 0
"uris": [ "file:///…/task8-stage3/p1/files/space%20name%20test.txt" ]
```

同じ監視には `…/request/1_64/t` への Response（code 0、`session_handle` を返す）も入る。zenity が起動時に作るセッションへの応答で、FileChooser とは関係ない。

隔離 D-Bus の3ケースは段階1と同じ結果になった。

- P0: Portal が Home の `niri-portals.conf` から termfilechooser を選び、バスが `l4pcmza1…` を起動し、ラッパー → Kitty → Yazi まで到達した。スクリプトが Yazi を止めると、termfilechooser は `failed to open '/tmp/termfilechooser-1000.portal'` を、Portal は `Backend call failed: Operation not permitted` を出す。選択結果のファイルを書く前に止めたためで、P0 の判定には使わない。
- N1: `Backend call failed: The name …termfilechooser was not provided by any .service files`、Response は code 2。Kitty / Yazi は起動しない。
- N2: Portal はシステムの `FileChooser=gtk` を選び、gtk backend がダイアログを作った。termfilechooser は起動しない。

## Step 5: まとめ

### 結果

| Step | 確認                                                                                                    | 結果                                                                    |
| ---- | ------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------- |
| 1    | OS 再起動を挟んで termfilechooser → null → termfilechooser。毎回 D-Bus サービスディレクトリ未作成の初回 | 実機で完了。最後は variant の既定（termfilechooser）                    |
| 2    | Home 提供の登録3点が解決され、D-Bus / systemd 経由で Home の選択パッケージが起動する                    | 段階1・3 で合格                                                         |
| 3    | GTK アプリが空白入りファイルの URI を受け取る。隔離 D-Bus の負例と、UseIn による偽陽性がない            | 段階1（zenity の出力まで）・段階3（Response の URI まで）で合格         |
| 4    | null で登録3点・選択キー・ラッパーが消える                                                              | 段階2 で合格。標準 chooser はゲート外で、ダイアログの生成までを記録した |

### 意図した変更

**tty の Home から Glide・Krita が消える（Task 6）。** 以前は Linux の Media が、`media.programs` の既定 `[ "glide" "krita" ]` を session に関係なく有効にしていた。今は gui セッションの variant が、Glide を `browser.provider` 経由で、Krita を `media.graphics.krita.enable` で要求する。`x86_64-linux-a` の light・tty の Home を評価すると、`main`（`15edba45`）では独立 Home・NixOS 内包 Home とも `dotfiles.programs.glide.enable` と `krita.enable` が true で、今の作業コピーではどちらも false になる。全構成は `session-gui-hosts` が確かめる（独立 Home 8件・内包 Home 12件で、gui なら true、tty なら false）。評価での確認で、tty の構成は実機に反映していない。

**旧オプションの削除。** 宣言ごと消したので、明示設定は `does not exist` で評価が止まる。

- Home の `dotfiles.features.media.mpv.settings`（Task 2）。移行先は `programs.mpv.config` で、Program の既定は `mkDefault` なので Host は通常の優先度で上書きできる。`media-home` が確かめる。
- Home の `desktopIntegration.portal` の `enable`・`configName`・`defaultBackends`・`accessBackend`・`notificationBackend`・`secretBackend`・`fileChooser.backend` と、旧オプションへの案内（`portal.fileChooserBackend`・`termfilechooser.enable`）（Task 5）。移行先は `desktopIntegration.fileChooser.provider`。`desktop-integration-home` が確かめる。
- NixOS の `dotfiles.features.desktopIntegration`（module ごと、Task 7）。FileChooser は Home の `fileChooser.provider` が受け持ち、NixOS は上流 Niri の portal 構成だけを持つ。`session-gui-nixos` が確かめる。

例外は Linux の `media.programs` で、宣言を残したまま、明示した定義を定義箇所と移行先を示す assertion で止める（`media-home`）。Darwin では Phase 4 まで今どおり使える。この記録の後、Phase 3 の前に宣言ごと削除した（[Phase 3–4 計画](../plans/2026-11-30-media-desktop-integration-phase3-4.md)）。

### 実機で未検証の項目

次の項目は完了扱いにしない。

- 独立 Home の切り替え手順（システム側の旧 backend と登録を外してから Home を更新する）。この実機は統合 Home。
- tty セッション、aarch64（Parallels / QEMU）、Darwin の各構成。
- Kitty 以外の Terminal（Alacritty / WezTerm）と、`xdg.configHome` / `xdg.dataHome` を既定以外にした Home。ビルド時の check（`desktop-integration-wrapper` / `desktop-integration-home`）だけで確かめた。
- 標準 chooser からのファイルの返却。
- 再起動を挟まない切り替え（混在世代）。保証しない。

### flake.lock

段階1〜3 は、`u` が更新した flake.lock で反映した。この lock は記録とは別のコミット `56ab6b4a`（`chore(flake): update inputs`）にし、リポジトリから実行中のシステムを再現できるようにした。この lock で `nix flake check --no-update-lock-file path:.` は exit 0、`all checks passed!` だった（2026-12-02 19:19、x86_64-linux）。aarch64-darwin・aarch64-linux の checks は標準動作で除外されており、その成功は主張しない。
