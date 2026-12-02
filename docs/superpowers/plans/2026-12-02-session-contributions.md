# GUI セッションへの寄与 実装計画

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 自動起動・キー割り当て・window rule を `dotfiles.session` の表に集め、Browser の選択から自動起動を切り離す。Niri の連携ごとのオプションを消し、Niri が Feature を直接読まないようにする。

**Architecture:** Home の base module が表（`startup`・`binds`・`windowRules`）を宣言する。Terminal・Browser・noctaliaShell は自分の項目を足し、Niri Program は有効な項目を名前順に config.kdl へ描く。Host は項目ごとに止めるか、通常の優先度で上書きする。

**Tech Stack:** Nix module system、Home Manager、Niri（KDL の設定と `niri validate`）

**Spec:** `docs/superpowers/specs/2026-12-02-session-contributions-design.md`（Phase 3 の前に行う。[Phase 3–4 計画](./2026-11-30-media-desktop-integration-phase3-4.md)）

## Global Constraints

- 仕様が縛るのは、公開オプションと受入条件の振る舞いだけとする。内部の属性名・ヘルパー・置き換えの名前は実装者が決めてよい。
- 実装中に仕様の不備を見つけたら、その Task を止めて、不備・選択肢・推奨を報告する。判断が出たら、仕様と計画を先に直してから実装する。
- 消すオプションは宣言ごと消し、明示設定は `does not exist` に任せる。
- 寄与する側は、項目のフィールドごとに `lib.mkDefault` を付ける。項目全体に付けると、Host が 1 つのフィールドを書いただけで、寄与のほかのフィールドが消える。
- どの Task の後でも、Niri Program が差し込む行は、仕様の正規化で変更前と同じに保つ。移す前の置き換えは、移した項目を描く置き換えと同じブロックに並べておく。
- 全構成の評価と `nix flake check` は 1 つずつ順に実行する。並べると、メモリ不足で強制終了される。
- 検証は `nix build --no-update-lock-file path:.#checks.x86_64-linux.<名前>` で個別に行い、最後に `nix flake check --no-update-lock-file path:.` を通す。
- 各 Task の終わりに `jj commit` で区切る。

## Review Focus

1. Host が `dotfiles.session.startup.browser.enable = false` と書く → `browser.selected` は残り、Browser の起動行だけが消える（Task 4）。
2. Host が通常の優先度で `dotfiles.session.binds.terminal.key = "Mod+Return"` と書く → 定義衝突にならず、そのキーで描かれる（Task 3）。
3. 有効な 2 項目が同じキーを使う → 評価時に、キーと項目名を示す assertion で止まる（Task 2）。
4. argv に空白・引用符・バックスラッシュが入る → 各要素が 1 つの KDL 文字列になり、`niri validate` が通る（Task 2）。
5. noctaliaShell Feature なしで `programs.noctalia.enable = true` と書く → Niri に Noctalia の行が入らない（Task 5。仕様の「振る舞いの変化」）。

---

### Task 1: 変更前の基準を記録する

リポジトリは変更しない。変更前の出力を、リポジトリの外の作業用ディレクトリ `$S` に保存する。この machine は aarch64-linux を build できない。そこで、差し込む行は評価時に Niri の derivation の属性から取り出して全構成で比べ、config.kdl 全体の比較と `niri validate` は x86_64-linux の構成だけで行う。

- [x] **Step 1: 式を置く**（`$S/session-snapshot.nix`）

