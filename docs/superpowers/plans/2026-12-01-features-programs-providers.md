# Feature・Program・Provider 実装計画

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Host を「選ぶだけ」のデータにし、設定を Feature・Program・Provider の規則で組み直す。

**Architecture:** Host と Darwin の OS の profile が持つ `dotfiles` の値を、各ターゲットで宣言されている option にだけ渡す module と、どのターゲットにもない値で失敗する check を作る。モジュールは、パスの `linux`・`darwin`・`gui` を読み込みの条件にするスキャナーで読み込む。有効化と Provider の選択は `nix/lib/features.nix`（specialArgs の `dotfilesLib`）の関数に集めて各 Feature を書き直し、最後に variant・systems の profile・Host のターゲット別ファイルを消す。

**Tech Stack:** Nix module system、Home Manager、NixOS、nix-darwin、flake-parts、Jujutsu

**Spec:** `docs/superpowers/specs/2026-11-10-features-programs-providers-design.md`（`docs/superpowers/specs/2026-11-21-media-desktop-integration-design.md` は対象外）

## Global Constraints

- 検証: 各タスクの check は `nix build --no-update-lock-file "path:.#checks.$SYSTEM.<名前>"`（`SYSTEM=$(nix eval --raw --impure --expr builtins.currentSystem)`）で個別に走らせる。各タスクの最後に、触った check と `build-home-*`・`build-nixos-*` のうち今の system のものを走らせる。全体の確認は `nix flake check --no-update-lock-file path:.`（`--no-build` を付けない）。
- deadnix・statix・treefmt を通す（`nix run --no-update-lock-file path:.#fix` で直せる）。使わない引数や let を残さない。
- 区切りは `jj commit -m "<type>(<scope>): <内容>"`。push しない（ユーザーが「反映して」と言ったときだけ）。
- spec の「意図した挙動の変化」と、Task 15 の「意図した差分」以外で、今の Host の最終的な設定を変えない。
- `imports` と option の宣言を、`pkgs`・`config`・`_module.args` から来る値で分けない。分けるのは specialArgs の `os`・`hasGui` だけ。
- Program は `dotfiles.features.*`・`dotfiles.<領域>Providers`・ほかの Program の option を読まない。Feature 同士は読むだけで書かない。
- Host（`meta.nix`）と OS の profile は `dotfiles` 以下の値だけを書く。
- 名前: `graphicalSession`（選択は `providers`・`selected`）。runtime の軸は `ui`（`runtime.uis`、`targetAxes.ui`、`defaults.ui`、`uiName`、ターゲット名の `--ui-<値>`）。
- Feature の `enable` を既定で true にするのは graphicalSession、desktopIntegration、inputMethod、theme、darwinApps だけ。既定の選択は terminal が `"kitty"`、graphicalSession が `[ "niri" ]`、inputMethod が `[ "skk" ]`。`dotfiles.features.aiTools.nixAgent.privilegedAutomation.enable` の既定は false。
- コード・文書・メッセージに「Registry」「Capability」「Composition」「上流」を使わない。
- `requireEnable` の assertion の文面は `"<owner> uses <option>, but its final value is false. To stop using it, set <optOut>."` に固定する。

## Review Focus

1. 一部のターゲットにしかない option を Host が書く（例: GUI と TTY のターゲットを持つ Host の `dotfiles.features.terminal.enable = true`）→ GUI のターゲットにだけ渡り、TTY では渡らず、check は通る（Task 1 と Task 3 のテスト）。
2. Host の値の書き間違い（例: `dotfiles.features.termnal.enable`）→ `host-values-<host>` がその option 名を出して失敗する（Task 1 のテスト）。
3. Feature が使う Program を Host が false にする（例: terminal が kitty のときの `dotfiles.programs.kitty.enable = false`）→ 評価が止まり、メッセージに `dotfiles.features.terminal.provider` が出る（Task 5 のテスト）。
4. 端末の起動コマンドに空白や引用符が入る → niri の設定で 1 つの引数として正しく引用される（Task 7 のテスト）。
5. NixOS に組み込んだ Home でも、GUI でだけ宣言する option が TTY のターゲットに現れない（Task 3 のテスト）。

## 決めたこと

spec が「実装で決めること」としたもの:

| 項目                     | 決めたこと                                                                                                                                                                                                |
| ------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 共通の関数               | `nix/lib/features.nix`。specialArgs の `dotfilesLib` で渡す。`requireEnable`、`selectOneOptions`、`selectManyOptions`、`requireSelectedPrograms`                                                          |
| 値を渡す module と check | `nix/modules/shared/host-values.nix` と、純粋な関数 `nix/lib/host-values.nix` の `partitionHostValues`。check は Host ごとの `host-values-<host>`                                                         |
| 宣言の条件               | パスの区切り（ディレクトリ名）か、拡張子を除いたファイル名が `linux`・`darwin`・`gui` のとき、それぞれ `os == "linux"`・`os == "darwin"`・`hasGui` を読み込みの条件にする（`nix/lib/import-modules.nix`） |
| exception                | `nix/lib/exceptions.nix`。最初の 1 件は `nix/exceptions/v4l2loopback-latest-kernel/`                                                                                                                      |
| noctalia の option       | `bar.internalDisplay.smartAutoHide`（既定 true）、`bar.extraStart`（既定 `[ ]`）                                                                                                                          |
| niri の受け取る option   | `spawnAtStartup : listOf (listOf str)`、`binds : attrsOf (uniq (submodule ...))`、`windowRules : listOf str`                                                                                              |
| テストの分け方           | 純粋な関数は `nix/tests/lib/`、Feature と Program は `nix/tests/{home,nixos}/`、Host の最終的な設定は `nix/tests/system/`                                                                                 |

この計画で決めた、spec に書いていない細部:

- hazkey の NixOS モジュール（flake input `nix-hazkey`）は全 NixOS で読み込む。nix-hazkey は aarch64-linux にも対応しているので、今の x86_64-linux だけの条件は消す。
- alacritty・wezterm・ghostty の Program は `package` の option を持ち、`home.packages` に入れる。kitty は Home Manager の `programs.kitty.package` を使う。
- NixOS の base（`nix/modules/nixos/base/default.nix` の明示の一覧）はスキャナーにしない。条件が要るのは features と programs だけ。

## ファイルの地図

Task 3 で移すもの:

| 今                                                                                                                                         | 移し先                                              |
| ------------------------------------------------------------------------------------------------------------------------------------------ | --------------------------------------------------- |
| `nix/modules/home/features/{terminal,dtm,game,media}.nix`                                                                                  | `nix/modules/home/features/gui/`                    |
| `nix/modules/home/features/{session-gui,desktop-integration,osk,noctalia-shell}.nix` と `desktop-integration/`                             | `nix/modules/home/features/linux/gui/`              |
| `nix/modules/home/features/darwin-apps.nix`                                                                                                | `nix/modules/home/features/darwin/`                 |
| `nix/modules/home/programs/{alacritty,firefox,ghostty,glide,kitty,krita,prismlauncher,qutebrowser,reaper,wezterm}` と `firefox-common.nix` | `nix/modules/home/programs/gui/`                    |
| `nix/modules/home/programs/{fcitx5,geonkick,ironbar,libskk,niri,wvkbd}`                                                                    | `nix/modules/home/programs/linux/gui/`              |
| `nix/modules/home/programs/omniwm`                                                                                                         | `nix/modules/home/programs/darwin/`                 |
| `nix/modules/nixos/features/{session-gui,desktop-integration,osk,auto-rotation,dtm}.nix`                                                   | `nix/modules/nixos/features/gui/`                   |
| `nix/modules/nixos/programs/hazkey.nix`                                                                                                    | `nix/modules/nixos/programs/gui/hazkey/default.nix` |

ほかのタスクで作るもの・消すもの:

- 作る: `nix/lib/{host-values,exceptions,import-modules,features}.nix`、`nix/modules/shared/{host-values,hardware}.nix`、`nix/exceptions/v4l2loopback-latest-kernel/nixos.nix`、`nix/profiles/os/darwin.nix`（データ）、`nix/modules/home/base/{linux,darwin}.nix`、`nix/modules/home/features/linux/gui/{graphical-session,input-method,dtm-geonkick}.nix`、`nix/modules/home/programs/linux/gui/noctalia/`、`nix/modules/nixos/features/ai-tools.nix`、`nix/modules/nixos/features/gui/{graphical-session,input-method}.nix`、`nix/modules/nixos/programs/gui/niri/`。
- 消す: `nix/profiles/{variants,systems}/`、`nix/profiles/os/{darwin,linux}/`、`nix/profiles/hosts/*/{home,nixos}.nix`、`nix/lib/resolve-profiles.nix`、`nix/modules/nixos/programs/prismlauncher/`、`nix/modules/home/features/linux/gui/noctalia-shell.nix`、`nix/modules/nixos/base/input-method.nix`、`docs/superpowers/` の実装済みの文書 19 件。

