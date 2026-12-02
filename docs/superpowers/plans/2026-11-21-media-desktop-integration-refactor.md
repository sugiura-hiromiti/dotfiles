# Media / desktopIntegration リファクタリング実装計画（Phase 1–2）

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** mpv を独立 Program にし、Browser 選択と Home 所有の Portal Provider（最初は termfilechooser）へ移行して、NixOS 側の desktopIntegration を撤去する。

**Architecture:** 公開 API は選択の入力 `provider` と読み取り専用の結果 `selected` に揃える。Portal backend は Home が登録3点（.portal・D-Bus 定義・systemd user unit）とセッション由来の1ファイルの選択キーで提供し、NixOS は上流 Niri の portal 構成だけを持つ。既定値は gui セッションの variant に置く。

**Tech Stack:** Nix module system、Home Manager、NixOS、xdg-desktop-portal 1.22.1、xdg-desktop-portal-termfilechooser 1.5.0、Niri

**Spec:** `docs/superpowers/specs/2026-11-21-media-desktop-integration-design.md`（Phase 3–4 は `docs/superpowers/plans/2026-11-30-media-desktop-integration-phase3-4.md`）

## Global Constraints

- 仕様が縛るのは公開オプションと受入条件の振る舞いだけとする。内部の属性名・ファイル分割・ヘルパーは実装者が決めてよい。
- 実装中に仕様の不備（矛盾、過剰な複雑さ、上流の挙動との食い違い）を見つけたら、その Task を止めて不備・選択肢・推奨を報告する。判断が出たら仕様と計画を先に直してから実装する。仕様に合わせるための無理な実装も、黙った逸脱もしない。
- 選択の入力は `provider`、そこから導く読み取り専用の結果は `selected` と呼ぶ（Terminal と同じ）。Feature の enable が false なら、`provider` に関係なく `selected` は null（空）になる。
- 削除するオプションは宣言ごと消し、明示設定は `does not exist` に任せる。例外は Linux の `media.programs`（Task 6）だけ。この例外は Phase 3 の前に解消した（[Phase 3–4 計画](./2026-11-30-media-desktop-integration-phase3-4.md)）。
- Program は `lib.mkDefault true` で要求し、Host の通常の false には定義衝突ではなく理由付き assertion で応じる。
- 評価時に `pathExists` や IFD でパッケージの中身を調べない。登録の検査はビルド時に行う。
- テストの `failures` は、失敗した assertion のメッセージだけを返す既存の補助関数（`nix/tests/home/desktop-integration.nix` と同形）を指す。Home テストは Task 1 の Fixture を使う。
- 検証は `nix build --no-update-lock-file path:.#checks.x86_64-linux.<名前>` で個別に行い、最後に `nix flake check --no-update-lock-file path:.` を通す。
- 各 Task の終わりに `jj commit` で区切る。途中の Task の状態はデプロイしない（実機への反映は Task 8）。

## Review Focus

1. Host が `programs.mpv.config` の同じキーを通常の優先度で書く → Host の値が勝つ（Task 2）。
2. `xdg.configHome` / `xdg.dataHome` を既定以外にした Home → 登録3点と選択キーがその場所に出る（Task 5）。
3. Provider の .portal の `DBusName` を持つ D-Bus 定義がない → 登録の検査でビルド失敗（Task 5）。
4. Browser の起動コマンドに空白や引用符が入る → Niri の設定で1つのコマンドとして正しく引用される（Task 4）。

---

### Task 1: 基準チェックの修復

**Files:**

- Modify: `nix/flake/checks.nix`（`catppuccin` 入力を `nix/checks.nix` へ渡す）
- Modify: `nix/checks.nix`（`catppuccin` を受け取り、`desktop-integration-{home,wrapper,mime}` へ渡す）
- Modify: `nix/tests/home/desktop-integration-fixture.nix`、`nix/tests/home/desktop-integration{,-wrapper,-mime}.nix`

**Interfaces:**

- Produces: Fixture の引数 `{ lib, pkgs, home-manager, catppuccin }`。`catppuccin.homeModules.catppuccin` を読み込み、`specialArgs.theme = "dark"` を渡す。Catppuccin は無効のまま、Kitty の設定は消さない。

- [x] **Step 1: 失敗を確認する**
      Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.desktop-integration-home`
      Expected: FAIL（``The option `catppuccin' does not exist``）。`-wrapper`・`-mime` も同じ。