```nix
# lines: Niri の derivation のうち、差し込む行を持つ属性の名前。
{
  repo,
  kind,
  lines,
}:
let
  flake = builtins.getFlake repo;
  inherit (flake.inputs.nixpkgs) lib;
  words = line: lib.filter (word: word != "") (lib.splitString " " line);
  normalize =
    text:
    lib.sort lib.lessThan (
      lib.filter (line: line != "") (
        map (line: lib.concatStringsSep " " (words line)) (lib.splitString "\n" text)
      )
    );
  # GUI の Home は、Niri の設定とそれ以外の配布ファイル・パッケージを分けて返す。
  gui =
    home:
    let
      niri = home.xdg.configFile.niri.source;
    in
    {
      niri = niri.drvPath;
      generated = normalize (lib.concatMapStringsSep "\n" (name: niri.${name}) lines);
      files = lib.mapAttrs (_: file: "${file.source}") (
        lib.filterAttrs (target: _: !lib.hasSuffix "/niri" target) home.home.file
      );
      packages = map (package: package.drvPath) home.home.packages;
    };
  view =
    home: if home.dotfiles.programs.niri.enable then gui home else home.home.activationPackage.drvPath;
  views = {
    home = lib.mapAttrs (_: hm: view hm.config) flake.homeConfigurations;
    # GUI の NixOS は Home を通してだけ変わるので、Home を比べる。
    nixos = lib.concatMapAttrs (
      name: system:
      let
        homes = lib.mapAttrs' (
          user: home: lib.nameValuePair "${name}/${user}" (view home)
        ) system.config.home-manager.users;
      in
      if lib.any lib.isAttrs (lib.attrValues homes) then
        homes
      else
        { ${name} = system.config.system.build.toplevel.drvPath; }
    ) flake.nixosConfigurations;
    darwin = lib.mapAttrs (_: system: system.system.drvPath) flake.darwinConfigurations;
  };
in
views.${kind}
```

- [x] **Step 2: 種類ごとに順に評価する**

```sh
snapshot() { # 使い方: snapshot <before|after> <kind> <属性名>...
  phase=$1 kind=$2
  shift 2
  nix eval --no-update-lock-file --impure --json --expr \
    "import $S/session-snapshot.nix { repo = \"path:$PWD\"; kind = \"$kind\"; lines = [ $(printf '"%s" ' "$@") ]; }" \
    >"$S/$phase-$kind.json"
}
for kind in home nixos darwin; do
  snapshot before "$kind" browserStartup noctaliaStartup terminalStartup \
    floatingTerminalWindowRule terminalKeybind noctaliaKeybinds || break
done
```

Expected: JSON が 3 つできる。GUI の構成は `niri`・`generated`・`files`・`packages` を持ち、ほかの構成は drvPath だけを持つ。

- [x] **Step 3: x86_64-linux の Niri の設定を build して保存する**

```sh
normalize() {
  sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e 's/[[:space:]][[:space:]]*/ /g' "$1" |
    grep -v '^$' | LC_ALL=C sort
}
kdl() { # 使い方: kdl <before|after>
  jq -r 'to_entries[]
    | select((.key | startswith("x86_64-linux")) and (.value | type == "object"))
    | "\(.key) \(.value.niri)"' "$S/$1-home.json" "$S/$1-nixos.json" |
    while read -r name drv; do
      out=$(nix build --no-link --print-out-paths "$drv^*") || return 1
      normalize "$out/config.kdl" >"$S/$1-$(printf %s "$name" | tr / -).kdl"
      printf '%s\n' "$out/config.kdl" >>"$S/$1-kdl.list"
    done
}
kdl before
```

Expected: x86_64-linux の GUI 構成の数だけ（単独の Home 2 つと、NixOS に組み込まれた Home 2 つ）、`$S/before-*.kdl` ができる。

### Task 2: 表と Niri の描画

**Files:**

- Create: `nix/modules/home/base/session.nix`（表の宣言。`nix/modules/home/default.nix` が `base/` を自動で読み込む）
- Modify: `nix/modules/home/programs/niri/default.nix`（表を描く。キーの重複の assertion）
- Modify: `nix/modules/home/programs/niri/config/config.kdl`（新しい置き換え 3 つを、既存の置き換えの後に足す）
- Modify: `nix/tests/home/session-gui.nix`、`nix/tests/home/desktop-integration-fixture.nix`（`base/session.nix` を読み込む）

**Interfaces:**