---

### Task 0: 今の設定を記録する

**Files:** リポジトリには書かない（`/tmp` だけ）。

- [ ] **Step 1: `/tmp/dotfiles-snapshot.nix` を作る**

```nix
let
  flake = builtins.getFlake "path:${builtins.getEnv "PWD"}";
  inherit (flake.inputs.nixpkgs) lib;
  names = packages: lib.sort lib.lessThan (lib.unique (map lib.getName packages));
  onThisSystem = lib.filterAttrs (
    _: c: c.pkgs.stdenv.hostPlatform.system == builtins.currentSystem
  );
  # Task 13 の改名の前後で同じキーにする
  rename = lib.mapAttrs' (
    name: value: lib.nameValuePair (lib.replaceStrings [ "--session-" ] [ "--ui-" ] name) value
  );
in
{
  home = rename (
    lib.mapAttrs (_: c: {
      packages = names c.config.home.packages;
      configFiles = lib.attrNames (lib.filterAttrs (_: f: f.enable) c.config.xdg.configFile);
      userServices = lib.attrNames c.config.systemd.user.services;
    }) (onThisSystem flake.homeConfigurations)
  );
  nixos = rename (
    lib.mapAttrs (_: c: {
      packages = names c.config.environment.systemPackages;
      services = lib.attrNames (lib.filterAttrs (_: s: s.enable) c.config.systemd.services);
      defaultUnit = c.config.systemd.defaultUnit;
      kernel = c.config.boot.kernelPackages.kernel.version;
    }) (onThisSystem flake.nixosConfigurations)
  );
  darwin = rename (
    lib.mapAttrs (_: c: {
      packages = names c.config.environment.systemPackages;
      casks = map (cask: cask.name) c.config.homebrew.casks;
    }) (onThisSystem flake.darwinConfigurations)
  );
}
```

- [ ] **Step 2: 記録する**

Run（リポジトリのルートで）: `nix eval --impure --json --file /tmp/dotfiles-snapshot.nix | jq -S . > /tmp/snapshot-before.json`
Expected: 今の system のターゲットだけが入った JSON ができる。Darwin の機械が使えるなら、そこでも同じことをする。

---

### Task 1: Host の値を各ターゲットに渡す

**Files:**

- Create: `nix/lib/host-values.nix`、`nix/modules/shared/host-values.nix`、`nix/modules/shared/hardware.nix`
- Create: `nix/tests/lib/host-values.nix`、`nix/tests/system/host-values.nix`
- Modify: `nix/lib/hosts.nix`（引数 `osProfileDir` を足し、`hostValues` を作る）、`nix/flake/default.nix`（`osProfileDir = ../profiles/os` を渡し、`hosts`・`hostNames` を checks に渡す）
- Modify: `nix/configurations/common.nix`（commonSpecialArgs に `hostValues`）
- Modify: `nix/home/default.nix`、`nix/nixos/configuration.nix`、`nix/nix-darwin/default.nix`（shared の 2 つを読み込む）
- Modify: `nix/checks.nix`、`nix/flake/checks.nix`

**Interfaces:**

- Produces:
  - `nix/lib/host-values.nix`: `{ lib }: { partitionHostValues = { options, values }: { applied; unapplied; }; }`。`values` を `options` と並べて辿る。
    - `options` 側が option（`lib.isOption`）なら、値の部分木をそのまま `applied` に入れる。
    - `options` 側にない名前の部分木は、その下の葉（attrset でない値）のパスをすべて `unapplied` に入れる。
    - `options` 側が option でない部分木なのに値が attrset でなければ、そのパスを `unapplied` に入れる。
    - パスは `dotfiles` を除いた名前の一覧（`[ "features" "terminal" "enable" ]`）。
  - host の属性 `hostValues = lib.recursiveUpdate (osProfile.dotfiles or { }) (meta.dotfiles or { })`。`osProfile` は `<osProfileDir>/<os>.nix` があれば import し、なければ `{ }`。
  - specialArgs の `hostValues`（`dotfiles` の中身）。
  - `nix/modules/shared/host-values.nix`: `config.dotfiles = (partitionHostValues { options = options.dotfiles; values = hostValues; }).applied;`
  - option `dotfiles.hardware.internalDisplay : nullOr str`（既定 null。例 `"eDP-1"`）、`dotfiles.hardware.accelerometer : nullOr str`（既定 null。例 `"accel_3d"`）。説明はそれぞれ「内蔵ディスプレイのコネクタ名」「画面の回転に使う加速度センサーの IIO デバイス名」。
  - `nix/tests/system/host-values.nix`: `{ lib, pkgs }: { host, values, targetOptions }: <derivation>`。`targetOptions` は Host の各ターゲットの `options.dotfiles`。すべてで `unapplied` になったパスがあれば `"Host '<host>' sets dotfiles values that no target declares: dotfiles.<path>, ..."` で評価を止め、なければ `pkgs.writeText` を返す。
  - check: `host-values-lib`（全 system）と、今の system の Host ごとの `host-values-<host>`。`targetOptions` は `mkReadyTargetConfigEntries "home"`・`"nixos"`・`"darwin"` のうち `entry.config.host == host` のものの `self.<kind>Configurations.<名前>.options.dotfiles`。

- [ ] **Step 1: 失敗するテストを書く**（`nix/tests/lib/host-values.nix`。`lib.mkOption` で作った小さな options を使う）

```nix
# 宣言された option の値は渡る
partition { options.features.game.enable = bool; values.features.game.enable = true; }
  == { applied.features.game.enable = true; unapplied = [ ]; }
# 宣言されていない値は、葉までのパスで unapplied になる
(partition { ...; values.features = { terminal.enable = true; game.enable = true; }; })
  == { applied.features.game.enable = true; unapplied = [ [ "features" "terminal" "enable" ] ]; }
# attrsOf の option は部分木ごと渡る
(partition { options.nixos.users.accounts = attrsOf anything; values.nixos.users.accounts.a.uid = 1000; }).applied
  == { nixos.users.accounts.a.uid = 1000; }
# option の群を値で上書きしようとしたものは unapplied
(partition { ...; values.features = true; }).unapplied == [ [ "features" ] ]
# どれかのターゲットが宣言していれば check は通り、どれも宣言していなければ止まる（builtins.tryEval）
```

- [ ] **Step 2: 失敗を確かめる** — `host-values-lib` を登録して走らせる。Expected: `nix/lib/host-values.nix` がなくて失敗する。
- [ ] **Step 3: `partitionHostValues` を実装する**
- [ ] **Step 4: 通ることを確かめる** — `host-values-lib` が PASS。
- [ ] **Step 5: module・option・specialArgs・check をつなぐ**（Interfaces のとおり。shared の 2 つは Home・NixOS・Darwin の入口で読み込む）
- [ ] **Step 6: 実際の Host で確かめる** — 今の system の `host-values-<host>` と、`build-home-*`・`build-nixos-*` を 1 つずつ走らせる。Expected: PASS。`/tmp/dotfiles-snapshot.nix` を取り直し、`/tmp/snapshot-before.json` と差がない。
- [ ] **Step 7: Commit** — `jj commit -m "feat(hosts): apply meta.nix dotfiles values to declaring targets"`

---

### Task 2: exception

**Files:**

- Create: `nix/lib/exceptions.nix`、`nix/exceptions/v4l2loopback-latest-kernel/nixos.nix`、`nix/tests/lib/exceptions.nix`
- Modify: `nix/lib/hosts.nix`（`exceptions = meta.exceptions or [ ]`）、`nix/configurations/common.nix`（今の `profileModules` の末尾に exception のモジュールを足す）
- Modify: `nix/profiles/hosts/x86_64-linux-a/meta.nix`、`nix/profiles/hosts/x86_64-linux-a/nixos.nix`
- Modify: `nix/checks.nix`（`exceptions-lib`）

**Interfaces:**

- Produces: `nix/lib/exceptions.nix`: `{ lib }: { exceptionModules = { target, exceptions }: [ path ]; }`。各パスは存在するディレクトリでなければ `throw "exception '<path>' does not exist"`。あれば `<path>/<target>.nix` を返す（ないターゲットは返さない）。