- [x] **Step 2: 入力と Fixture をつなぐ**（Files のとおり）
- [x] **Step 3: 3件のビルドと IFD 禁止の評価を確認する**
      Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.desktop-integration-{home,wrapper,mime}` — Expected: PASS
      Run: `nix eval --no-update-lock-file --option allow-import-from-derivation false --raw path:.#checks.x86_64-linux.desktop-integration-home.drvPath` — Expected: `/nix/store/…drv` を出力
- [x] **Step 4: 全体を確認する**
      Run: `nix flake check --no-update-lock-file path:.` — Expected: PASS。失敗したら treefmt・評価・ビルド・実行のどれかを区別して報告する。
- [x] **Step 5: Commit** `jj commit -m "test: load Catppuccin module in desktop integration fixture"`

### Task 2: mpv の独立 Program（Phase 1）

**Files:**

- Create: `nix/modules/home/programs/mpv/default.nix`
- Modify: `nix/modules/home/features/media.nix`（`mpv.settings` を削除し、`mpv.enable` は Program を要求するだけにする）
- Create: `nix/tests/home/media.nix`、Modify: `nix/checks.nix`（`media-home` を登録）

**Interfaces:**

- Produces: `dotfiles.programs.mpv.enable : bool`（既定 false）。有効なら `programs.mpv.enable = true` とし、現在の `media.mpv.settings` の既定値（`autofit-larger = "80%x80%"` を含む）を `programs.mpv.config` に `lib.mkDefault` で入れる。`programs.mpv.scripts` は足さない（上流は scripts とカスタム package の併用を assertion で拒否するため）。
- Produces: `dotfiles.features.media.mpv.enable`（既定 true）は `dotfiles.programs.mpv.enable = lib.mkDefault true` を要求する。

- [x] **Step 1: テストを書く**（`media-home`。Task 1 の Fixture の `extra` で mpv Program と Media を読み込む。`homeManagerConfiguration` は失敗した assertion があると `config` を読んだ時点で throw し、Task 6 の負例を `failures` で読めないため使わない）

```nix
assert on.programs.mpv.config.autofit-larger == "80%x80%";
assert on.programs.mpv.scripts == [ ];
assert hostOverride.programs.mpv.config.ytdl-format == "best";  # Host が通常の優先度で上書き（Review Focus 1）
assert viaMedia.dotfiles.programs.mpv.enable;
assert custom.programs.mpv.finalPackage == fakeMpv;              # カスタム package、scripts なし
assert !(lib.any (p: lib.getName p == "mpv") nullPackage.home.packages);
assert nullPackage.xdg.configFile ? "mpv/mpv.conf";
assert !(builtins.tryEval (evaluate { dotfiles.features.media.mpv.settings = { }; }).home.activationPackage.drvPath).success;
```

ビルド時の確認（同じ check の中）:

- 既定 package と `programs.mpv.scripts = [ pkgs.mpvScripts.mpris ]` の `finalPackage` の `bin/mpv` に、script のストアパスが含まれる。
- 既定構成の `finalPackage` を、生成された `mpv.conf` だけを置いたディレクトリで `--config-dir=<dir> --idle=no --vo=null --ao=null --frames=1 av://lavfi:testsrc` として起動し、終了コード 0、出力に `Error parsing option` がない。

- [x] **Step 2:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.media-home` — Expected: FAIL（``The option `dotfiles.programs.mpv' does not exist``）
- [x] **Step 3: 実装する**（Interfaces のとおり）
- [x] **Step 4:** 同じコマンド — Expected: PASS
- [x] **Step 5: Commit** `jj commit -m "feat(mpv): split mpv into an independent program"`

### Task 3: NixOS の Niri 要求を mkDefault にする

**Files:**

- Modify: `nix/modules/nixos/features/session-gui.nix`、`nix/tests/nixos/session-gui.nix`

**Interfaces:**

- Produces: NixOS の sessionGui は `programs.niri.enable = lib.mkDefault true` で要求し、最終値が false なら `programs.niri.enable` を名指しする assertion を出す。Greeter は今どおり module 内部の `sessions.<名前>` を使う（公開オプションは増やさない）。

- [x] **Step 1: テストを書く**（`session-gui-nixos`）

```nix
assert lib.any (lib.hasInfix "programs.niri.enable") (failures (evaluate { programs.niri.enable = false; }));
assert lib.any (lib.hasInfix "programs.niri.enable") (failures (evaluate { programs.niri.enable = lib.mkForce false; }));
```