- Produces: `dotfiles.session.startup.<名前> = { enable : bool = true; command : nonEmptyListOf str; }`
- Produces: `dotfiles.session.binds.<名前> = { enable : bool = true; key : str; command : nonEmptyListOf str; title : nullOr str = null; repeat : bool = true; allowWhenLocked : bool = false; }`
- Produces: `dotfiles.session.windowRules.<名前> = { enable : bool = true; appId : str; floating : nullOr bool = null; width : nullOr float = null; height : nullOr float = null; }`
- Niri は有効な項目を名前順に描く。文字列は既存の `kdlString`（`builtins.toJSON`）で引用する。
  - 起動行: `spawn-at-startup <argv>`
  - キー: `binds` の中に `<key>[ hotkey-overlay-title=<title>][ repeat=false][ allow-when-locked=true] { spawn <argv>; }`
  - window rule: `match app-id="^<lib.escapeRegex appId>$"` と、値があるものだけの `open-floating`・`default-column-width { proportion <width>; }`・`default-window-height { proportion <height>; }`
- 有効なキーが重複したら、`dotfiles.session.binds: <key> is bound by <名前> and <名前>; …` の形の assertion で止める。

- [x] **Step 1: テストを書く**（`nix/tests/home/session-gui.nix`）

```nix
# Any module can contribute. Disabled items are neither drawn nor checked
# for duplicate keys.
rendered = evaluate {
  dotfiles.programs.niri.enable = true;
  dotfiles.session = {
    startup = {
      quoted.command = [
        "test-app"
        "--title"
        "a \"b\" c\\d"
      ];
      off = {
        enable = false;
        command = [ "never-started" ];
      };
    };
    binds = {
      full = {
        key = "Mod+Shift+X";
        command = [
          "test-app"
          "x y"
        ];
        title = "Run \"X\"";
        repeat = false;
        allowWhenLocked = true;
      };
      plain = {
        key = "Mod+Shift+Y";
        command = [ "test-app" ];
      };
      offDuplicate = {
        enable = false;
        key = "Mod+Shift+X";
        command = [ "never-bound" ];
      };
    };
    windowRules.partial = {
      appId = "a.b+c";
      floating = false;
      width = 0.5;
    };
  };
};
duplicateKey = evaluate {
  dotfiles.programs.niri.enable = true;
  dotfiles.session.binds = {
    first = {
      key = "Mod+Shift+X";
      command = [ "a" ];
    };
    second = {
      key = "Mod+Shift+X";
      command = [ "b" ];
    };
  };
};
```

評価時: `valid rendered` と `!(builtins.tryEval (valid duplicateKey)).success`（standalone の Home Manager の `config` は、失敗した assertion があると throw する）。ビルド時: `rendered` の設定に次の行が 1 回ずつあり、`never-started` と `never-bound` は 0 回。全ケースの設定で `niri validate -c` が通る（`nativeBuildInputs = [ pkgs.niri ]`、`HOME=$TMPDIR`）。

```
spawn-at-startup "test-app" "--title" "a \"b\" c\\d"
Mod+Shift+X hotkey-overlay-title="Run \"X\"" repeat=false allow-when-locked=true { spawn "test-app" "x y"; }
Mod+Shift+Y { spawn "test-app"; }
match app-id="^a\\.b\\+c$"
open-floating false
default-column-width { proportion 0.5; }
```