- [ ] **Step 1: 失敗するテストを書く** — 存在しないパスは `builtins.tryEval` で失敗になる。`nixos.nix` だけを持つ fixture のディレクトリは、`target = "nixos"` で 1 件、`"home"` で 0 件を返す。
- [ ] **Step 2: 失敗を確かめる** — `exceptions-lib`。Expected: FAIL。
- [ ] **Step 3: `exceptionModules` を実装し、`profileModules` の末尾に足す**
- [ ] **Step 4: 通ることを確かめる** — `exceptions-lib` が PASS。
- [ ] **Step 5: カーネルの差し替えを移す** — `x86_64-linux-a/nixos.nix` の `boot.kernelPackages` を `nix/exceptions/v4l2loopback-latest-kernel/nixos.nix` に移し、先頭に説明を書く:

```nix
# なぜここか: x86_64-linux-a だけが linuxPackages_latest を使い、そのカーネルで
# v4l2loopback のモジュールの索引ファイルが衝突するのを直すため。選択でも事実でもなく、
# Feature・Program・base のどこにも置けない。
# いつ消せるか: X12 の boot.extraModulePackages に v4l2loopback がなくなったら。
```

`meta.nix` に `exceptions = [ ../../../exceptions/v4l2loopback-latest-kernel ];` を足す。

- [ ] **Step 6: 確かめる** — スナップショットを取り直し、`nixos.*.kernel` を含めて差がない。
- [ ] **Step 7: Commit** — `jj commit -m "feat(exceptions): move the X12 kernel override into nix/exceptions"`

---

### Task 3: 宣言の条件

**Files:**

- Create: `nix/lib/import-modules.nix`、`nix/tests/lib/import-modules.nix`、`nix/tests/fixtures/modules/`（下の一覧）、`nix/tests/system/declarations.nix`
- Modify: `nix/modules/home/default.nix`、`nix/modules/nixos/default.nix`（スキャナーで読み込む）
- Modify: `nix/configurations/home.nix`、`nix/configurations/nixos.nix`
- Move: 「ファイルの地図」の表のとおり
- Modify（Task 12 で消す一時的な条件）: `nix/profiles/variants/{terminal,noctalia-shell,dtm,game,media,session-gui,desktop-integration}/`、`nix/profiles/hosts/x86_64-linux-a/{home,nixos}.nix`
- Modify: 移したモジュールを読み込んでいるテスト（`rg -l 'modules/(home|nixos)/(features|programs)' nix/tests`）

**Interfaces:**

- Produces:
  - `nix/lib/import-modules.nix`: `{ lib }: { importFiles = { os, hasGui }: dir: [ path ]; importPrograms = { os, hasGui }: dir: [ path ]; }`。条件の名前は `linux`（`os == "linux"`）、`darwin`（`os == "darwin"`）、`gui`（`hasGui`）。
    - `importFiles`（base と features）: `default.nix` 以外の `*.nix`。拡張子を除いた名前が条件の名前なら、その条件のときだけ。条件の名前のディレクトリは、条件のときだけ中に入る。それ以外のディレクトリは `default.nix` があれば読み込み（例: `impermanence/`）、なければ読まない（親のファイルが読み込む。例: `ai-tools/`）。
    - `importPrograms`（programs）: `default.nix` を持つディレクトリ。条件の名前のディレクトリは、条件のときだけ中に入る。ファイルは読まない（例: `firefox-common.nix`）。
  - `nix/configurations/home.nix`: `hostSpecialArgsFor : targetConfig -> attrs`（今の specialArgs から `account`・`accountName`・`configName` を除いたもの）と `accountArgsFor : homeConfig -> { account; accountName; configName; }`。単独の Home は両方を合わせて `extraSpecialArgs` に渡す。
  - `nix/configurations/nixos.nix`: `home-manager.extraSpecialArgs = home.hostSpecialArgsFor config`。ユーザーごとの `_module.args` は `home.accountArgsFor homeConfig` だけにする。`nix-hazkey.nixosModules.hazkey` は system によらず全 NixOS で読み込み、`nix/modules/nixos/programs/gui/hazkey/default.nix` は普通の module にする（`{ nix-hazkey }:` の引数をなくす）。

fixture（中身はすべて `{ }`）:

```text
nix/tests/fixtures/modules/
  base/{all,linux,darwin}.nix
  features/all.nix
  features/split/{default,part}.nix
  features/helper/part.nix
  features/gui/terminal.nix
  features/linux/gui/session.nix
  features/darwin/apps.nix
  programs/shared.nix
  programs/cli/default.nix
  programs/gui/kitty/default.nix
  programs/linux/gui/niri/default.nix
  programs/darwin/omniwm/default.nix
```

- [ ] **Step 1: 失敗するテストを書く**（`nix/tests/lib/import-modules.nix`。base・features は `importFiles`、programs は `importPrograms`。fixture のルートからの相対パスを並べ替えて比べる）

| `os`・`hasGui` | 期待する結果                                                                                                                                                                                           |
| -------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| linux・true    | `base/all.nix`、`base/linux.nix`、`features/all.nix`、`features/split`、`features/gui/terminal.nix`、`features/linux/gui/session.nix`、`programs/cli`、`programs/gui/kitty`、`programs/linux/gui/niri` |
| linux・false   | `base/all.nix`、`base/linux.nix`、`features/all.nix`、`features/split`、`programs/cli`                                                                                                                 |
| darwin・true   | `base/all.nix`、`base/darwin.nix`、`features/all.nix`、`features/split`、`features/gui/terminal.nix`、`features/darwin/apps.nix`、`programs/cli`、`programs/gui/kitty`、`programs/darwin/omniwm`       |

- [ ] **Step 2: 失敗を確かめる** — `import-modules-lib`。Expected: FAIL。
- [ ] **Step 3: スキャナーを実装する**
- [ ] **Step 4: 通ることを確かめる** — `import-modules-lib` が PASS。
- [ ] **Step 5: モジュールを移し、Home と NixOS の読み込みをスキャナーにする**（`nix/modules/home/default.nix` は base・features・programs、`nix/modules/nixos/default.nix` は features・programs）。specialArgs を Interfaces のとおりに分ける。
- [ ] **Step 6: 一時的な条件を入れる** — 次の値を `lib.optionalAttrs <条件> { ... }` で包む（`lib.mkIf` では宣言のないターゲットで止まる）。Task 12 で消す。

| ファイル                                                                                                                                                | 条件                      |
| ------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------- |
| `variants/{terminal,dtm,game,media}/home.nix`、`variants/dtm/nixos.nix`                                                                                 | `hasGui`                  |
| `variants/noctalia-shell/home.nix`、`variants/session-gui/home.nix`（今の `lib.mkIf isLinux` を置き換える）                                             | `hasGui && os == "linux"` |
| `variants/desktop-integration/{home,nixos}.nix`（今の `mkDefault (hasGui && isLinux)` を置き換え、中は `lib.mkDefault true`）                           | `hasGui && os == "linux"` |
| `hosts/x86_64-linux-a/home.nix` の `dotfiles.*`、`hosts/x86_64-linux-a/nixos.nix` の `dotfiles.programs.hazkey`・`dotfiles.features.{autoRotation,osk}` | `hasGui`                  |

- [ ] **Step 7: 宣言のテストを書く**（`nix/tests/system/declarations.nix`、check `module-declarations`）。`config.dotfiles.features`・`config.dotfiles.programs` の属性名で確かめる。

| 構成                                                                                   | あるもの                                               | ないもの                                               |
| -------------------------------------------------------------------------------------- | ------------------------------------------------------ | ------------------------------------------------------ |
| `x86_64-linux-a--account-a--theme-dark--session-gui`（Home）                           | `features.terminal`、`programs.kitty`、`programs.niri` | `features.darwinApps`                                  |
| `x86_64-linux-a--account-a--theme-dark--session-tty`（Home）                           | `features.aiTools`                                     | `features.terminal`、`programs.kitty`、`programs.niri` |
| `x86_64-linux-a--deployment-native--theme-dark--session-tty` の `home-manager.users.a` | `features.aiTools`                                     | `features.terminal`                                    |
| `x86_64-linux-a--deployment-native--theme-dark--session-tty`（NixOS）                  | `features.game`                                        | `features.osk`、`features.sessionGui`                  |
| `aarch64-darwin-a--account-a--theme-dark`（Home）                                      | `features.darwinApps`、`features.terminal`             | `programs.niri`、`features.sessionGui`                 |