- [x] **Step 2:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.session-gui-nixos` — Expected: FAIL（通常の false が定義衝突になる）
- [x] **Step 3: 実装する**
- [x] **Step 4:** 同じコマンド — Expected: PASS
- [x] **Step 5: Commit** `jj commit -m "feat(session-gui): request Niri with mkDefault"`

### Task 4: Browser Provider と Niri の自動起動

**Files:**

- Create: `nix/modules/home/features/desktop-integration/browser.nix`
- Modify: `nix/modules/home/programs/{glide,qutebrowser,firefox}/default.nix`（自分を登録し、`browser.provider` の型に自分の名前を足す）
- Modify: `nix/modules/home/programs/niri/default.nix`、`nix/modules/home/programs/niri/config/config.kdl`（L336 の固定 `spawn-at-startup "glide"` を削除）
- Modify: `nix/profiles/variants/desktop-integration/home.nix`（`browser.provider = lib.mkDefault "glide"`）
- Modify: `nix/tests/home/desktop-integration.nix`

**Interfaces:**

- Produces: `dotfiles.browserProviders.<名前> = { command : str; }`（`attrsOf submodule`、既定 `{ }`）。名前は `dotfiles.programs.<名前>` と一致させる。Glide・Qutebrowser・Firefox が登録する。
- Produces: `dotfiles.features.desktopIntegration.browser.provider : nullOr (enum [ ])`（既定 null。各 Browser Program が `type` だけで再宣言して名前を足す）
- Produces: `dotfiles.features.desktopIntegration.browser.selected : nullOr str`（読み取り専用）
- selected が非 null なら `dotfiles.programs.<selected>.enable = lib.mkDefault true` を要求し、最終値が false なら理由付き assertion。Niri は `browserProviders.${selected}.command` を既存の `shellSpawnArgs` で `spawn-at-startup` 1行にし、null なら行を出さない。

- [x] **Step 1: テストを書く**（Fixture の `extra` で glide・qutebrowser・firefox・niri の module を読み込む。Niri 設定の中身は評価時に読まず、ビルド時に数える）

```nix
assert q.dotfiles.features.desktopIntegration.browser.selected == "qutebrowser";
assert off.dotfiles.features.desktopIntegration.browser.selected == null;  # enable = false, provider = "glide"
assert lib.any (lib.hasInfix "dotfiles.programs.qutebrowser.enable") (failures hostFalse);
assert !(builtins.tryEval (evaluate { browser.provider = "unknown"; } { }).home.activationPackage.drvPath).success;
```

ビルド時: `q` の Niri 設定で Qutebrowser の起動行が1回、`"glide"` が0回。`off` と provider null では起動行が0回。空白と `"` を含む command を登録したテスト用 Provider で、起動行が1つのシェルコマンドとして引用される（Review Focus 4）。