- [x] **Step 2:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.session-gui-home` — Expected: FAIL（``The option `dotfiles.session' does not exist``）
- [x] **Step 3: 実装する。** 置き換えは、起動行を `@terminalStartup@` の後、window rule を `@floatingTerminalWindowRule@` の後、キーを `@noctaliaKeybinds@` の後に置く。
- [x] **Step 4:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.{session-gui-home,desktop-integration-home,terminal-home}` — Expected: PASS
- [x] **Step 5: Commit** `jj commit -m "feat(session): add the session contribution tables and draw them in Niri"`

### Task 3: Terminal の寄与を移す

**Files:**

- Modify: `nix/modules/home/features/terminal.nix`（3 項目を足す）
- Modify: `nix/modules/home/programs/niri/default.nix`（`terminal.*` のオプション、Terminal を読む let、置き換え 3 つ、TODO のコメントを消す）
- Modify: `nix/modules/home/programs/niri/config/config.kdl`（`@terminalStartup@`・`@floatingTerminalWindowRule@`・`@terminalKeybind@` を消す）
- Modify: `nix/tests/home/session-gui.nix`、`nix/tests/home/desktop-integration.nix`

**Interfaces:**

- Terminal が有効なら、次の 3 項目を足す。どのフィールドにも `lib.mkDefault` を付ける。
  - `startup.terminal.command = [ "sh" "-lc" (selected.mkCommand { inherit (cfg.role.tiled) appId; }) ]`
  - `binds.terminal = { key = "Mod+T"; title = "Open a Terminal"; command = <同じ argv>; }`
  - `windowRules.terminal-floating = { inherit (cfg.role.floating) appId; floating = true; width = 0.8; height = 0.6; }`

- [x] **Step 1: テストを書く**
  - session-gui: `shellWithoutTerminal` から `niri.terminal.enable = false` を外す（このテストの Terminal Feature は既定で無効）。次のケースを足す。
    - `terminalStartupOptOut`: Terminal を有効にし、`dotfiles.session.startup.terminal.enable = false`。`Open a Terminal` と `match app-id="^Alacritty$"` はあり、`spawn-at-startup "sh" "-lc"` はない。
    - `terminalOptOut`: Terminal を有効にし、3 項目とも `enable = false`。Terminal の行がすべてない（旧 `niri.terminal.enable = false` に当たる）。
    - `terminalRebound`: Terminal を有効にし、`dotfiles.session.binds.terminal.key = "Mod+Return"`。`Mod+Return hotkey-overlay-title="Open a Terminal"` があり、`Mod+T hotkey-overlay-title` はない（Review Focus 2）。
  - desktop-integration の `browsing`: `niri.terminal.enable = false` を `dotfiles.session.startup.terminal.enable = false` に替え、コメントも合わせる。
- [x] **Step 2:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.session-gui-home` — Expected: FAIL（Niri がまだ Terminal の行を自分で描き、`binds.terminal` には `command` がない）
- [x] **Step 3: 実装する**
- [x] **Step 4:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.{session-gui-home,desktop-integration-home,terminal-home}` — Expected: PASS
- [x] **Step 5: Commit** `jj commit -m "refactor(terminal): contribute session items instead of Niri options"`

### Task 4: Browser の自動起動を移す

**Files:**

- Modify: `nix/modules/home/features/desktop-integration/browser.nix`（`startup.browser` を足す）
- Modify: `nix/modules/home/programs/niri/default.nix`（Browser を読む let と置き換えを消す）、`nix/modules/home/programs/niri/config/config.kdl`（`@browserStartup@` を消す）
- Modify: `nix/tests/home/desktop-integration.nix`（`noAutostart`）、`nix/tests/home/session-gui.nix`（desktop-integration の import とそのコメントを消す）

**Interfaces:**

- 実効選択があれば、`startup.browser.command = lib.mkDefault [ "sh" "-lc" config.dotfiles.browserProviders.${selected}.command ]` を足す。

- [x] **Step 1: テストを書く。** `noAutostart` は、`q` と同じ選択に `dotfiles.session.startup.browser.enable = false` を足した構成とする。評価時に `browser.selected == "qutebrowser"` かつ `dotfiles.programs.qutebrowser.enable`、ビルド時に起動行が 0 回（Review Focus 1）。
- [x] **Step 2:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.desktop-integration-home` — Expected: FAIL（Niri が選択から起動行を描く）
- [x] **Step 3: 実装する**
- [x] **Step 4:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.{desktop-integration-home,session-gui-home}` — Expected: PASS
- [x] **Step 5: Commit** `jj commit -m "refactor(desktop-integration): contribute the Browser autostart as a session item"`

### Task 5: Noctalia の寄与を移す

**Files:**

- Modify: `nix/modules/home/features/noctalia-shell.nix`（起動行と 10 個のキー）
- Modify: `nix/modules/home/programs/niri/default.nix`（`noctalia.*` のオプション、その assertion、let、置き換えを消す）、`nix/modules/home/programs/niri/config/config.kdl`（`@noctaliaStartup@`・`@noctaliaKeybinds@` を消す）
- Modify: `nix/tests/home/session-gui.nix`、`nix/tests/system/session-gui.nix`

**Interfaces:**

- Feature が有効で `programs.noctalia.enable` が true なら、`binds.noctalia-*`（仕様の 10 個）を足す。さらに `programs.noctalia.systemd.enable` が false なら、`startup.noctalia.command = [ "noctalia" ]` を足す。どのフィールドにも `lib.mkDefault` を付ける。

- [x] **Step 1: テストを書く**
  - session-gui
    - `directShell`（Feature なしで `programs.noctalia.enable = true`）の期待を、キーも起動行もないことに替える（Review Focus 5）。
    - `systemdShell` を、Feature と `programs.noctalia.systemd.enable = true` の構成にする（期待は、キーあり・起動行なしのまま）。
    - `disabledIntegration` を `shellItemOptOut` に替える。Feature と `dotfiles.session.binds.noctalia-clipboard.enable = false` の構成で、clipboard のキーだけがなく、ほかの 9 個と起動行はある。
    - `disabledStartup` を、Feature と `dotfiles.session.startup.noctalia.enable = false` の構成にする。
    - `shellWithoutTerminal`・`shellWithTerminal` も、Shell を Feature で有効にする。
    - `blockedIntegration` と、その評価ケースを消す（オプションごとなくなる）。
    - 桁揃えの `XF86MonBrightnessUp   allow-when-locked` を空白 1 つにする。旧い置き換えの `absent` を、新しい 3 つの `absent` に替える。
  - system（`nix/tests/system/session-gui.nix`）: `programs.niri.noctalia.enable == gui` を `(config.dotfiles.session.binds ? noctalia-launcher) == gui` に替える。
- [x] **Step 2:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.session-gui-home` — Expected: FAIL（`directShell` に、Niri がまだ Noctalia の行を描く）
- [x] **Step 3: 実装する**
- [x] **Step 4:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.{session-gui-home,session-gui-hosts}` — Expected: PASS。Run: `grep -n -E 'features|browserProviders|programs\.noctalia' nix/modules/home/programs/niri/default.nix` — Expected: 何も出ない
- [x] **Step 5: Commit** `jj commit -m "refactor(noctalia-shell): contribute session items and drop the Niri integration options"`

### Task 6: 同等性と全体の確認

- [x] **Step 1: 変更後を記録する。** Task 1 の `snapshot` を、Task 2 で決めた属性名で種類ごとに順に実行する（例: `snapshot after home sessionStartup sessionWindowRules sessionBinds`）。続けて `kdl after` を実行する。
- [x] **Step 2: 比べる**

```sh
for kind in home nixos darwin; do
  jq -n --slurpfile b "$S/before-$kind.json" --slurpfile a "$S/after-$kind.json" '
    $b[0] as $b | $a[0] as $a
    | if ($b | keys) != ($a | keys) then "keys differ"
      else [$b | keys[] as $k
        | select(if ($b[$k] | type) == "string" then $b[$k] != $a[$k]
            else ($b[$k] | del(.niri)) != ($a[$k] | del(.niri)) end)
        | $k]
      end'