- [ ] **Step 8: テストの読み込みのパスと、TTY を前提にした期待を直す** — `session-gui-hosts` の「TTY has no migrated GUI packages or user services」に、kitty、REAPER、PrismLauncher、Glide、Krita、mpv と media の CLI ツールを足す。Linux のテストから `omniwm` の期待を外す（Darwin でだけ宣言されるため）。
- [ ] **Step 9: 確かめる** — `import-modules-lib`、`module-declarations`、`session-gui-home`、`session-gui-nixos`、`session-gui-hosts`、`desktop-integration-*`、`dtm-*`、`game-*`、`auto-rotation`、`host-values-<host>`、ビルドの check。スナップショットの差は、TTY のターゲットから GUI 用のものが消えたことだけ（Task 15 の一覧）。
- [ ] **Step 10: Commit** — `jj commit -m "feat(modules): declare options only where they can be chosen"`

---

### Task 3 の後の規則

以後のタスクで作る Feature・Program は、宣言する環境に合わせて置く（例: Linux の GUI でだけ使う Program は `programs/linux/gui/`）。読む・書く・有効にする相手は、自分が宣言されるどの環境でも宣言されているものに限る。

---

### Task 4: 有効化の規則

**Files:**

- Create: `nix/lib/features.nix`、`nix/tests/lib/features.nix`、`nix/tests/home/ai-tools.nix`、`nix/tests/home/osk.nix`
- Modify: `nix/configurations/common.nix`（commonSpecialArgs に `dotfilesLib = import ../lib/features.nix { inherit lib; }`）
- Modify: `nix/modules/home/features/gui/{dtm,game}.nix`、`nix/modules/home/features/ai-tools.nix`、`nix/modules/home/features/ai-tools/{claude-code,codex,mcp}.nix`、`nix/modules/home/features/linux/gui/osk.nix`、`nix/modules/nixos/features/gui/dtm.nix`
- Modify: `nix/tests/home/{dtm,game}.nix`、`nix/tests/nixos/dtm.nix`、`nix/checks.nix`、`README.org`（REAPER の節）

**Interfaces:**

- Produces: `dotfilesLib.requireEnable : { config, path, owner, optOut } -> <config の断片>`。`lib.mkMerge [ (lib.setAttrByPath path (lib.mkDefault true)) { assertions = [ { assertion = lib.attrByPath path false config; message = "${owner} uses ${lib.showOption path}, but its final value is false. To stop using it, set ${optOut}."; } ]; } ]`。
- 使う側: `config = lib.mkIf cfg.enable (lib.mkMerge [ (dotfilesLib.requireEnable { ... }) ... ])`。`dotfilesLib` を使うモジュールを読むテストは、`extraSpecialArgs`（NixOS は `specialArgs`）に `dotfilesLib = import ../../lib/features.nix { inherit lib; }` を足す。

当てはめる場所:

| Feature         | `path`                                                       | `optOut`                                                            |
| --------------- | ------------------------------------------------------------ | ------------------------------------------------------------------- |
| Home の game    | `dotfiles.programs.prismlauncher.enable`                     | `dotfiles.features.game.prismlauncher.enable`                       |
| Home の dtm     | `dotfiles.programs.reaper.enable`                            | `dotfiles.features.dtm.reaper.enable`（新しい子 option、既定 true） |
| Home の dtm     | `dotfiles.programs.geonkick.enable`                          | `dotfiles.features.dtm.geonkick.enable`                             |
| Home の aiTools | `dotfiles.programs.gh.enable`、`programs.mcp.enable`         | `dotfiles.features.aiTools.enable`                                  |
| Home の aiTools | `programs.claude-code.enable`                                | `dotfiles.features.aiTools.claudeCode.enable`                       |
| Home の aiTools | `programs.codex.enable`                                      | `dotfiles.features.aiTools.codex.enable`                            |
| Home の osk     | `dotfiles.programs.wvkbd.enable`                             | `dotfiles.features.osk.enable`                                      |
| NixOS の dtm    | `services.pipewire.enable`、`services.pipewire.audio.enable` | `dotfiles.features.dtm.jack.enable`                                 |

ほかに通常の優先度で `programs.*`・`services.*`・`dotfiles.programs.*` を true にしている Feature がないかを `rg -n 'enable = true;' nix/modules/home/features nix/modules/nixos/features` で洗い、Feature 自身の目的で有効にしているものには同じ形を当てはめる。terminal と sessionGui の niri は Task 5・6 で、media の `programs` は対象外（media の設計で置き換える）。

- [ ] **Step 1: 失敗するテストを書く**（`nix/tests/lib/features.nix`、check `dotfiles-lib`。`lib.evalModules` に `assertions` と `x.enable` の option を宣言した小さな module を使う）
  - `requireEnable` だけなら `x.enable` は true で、assertion は通る。
  - 別の module が `x.enable = false` を書くと、assertion が `"test uses x.enable, but its final value is false. To stop using it, set test.optOut."` で失敗する。`lib.mkForce false` でも同じ。
- [ ] **Step 2: 失敗を確かめる** — `dotfiles-lib`。Expected: FAIL。
- [ ] **Step 3: `requireEnable` を実装し、`dotfilesLib` を specialArgs に足す**
- [ ] **Step 4: 通ることを確かめる** — `dotfiles-lib` が PASS。
- [ ] **Step 5: Feature のテストを先に直す**（テストの名前で規則を述べる）
  - `game-home`: 「explicit Program disable overrides enabled feature」を「disabling PrismLauncher while game uses it stops evaluation and names game.prismlauncher.enable」に変える。
  - `dtm-home`: 「disabled REAPER still permits pw-jack for other clients」を `dtm.reaper.enable = false` で書き直す。`dotfiles.programs.reaper.enable = false` は止まることを確かめるケースを足す。
  - `dtm-nixos`: 「explicit PipeWire audio opt-out overrides the DTM default」を、止まってメッセージに `dotfiles.features.dtm.jack.enable` が出るケースに変える。
  - 新しい `ai-tools-home` と `osk-home`: 各 Program を false にすると止まり、表の `optOut` がメッセージに出る。
- [ ] **Step 6: 失敗を確かめる** — 上の check。Expected: FAIL。
- [ ] **Step 7: 表のとおりに各 Feature を書き直す**。README の REAPER の節を、「dtm が REAPER を使う。外すには `dotfiles.features.dtm.reaper.enable = false`」に直す。
- [ ] **Step 8: 通ることを確かめる** — `dotfiles-lib`、`dtm-home`、`dtm-nixos`、`game-home`、`ai-tools-home`、`osk-home`、ビルドの check。スナップショットに差がない。
- [ ] **Step 9: Commit** — `jj commit -m "feat(features): stop evaluation when a used Program is disabled"`

---

### Task 5: Provider の選択と terminal

**Files:**

- Modify: `nix/lib/features.nix`、`nix/tests/lib/features.nix`
- Modify: `nix/modules/home/features/gui/terminal.nix`、`nix/modules/home/programs/gui/{kitty,alacritty,wezterm,ghostty}/default.nix`、`nix/modules/home/features/darwin/darwin-apps.nix`
- Modify: `nix/modules/home/features/linux/gui/desktop-integration/termfilechooser.nix`、`nix/modules/home/programs/linux/gui/niri/default.nix`（新しい形の terminal を読むように直すだけ。Task 7 で消す）
- Create: `nix/profiles/os/darwin.nix`、`nix/tests/home/terminal.nix`
- Delete: `nix/profiles/variants/terminal/`
- Modify: 4 つの Host の `meta.nix`（`variants` から `"terminal"` を消し、`dotfiles.features.terminal.enable = true;`）

**Interfaces:**

- Produces（`dotfilesLib`）:
  - `selectOneOptions { names, default, description }` → `{ provider = mkOption { type = nullOr (enum names); inherit default description; }; selected = mkOption { type = nullOr (enum names); readOnly = true; }; }`
  - `selectManyOptions { names, default, description }` → `{ providers = mkOption { type = listOf (enum names); ... }; selected = mkOption { type = listOf (enum names); readOnly = true; }; }`
  - `requireSelectedPrograms { config, registry, selected, owner, optOut }` → 選ばれた名前のうち `registry.<名前>.program` が null でないものについて、`requireEnable { path = [ "dotfiles" "programs" program "enable" ]; owner = "${owner} (provider \"${名前}\")"; inherit config optOut; }` を合わせたもの。`selected` は名前 1 つ・null・名前の一覧のどれでもよい。
  - Feature は `selected` を自分で決める: 1 つなら `if cfg.enable then cfg.provider else null`、一覧なら `if cfg.enable then cfg.providers else [ ]`。