- [x] **Step 2:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.desktop-integration-home` — Expected: FAIL（`browser.provider` が存在しない）
- [x] **Step 3: 実装する**
- [x] **Step 4:** 同じコマンド — Expected: PASS
- [x] **Step 5: Commit** `jj commit -m "feat(desktop-integration): select browser through providers"`

### Task 5: desktopIntegration の Portal Provider 対応と termfilechooser の移行

**Files:**

- Modify: `nix/modules/home/features/desktop-integration/portal.nix`（Provider に共通する処理に置き換える。旧 `portal.enable`・`portal.fileChooser.backend`・`defaultBackends`・`accessBackend`・`notificationBackend`・`secretBackend`・`configName` は宣言ごと削除し、旧オプションへ案内する `mkRemovedOptionModule`（`portal.fileChooserBackend`・`termfilechooser.enable`）も外す。上流 `xdg.portal` は使わない）
- Modify: `nix/modules/home/features/desktop-integration/termfilechooser.nix`（最初の Provider にする）
- Create: `nix/tests/home/stub-portal-provider.nix`（テスト用。本番には混ぜない）
- Modify: `nix/tests/home/desktop-integration.nix`、`nix/tests/home/desktop-integration-wrapper.nix`
- Modify: `nix/tests/system/desktop-integration.nix`（この Task で消える Home 側の出力の期待値だけを直す。NixOS 側は Task 7）

**Interfaces:**

- Consumes: `dotfiles.features.sessionGui.{enable,session}`（Home）、`dotfiles.features.terminal.selected`
- Produces: `dotfiles.portalProviders.<名前> = { package : package; }`。名前は .portal のファイル名。
- Produces: `dotfiles.features.desktopIntegration.fileChooser.provider : nullOr (enum [ ])`（既定 null。各 Provider が `type` だけで再宣言して名前を足す）。description に、独立 Home で termfilechooser を選ぶ場合のホスト側の前提（Portal 本体・起動基盤・標準 backend、ユーザーデータディレクトリの .portal を探す Portal）を書く。
- Produces: `dotfiles.features.desktopIntegration.portal.selectedProviders : listOf str`（読み取り専用）
- selected な Provider ごとに、`share/xdg-desktop-portal/portals/<名前>.portal` を `xdg.dataFile`、D-Bus 定義を `dbus.packages`、unit を `share/systemd/user` から `xdg.configFile."systemd/user/…"` で置く。`home.packages` には入れない。登録はビルド時の検査用派生を通し、欠けていれば `portal provider <名前>: missing .portal` / `missing D-Bus service` / `missing systemd unit` を出して失敗する。D-Bus 定義は .portal の `DBusName` で探す。
- 選択キーは `xdg-desktop-portal/${sessionGui.session}-portals.conf` に `[preferred]` と `org.freedesktop.impl.portal.FileChooser=<名前>` の2行だけを書き、`portals.conf` は作らない。Provider が selected で sessionGui が無効なら、書き先がないので理由付き assertion。
- 共通の assertion: Darwin で provider が非 null、上流 `xdg.portal.enable = true` か空でない `xdg.portal.config`、統合 Home で同じパッケージが `osConfig.xdg.portal.extraPortals` にある場合。
- termfilechooser は `dotfiles.portalProviders.termfilechooser` を登録し、selected のときだけラッパーと設定を出す。Terminal・（統合 Home では）`osConfig.xdg.portal.enable`・`fileManager.package` の不足は理由付き assertion。`termfilechooser.fileManager.package` は `nullOr package`（既定 `programs.yazi.package`）。

- [x] **Step 1: テストを書く（スタブ Provider で共通処理）**

```nix
assert none.dotfiles.features.desktopIntegration.portal.selectedProviders == [ ];
assert !(none.xdg.configFile ? "xdg-desktop-portal/niri-portals.conf");
assert failures noneGnomeOnly == [ ];  # osConfig の portal が GNOME だけでも GTK を要求しない
assert stub.dotfiles.features.desktopIntegration.portal.selectedProviders == [ "stub" ];
assert stub.xdg.configFile."xdg-desktop-portal/niri-portals.conf".text
  == "[preferred]\norg.freedesktop.impl.portal.FileChooser=stub\n";
assert !(stub.xdg.configFile ? "xdg-desktop-portal/portals.conf");
assert stub.xdg.dataFile ? "xdg-desktop-portal/portals/stub.portal";
assert stub.xdg.configFile ? "systemd/user/stub-portal.service";
assert !(lib.elem stubPackage stub.home.packages);
assert disabled.dotfiles.features.desktopIntegration.portal.selectedProviders == [ ];  # enable = false, provider = "stub"
assert failures disabled == [ ];
assert lib.any (lib.hasInfix "sessionGui") (failures stubNoSession);
assert lib.any (lib.hasInfix "fileChooser.provider") (failures darwinStub);
assert lib.any (lib.hasInfix "xdg.portal") (failures stubWithUpstreamPortal);
assert lib.any (lib.hasInfix "extraPortals") (failures stubDoubleProvided);
assert lib.any (lib.hasPrefix ".custom-config/xdg-desktop-portal/") (lib.attrNames customDirs.home.file);  # Review Focus 2
assert !(builtins.tryEval (evaluate { fileChooser.provider = "unknown"; } { }).home.activationPackage.drvPath).success;
assert !(builtins.tryEval (evaluate { portal.defaultBackends = [ "gtk" ]; } { }).home.activationPackage.drvPath).success;
assert !(builtins.tryEval (evaluate { portal.fileChooser.backend = "gtk"; } { }).home.activationPackage.drvPath).success;
```

ビルド時（`pkgs.testers.testBuildFailure'` で `home-files` の失敗を確認。スタブは `runCommand` なので unit を最初から `share/systemd/user` に置く）:

```nix
testers.testBuildFailure' { drv = (stubVariant "wrong-portal-name").home-files; expectedBuilderLogEntries = [ "portal provider stub: missing .portal" ]; }
testers.testBuildFailure' { drv = (stubVariant "no-dbus").home-files; expectedBuilderLogEntries = [ "portal provider stub: missing D-Bus service" ]; }
testers.testBuildFailure' { drv = (stubVariant "dbus-name-mismatch").home-files; expectedBuilderLogEntries = [ "portal provider stub: missing D-Bus service" ]; }  # Review Focus 3
testers.testBuildFailure' { drv = (stubVariant "no-unit").home-files; expectedBuilderLogEntries = [ "portal provider stub: missing systemd unit" ]; }
```

- [x] **Step 2: テストを書く（termfilechooser）**

```nix
assert lib.any (lib.hasInfix "terminal") (failures (tfc { terminal.enable = false; }));
assert lib.any (lib.hasInfix "xdg.portal.enable") (failures tfcIntegratedPortalOff);
assert lib.any (lib.hasInfix "fileManager.package") (failures (tfc { programs.yazi.package = null; }));
assert failures (evaluate { } { dotfiles.features.terminal.enable = false; }) == [ ];  # provider null の Terminal OFF
```

`desktop-integration-wrapper` を新しい API に移し、Kitty / Alacritty / WezTerm と Yazi、互換 `fileManager.package` の実行経路を今どおり確認する。provider null ではラッパーを生成しない。

`desktop-integration-hosts` の Home 側を、variant を切り替える前（provider null）の状態に合わせる。Home は上流 `xdg.portal` を使わず（`enable` が false、`config` と `extraPortals` が空）、`portal.selectedProviders == [ ]` で、`niri-portals.conf`・`portals.conf`・chooser の設定を持たない。system と Home のポリシーを比べる確認は、Home にそのファイルがないことの確認に置き換える。NixOS 側の比較は Task 7 まで今のまま残す。

- [x] **Step 3:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.desktop-integration-{home,wrapper,hosts}` — Expected: FAIL（`fileChooser.provider` と `portal.selectedProviders` が存在しない）
- [x] **Step 4: 実装する**
- [x] **Step 5:** 同じコマンド — Expected: PASS
- [x] **Step 6: Commit** `jj commit -m "feat(desktop-integration): add portal providers and move termfilechooser"`

### Task 6: Media の Linux 経路と Krita

**Files:**

- Modify: `nix/modules/home/features/media.nix`、`nix/profiles/variants/session-gui/home.nix`（Linux で `media.graphics.krita.enable = lib.mkDefault true`）
- Modify: `nix/tests/home/media.nix`、`nix/tests/system/session-gui.nix`

**Interfaces:**

- Consumes: Task 4 の Browser（gui の Linux Home の Glide は `browser.provider` 経由で入る）
- Produces: `dotfiles.features.media.graphics.krita.enable : bool`（既定 false）。有効なら `dotfiles.programs.krita.enable = lib.mkDefault true`。
- Linux では `media.programs` を読まない（Darwin は Phase 4 まで今どおり）。Linux で `options.dotfiles.features.media.programs.highestPrio < 1500` なら、Media の enable に関係なく assertion で止める。メッセージにはオプション名、定義箇所（`options.dotfiles.features.media.programs.files`）、移行先（Glide: `desktopIntegration.browser.provider` / `dotfiles.programs.glide.enable`、Krita: `media.graphics.krita.enable`）を含める。

- [x] **Step 1: テストを書く**

```nix
# media-home（Darwin は Fixture の pkgs に nixpkgs.legacyPackages.aarch64-darwin を渡す）
assert lib.any (m: lib.hasInfix "dotfiles.features.media.programs" m && lib.hasInfix "media.graphics.krita.enable" m)
  (failures linuxExplicit);   # 通常定義・mkDefault・既定値と同じ値の3通り
assert failures linuxDefault == [ ];
assert darwinExplicit.dotfiles.programs.krita.enable;  # media.programs = [ "krita" ]
# session-gui-hosts
assert lib.all (c: c.dotfiles.programs.glide.enable && c.dotfiles.programs.krita.enable) linuxGuiHomes;
assert lib.all (c: !c.dotfiles.programs.glide.enable && !c.dotfiles.programs.krita.enable) linuxTtyHomes;
```

- [x] **Step 2:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.{media-home,session-gui-hosts}` — Expected: FAIL
- [x] **Step 3: 実装する**
- [x] **Step 4:** 同じコマンド — Expected: PASS
- [x] **Step 5: Commit** `jj commit -m "feat(media): move Linux GUI programs out of media.programs"`