done
for f in "$S"/before-*.kdl; do diff -u "$f" "${f/before-/after-}"; done
HOME=$(mktemp -d) nix shell --inputs-from path:. nixpkgs#niri -c \
  sh -c 'while read -r c; do niri validate -c "$c" || exit 1; done' <"$S/after-kdl.list"
```

Expected: どの種類も `[]`、diff は空、`niri validate` はすべて通る。

- [x] **Step 3:** Run: `nix flake check --no-update-lock-file path:.` — Expected: PASS
- [x] **Step 4: 文書を更新する。** 設計書の状態を実装済みにし、[Phase 3–4 計画](./2026-11-30-media-desktop-integration-phase3-4.md) の「セッションへの寄与」に完了と検証結果を書く。
- [x] **Step 5: Commit** `jj commit -m "docs: record the session contribution refactor"`

## 実装時の変更

- Task 2: `rendered` の幅は 0.5 ではなく 0.45 にした。config.kdl のコメントにも `default-column-width { proportion 0.5; }` があり、描いた行が 1 回だけあることを確かめられないため。
- Task 3: 置き換えの名前ごとの `absent` は、`@名前@` が残っていないかを調べる 1 つの検査にまとめた。Task 5 の「新しい 3 つの `absent`」もこれで足りる。全ケースで `niri validate` も走る。
- Task 5: Shell を Feature で有効にすると、`shellWithoutTerminal` は `shellFeature` と同じ構成になる。ケースは「Shell feature without Terminal」の 1 つにまとめた。