- Produces（terminal）:
  - 登録内容は Feature の中の let の attrset `providers = { kitty = ...; alacritty = ...; wezterm = ...; ghostty = ...; }`。`names = lib.attrNames providers`（値を読まないので config に依存しない）。
  - `dotfiles.terminalProviders : attrsOf (submodule { program : nullOr str; package : package; appId : str; mkCommand : functionTo str; })`。terminal の Feature が `providers` から定義する。`package` は Program の option から読む（kitty は `config.programs.kitty.package`、alacritty・wezterm・ghostty は `config.dotfiles.programs.<名前>.package`）。`mkCommand` は今の各 Program にあるものを移す。
  - `dotfiles.features.terminal.{provider, selected}` は `selectOneOptions { names; default = "kitty"; ... }`。`role.{tiled,floating}` は今のまま。`home.packages = [ selected.package ]` は消す。
  - `dotfiles.programs.{alacritty,wezterm,ghostty}.package`（既定は `pkgs.alacritty`・`pkgs.wezterm`、ghostty は Darwin で `pkgs.ghostty-bin`、Linux で `pkgs.ghostty`）。有効なら `home.packages = [ cfg.package ]`。kitty は `programs.kitty.package = null` をやめる。
  - `nix/profiles/os/darwin.nix`: `{ dotfiles.programs.ghostty.enable = true; }`。darwinApps の既定の一覧から `pkgs.ghostty-bin` を消す。

- [ ] **Step 1: 失敗するテストを書く**
  - `dotfiles-lib`: `selectOneOptions` の `provider` は登録のない名前で型エラーになる。`requireSelectedPrograms` は `program` が null の Provider では何も有効にしない。
  - `terminal-home`（新規。Home Manager で評価する）:
    - 既定で `provider == "kitty"`、Feature が有効なら `selected == "kitty"`、無効なら `selected == null` で、どの terminal の Program も有効にならない。
    - kitty の Program だけを有効にすると、terminal の Feature なしで `home.packages` に kitty が入る。alacritty・wezterm も同じ。
    - terminal が kitty のときに `dotfiles.programs.kitty.enable = false` を書くと止まり、メッセージに `dotfiles.features.terminal.provider` が出る（Review Focus 3）。
    - ghostty の Program を aarch64-darwin の pkgs で評価すると `lib.getName cfg.package == "ghostty-bin"` で、`xdg.configFile.ghostty` がある。
- [ ] **Step 2: 失敗を確かめる** — `dotfiles-lib`、`terminal-home`。Expected: FAIL。
- [ ] **Step 3: 関数・terminal・各 Program を Interfaces のとおりに直す**。Program から `dotfiles.terminalProviders` への書き込みを消す。termfilechooser は `config.dotfiles.terminalProviders.${terminal.selected}` を読む。
- [ ] **Step 4: variant を消して Host の値にする**（`meta.nix` と `nix/profiles/os/darwin.nix`）。
- [ ] **Step 5: 通ることを確かめる** — `dotfiles-lib`、`terminal-home`、`session-gui-home`、`desktop-integration-*`、`host-values-<host>`、ビルドの check。スナップショットの差は、Darwin の Home に `xdg.configFile.ghostty` が増えたことだけ。
- [ ] **Step 6: Commit** — `jj commit -m "feat(terminal): register providers in the feature and install packages from programs"`

---

### Task 6: graphicalSession と NixOS の niri の Program

**Files:**

- Move: `nix/modules/home/features/linux/gui/session-gui.nix` → `graphical-session.nix`、`nix/modules/nixos/features/gui/session-gui.nix` → `graphical-session.nix`
- Create: `nix/modules/nixos/programs/gui/niri/default.nix`
- Move: `nix/tests/{home,nixos,system}/session-gui.nix` → `graphical-session.nix`（check 名も `graphical-session-{home,nixos,hosts}` に変える）
- Modify: `nix/profiles/variants/session-gui/{home,nixos}.nix`（新しい名前で値を書く。Task 12 で消す）、`nix/checks.nix`

**Interfaces:**

- Produces:
  - Home: `dotfiles.features.graphicalSession.{enable, providers, selected}`（`selectManyOptions { names; default = [ "niri" ]; description = "Graphical sessions to provide; the first is the greeter default."; }`）、`dotfiles.graphicalSessionProviders : attrsOf (submodule { program : nullOr str; desktopName : str; })` = `{ niri = { program = "niri"; desktopName = "niri"; }; }`。`requireSelectedPrograms` で niri の Program を有効にする（optOut は `dotfiles.features.graphicalSession.providers`）。今の niri の assertion はこの形に置き換え、Linux だけの assertion は消す（Task 3 から Linux の GUI でだけ宣言されている）。NixOS 側の Linux だけの assertion も消す。
  - NixOS: 同じ option に加え、登録内容に `command : str`（niri は `lib.getExe' config.programs.niri.package "niri-session"`）。greeter は `selected` の先頭の登録内容を使う。`greeter.enable` が true で `selected` が空なら `"dotfiles.features.graphicalSession.greeter requires at least one selected provider."` で止める。
  - NixOS の niri の Program: `dotfiles.programs.niri.enable`（既定 false）。有効なら `programs.niri = { enable = true; useNautilus = false; };`（今の sessionGui にある値）。

- [ ] **Step 1: テストを新しい名前に移し、失敗するケースを足す**
  - `graphical-session-home`: `providers = [ ]` なら niri の Program を有効にしない。graphicalSession が niri を選んでいるときに `dotfiles.programs.niri.enable = false` で止まり、メッセージに `dotfiles.features.graphicalSession.providers` が出る。
  - `graphical-session-nixos`: greeter の既定のセッションが `selected` の先頭のデスクトップ名になる。`providers = [ ]` と greeter の組み合わせで止まる。
  - `graphical-session-hosts`: option 名を新しいものにする（期待する最終的な設定は変えない）。
- [ ] **Step 2: 失敗を確かめる** — 3 つの check。Expected: FAIL。
- [ ] **Step 3: 改名と Provider の形を実装し、NixOS の niri の Program を作る**。sessionGui という名前をリポジトリから消す（`rg -n sessionGui nix` が README と spec 以外で 0 件）。
- [ ] **Step 4: 通ることを確かめる** — 3 つの check、`module-declarations`（`sessionGui` を `graphicalSession` に直す）、`host-values-<host>`、ビルドの check。スナップショットに差がない。
- [ ] **Step 5: Commit** — `jj commit -m "feat(graphical-session): rename sessionGui and select sessions through providers"`

---

### Task 7: niri の受け取る option と terminal のつなぎ

**Files:**

- Modify: `nix/modules/home/programs/linux/gui/niri/default.nix`、`nix/modules/home/programs/linux/gui/niri/config/config.kdl`
- Modify: `nix/modules/home/features/linux/gui/graphical-session.nix`
- Modify: `nix/profiles/variants/session-gui/home.nix`（`home.packages = [ pkgs.xwayland-satellite ]` を消す）
- Create: `nix/tests/home/niri.nix`（check `niri-home`）
- Modify: `nix/tests/home/graphical-session.nix`

**Interfaces:**

- Produces（niri の Program）:
  - `spawnAtStartup : listOf (listOf str)`（既定 `[ ]`）。1 つが 1 行 `spawn-at-startup <各引数を builtins.toJSON したもの>`。
  - `binds : attrsOf (types.uniq (submodule { spawn : listOf str; hotkeyOverlayTitle : nullOr str = null; repeat : nullOr bool = null; allowWhenLocked : nullOr bool = null; }))`（既定 `{ }`）。キーの名前順に、1 つを 1 行 `<キー>[ hotkey-overlay-title=<toJSON>][ repeat=<true|false>][ allow-when-locked=<true|false>] { spawn <引数>; }` にする（null の属性は書かない）。同じキーを 2 か所で定義すると評価のエラーになる。
  - `windowRules : listOf str`（既定 `[ ]`）。それぞれ `window-rule { ... }` の KDL 全体で、改行でつなぐ。
  - `xwaylandSatellite.enable`（既定 true）と `xwaylandSatellite.package`（既定 `pkgs.xwayland-satellite`）。true なら `xwayland-satellite {\n    path "<package>/bin/xwayland-satellite"\n}`、false なら `xwayland-satellite {\n    off\n}` を出す。
  - テンプレートの `@terminalStartup@`・`@floatingTerminalWindowRule@`・`@terminalKeybind@` を `@spawnAtStartup@`・`@windowRules@`・`@binds@` に変え、`@xwaylandSatellite@` を足す（`@noctalia*@` は Task 8 まで残す）。生成した `config.kdl` は、ビルドの中で `niri validate --config "$out/config.kdl"`（`pkgs.niri`）を通す。
  - `terminal.*` の option と、terminal の Feature を読む処理を消す。