tty の Home から Glide と Krita が消えるのは意図した変更（仕様の「tty セッションでは GUI 向けの既定を入れない」）。

### Task 7: FileChooser の Home への切り替えと NixOS 側の削除

Home の Provider と NixOS の termfilechooser は二重提供の assertion で共存できないため、variant の切り替えと NixOS 側の削除を1つの Task で行う。

**Files:**

- Modify: `nix/profiles/variants/desktop-integration/home.nix`（`fileChooser.provider = lib.mkDefault "termfilechooser"`）
- Delete: `nix/modules/nixos/features/desktop-integration.nix`、`nix/profiles/variants/desktop-integration/nixos.nix`、`nix/tests/nixos/desktop-integration.nix`
- Modify: `nix/modules/nixos/default.nix`（L4 の import を外す）、`nix/checks.nix`（`desktop-integration-nixos` を外す）
- Modify: `nix/tests/nixos/session-gui.nix`、`nix/tests/system/desktop-integration.nix`

**Interfaces:**

- Consumes: Task 5 の `fileChooser.provider` と `portal.selectedProviders`

- [x] **Step 1: テストを移して書く**
  - `session-gui-nixos`: Niri OFF の独立 NixOS で、`xdg.portal.extraPortals` に termfilechooser がない。旧 `dotfiles.features.desktopIntegration.enable` の明示は評価が失敗する（`builtins.tryEval`）。
  - `desktop-integration-hosts`: NixOS 側の `desktopIntegration.enable` の比較を外し、`xdg.portal.enable` の確認は残す。gui の Linux Home は `portal.selectedProviders == [ "termfilechooser" ]`（Task 5 の `[ ]` から変える）、NixOS の `extraPortals` に termfilechooser がない。`useNautilus = false` かつ provider null の Home では Home に `niri-portals.conf` がなく、システムの `/etc/xdg/xdg-desktop-portal/niri-portals.conf` が `FileChooser=gtk` を持つ。
- [x] **Step 2:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.{session-gui-nixos,desktop-integration-hosts}` — Expected: FAIL
- [x] **Step 3: 切り替えて削除する**（Files のとおり）
- [x] **Step 4:** 同じコマンド — Expected: PASS
- [x] **Step 5:** Run: `nix flake check --no-update-lock-file path:.` — Expected: PASS
- [x] **Step 6: Commit** `jj commit -m "refactor(desktop-integration): provide FileChooser from Home only"`

### Task 8: 実セッションの完了ゲート

統合 Home はシステム切替（`nixos-rebuild switch` 相当）1回で両側を更新し、独立 Home はシステム側の旧 backend と登録を外してから Home を更新する。どちらも OS 再起動で反映し、混在世代は保証しない。

- [x] **Step 1:** 実 NixOS / Niri で、OS 再起動を挟んで termfilechooser → provider null → termfilechooser と切り替える（D-Bus サービスディレクトリ未作成の初回を含む）。最初の termfilechooser は Task 7 の状態のデプロイ（旧 NixOS 提供からの切り替え）とし、最後は variant の既定に戻す。
- [x] **Step 2:** termfilechooser 選択時、Home 提供の .portal・D-Bus 定義・unit が解決され、D-Bus / systemd 経由で起動することを確認する。`systemctl --user show` の `FragmentPath` が `~/.config/systemd/user/` を、`ExecStart` と実プロセスが Home の選択パッケージを指す。
- [x] **Step 3:** GTK アプリの OpenFile で、Kitty 上の Yazi で選んだ空白入りファイルの URI が返る。隔離 D-Bus の負例（サービス定義なし）と、設定を外した負の構成で UseIn フォールバックによる偽陽性がないことも確認し、選択ログだけでは合格にしない。
- [x] **Step 4:** null にしたとき、Home の登録3点・選択キー・ラッパーが消える。標準 chooser の動作は記録するが、本 Feature の保証外としてゲートに含めない。
- [x] **Step 5:** 結果と、意図した変更（tty の Home から Glide・Krita が消える、旧オプションの削除）を記録する。実機で未検証の項目を完了扱いにしない。