- Produces（graphicalSession）: `"niri"` が `selected` にあり、terminal の `selected` が null でないとき、`provider = config.dotfiles.terminalProviders.${terminal.selected}`、`tiled = provider.mkCommand { appId = terminal.role.tiled.appId; }` として niri に書く:
  - `spawnAtStartup = [ [ "sh" "-lc" tiled ] ];`
  - `binds."Mod+T" = { spawn = [ "sh" "-lc" tiled ]; hotkeyOverlayTitle = "Open a Terminal"; };`
  - `terminal.role.floating.appId` が null でなければ、今の niri のモジュールにある floating の window rule（`match app-id="^<lib.escapeRegex appId>$"`、`open-floating true`、`proportion 0.8` と `0.6`）を `windowRules` に足す。

- [ ] **Step 1: 失敗するテストを書く**
  - `niri-home`: 上の書式どおりの行が `config.kdl` に出る（`spawnAtStartup` 1 件、`binds` 2 件で属性の有無を変える、`windowRules` 1 件）。`xwaylandSatellite.enable` の true と false。同じキーを 2 つの module から定義すると `builtins.tryEval` で失敗する。
  - `graphical-session-home`: terminal があれば niri に上の 3 つが書かれ、terminal が無効か `providers = [ ]` なら何も書かれない。`mkCommand` が空白と引用符を含む文字列を返す登録を使い、`config.kdl` の該当行が `"sh" "-lc" <toJSON の 1 引数>` になる（Review Focus 4）。
- [ ] **Step 2: 失敗を確かめる** — `niri-home`、`graphical-session-home`。Expected: FAIL。
- [ ] **Step 3: niri の option と描画、graphicalSession のつなぎを実装する**
- [ ] **Step 4: 通ることを確かめる** — `niri-home`、`graphical-session-home`、`graphical-session-hosts`（「Xwayland Satellite follows GUI policy」を、`home.packages` ではなく niri の設定の `path` で確かめるように直す）、ビルドの check。スナップショットの差は、Linux の GUI の Home の `home.packages` から `xwayland-satellite` が消えたことだけ。
- [ ] **Step 5: Commit** — `jj commit -m "feat(niri): accept spawn, bind and window rule values from features"`

---

### Task 8: noctalia の Program

**Files:**

- Create: `nix/modules/home/programs/linux/gui/noctalia/default.nix`、`nix/tests/home/noctalia.nix`（check `noctalia-home`）
- Delete: `nix/modules/home/features/linux/gui/noctalia-shell.nix`、`nix/profiles/variants/noctalia-shell/`
- Modify: `nix/modules/home/programs/linux/gui/niri/{default.nix,config/config.kdl}`（noctalia を読む処理、`noctalia.*` の option、`@noctalia*@` を消す）
- Modify: `nix/modules/home/features/linux/gui/graphical-session.nix`
- Modify: Linux の 2 つの Host の `meta.nix`、`nix/profiles/hosts/x86_64-linux-a/home.nix`（noctalia の部分を消す）
- Modify: `nix/tests/home/graphical-session.nix`、`nix/tests/system/graphical-session.nix`

**Interfaces:**

- Produces（noctalia の Program）: `dotfiles.programs.noctalia.{enable, package (nullOr package, 既定 null), ddc.enable (既定 true), bar.internalDisplay.smartAutoHide (既定 true), bar.extraStart (listOf str, 既定 [ ])}`。
  - 中身は今の noctaliaShell の `settings`・ddcutil・`noctalia-avatar-sync` をそのまま移す。バーの `start` は今の 4 つ（`privacy`・`launcher`・`taskbar`・`media`）の後に `bar.extraStart` を足す。
  - `smartAutoHide = false` で `dotfiles.hardware.internalDisplay` が null でなければ、`settings.bar.main.monitor.<internalDisplay> = { auto_hide = false; smart_auto_hide = false; }`。
  - osk の Feature を読む処理は持たない（`osk` の追加は graphicalSession が書く）。
- Produces（graphicalSession）: `config.dotfiles.programs.noctalia.enable` が true のとき:
  - `"niri"` が `selected` にあれば、`config.programs.noctalia.systemd.enable` が false のときだけ `spawnAtStartup` に `[ "noctalia" ]` を足し、今の niri のモジュールにある 10 個のキーを、同じキー・同じ属性・同じ引数で `binds` に書く（`Mod+Space`・`Mod+C`・`Mod+Escape` は `repeat = false`、音量・マイク・輝度の 6 個は `allowWhenLocked = true`）。起動の順は noctalia、terminal の順。
  - osk の Feature が有効なら `dotfiles.programs.noctalia.bar.extraStart = [ "osk" ];`。
- Host の値: 両方の Linux の Host で `dotfiles.programs.noctalia.enable = true;`。x86_64-linux-a は加えて `dotfiles.programs.noctalia.bar.internalDisplay.smartAutoHide = false;` と `dotfiles.hardware.internalDisplay = "eDP-1";`。

- [ ] **Step 1: 失敗するテストを書く**
  - `noctalia-home`: Program だけで `programs.noctalia.enable` が true。`ddc.enable` で ddcutil とバーの `brightness` が入る。`smartAutoHide = false` と `internalDisplay = "eDP-1"` で上の monitor の設定が入り、`internalDisplay = null` なら入らない。`extraStart` がバーの `start` の末尾に並ぶ。
  - `graphical-session-home`: noctalia があれば 10 個のキーが niri にあり、systemd が true のときだけ起動の行がない。osk があるときだけ `extraStart` に `osk` が入る。noctalia が無効なら何も書かない。
- [ ] **Step 2: 失敗を確かめる** — `noctalia-home`、`graphical-session-home`。Expected: FAIL。
- [ ] **Step 3: Program を作り、noctaliaShell・niri の noctalia の部分・variant を消し、Host の値にする**
- [ ] **Step 4: 通ることを確かめる** — `noctalia-home`、`graphical-session-home`、`graphical-session-hosts`（Noctalia の期待を Program の option 名にする）、`host-values-<host>`、ビルドの check。スナップショットに差がない。
- [ ] **Step 5: Commit** — `jj commit -m "feat(noctalia): make Noctalia a program wired by graphicalSession"`

---

### Task 9: inputMethod

**Files:**

- Create: `nix/modules/home/features/linux/gui/input-method.nix`、`nix/modules/nixos/features/gui/input-method.nix`、`nix/tests/home/input-method.nix`、`nix/tests/nixos/input-method.nix`
- Delete: `nix/modules/nixos/base/input-method.nix`（`nix/modules/nixos/base/default.nix` の一覧からも消す）
- Modify: `nix/modules/nixos/programs/gui/hazkey/default.nix`（`services.hazkey.enable = true` だけにする）
- Modify: `nix/profiles/variants/session-gui/{home,nixos}.nix`（`programs.libskk` と `dotfiles.nixos.inputMethod` を消す）、`nix/profiles/hosts/x86_64-linux-a/nixos.nix`（hazkey を消す）、`nix/profiles/hosts/x86_64-linux-a/meta.nix`
- Modify: `nix/tests/system/graphical-session.nix`、`nix/checks.nix`

**Interfaces:**

- Produces:
  - 両側: `dotfiles.features.inputMethod.{enable (既定 true), providers, selected}`（`selectManyOptions { names = [ "skk" "hazkey" ]; default = [ "skk" ]; description = "Input methods to provide; the first is the fcitx5 default."; }`）と登録先 `dotfiles.inputMethodProviders`。名前は両側で同じにする（Host の値が両方に渡るため）。
  - Home の登録内容: `{ skk = { program = "libskk"; }; hazkey = { program = null; }; }`。
  - NixOS の登録内容: `{ skk = { program = null; addons = [ pkgs.fcitx5-skk ]; }; hazkey = { program = "hazkey"; addons = [ ]; }; }`。
  - NixOS の Feature は今の `nix/modules/nixos/base/input-method.nix` の中身を持ち、addons は `[ pkgs.fcitx5-gtk ]` に `selected` の `addons` を足したものにする。グループは `"Groups/0".DefaultIM = lib.head selected`、`"Groups/0/Items/0".Name = "keyboard-us"`、`selected` の i 番目を `"Groups/0/Items/<i+1>".Name` にする。fcitx5 の skk のアドオンの設定は `"skk"` が `selected` にあるときだけ書く。
  - Host の値: x86_64-linux-a の `dotfiles.features.inputMethod.providers = [ "hazkey" "skk" ];`。

- [ ] **Step 1: 失敗するテストを書く**
  - `input-method-nixos`: 既定で `DefaultIM = "skk"`、`Items/1` が skk、addons に fcitx5-skk。`[ "hazkey" "skk" ]` で `DefaultIM = "hazkey"`、`Items/1` が hazkey、`Items/2` が skk、hazkey の Program が有効。hazkey を選んだまま `dotfiles.programs.hazkey.enable = false` で止まり、メッセージに `dotfiles.features.inputMethod.providers` が出る。
  - `input-method-home`: skk を選ぶと libskk の Program が有効になり、`[ "hazkey" ]` だけなら有効にならない。
- [ ] **Step 2: 失敗を確かめる** — 2 つの check。Expected: FAIL。
- [ ] **Step 3: 両側の Feature を作り、base の input-method・hazkey のグループの上書き・variant の値を消し、Host の値にする**
- [ ] **Step 4: 通ることを確かめる** — 2 つの check、`graphical-session-hosts`（「input method policy」「X12-only Hazkey and rotation」「GUI SKK and X12 Hazkey coexist」を新しい option で確かめる。最終的な fcitx5 の設定は変えない）、`host-values-<host>`、ビルドの check。スナップショットに差がない。
- [ ] **Step 5: Commit** — `jj commit -m "feat(input-method): select fcitx5 input methods through providers"`

---

### Task 10: PrismLauncher の永続化

**Files:**

- Delete: `nix/modules/nixos/programs/prismlauncher/`
- Modify: `nix/modules/nixos/features/game.nix`（option だけにする）、`nix/modules/nixos/features/impermanence/preservation.nix`
- Modify: `nix/tests/nixos/game.nix`（check `game-nixos`）

**Interfaces:**

- Produces:
  - NixOS の game: `dotfiles.features.game.{enable, prismlauncher.enable (既定 true)}`。config は持たない。全 NixOS のターゲットで宣言する（`features/` の直下）。
  - preservation: `config.dotfiles.features.game.enable && config.dotfiles.features.game.prismlauncher.enable` のとき、`preserveAt."/persist".users.${accounts.primary}.directories` に `".local/share/PrismLauncher"` を足す（`services.tailscale.enable` などと同じ書き方）。

- [ ] **Step 1: テストを書き直す**（今の variant のケースは Task 12 まで残す）。preservation と game が有効なら `.local/share/PrismLauncher` がある。preservation が無効、game が無効、`game.prismlauncher.enable = false` のどれかなら、ない。`dotfiles.programs.prismlauncher` という NixOS の option がない。
- [ ] **Step 2: 失敗を確かめる** — `game-nixos`。Expected: FAIL。
- [ ] **Step 3: 実装する**
- [ ] **Step 4: 通ることを確かめる** — `game-nixos`、`impermanence`、ビルドの check。スナップショットに差がない。
- [ ] **Step 5: Commit** — `jj commit -m "feat(preservation): persist PrismLauncher data from the game feature"`

---

### Task 11: aiTools（NixOS）と権限

**Files:**

- Create: `nix/modules/nixos/features/ai-tools.nix`、`nix/tests/nixos/ai-tools.nix`（check `ai-tools-nixos`）
- Modify: `nix/configurations/nixos.nix`（モジュールの一覧から `nix-agent.nixosModules.default` を外し、specialArgs に `nixAgentModule = nix-agent.nixosModules.default` を足す）
- Delete: `nix/profiles/variants/ai-tools/`
- Modify: 4 つの Host の `meta.nix`

**Interfaces:**

- Produces:
  - `dotfiles.features.aiTools.enable`（Home と同じ名前）と `dotfiles.features.aiTools.nixAgent.privilegedAutomation.enable`（既定 false）。
  - `imports = [ nixAgentModule ];`。有効なら今の `variants/ai-tools/nixos.nix` の値を書き、`privilegedAutomation.enable` には Host の option の値を入れる。
  - Feature の `enable` の外に assertion を置く: `options.programs.nix-agent.privilegedAutomation.enable.files` のすべてが、`toString ./ai-tools.nix` か同じ option の `declarations` のどれかであること。破れたら `"programs.nix-agent.privilegedAutomation.enable may only be set by dotfiles.features.aiTools.nixAgent.privilegedAutomation.enable. Defined in: <files>."` で止める。
  - Host の値: 4 つの Host で `dotfiles.features.aiTools.enable = true;`、Linux の 2 つで `dotfiles.features.aiTools.nixAgent.privilegedAutomation.enable = true;`。

- [ ] **Step 1: 失敗するテストを書く** — Host の option が既定なら `programs.nix-agent.privilegedAutomation.enable` は false、true なら true。ほかの module が `lib.mkForce true` を書くと止まる。aiTools が無効で、ほかの module が `lib.mkDefault true` を書いても止まる。
- [ ] **Step 2: 失敗を確かめる** — `ai-tools-nixos`。Expected: FAIL。
- [ ] **Step 3: 実装し、variant を消して Host の値にする**
- [ ] **Step 4: 通ることを確かめる** — `ai-tools-nixos`、`ai-tools-home`、`host-values-<host>`、ビルドの check。スナップショットに差がない（Linux の Host は Host の値で今の挙動を保つ）。
- [ ] **Step 5: Commit** — `jj commit -m "feat(ai-tools): gate nix-agent privileged automation behind one option"`

---

### Task 12: Host を選ぶだけにする

**Files:**

- Modify: Feature の既定値（Home: `graphical-session.nix`、`desktop-integration.nix`、`theme.nix`、`darwin-apps.nix`。NixOS: `graphical-session.nix`、`desktop-integration.nix`）、`nix/modules/nixos/base/{boot,theme}.nix`
- Create: `nix/modules/home/base/{linux,darwin}.nix`、`nix/modules/home/features/linux/gui/dtm-geonkick.nix`
- Modify: `nix/modules/home/programs/linux/gui/niri/default.nix`、`nix/modules/nixos/features/gui/auto-rotation.nix`（hardware の既定値）
- Modify: 4 つの Host の `meta.nix`、`nix/profiles/os/darwin.nix`
- Delete: `nix/profiles/variants/`、`nix/profiles/systems/`、`nix/profiles/os/{darwin,linux}/`、`nix/profiles/hosts/*/{home,nixos}.nix`、`nix/lib/resolve-profiles.nix`
- Modify: `nix/lib/{hosts,targets,runtime}.nix`、`nix/runtime-contexts.nix`、`nix/configurations/{common,home,nixos,darwin}.nix`、`flake.nix`（冒頭の説明から variant と profile のモジュールを消す）、`README.org`（Add a Host）
- Modify: `nix/tests/home/game.nix` ほか variant を読むテスト

**Interfaces:**

- Produces:
  - 既定値: Home と NixOS の graphicalSession・desktopIntegration の `enable` は true。Home の theme の `enable` は true で、`catppuccin.flavor` を `theme` から決める（`"light"` → `"latte"`、`"dark"` → `"frappe"`。NixOS の base の theme も同じ）。darwinApps の `enable` は true。
  - NixOS の base: `dotfiles.nixos.boot.noGuiSpecialisation.enable` の既定は `hasGui`。`hasGui` が false なら `systemd.defaultUnit = lib.mkDefault "multi-user.target"`。
  - `nix/modules/home/base/linux.nix`（`home.homeDirectory` の既定値と `wl-clipboard-rs`）、`darwin.nix`（`home.homeDirectory` の既定値）。今の `nix/profiles/os/{linux,darwin}/home.nix` の中身。
  - hardware の既定値: niri の `absoluteInputOutput`、autoRotation の `monitor` は `config.dotfiles.hardware.internalDisplay`。autoRotation の `pollingSensorName` は `config.dotfiles.hardware.accelerometer`。
  - `dtm-geonkick.nix`: `dotfiles.features.dtm.geonkick.enable`（既定 true）と、dtm が有効なときの geonkick の Program の有効化（Task 4 の形）を、Linux の GUI でだけ宣言する。今の Linux だけの assertion は消す。
  - `nix/lib/exceptions.nix` だけが profile のモジュールを返す（`profileModules` を `exceptionModules` にする）。`hosts.nix` から `variants`・`roles`・`accounts.<名前>.{roles,variants}` を、`targets.nix` から `variantProfiles`・`effectiveVariants`・`*Roles` を、runtime から `profiles` を消す。

Host の値（それまでのタスクで入れたものを含めた最終形）:

| Host                            | `dotfiles`                                                                                                                                                                                                                                                                                                                                                                                                                                   |
| ------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| x86_64-linux-a                  | `features.{aiTools.enable, aiTools.nixAgent.privilegedAutomation.enable, terminal.enable, dtm.enable, game.enable, media.enable, osk.enable, autoRotation.enable} = true`、`features.inputMethod.providers = [ "hazkey" "skk" ]`、`programs.noctalia = { enable = true; bar.internalDisplay.smartAutoHide = false; }`、`hardware = { internalDisplay = "eDP-1"; accelerometer = "accel_3d"; }`、`nixos.boot.performanceTuning.enable = true` |
| aarch64-linux-a                 | `features.{aiTools.enable, aiTools.nixAgent.privilegedAutomation.enable, terminal.enable, game.enable, media.enable} = true`、`programs.noctalia.enable = true`、`nixos.boot.performanceTuning.enable = true`                                                                                                                                                                                                                                |
| aarch64-darwin-a                | `features.{aiTools.enable, terminal.enable, media.enable, game.enable} = true`                                                                                                                                                                                                                                                                                                                                                               |
| aarch64-darwin-hiromichisugiura | `features.{aiTools.enable, terminal.enable, media.enable} = true`                                                                                                                                                                                                                                                                                                                                                                            |
| Darwin の OS の profile         | `programs.ghostty.enable = true`、`darwin.homebrew` の `enable = true` と今の `casks`・`taps`                                                                                                                                                                                                                                                                                                                                                |

- [ ] **Step 1: テストを先に直す** — `game-home` の「variant enables feature by default」「explicit disable overrides variant default」を「game is disabled unless the host selects it」に置き換える（`game-nixos` も同じ）。`module-declarations` に「どの `meta.nix` にも `variants`・`roles` がない」を足す。
- [ ] **Step 2: 失敗を確かめる** — `game-home`、`game-nixos`、`module-declarations`。Expected: FAIL。
- [ ] **Step 3: 既定値・base・hardware の既定値・Host の値を入れる**
- [ ] **Step 4: variant・systems・os のモジュール・Host のターゲット別ファイルを消し、Task 3 の一時的な条件と、宣言の条件で要らなくなった Linux・Darwin だけの assertion（desktopIntegration・darwinApps・dtm の Geonkick）を消す**
- [ ] **Step 5: lib・configurations を Interfaces のとおりに直す**（`rg -n 'variant|resolve-profiles|profileModules|Roles' nix flake.nix` が 0 件）
- [ ] **Step 6: 通ることを確かめる** — すべての `host-values-<host>`、`module-declarations`、`game-*`、`graphical-session-*`、`desktop-integration-*`、`auto-rotation`、`deployment-model`、`embedded-home-manager-*`、ビルドの check。スナップショットの差は Task 15 の一覧のものだけ。
- [ ] **Step 7: Commit** — `jj commit -m "refactor(hosts): replace variants and host files with meta.nix values"`

---

### Task 13: runtime の軸 session を ui に改名する

**Files:**

- Modify: `nix/runtime-contexts.nix`、`nix/lib/{hosts,runtime,target-names,targets}.nix`、`nix/configurations/common.nix`（specialArgs の `session` を消す）
- Modify: `nix/apps/update/{plan.nix,update.nu,tests/default.nix}`、`nix/apps/build-installer/tests/run.sh`
- Modify: 4 つの Host と `nix/tests/fixtures/hosts/*` の `meta.nix`、`nix/tests/system/*.nix` のターゲット名
- Modify: `README.org`、`flake.nix`（冒頭の説明）、`.github/workflows/*`（作り直す）

**Interfaces:**

- Produces: `runtime.uis`、`runtime.defaultUi`、`runtime.targetAxes.ui`、runtime-contexts の `uis` と `defaults.ui`、`uiName`、ターゲット名の `--ui-<値>`、update の `--ui` と `--system-ui`、update の計画の `defaultUi`・`hasUiAxis`・`autoUi`。値（`gui`・`tty`）は変えない。

- [ ] **Step 1: テストの期待を新しい名前にする** — `nix/apps/update/tests`、`nix/apps/build-installer/tests`、`nix/tests/system/*.nix`、`module-declarations` のターゲット名。
- [ ] **Step 2: 失敗を確かめる** — 該当する check。Expected: FAIL（古い名前の属性がない）。
- [ ] **Step 3: 改名する**（`rg -n -i 'session' nix flake.nix README.org` で残りを確かめる。graphicalSession・niri-session・`--session` 以外の greetd の値など、runtime の軸でないものは残す）。
- [ ] **Step 4: ワークフローを作り直す** — Run: `nix run --no-update-lock-file path:.#render-workflows`。Expected: `.github/workflows/*.yml` のターゲット名が `--ui-` になる。
- [ ] **Step 5: 通ることを確かめる** — update と build-installer の check、`ci-contract`、`deployment-model`、`graphical-session-hosts`、`desktop-integration-hosts`、`module-declarations`、ビルドの check。スナップショットに差がない（キーは Task 0 の式が揃える）。
- [ ] **Step 6: Commit** — `jj commit -m "refactor(runtime): rename the session axis to ui"`

---

### Task 14: 文書と作業規則

**Files:**

- Delete: `docs/superpowers/` の実装済みの文書（spec 7、plan 9、evidence 3）
- Modify: `AGENTS.md`

- [ ] **Step 1: 実装済みの文書を消す** — 残すのは `docs/superpowers/specs/2026-11-10-features-programs-providers-design.md`、`docs/superpowers/specs/2026-11-21-media-desktop-integration-design.md`、この計画の 3 つだけ。Run: `ls docs/superpowers/*`。Expected: その 3 つだけ。
- [ ] **Step 2: AGENTS.md に作業規則を足す**（spec の「規則の置き場所と文書」の 6 つに、次の 1 つを加える）
  - 宣言の条件は、パスかファイル名の `linux`・`darwin`・`gui` で表す（`nix/lib/import-modules.nix`）。
- [ ] **Step 3: 確かめる** — `rg -n 'Registry|Capability|Composition|上流' AGENTS.md README.org nix` が 0 件。`nix flake check --no-update-lock-file path:.` が通る。
- [ ] **Step 4: Commit** — `jj commit -m "docs: remove implemented documents and add working rules"`

---

### Task 15: 最終確認

- [ ] **Step 1: スナップショットを比べる**

Run: `nix eval --impure --json --file /tmp/dotfiles-snapshot.nix | jq -S . > /tmp/snapshot-after.json && diff /tmp/snapshot-before.json /tmp/snapshot-after.json`
Expected: 差は次の「意図した差分」だけ。それ以外があれば、その差を生んだタスクに戻って直す。

意図した差分:

- Linux の `*--ui-tty` の Home: `packages` から kitty、noctalia、reaper、prismlauncher、glide、krita、mpv、media の CLI ツール（viu、imagemagick、tesseract、zbar、ffmpeg、gifski、yt-dlp）が消え、`configFiles` からそれらの設定が消える。
- Linux の `*--ui-tty` の NixOS: dtm の PipeWire（JACK）に由来するパッケージ（`pw-jack` など）とサービスが消える。
- Linux の `*--ui-gui` の Home: `packages` から `xwayland-satellite` が消える（niri の設定が path で参照する）。
- Darwin の Home: `configFiles` に `ghostty` が増える。
- ほかは同じ。

- [ ] **Step 2: 全体の check** — Run: `nix flake check --no-update-lock-file path:.`。Expected: PASS。
- [ ] **Step 3: ワークフローが最新か** — Run: `nix run --no-update-lock-file path:.#render-workflows && jj diff --stat .github`。Expected: 差がない。
- [ ] **Step 4: Darwin** — Darwin の機械が使えるなら、Task 0 と同じスナップショットと `nix flake check` をそこでも行う。

## 実装が終わったら

spec の規則（「文書は、実装が終わるまではその場で直し、終わったら消す」）に従い、ユーザーが結果を確かめた後で、この計画と `2026-11-10-features-programs-providers-design.md` を消す。そのとき media の設計の「状態」の行のリンクを、AGENTS.md と `nix/lib/features.nix` を指すように直す。
