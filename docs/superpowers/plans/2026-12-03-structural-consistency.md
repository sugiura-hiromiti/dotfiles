# 構造による一貫性の保証 実装計画

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 規則を AGENTS.md と基準の文書に記録し、全実構成の drvPath を比べる app を足す（0 段）。続けて profile を Host だけにする（1 段）。実行時文脈を読み取り専用の option にし、Feature の interface を全 target で宣言し、GUI が要るものを tty の構成で止め、単一の情報源を作り、os・systems・variants を消す。Host が上流を書かないようにし、評価で止める（2 段）。Feature が Program や他の Feature を `enable` せず、要求表に理由を足すようにし、`enable` の書き込みを評価で止める（3 段）。

**Architecture:** 組み立て（`nix/configurations/`）が、実行時文脈 `dotfiles.runtime.*` とリポジトリの場所 `dotfiles.paths.repository` を構成ごとに 1 回だけ書く。Feature の interface は `nix/modules/shared/features/` に置き、構成子 `mkFeature`（`nix/lib/`）で作る。interface は全 target で読み込み、実装は target ごとの directory に残す。GUI が要る Feature・Program は tty の構成で `active` が false になり、実装は `active` のときだけ効く。Host は `common.nix` に選択を、`<target>.nix` に target 固有の値を書く。2 段では、noctalia Program が上流の `programs.noctalia` を書き、resolver が Host file を包んで、`dotfiles` 以外への書き込みを評価で止める。3 段では、構成子が要求表 `requestedBy`・`platforms`・報告・実装の `mkIf` を持つ。読み込みの関数（`nix/lib/module-tree.nix`）が Feature の module を包んで、`enable` の書き込みを評価で止める。

**Tech Stack:** Nix module system、Home Manager、NixOS、nix-darwin、nix-eval-jobs、jq、nix-diff

**Spec:** `docs/superpowers/specs/2026-12-03-structural-consistency-design.md`（「移行」の 0〜3 段）。4 段から後は、前の段が終わってから詳しくする（「残りの段」）。

## Global Constraints

- 仕様が縛るのは、公開 option・規則・受入条件だけとする。この計画に書いた内部の名前（file 名、関数名、引数名）は案で、実装者が決めてよい。
- 実装中に仕様や計画の不備を見つけたら、その Task を止めて、不備・選択肢・推奨を報告する。判断が出たら、仕様と計画を先に直してから実装する。
- 各 Task の終わりに `jj commit` で区切り、止めて報告する。次の Task には進まない。`main` は動かさない。
- commit の前に、変えた file を `nix fmt --no-update-lock-file -- <file>...` で整え、`deadnix` と `statix` の check を build する。
- 確かめ方は「確かめ方」に従う。構造だけの変更では drvPath を前後で比べ、違いをすべて説明する。違いが Task に書いた見込みと合わなければ、止めて報告する。
- 評価と build は 1 つずつ順に走らせる。並べると、メモリ不足で強制終了される。全体の `nix flake check` はエージェントは走らせず、各段の終わりに利用者に頼む（Task 4・Task 12・Task 15・Task 23）。
- 手書きのテストは meta だけ足す（Task 1 の app、Task 14 の Host file の制限、Task 16 の構成子、Task 22 の Feature の書き込みの制限）。meta 以外の既存のテストは、評価が通るための追従（import、実行時文脈やリポジトリの場所の定義、`enable` から `active` への読み替え、実構成の Host の値を覆す定義に付ける `lib.mkForce`、要求される Program の代わりに置く interface だけの Program、`assertions` の宣言、既定値が変わる option の明示）だけ行い、ケースを足さない。ケースを消すのは、それを置き換える構造を足す Task で、Task に挙げたものだけとする。ただし、値を写しただけの assert が値の変更で落ちたら、期待値を直さずに消す（AGENTS.md）。
- シェルスクリプトに逃げない。新しいスクリプトは Task 1 の app と、そのテストが使う偽の nix-eval-jobs だけとし、どちらも `writeShellApplication` で作る。
- 消す option は宣言ごと消し、明示設定は `does not exist` に任せる。
- file を消すときは `rip` を使う。
- Linux CI の範囲（評価と非 VM の build）は変えない。新しい meta テストは `non-vm` に入る。

## 確かめ方

`$S` はリポジトリの外の作業用ディレクトリ（エージェントの scratchpad など）とする。Task 1 の後は、次の関数で比べる。

```sh
# 全実構成の drvPath を記録する。使い方: record <名前>
record() { nix run --no-update-lock-file path:.#drv-paths >"$S/$1.txt"; }
# 使い方: compare <前> <後>。違いがなければ何も出ない。
compare() { diff -u "$S/$1.txt" "$S/$2.txt"; }
# 1 つの構成の違いを説明する。使い方: explain <前> <後> <種類>/<名前>
explain() {
  nix shell --inputs-from path:. nixpkgs#nix-diff -c nix-diff \
    "$(awk -v n="$3" '$1 == n { print $2 }' "$S/$1.txt")" \
    "$(awk -v n="$3" '$1 == n { print $2 }' "$S/$2.txt")"
}
```

- 各 Task の「前」は、直前の Task の記録とする（最初は Task 4 の `base`。3 段の最初は、Task 16 で取り直す `t15`）。
- 違いを説明するときは、違う構成について `explain` を走らせ、違いが Task に書いた見込みのものだけであることを確かめる。同じ原因で違う構成は、種類（home・nixos・darwin）と system ごとに 1 つずつ見ればよい。
- 前の `.drv` が GC で消えていたら、そのリビジョンで app を走らせ直して作り直す: `nix run --no-update-lock-file "git+file://$PWD?rev=$(jj log --no-graph -r <リビジョン> -T commit_id)#drv-paths" >/dev/null`。
- 影響する check は `nix build --no-update-lock-file path:.#checks.x86_64-linux.<名前>` で 1 つずつ build する。
- 違反が評価で止まることを示すときは、違反を一時的に書いて評価し、止まったら元に戻す（`jj diff` で戻ったことを確かめる）。示したものはテストとして残さない。

## Review Focus

1. tty の構成でも Host の選択（`enable`）は true のまま、GUI が要る Feature・Program の `active` は false になる。何も生成されず、エラーにもならない（Task 6・Task 11）。
2. Host などが `dotfiles.runtime.theme` や `dotfiles.features.<名前>.active` を書くと、評価が止まる（Task 5・Task 6）。
3. `drv-paths` は、評価に失敗した構成・欠けた構成・一覧にない構成があると、その名前を示して失敗する（Task 1）。
4. `common.nix` に Home にしかない option を書くと、NixOS と nix-darwin の評価が `does not exist` で止まる（Task 11）。
5. drvPath が変わるのは list の並びだけで、Task 7（NixOS・nix-darwin の base と、nix-hazkey の module の位置。起こりうる）、Task 10（wl-clipboard-rs）、Task 11（xwayland-satellite）、Task 21（geonkick）に限る。ほかの Task では変わらない。
6. installer の契約は `dotfiles.paths.repository` を読み、installer の fixture が作る偽のリポジトリでも評価できる（Task 9）。
7. Host file が `dotfiles` 以外を書くと、file 名と鍵を示して評価が止まる。最上位の `mkIf`・`mkMerge` の中も、条件に関係なく止まる（Task 14）。
8. 上流の `programs.noctalia` を書くのは noctalia Program だけになる。Host のモニターごとの設定は、Program の `settings` を通る（Task 13）。
9. Host が要求のある Program・Feature を `false` にすると、定義の衝突ではなく、要求元と理由を並べた報告で評価が止まる（Task 18・Task 19）。
10. 要求は、要求元が `active` のときだけ入る。tty の構成には、GUI が要る Feature の要求が入らない（Task 16・Task 18）。
11. cli から外した Program も、ほかの Feature が要求していれば有効のまま残る（Task 20）。
12. Feature の module が `enable` を書くか、優先度を変えて `requestedBy` を書くと、file 名と path を示して評価が止まる。`mkIf` の中も、条件に関係なく止まる（Task 22）。

## 計画で決めたこと（要確認）

仕様が決めていない箇所を、次のように決めた。

1. 1.2 では、実装が `lib.mkIf cfg.active` を自分で書く。構成子が `mkIf` を入れるのは、module を包む 3・4 段で行う。
2. 1.2 の `mkProgram` は最小（`enable`・GUI が要るか・`active`）とし、libskk・krita・hazkey にだけ使う。全 Program に使い、要求表と `platforms` を足すのは 3 段とする。`mkFeature` も 1.2 では要求表と `platforms` を持たない。
3. interface を作る Feature は 11 個（aiTools・autoRotation・darwinApps・desktopIntegration・dtm・game・media・noctaliaShell・osk・sessionGui・terminal）。theme は 1.3 で base に移るので作らない。impermanence・preservation・storage は 4.3 で NixOS の base に移るので作らない。
4. `browser.provider` と `fileChooser.provider` は、Browser の選択肢を interface に移す 4.1 まで、Home だけで宣言する。1.5 では Linux の Host が `home.nix` に書く。（`fileChooser.provider` は 3 段で移すことにした。「計画で決めたこと」22）
5. dtm の `jack.enable` は interface に移し、既定値を `pkgs.stdenv.hostPlatform.isLinux` にする。Home が `osConfig` から受け継ぐ仕組みはなくなる。Host が `common.nix` に 1 回書けば、両方に入るため。dtm-home の受け継ぎの 4 ケースを消す。実構成では Home と NixOS の dtm がいつも同じなので、drvPath は変わらない。
6. 1.5 で、session-gui-hosts と desktop-integration-hosts は `enable` の代わりに `active` を確かめる。どちらも 6 段で消える。
7. AGENTS.md の drvPath の項目に app の名前を足し、仕様の「AGENTS.md への追記」も同じ文にする。
8. 読み込みの順は、群ごとに features → programs → base とする（群の中は名前順、shared の interface は features の前）。今の NixOS の順（features が base より前）を保ち、`environment.systemPackages`・`services.udev.extraRules`・fcitx5 の addons の並びを変えないため。Home は今 base が先だが、`nix/modules/home/base/` の 3 file（cli・paths・session）は list も lines も定義していないので、後ろに回しても drvPath は変わらない（`nix/home/base.nix` の `home.packages` は 1 つ浅い所にあり、この順に入らない）。NixOS と nix-darwin の base は、`nix/nixos/base.nix` などの中継がなくなって、深さが 3 から 2 になる。catppuccin などの外部の module との間で list の並びが変わりうるので、Task 7 で違いを説明する。
9. nix-hazkey の module は、今は x86_64 だけで読み込んでいる。hazkey Program を directory に移すと、Program がすべての NixOS 構成で読み込まれ、`services.hazkey` を書く（`mkIf` の中でも、宣言のない option への定義は評価で止まる）。そこで nix-hazkey の module を、catppuccin などの外部の module と並べて、全 NixOS 構成の `modulesFor` に入れる（仕様の「外部の module は包まない」に合わせる）。aarch64 では option を宣言するだけで何も作らないので、drvPath は変わらない見込み。x86_64 では上流の module の深さが 1 から 0 になるので、`environment.systemPackages` と fcitx5 の addons の並びが変わりうる（Task 7 で説明する）。
10. 実装の file は、自分の interface を import する。手で組み立てるテストが、実装を import するだけで interface も得るため。directory からの読み込みと二重になっても、module system は path が同じ module を 1 回だけ読む。
11. homeDirectory の既定値（Linux は `/home/<name>`、Darwin は `/Users/<name>`）は、`nix/lib/hosts.nix` の account の正規化で補う。`dotfiles.paths.repository` は全 target で宣言し、組み立てが `<account の homeDirectory>/dotfiles` を書く（Home はその account、NixOS と nix-darwin は primary account）。installer の契約（`nixos-bootstrap.nix`）は宣言を自分で import してこの option を読み、installer の fixture とテストは値を自分で定義する。
12. session-gui-nixos の `oldFeature` と、その対照の `standalone`、両方が使う `dotfilesSystem` を 1.2 で消す。`oldFeature` は NixOS が desktopIntegration を宣言しないことを確かめるケースで、interface を全 target で宣言すると、性質そのものが逆になる。`standalone` は、Niri を切ると NixOS の module が FileChooser の portal を足さないことも確かめている。NixOS の module の木には FileChooser の実装がない（`rg termfilechooser nix/modules/nixos` は何も出さない）ので、これは構造で成り立つ。
13. 仕様の「単一の情報源」の表にないリポジトリの場所が、もう 1 か所ある。`nix/modules/nixos/features/impermanence/preservation.nix:34` が、preservation の対象に `"dotfiles"`（home からの相対 path）を書いている。1.3 では扱わず、preservation の寄与表を作る 4.3 で `dotfiles.paths.repository` から作る。
14. 1.5 で Host に移す値は、`lib.mkDefault` を付けずに書く。Host は選択の最上位で、その値を上書きする module がないため。今の実構成では同じ option を書く module がほかにないので、値は変わらない。ほかの module が違う値を通常の優先度で書いていれば、評価が衝突で止まるので気づける。テストが実構成を `extendModules` で変えて Host の値を覆すときは、`lib.mkForce` を付ける（Task 11 の desktop-integration-hosts の `nullProvider`。`nullOr` の型は、同じ優先度に null と null 以外の定義があると止まる）。
15. noctalia Program は `mkProgram`（`gui = true`）で作り、「計画で決めたこと」2 の 3 つに加える。GUI が要り、今 gui の構成だけで有効だから（仕様の「GUI を必要とするもの」）。Program は `settings`（上流の `settings` の attrset の型）と `package`（noctaliaShell Feature から移す）を宣言し、上流の `programs.noctalia` を書く唯一の module になる。settings の中身は 2 段では Feature に残し、Feature が Program の `settings` に通常の優先度で書く。バーの項目が osk と ddc で変わり（Program は Feature を読めない）、項目を足す仕組みは 4.1 の寄与表で作るため。Feature が上流の `config.programs.noctalia` を読む所（avatar の path、`enable`、`systemd.enable`）は 4.3 まで残る。Feature が書いた値の 1 つを Host が変えると定義が衝突するのは、5 段で設定の上書きの方法を決めるまで変わらない。
16. Host file の包み方: 最上位の鍵が `dotfiles` 以外なら、file 名と鍵を示して throw する。最上位の `mkIf`・`mkMerge`・`mkOverride`・`mkOrder` は、条件を評価せずに中を見る。`imports`・`config`・`options` も `dotfiles` 以外の鍵として止め、Host file は省略形だけで書く。関数の Host file は `lib.setFunctionArgs` で引数を保つ。定義の場所（`_file`）は Host file のままにし、`imports` を挟まない（import の深さが変わると list の並びが変わる。「実装時の変更」の Task 10）。
17. Host file の制限のテストは、仕様の「テストの置き場所・登録・名前」に合わせて `nix/tests/meta/host-files.nix`（check の名前は `meta-host-files`）に置く。directory から check を作るのは 6 段なので、それまでは `nix/checks.nix` の `nonVm` に手で足す。3 段の `meta-constructors` と `meta-feature-modules` も同じにする。
18. 構成子の形（Task 16）。
    - `mkProgram` は module の本体を返し、Program の file はそれをそのまま結果にする。引数は `config`・`name`・`description`・`gui`・`platforms`・`options`（`dotfiles.programs.<名前>` からの相対）・`imports`・`implementation`（`active` のときだけ効く定義）・`always`（いつも効く定義。Provider の登録など）とする。今のように `imports` に入れる形のまま実装も持たせると、import の深さが変わり、list の並びが変わる（「実装時の変更」の Task 10）。
    - `mkFeature` は今と同じく interface の module を返す。`platforms` と `requests`（option の値から、ほかの Feature への要求を作る関数）を足す。
    - Feature の実装は `implementFeature`、Program の下位の file は `implementProgram` で作る。どちらも `imports`・`options`・`always`・`implementation` を取り、構成子が `active` の `mkIf` を入れる。
    - どれも `nix/lib/constructors.nix` を path で import して使う。specialArg にすると、手で組み立てるテストがすべて渡すことになるため。
19. `platforms` は、今 platform の assertion か条件がある所にだけ書く。desktopIntegration・sessionGui・noctaliaShell・krita・geonkick が Linux、darwinApps が Darwin。`media.nix:128`（`mimeApps`）は置き換えずに消す。media は Darwin でも使う Feature で、Darwin で `mimeApps.enable` を true にすると、Home Manager 自身の assertion（`xdg.mimeApps`）が止めるため。GUI が要るかの宣言も増やさない。niri と wvkbd を要求するのは GUI の Feature だけで、tty では要求が入らない。kitty や mpv は今も tty の構成で有効なので、そのままにする。
20. 報告の文は、`dotfiles.programs.mpv.enable is false, but requested by: media (<理由>)` と、`dotfiles.programs.krita is Linux-only, but it is enabled on aarch64-darwin.` の形にする。その要求だけをやめる option があれば、理由にその名前を書く（例: `dotfiles.features.media.mpv.enable plays media with mpv`）。報告だけを読んで直せるようにするため。今の assertion の文も同じ option を示しているので、それを確かめるテストもそのまま通る。
21. 上流の `enable` から決めていた 2 つの既定値を定数にする（Task 18）。`desktopIntegration.orgProtocol.enable` は true、`media.firefoxIntegration.enable` は false とする。どちらも Program を要求するようになるので、既定値が上流の `programs.emacs.enable`・`programs.firefox.enable` を読むと循環し、無限再帰になる。実構成では、desktopIntegration が効く構成にいつも emacs があり、firefox を使う構成はないので、値は変わらない。
22. `fileChooser.provider` は、4.1 を待たずに 3 段で interface に移す（「計画で決めたこと」4 を変える）。desktopIntegration から sessionGui・terminal への要求は interface に書き（仕様の「Feature の要求」）、この option の値で決まるため。選択肢の `termfilechooser` も interface が列挙する。Linux の 2 つの Host は、`home.nix` ではなく `common.nix` に書く。`browser.provider` は 4.1 まで Home に残す。
23. nix-index-database も `mkProgram` で作る。自分で有効になるのをやめるのは 5 段なので、それまでは `always` に `enable = lib.mkDefault true` を書く。
24. cli Feature の interface は `enable` だけとし、`programs.<名前>` は Home の実装が宣言する。要求する Program が Home にしかないため。要求の理由は `set dotfiles.features.cli.programs.<名前> = false to drop it from cli` とする。`base/cli.nix` の 2 つの NOTE は、一覧と一緒に移す。
25. Feature の書き込みの制限（Task 22）は `nix/lib/feature-module.nix` に置き、読み込みの関数が `features` の層の file を包む。
    - 止めるのは、`dotfiles.programs.<名前>.enable` と `dotfiles.features.<名前>.enable` の定義、優先度を変えた `requestedBy` の定義（要求の 1 つ、表の全体、それより上の段のどこを変えても）。Feature の下位の option（`dotfiles.features.media.mpv.enable` など）は止めない。
    - 包んだ module の `imports` も包む。path の module は、`key` と `_file` を path の文字列にする。同じ path を包まずに import する module があっても、1 回だけ読まれる。
    - Feature が自分の `active` の下で自分の `enable` を書いたときは、報告の前に無限再帰で止まる。
    - `features/impermanence`・`features/storage` は読み込みの関数を通らないので、包まない。4.3 で base に移る。
26. NixOS の prismlauncher は `preserveData` だけを持ち、`enable` がない。4.2 で preservation の寄与表に移すまで、今の形のままにする。

## 0 段

### Task 1: drvPath の一覧を出す app

**Files:**

- Create: `nix/lib/configuration-outputs.nix`（構成の種類から、build する derivation への対応。`home` → `activationPackage`、`nixos` → `config.system.build.toplevel`、`darwin` → `system`）
- Modify: `nix/checks.nix`（`build-*` がこの対応を使う。app のテストを足す）
- Create: `nix/apps/drv-paths/default.nix`、`nix/apps/drv-paths/configurations.nix`（nix-eval-jobs に渡す式）
- Create: `nix/apps/drv-paths/tests/default.nix`、`nix/apps/drv-paths/tests/fake-nix-eval-jobs.sh`
- Modify: `nix/flake/apps.nix`（`drv-paths` を足す）

**Interfaces:**

- `nix run --no-update-lock-file path:.#drv-paths` は、app を build したソースを評価し、`<種類>/<名前> <drvPath>` を名前順に 1 行ずつ出す（今は 28 行。home 12、nixos 12、darwin 4）。
- 名前の一覧は、build 時に flake の `homeConfigurations`・`nixosConfigurations`・`darwinConfigurations` の属性名から作る。構成は評価しない。
- 出力の名前が一覧と一致し、どの行にもエラーがないときだけ exit 0 で終わる。それ以外は、構成の名前と理由（評価のエラー、欠けている、一覧にない）を stderr に出して失敗する。
- 評価は `nix-eval-jobs --impure --force-recurse --workers 1 --max-memory-size 4096 --expr 'import <ソース>/nix/apps/drv-paths/configurations.nix { source = "<ソース>"; }'` で行う。`configurations.nix` は `{ home.<名前> = <derivation>; nixos.<名前> = …; darwin.<名前> = …; }` を返し、`nix/lib/configuration-outputs.nix` を使う。
- `nix/apps/drv-paths/default.nix` の引数: `lib`・`pkgs`・`source`・`configurationNames`（`{ home = [ … ]; nixos = [ … ]; darwin = [ … ]; }`）・`nixEvalJobs ? lib.getExe pkgs.nix-eval-jobs`。

- [x] **Step 1: テストを書く**（`nix/apps/drv-paths/tests/default.nix`。check の名前は `drv-paths-listing`）。偽の nix-eval-jobs は、受けた引数を記録し、環境変数で選んだ場合の JSON 行を出す。名前の一覧は `{ home = [ "h" ]; nixos = [ "n" ]; darwin = [ "d" ]; }`、`source` は偽の文字列とする。

| 場合       | 偽の出力                       | 期待                                                                                                                                         |
| ---------- | ------------------------------ | -------------------------------------------------------------------------------------------------------------------------------------------- |
| complete   | 3 つとも drvPath（順不同）     | exit 0。stdout は名前順の 3 行。引数に `--impure`・`--force-recurse`・`--workers 1`・`--max-memory-size` があり、`--expr` に `source` がある |
| error      | `nixos/n` が `error` を持つ    | 失敗。stderr に `nixos/n` とエラー文                                                                                                         |
| missing    | `darwin/d` の行がない          | 失敗。stderr に `darwin/d`                                                                                                                   |
| unexpected | 一覧にない `home/x` の行がある | 失敗。stderr に `home/x`                                                                                                                     |
| crashed    | 偽が exit 1 で終わる           | 失敗                                                                                                                                         |

- [x] **Step 2:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.drv-paths-listing` — Expected: FAIL（app がない）
- [x] **Step 3: 実装する。** app は `writeShellApplication` で作り、jq と coreutils を `runtimeInputs` に書く。
- [x] **Step 4:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.drv-paths-listing` — Expected: PASS
- [x] **Step 5: 実際に走らせ、時間とメモリを測る**

```sh
nix shell --inputs-from path:. nixpkgs#time -c time -v \
  nix run --no-update-lock-file path:.#drv-paths >"$S/first.txt" 2>"$S/first.time"
wc -l <"$S/first.txt"
grep -E 'Elapsed|Maximum resident' "$S/first.time"
```

Expected: exit 0、28 行。経過時間と最大 RSS を「記録」に書く。最大 RSS が 8 GiB を超えたら、`--max-memory-size` を下げて測り直す。

- [x] **Step 6: check と突き合わせる。** app の drvPath が、同じ構成の `build-*` の drvPath と一致することを、Home と NixOS の 1 つずつで確かめる。

```sh
for check in build-home-x86_64-linux-a--account-a--theme-dark--session-gui \
  build-nixos-x86_64-linux-a--deployment-native--theme-dark--session-gui; do
  nix eval --no-update-lock-file --raw "path:.#checks.x86_64-linux.$check.drvPath"
  echo
done
grep -E '^(home/x86_64-linux-a--account-a|nixos/x86_64-linux-a--deployment-native)--theme-dark--session-gui ' "$S/first.txt"
```

Expected: 同じ drvPath が 2 組ある。

- [x] **Step 7: Commit** `jj commit -m "feat(apps): list the drvPath of every configuration"`

### Task 2: AGENTS.md に規則を足す

**Files:**

- Modify: `AGENTS.md`
- Modify: `docs/superpowers/specs/2026-12-03-structural-consistency-design.md`（「AGENTS.md への追記」）

- [x] **Step 1:** 仕様の「AGENTS.md への追記」の項目を、AGENTS.md の末尾に足す。drvPath の項目は次の文にし、仕様の側も同じ文にする。

```markdown
- Verify a structure-only change by comparing the drvPath of every
  configuration before and after it, and explain every difference.
  `nix run --no-update-lock-file path:.#drv-paths` lists them.
```

- [x] **Step 2:** Run: `nix fmt --no-update-lock-file -- AGENTS.md docs/superpowers/specs/2026-12-03-structural-consistency-design.md`、`jj diff --stat` — Expected: この 2 file だけが変わる
- [x] **Step 3: Commit** `jj commit -m "docs: add the structural consistency rules to AGENTS.md"`

### Task 3: 基準の文書に置き換えを書く

**Files:**

- Modify: `docs/superpowers/specs/2026-11-10-feature-capability-provider-contract-design.md`（3 か所）
- Modify: `docs/superpowers/specs/2026-11-21-media-desktop-integration-design.md`（5 か所）

- [x] **Step 1:** 仕様の「既存の文書の改訂」の表にある 8 か所それぞれの直後に、次の形の注を足す。置き換える内容には、表の右の列を書く。本文は変えない。Phase 3–4 計画は 7 段で書き換えるので、ここでは触らない。

```markdown
> [構造による一貫性の保証](./2026-12-03-structural-consistency-design.md) が置き換える: <置き換える内容>
```

- [x] **Step 2:** Run: `rg -c '構造による一貫性の保証\]' docs/superpowers/specs/2026-11-10-*.md docs/superpowers/specs/2026-11-21-*.md` — Expected: 3 と 5。2 つの文書を `nix fmt` で整える
- [x] **Step 3: Commit** `jj commit -m "docs: mark the passages the structural consistency design replaces"`

### Task 4: 基準を記録する（0 段の締め）

- [x] **Step 1:** `record base` を走らせ、`compare first base` で比べる — Expected: 違いがない（構成はリポジトリのリビジョンを含まないので、文書だけの変更は drvPath を変えない）。`jj log --no-graph -r @- -T commit_id >"$S/base.rev"` で、基準のリビジョンを残す。
- [x] **Step 2: 止めて、利用者に全体の check を頼む。** `time nix flake check --no-update-lock-file path:.` の結果と経過時間を報告してもらう。
- [x] **Step 3:** 結果と経過時間を「記録」に書く。Commit `jj commit -m "docs: record the flake check time before the structural consistency migration"`

## 1 段

### Task 5: 実行時文脈（1.1）

**Files:**

- Create: `nix/modules/shared/runtime.nix`
- Modify: `nix/home/default.nix`、`nix/nixos/configuration.nix`、`nix/nix-darwin/default.nix`（上を import する）
- Modify: `nix/configurations/common.nix`（specialArg から `theme`・`session`・`hasGui` を消し、値を書く module を足す）、`nix/configurations/{home,nixos,darwin}.nix`（その module を `modulesFor` に足す）
- Modify: `nix/runtime-contexts.nix`、`nix/lib/runtime.nix`（`hasGui` を消す。`profiles` は Task 11 まで残す）
- Modify: `nix/modules/home/programs/kitty/default.nix`、`nix/modules/home/features/noctalia-shell.nix`（`theme` を `config.dotfiles.runtime.theme` から読む）
- Modify: `nix/profiles/hosts/x86_64-linux-a/{home,nixos}.nix`、`nix/profiles/variants/noctalia-shell/home.nix`（`hasGui` を `config.dotfiles.runtime.session == "gui"` に替える。Host の分岐は Task 11 で消す）
- Modify: `nix/tests/home/session-gui.nix`、`nix/tests/home/desktop-integration-fixture.nix`（specialArg の `theme` をやめ、`nix/modules/shared/runtime.nix` を import して `dotfiles.runtime = { theme = "dark"; session = "gui"; }` を定義する）

**Interfaces:**

- `dotfiles.runtime.theme : enum [ "light" "dark" ]`、`dotfiles.runtime.session : enum [ "gui" "tty" ]`。選択肢は `nix/runtime-contexts.nix` の名前から作る。全 target で宣言し、読み取り専用で既定値はない。組み立てが構成ごとに 1 回だけ書く。NixOS に組み込まれた Home には、その構成の値が入る。
- specialArg に `theme`・`session`・`hasGui` がない。

- [x] **Step 1: 実装する**
- [x] **Step 2:** Run: `rg -n '\bhasGui\b|^\s+(theme|session)( \? [^,]+)?,\s*$' nix -g '*.nix'` — Expected: 何も出ない（今は実行時文脈・組み立て・Host・variant の `hasGui` と、kitty・noctalia-shell の引数 `theme` が出る）
- [x] **Step 3:** `record t5`、`compare base t5` — Expected: 違いがない
- [x] **Step 4: 違反を 1 回示す。** `nix/profiles/hosts/x86_64-linux-a/home.nix` に `dotfiles.runtime.theme = "light";` を一時的に足し、`nix eval --no-update-lock-file --raw 'path:.#homeConfigurations."x86_64-linux-a--account-a--theme-dark--session-gui".config.dotfiles.runtime.theme'` を走らせる — Expected: `is read-only, but it's set multiple times` で止まる。元に戻す
- [x] **Step 5:** check を 1 つずつ build する: `session-gui-home`、`desktop-integration-home`、`desktop-integration-wrapper`、`desktop-integration-mime`、`terminal-home`、`media-home`、`deployment-model`、`session-gui-hosts`、`desktop-integration-hosts` — Expected: PASS
- [x] **Step 6: Commit** `jj commit -m "refactor(runtime): read the theme and session from dotfiles.runtime"`

### Task 6: 構成子と Feature の interface（1.2 の前半）

**Files:**

- Create: `nix/lib/constructors.nix`（`mkFeature`・`mkProgram`）
- Create: `nix/lib/module-tree.nix`（directory から import の一覧を作る関数。「計画で決めたこと」8 の順）
- Modify: `nix/modules/home/default.nix`（上の関数で読み込む）、`nix/modules/nixos/default.nix`、`nix/nix-darwin/default.nix`（`nix/modules/shared/features/` を上の関数で読み込む。自分の directory の列挙は Task 7 で替える）
- Create: `nix/modules/shared/features/{ai-tools,auto-rotation,darwin-apps,desktop-integration,dtm,game,media,noctalia-shell,osk,session-gui,terminal}.nix`
- Modify: 実装の Home の `features/{ai-tools,darwin-apps,desktop-integration,dtm,game,media,noctalia-shell,osk,session-gui,terminal}.nix` と、`features/ai-tools/`・`features/desktop-integration/` の中の file。NixOS の `features/{auto-rotation,dtm,game,osk,session-gui}.nix`
- Modify: `nix/modules/home/programs/{libskk,krita}/default.nix`、`nix/modules/nixos/programs/hazkey.nix`（`mkProgram` で宣言する）
- Modify: `nix/tests/home/dtm.nix`、`nix/tests/nixos/session-gui.nix`、`nix/tests/nixos/recovery-boot.nix`、`nix/tests/nixos/auto-rotation.nix`

**Interfaces:**

- `nix/lib/constructors.nix` は `{ lib }:` を取り、`mkFeature` と `mkProgram` を返す。module への渡し方は実装者が決める。
- `mkFeature { name; description; gui ? false; options ? { }; }` は、`dotfiles.features.<name>` に `enable`（`lib.mkEnableOption description`）・`active`・`options` を宣言する module を作る。`active` は読み取り専用で、構成子が `enable && (!gui || config.dotfiles.runtime.session == "gui")` を書く。この module は `nix/modules/shared/runtime.nix` を import する。
- `mkProgram { name; description; gui ? false; }` は、`dotfiles.programs.<name>` に `enable` と `active` を宣言する。Program のほかの option は、Program の module が今のまま宣言する。
- interface:

| Feature            | GUI が要る | interface に移す option                                    |
| ------------------ | ---------- | ---------------------------------------------------------- |
| aiTools            |            | —                                                          |
| autoRotation       | 要る       | —                                                          |
| darwinApps         |            | —                                                          |
| desktopIntegration | 要る       | —                                                          |
| dtm                |            | `jack.enable`（既定値 `pkgs.stdenv.hostPlatform.isLinux`） |
| game               |            | `prismlauncher.enable`                                     |
| media              |            | —                                                          |
| noctaliaShell      | 要る       | —                                                          |
| osk                | 要る       | —                                                          |
| sessionGui         | 要る       | `session`                                                  |
| terminal           |            | —                                                          |

- 実装は、`enable` と interface に移した option を宣言しない。自分の interface を import し、`cfg.enable` で書いた条件（`lib.mkIf (cfg.enable && cfg.orgProtocol.enable)`、`desktop-integration/browser.nix:53` の `selected` なども）を `cfg.active` にする。
- libskk・krita（Home）と hazkey（NixOS）は、`mkProgram`（GUI が要る）で宣言し、`active` で効く。libskk の `enable` の既定値は false のまま。
- 他の module が GUI の Feature を読む箇所は、`active` を読む: `noctalia-shell.nix:136`（`osk.enable`）、`desktop-integration/portal.nix:10` の `session`（`sessionGui.enable`）。GUI でない Feature を読む箇所（`termfilechooser.nix:11` の terminal）は、`enable` と `active` が同じなので変えない。media の krita の assertion は `enable` のままでよい。要求が入ったかを見ているため。

- [x] **Step 1: 実装する**
- [x] **Step 2: テストを追従させる**
  - dtm-home: `osConfig` から受け継ぐ 4 ケース（`embedded Home Manager inherits` で始まる 3 つと `explicit Home Manager JACK selection overrides the NixOS default`）と、`osConfig` の受け渡しを消す（「計画で決めたこと」5）。
  - session-gui-nixos: `dotfilesSystem`・`standalone`・`oldFeature` と、それを使う assert を消す（「計画で決めたこと」12）。
  - session-gui-nixos・recovery-boot・auto-rotation: `dotfiles.runtime = { theme = "dark"; session = "gui"; }` を定義する。GUI の Feature の `active` が読むため。
- [x] **Step 3:** `record t6`、`compare t5 t6` — Expected: 違いがない
- [x] **Step 4: 違反と tty の振る舞いを 1 回示す**
  - `nix/profiles/hosts/x86_64-linux-a/home.nix` に `dotfiles.features.osk.active = true;` を一時的に足し、gui の Home の `config.dotfiles.features.osk.active` を評価する — Expected: `is read-only, but it's set multiple times` で止まる。元に戻す。
  - 同じ file の `osk.enable` を一時的に `lib.mkForce true` にし、`nix eval --no-update-lock-file --json 'path:.#homeConfigurations."x86_64-linux-a--account-a--theme-dark--session-tty".config.dotfiles.features.osk' --apply 'f: { inherit (f) enable active; }'` を走らせる — Expected: `{"active":false,"enable":true}`。元に戻す。
- [x] **Step 5:** check を 1 つずつ build する: `dtm-home`、`dtm-nixos`、`game-home`、`game-nixos`、`media-home`、`terminal-home`、`session-gui-home`、`session-gui-nixos`、`desktop-integration-home`、`desktop-integration-wrapper`、`desktop-integration-mime`、`auto-rotation`、`recovery-boot`、`deployment-model`、`session-gui-hosts`、`desktop-integration-hosts` — Expected: PASS
- [x] **Step 6: Commit** `jj commit -m "refactor(features): declare Feature interfaces on every target with mkFeature"`

### Task 7: NixOS と nix-darwin を directory から読み込む（1.2 の後半）

**Files:**

- Modify: `nix/modules/nixos/default.nix`（列挙をやめ、Task 6 の関数で読み込む）
- Create: `nix/modules/darwin/default.nix`
- Modify: `nix/nixos/configuration.nix`、`nix/nix-darwin/default.nix`（`../modules/<target>` だけを import する）
- Delete: `nix/nixos/base.nix`、`nix/nix-darwin/base.nix`、`nix/modules/nixos/base/default.nix`、`nix/modules/darwin/base/default.nix`
- Move: `nix/modules/nixos/programs/hazkey.nix` → `nix/modules/nixos/programs/hazkey/default.nix`（`{ nix-hazkey }:` を取らない普通の module にする）
- Modify: `nix/configurations/nixos.nix`（x86_64 だけの hazkey の import をやめ、`nix-hazkey.nixosModules.hazkey` を外部の module の並びに入れる。全 NixOS 構成に入る）

**Interfaces:**

- NixOS と nix-darwin も、Home と同じ関数で `features/*.nix`・`programs/<名前>/default.nix`・`base/*.nix` を読み込む。
- 読み込むのは `features/` 直下の `.nix` file だけで、directory の `features/impermanence`・`features/storage` は読み込まない。この 2 つは installer の契約（`nixos-bootstrap.nix`）が import する。`features/impermanence` は今 `nix/modules/nixos/default.nix` も列挙しているが、installer の契約が `modulesFor` の先頭にあって先に読まれるので、列挙をやめても順は変わらない。
- hazkey は `programs/hazkey/default.nix` の普通の Program になる（「計画で決めたこと」9）。

- [x] **Step 1: 実装する**
- [x] **Step 2:** Run: `rg -n '\./(features|programs|base)/|modules/(nixos|darwin)/base' nix/modules/nixos/default.nix nix/modules/darwin/default.nix nix/nixos nix/nix-darwin` — Expected: 何も出ない（file を手で列挙する箇所がない）
- [x] **Step 3:** `record t7`、`compare t6 t7` — Expected: Home は違いがない。NixOS と nix-darwin は、違いがないか、list の並びだけが違う（「計画で決めたこと」8・9）。違う構成は `explain` で見て、どの option のどの定義の順が入れ替わったかを報告に書く。並び以外の違いが出たら止めて報告する
- [x] **Step 4:** check を 1 つずつ build する: `session-gui-nixos`、`recovery-boot`、`game-nixos`、`dtm-nixos`、`auto-rotation`、`deployment-model`、`session-gui-hosts` — Expected: PASS
- [x] **Step 5: Commit** `jj commit -m "refactor(modules): load NixOS and nix-darwin modules from directories"`

### Task 8: Theme を base に移す（1.3 の前半）

**Files:**

- Create: `nix/modules/shared/base/theme.nix`（`dotfiles.theme.flavor`。Task 6 の関数が全 target で `shared/base/` を読み込むようにする）
- Create: `nix/modules/home/base/theme.nix`（今の Theme Feature の中身と、`nix/home/base.nix` の catppuccin）
- Delete: `nix/modules/home/features/theme.nix`、`nix/profiles/variants/theme-{dark,light}/{home,nixos}.nix`（`common.nix` は Task 11 まで残る）
- Modify: `nix/home/base.nix`（catppuccin を消す）、`nix/modules/nixos/base/theme.nix`（`catppuccin.flavor` を書く）
- Modify: `nix/modules/home/programs/{kitty,glide,qutebrowser}/default.nix`（`dotfiles.theme.flavor` を読む）
- Modify: `nix/tests/home/desktop-integration-fixture.nix`（shared の theme を import する。kitty が flavor を読むため）

**Interfaces:**

- `dotfiles.theme.flavor : enum [ "latte" "frappe" ]`。全 target で宣言し、読み取り専用。shared の theme が `dotfiles.runtime.theme` から値を書く（既定値にはしない。`active` と同じく、ほかの module が書くと評価で止まる）。light → latte、dark → frappe の対応はここだけに置く。
- Home と NixOS の base が `catppuccin.flavor` に書く。`catppuccin.enable`・`catppuccin.autoEnable`・`catppuccin.flavor` を書くのは base の theme だけになる（Home は `enable = true`、`autoEnable` は今の実効値 `pkgs.stdenv.hostPlatform.isLinux`）。catppuccin の定義の衝突がなくなる。kitty の `catppuccin.kitty.enable = false` は今のまま。
- Theme の option は `dotfiles.features.theme.*` から `dotfiles.theme.*`（`accent`・`cursorAccent`・`autoEnable`・`gtkIconAccent`・`yaziAccent`）に移る。`enable` はなくなり、すべての Home 構成で効く。
- 色が要る Program は `dotfiles.theme.flavor` を読む（仕様の「単一の情報源」）。glide（`:80`）と qutebrowser（`:4`）は今、上流の `catppuccin.flavor` を読んでいる。読む値は同じなので drvPath は変わらない。
- kitty は、flavor が latte なら Catppuccin-Latte、それ以外は Catppuccin-Mocha を使う。今の対応のままで、flavor に従わせるのは別の変更とする。

- [x] **Step 1: 実装する**
- [x] **Step 2:** Run: `rg -n 'flavor|features\.theme' nix -g '*.nix'` — Expected: shared の theme の宣言と対応、Home と NixOS の base が catppuccin に flavor を書く行、kitty・glide・qutebrowser が `dotfiles.theme.flavor` を読む行だけ
- [x] **Step 3:** `record t8`、`compare t7 t8` — Expected: 違いがない
- [x] **Step 4:** check を 1 つずつ build する: `terminal-home`、`media-home`、`desktop-integration-home`、`desktop-integration-wrapper`、`desktop-integration-mime`、`session-gui-hosts`、`desktop-integration-hosts` — Expected: PASS
- [x] **Step 5: Commit** `jj commit -m "refactor(theme): move Theme to base and derive the flavor once"`

### Task 9: home ディレクトリとリポジトリの場所（1.3 の後半）

**Files:**

- Modify: `nix/lib/hosts.nix`（account の `homeDirectory` の既定値を補う）
- Modify: `nix/configurations/{nixos,darwin}.nix`（`account.homeDirectory or null` をやめる）、`nix/modules/darwin/base/users.nix`（`/Users/<name>` の計算を消す）
- Modify: `nix/home/base.nix`（`home.homeDirectory` を account から書く）、`nix/profiles/os/{linux,darwin}/home.nix`（`home.homeDirectory` を消す）
- Create: `nix/modules/shared/base/paths.nix`（`dotfiles.paths.repository`）
- Modify: `nix/configurations/common.nix`（組み立ての module が repository を書く）
- Modify: 読み手の `nix/modules/home/programs/glide/default.nix:99`、`nix/modules/home/features/ai-tools/codex.nix:79`、`nix/profiles/variants/ai-tools/nixos.nix`（home の計算も消す）、`nix/configurations/nixos-bootstrap.nix:16`（shared の `paths.nix` を import する）
- Modify: `nix/tests/nixos/bootstrap.nix`、`nix/tests/installer/target.nix`（`dotfiles.paths.repository` を定義する。今の期待値 `/srv/admin/dotfiles`・`/srv/operator/dotfiles` と同じ値）
- Modify: `nix/tests/installer/fixture.nix`（偽のリポジトリに `nix/modules/shared/base/paths.nix` も複製する。installer の契約がそれを import するため）

**Interfaces:**

- account の `homeDirectory` は null にならない。既定値は Linux が `/home/<name>`、Darwin が `/Users/<name>` で、`nix/lib/hosts.nix` だけが補う。Home の base が `home.homeDirectory` に今と同じ優先度（`lib.mkDefault`。NixOS の home-manager も同じ値を書くため）で書き、NixOS と nix-darwin の base はその値をそのまま使う。
- `dotfiles.paths.repository : str`。全 target で宣言し、組み立てが `"<account の homeDirectory>/dotfiles"` を書く（「計画で決めたこと」11）。`~/dotfiles` を直書きしていた 4 か所は、この option を読む。

- [x] **Step 1: 実装する**
- [x] **Step 2:** Run: `rg -n '"/home/\$\{|"/Users/\$\{' nix -g '*.nix' -g '!nix/tests/**'` — Expected: `nix/lib/hosts.nix` だけ。Run: `rg -n '/dotfiles(/|")' nix -g '*.nix' -g '!nix/tests/**'` — Expected: 組み立ての 1 か所と、リポジトリでない `/etc/dotfiles/`・`/persist/etc/dotfiles/` の 3 行（`nixos-bootstrap.nix:15`、`apps/update/script.nix:8`、`apps/build-installer/tests/default.nix:44`）だけ
- [x] **Step 3:** `record t9`、`compare t8 t9` — Expected: 違いがない
- [x] **Step 4:** check を 1 つずつ build する: `bootstrap`、`installer-fixture`、`deployment-model`、`session-gui-hosts`、`installer-iso` — Expected: PASS。`installer-iso` は偽のリポジトリを使う ISO のテストで、重いのは評価（中身は評価時の assert と小さな `runCommandLocal`）なので、最後に 1 つだけで走らせる。メモリ不足で止まったら、そのことを報告し、Task 12 の全体の check に任せる
- [x] **Step 5: Commit** `jj commit -m "refactor(paths): derive home directories and the repository path from one source"`

### Task 10: os と systems の撤去（1.4）

**Files:**

- Create: `nix/modules/darwin/features/darwin-apps.nix`（darwinApps の Darwin の実装）
- Create: `nix/profiles/hosts/aarch64-darwin-a/common.nix`、`nix/profiles/hosts/aarch64-darwin-hiromichisugiura/common.nix`
- Modify: `nix/home/base.nix`（Linux のとき、`home.packages` の末尾に wl-clipboard-rs を足す）
- Modify: `nix/lib/resolve-profiles.nix`、`nix/configurations/common.nix`（os と systems の分岐と引数を消す）
- Modify: `nix/modules/home/programs/krita/default.nix`（assertion の文が指す path を、darwinApps の Darwin の実装にする）
- Delete: `nix/profiles/os/`、`nix/profiles/systems/`

**Interfaces:**

- darwinApps の Darwin の実装は、`active` のとき `dotfiles.darwin.homebrew` に今の値（`enable = lib.mkDefault true`、casks、taps）を書く。
- Darwin の Host は、`common.nix` で `dotfiles.features.darwinApps.enable = true;` と選ぶ。Home の実装（今のまま）と Darwin の実装の両方が効く。
- 見込みの drvPath の違い: Linux の Home と、Home を組み込む NixOS の構成で、home-manager-path の `paths` の中の wl-clipboard-rs の位置だけが変わる。module system は import の浅い順に定義を並べる。os の profile は `modulesFor` の最上位にあり、`nix/home/base.nix` はその 1 つ下にあるため。Darwin の構成は変わらない。

- [x] **Step 1: 実装する**
- [x] **Step 2:** Run: `ls nix/profiles` — Expected: `hosts`・`identities`・`variants` だけ
- [x] **Step 3:** `record t10`、`compare t9 t10` — Expected: Linux の `home/*` と `nixos/*` だけが違う。`explain` で、x86_64 と aarch64 の home と nixos を 1 つずつ見て、違いが home-manager-path の `paths` の並びだけであることを確かめる
- [x] **Step 4:** check を 1 つずつ build する: `deployment-model`、`media-home`、`session-gui-hosts`、`desktop-integration-hosts` — Expected: PASS
- [x] **Step 5: Commit** `jj commit -m "refactor(profiles): move the os and systems profiles to their owners"`

### Task 11: variant の撤去（1.5）

**Files:**

- Create: `nix/profiles/hosts/{x86_64-linux-a,aarch64-linux-a}/common.nix`、`nix/profiles/hosts/aarch64-linux-a/home.nix`、`nix/profiles/hosts/{aarch64-darwin-a,aarch64-darwin-hiromichisugiura}/home.nix`
- Modify: `nix/profiles/hosts/x86_64-linux-a/{home,nixos}.nix`、`nix/profiles/hosts/aarch64-linux-a/nixos.nix`、`nix/profiles/hosts/{aarch64-darwin-a,aarch64-darwin-hiromichisugiura}/common.nix`、4 つの `meta.nix`（`roles`・`variants` を消す）
- Create: `nix/modules/nixos/features/ai-tools.nix`（aiTools の NixOS の実装）、`nix/modules/nixos/programs/nix-agent/default.nix`
- Modify: `nix/modules/home/programs/niri/default.nix`（有効なら xwayland-satellite を `home.packages` に足す）
- Modify: `nix/modules/nixos/base/input-method.nix`、`nix/modules/nixos/base/boot.nix`（実行時文脈から既定値を決める）
- Modify: `nix/runtime-contexts.nix`、`nix/lib/runtime.nix`、`nix/lib/targets.nix`、`nix/lib/resolve-profiles.nix`、`nix/configurations/common.nix`、`nix/lib/hosts.nix`（variant・role と、TODO の role/variant の項目を消す）
- Delete: `nix/profiles/variants/`
- Modify: `nix/tests/home/game.nix`、`nix/tests/nixos/game.nix`（variant のケースを消す）、`nix/tests/system/session-gui.nix`、`nix/tests/system/desktop-integration.nix`（`enable` を `active` に読み替える。「計画で決めたこと」6。desktop-integration の Darwin の注釈にある「the variant」は Host に直す。desktop-integration の `nullProvider` は Host の `fileChooser.provider` を覆すので、`lib.mkForce null` にする。「計画で決めたこと」14）、`nix/tests/nixos/recovery-boot.nix`（`withoutRecovery` が `noGuiSpecialisation.enable = false` を明示する。既定値が実行時文脈から決まるため）、`nix/tests/home/session-gui.nix`（「sessionGui unexpectedly owns Xwayland Satellite installation」の assertion を消す。Satellite の持ち主が niri Program になり、sessionGui は niri を有効にするので、確かめる性質が逆になる。新しい持ち主での性質は、session-gui-hosts の `hasPackage "xwayland-satellite" config.home.packages == gui` が全実構成で確かめる）

**Interfaces:**

- Host の中身。`dotfiles.` を省いて書く（`features.terminal.provider` は `dotfiles.features.terminal.provider`）。上流の option には「上流の」と付ける。`common.nix` には、挙げた Feature の `enable = true;` を書く。
  - x86_64-linux-a
    - `common.nix`: aiTools、autoRotation、desktopIntegration、dtm、game、media、noctaliaShell、osk、sessionGui、terminal
    - `home.nix`: `features.terminal.provider = "kitty"`、`features.desktopIntegration.browser.provider = "glide"`、`features.desktopIntegration.fileChooser.provider = "termfilechooser"`、`features.media.graphics.krita.enable = true`、`features.noctaliaShell.ddc.enable = true`、`programs.libskk.enable = true`、`programs.niri.absoluteInputOutput = "eDP-1"`、上流の `programs.noctalia` のバーの設定（2 段まで残る違反）
    - `nixos.nix`: `programs.hazkey.enable = true`、`features.autoRotation.monitor`・`pollingSensorName`（今の値）、`nixos.boot.performanceTuning.enable = true`、上流の `boot.kernelPackages`（2 段まで残る違反）
  - aarch64-linux-a
    - `common.nix`: aiTools、desktopIntegration、game、media、noctaliaShell、sessionGui、terminal（dtm は、今の `meta.nix` と同じくコメントで残す）
    - `home.nix`: x86_64 の `home.nix` から、`programs.niri` と上流の `programs.noctalia` を除いたもの
    - `nixos.nix`: `nixos.boot.performanceTuning.enable = true`
  - aarch64-darwin-a
    - `common.nix`: darwinApps（Task 10）、aiTools、game、media、terminal
    - `home.nix`: `features.terminal.provider = "kitty"`、`programs.glide.enable = true`
  - aarch64-darwin-hiromichisugiura: aarch64-darwin-a から game を除いたもの
- Host は session で分岐しない。Task 5 で `runtime.session` の読み取りにした分岐と `lib.mkIf` を消す。値は `lib.mkDefault` を付けずに書く（「計画で決めたこと」14）。
- 所有者の既定値と同じ値（`sessionGui.session = "niri"`、`greeter.enable = true`、`greeter.backend = "noctalia"`）は書かない。
- base: `dotfiles.nixos.inputMethod.enable` と `dotfiles.nixos.boot.noGuiSpecialisation.enable` の既定値は `config.dotfiles.runtime.session == "gui"` とする。tty の構成では、base の boot が `systemd.defaultUnit = lib.mkDefault "multi-user.target"` を書く。
- niri Program は、有効なら xwayland-satellite を `home.packages` に足す。
- nix-agent Program（NixOS）は `programs.nix-agent` を書く: `enable = true`、`flake = config.dotfiles.paths.repository`、`package` は specialArg の `nixAgentPackage`、`privilegedAutomation = { enable = true; user = accounts.primary; }`。aiTools の NixOS の実装が、`dotfiles.programs.nix-agent.enable = lib.mkDefault true` で有効にする（要求表にするのは 3 段）。
- `nix/runtime-contexts.nix` の theme・session は名前だけになる（形は実装者が決める）。resolver は Host の `common.nix` と `<target>.nix` だけを返す。
- 見込みの drvPath の違い: gui の Linux の Home と NixOS の構成で、home-manager-path の `paths` の中の xwayland-satellite の位置だけが変わる（variant は最上位、niri Program は下の層にあるため）。tty の構成と Darwin の構成は変わらない。tty で新しく `enable` になる GUI の Feature・Program は `active` が false で、何も作らない。

- [x] **Step 1: 実装する**
- [x] **Step 2:** Run: `ls nix/profiles`、`rg -n '\bvariants\b|Variants\b|variantProfiles|\broles\b|Roles\b|role / variant|themeProfiles|sessionProfiles' nix -g '*.nix'` — Expected: `hosts` と `identities` だけ。rg は何も出さない（今は、この Task で変える file と消す file だけが出る）
- [x] **Step 3:** `record t11`、`compare t10 t11` — Expected: gui の Linux の `home/*` と `nixos/*` だけが違う。`explain` で、違いが home-manager-path の `paths` の並びだけであることを確かめる
- [x] **Step 4: Review Focus 1 と 4 を 1 回示す**
  - `nix eval --no-update-lock-file --json 'path:.#homeConfigurations."x86_64-linux-a--account-a--theme-dark--session-tty".config.dotfiles.features' --apply 'fs: builtins.mapAttrs (_: f: { inherit (f) enable active; }) fs'` — Expected: GUI が要る 5 つは `enable` が true で `active` が false。ほかは `enable` と `active` が同じ。
  - `nix/profiles/hosts/x86_64-linux-a/common.nix` に `dotfiles.features.terminal.provider = "kitty";` を一時的に足し、gui の NixOS 構成の `config.system.build.toplevel.drvPath` を評価する — Expected: ``The option `dotfiles.features.terminal.provider' does not exist`` で止まる。元に戻す。
- [x] **Step 5:** check を 1 つずつ build する: `game-home`、`game-nixos`、`recovery-boot`、`bootstrap`、`deployment-model`、`session-gui-home`、`session-gui-hosts`、`desktop-integration-hosts` — Expected: PASS
- [x] **Step 6: Commit** `jj commit -m "refactor(profiles): move the variants to the Hosts and their owners"`

### Task 12: 1 段の締め

- [x] **Step 1: 止めて、利用者に全体の check を頼む。** `time nix flake check --no-update-lock-file path:.` の結果と経過時間を報告してもらう。
- [x] **Step 2:** 結果と経過時間を「記録」に書き、「実装時の変更」を見直す。2 段から後の Task を、この計画の続きとして書く（「残りの段」）。
- [x] **Step 3: Commit** `jj commit -m "docs: record step 1 of the structural consistency migration"`

## 2 段

### Task 13: noctalia Program（2 段の前半）

**Files:**

- Create: `nix/modules/home/programs/noctalia/default.nix`
- Modify: `nix/modules/home/features/noctalia-shell.nix`（上流の `programs.noctalia` への書き込みを noctalia Program の option へ移し、`package` の宣言を消す）
- Modify: `nix/profiles/hosts/x86_64-linux-a/home.nix`（上流の `programs.noctalia.settings` を、Program の `dotfiles.programs.noctalia.settings` に書き換える）
- Modify: `nix/tests/home/session-gui.nix`（noctalia Program を import する）

**Interfaces:**

- noctalia Program（「計画で決めたこと」15）
  - `mkProgram { name = "noctalia"; gui = true; … }` で `enable` と `active` を作る。
  - `settings`: 上流の `programs.noctalia.settings` の attrset の型（`(pkgs.formats.toml { }).type`）。既定値は `{ }`。
  - `package`: `nullOr package`、既定値は null（上流の既定値に任せる）。noctaliaShell Feature の `package` を移す。今これを書く所はない。
  - `active` のとき、上流の `programs.noctalia` に `enable = true`、`settings`、null でなければ `package` を書く。
- noctaliaShell Feature は、今の settings をそのまま Program の `settings` に通常の優先度で書き、`dotfiles.programs.noctalia.enable = lib.mkDefault true` で有効にする。上流の `config.programs.noctalia` を読む所は変えない。
- Host（x86_64 の `home.nix`）は `dotfiles.programs.noctalia.settings.bar.main.monitor."eDP-1"` を書く。
- 見込みの drvPath の違い: ない。Feature と Host の定義を、上流と同じ型で Program の option が先にまとめるだけで、上流の `settings` の値は変わらない。

- [x] **Step 1: 実装する**
- [x] **Step 2:** Run: `rg -n '(^|[^.])programs\.noctalia\b' nix/modules nix/profiles -g '*.nix'` — Expected: noctalia Program の定義だけ（`config.programs.noctalia` と `dotfiles.programs.noctalia` は、前が `.` なので出ない）
- [x] **Step 3:** `record t13`、`compare t11 t13` — Expected: 違いがない
- [x] **Step 4:** check を 1 つずつ build する: `session-gui-home`、`session-gui-hosts` — Expected: PASS
- [x] **Step 5: Commit** `jj commit -m "refactor(noctalia): write the upstream noctalia options from a noctalia Program"`

### Task 14: Host の書き込みの制限（2 段の後半）

**Files:**

- Create: `nix/profiles/hosts/x86_64-linux-a/deployments/native/nixos.nix`（`boot.kernelPackages` をそのまま移す。`pkgs` を引数に取る）
- Modify: `nix/profiles/hosts/x86_64-linux-a/meta.nix`（`deployments.native.modules` に足す）、`nix/profiles/hosts/x86_64-linux-a/nixos.nix`（`boot` と引数の `pkgs` を消す）
- Create: `nix/lib/host-file.nix`（Host file を包む）、`nix/tests/meta/host-files.nix`（meta のテスト。check の名前は `meta-host-files`。「計画で決めたこと」17）
- Modify: `nix/lib/resolve-profiles.nix`（返す Host file を包む）、`nix/checks.nix`（`nonVm` に `meta-host-files` を足す）

**Interfaces:**

- 包み方は「計画で決めたこと」16。deployment は包まない。
- テストは偽の Host module を包み、`lib.evalModules` で評価する。`nix/modules/`・`nix/profiles/hosts/` を import しない（仕様の「テストの置き場所・登録・名前」の境界）。
  - 通る: `dotfiles` だけの attrset。module 引数を取る関数（`_module.args` で渡した値が届く）。最上位の `mkMerge` と `mkIf` の中が `dotfiles` だけのもの。定義の場所が偽の file 名になる。
  - 止まる（`builtins.tryEval`）: 最上位の `programs`。関数が返す `boot`。`mkIf false` の中の `home`。`mkMerge` の 2 つ目の `services`。`imports`。`config`。
- 見込みの drvPath の違い: ない。

- [x] **Step 1: テストを書く**
- [x] **Step 2:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.meta-host-files` — Expected: FAIL（包む関数がない）
- [x] **Step 3: 実装する。** `boot.kernelPackages` を deployment に移してから、resolver が Host file を包む。
- [x] **Step 4:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.meta-host-files` — Expected: PASS
- [x] **Step 5:** Run: `rg -n 'kernelPackages' nix/profiles` — Expected: `deployments/native/nixos.nix` だけ
- [x] **Step 6:** `record t14`、`compare t13 t14` — Expected: 違いがない
- [x] **Step 7: 違反を 1 回示す。** `nix/profiles/hosts/x86_64-linux-a/home.nix` に `home.packages = [ ];` を一時的に足し、gui の Home 構成の `config.home.activationPackage.drvPath` を評価する — Expected: Host file の名前と `home` を示して止まる。元に戻す。
- [x] **Step 8:** check を 1 つずつ build する: `deployment-model`、`session-gui-hosts`、`desktop-integration-hosts` — Expected: PASS
- [x] **Step 9: Commit** `jj commit -m "feat(profiles): stop Host files that write outside dotfiles"`

### Task 15: 2 段の締め

- [x] **Step 1: 止めて、利用者に全体の check を頼む。** `time nix flake check --no-update-lock-file path:.` の結果と経過時間を報告してもらう。
- [x] **Step 2:** 結果と経過時間を「記録」に書き、「実装時の変更」を見直す。3 段の Task を、この計画の続きとして書く（「残りの段」）。
- [x] **Step 3: Commit** `jj commit -m "docs: record step 2 of the structural consistency migration"`

## 3 段

この段の Task は、作業用の複製で試作してから書いた（「実装時の変更」の Task 15）。

### Task 16: 構成子と要求表

**Files:**

- Modify: `nix/lib/constructors.nix`
- Modify: `nix/modules/home/programs/{krita,libskk,noctalia}/default.nix`、`nix/modules/nixos/programs/hazkey/default.nix`（新しい形の `mkProgram` にする。krita は platform の assertion を `platforms` に替え、Darwin では `nix/modules/darwin/features/darwin-apps.nix` の Homebrew の cask を使うことをコメントに残す）
- Create: `nix/tests/meta/constructors.nix`（check の名前は `meta-constructors`）
- Modify: `nix/checks.nix`（`nonVm` に `meta-constructors` を足す）

**Interfaces:**

- 構成子の形は「計画で決めたこと」18、報告の文は 20。
- `requestedBy : attrsOf str`、既定値は `{ }`。`enable` の既定値は `requestedBy != { }`。
- 構成子が assertion で報告するのは、要求があるのに `enable` が false のときと、`platforms` に合わない platform で `enable` が true のとき。`pkgs` は、`platforms` を書いたときだけ読む。
- ほかの Feature への要求（`requests`）は、要求元が `active` のときだけ入る。
- テストは、偽の Program と Feature を構成子で作り、偽の `pkgs` を渡して `lib.evalModules` で評価する。
  - 効く: 要求があると `enable` と `active` が true になり、`implementation` が効く。要求がないと効かない。要求がなくても、`enable = true` で効く。`always` はいつも効く。`implementFeature`・`implementProgram` も `active` に従う。
  - tty: `gui = true` の Program・Feature は、`enable` が true のまま `active` が false になる。`implementation` も、ほかの Feature への要求も入らず、報告も出ない。
  - Feature の要求: `requests` の条件が成り立つときだけ、相手の Feature が有効になる。
  - 報告する（文の全体を比べる）: 要求が 2 つある Program を `false` にする（通常の優先度と `mkForce`）。要求のある Feature を `false` にする。合わない platform で有効にする。
  - 報告しない: 合う platform。合わない platform でも、無効のとき。
  - 止まる（`builtins.tryEval`）: `active` を書く。
- 見込みの drvPath の違い: ない。

- [x] **Step 1: 前提を揃え、基準を取る。** `jj st` で、作業コピーに変更がないことを確かめる。利用者の変更が残っていたら、止めて commit してもらう。Task 17・18 が同じ file を書き換えることがあり、`flake.lock` の変更は drvPath を変えるため。次に `media-home` を build し（Expected: PASS）、`record t15` を走らせる。
- [x] **Step 2: テストを書く**
- [x] **Step 3:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.meta-constructors` — Expected: FAIL（`requestedBy` がない）
- [x] **Step 4: 実装する**
- [x] **Step 5:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.meta-constructors` — Expected: PASS
- [x] **Step 6:** `record t16`、`compare t15 t16` — Expected: 違いがない
- [x] **Step 7:** check を 1 つずつ build する: `media-home`、`session-gui-home`、`session-gui-nixos`、`desktop-integration-home`、`auto-rotation`、`recovery-boot`、`deployment-model`、`session-gui-hosts` — Expected: PASS
- [x] **Step 8: Commit** `jj commit -m "feat(lib): add the request table and platforms to the constructors"`

### Task 17: 全 Program を `mkProgram` で作る

**Files:**

- Modify: Home の残り 40 個の `nix/modules/home/programs/<名前>/default.nix`（alacritty、aria2、bottom、carapace、cargo、cava、direnv、emacs、eza、fcitx5、fd、firefox、fzf、geonkick、gh、ghostty、git、glide、ironbar、jujutsu、kitty、lazygit、mpv、nh、niri、nix-index-database、nushell、nvim、omniwm、prismlauncher、qutebrowser、reaper、ripgrep、ssh、starship、translate-shell、wezterm、wvkbd、yazi、zoxide）
- Modify: `nix/modules/home/programs/reaper/{actions,lua-lsp,reaclassical,smooth6,which-key}.nix`、`nix/modules/home/programs/emacs/darwin-app.nix`（`implementProgram` で作る。reaclassical は今 import していないが、形を揃える）
- Modify: `nix/modules/nixos/programs/nix-agent/default.nix`
- Modify: `nix/tests/system/session-gui.nix`（`independentPrograms` に `options.assertions` を宣言する。素の `lib.evalModules` で ironbar と omniwm を評価していて、構成子が `assertions` を書くようになるため）

**Interfaces:**

- 変わるのは、`enable` の宣言（既定値が `requestedBy != { }` になる）と、増える `requestedBy`・`active` だけ。ほかの option と、書く値と優先度は変えない。今 `enable` の既定値が true なのは nix-index-database だけ（「計画で決めたこと」23）。
- Provider の登録（kitty・alacritty・wezterm の `terminalProviders`、firefox・glide・qutebrowser の `browserProviders`）は `always` に書く。Browser の 3 つが持つ `browser.provider` の型の再宣言は、4.1 まで、`imports` の中の module として残す。
- geonkick の `isLinux` の条件は `platforms` に替える。
- 見込みの drvPath の違い: ない。

- [x] **Step 1: 実装する**
- [x] **Step 2:** Run: `rg --files-without-match '\bmkProgram\b' nix/modules/{home,nixos}/programs/*/default.nix` — Expected: `nix/modules/nixos/programs/prismlauncher/default.nix` だけ（「計画で決めたこと」26。今は 42 個）。Run: `rg -n 'mkIf \(?(cfg|config\.dotfiles\.programs\.[a-z0-9-]+)\.(enable|active)\b' nix/modules/{home,nixos}/programs` — Expected: 何も出ない
- [x] **Step 3:** `record t17`、`compare t16 t17` — Expected: 違いがない
- [x] **Step 4:** check を 1 つずつ build する: `terminal-home`、`game-home`、`dtm-home`、`media-home`、`session-gui-home`、`desktop-integration-home`、`desktop-integration-wrapper`、`desktop-integration-mime`、`deployment-model`、`session-gui-hosts`、`desktop-integration-hosts` — Expected: PASS
- [x] **Step 5: Commit** `jj commit -m "refactor(programs): declare every Program with mkProgram"`

### Task 18: Program の `enable` の書き込みを要求に替える

**Files:**

- Modify: 要求を書く Home の `features/{ai-tools,dtm,game,media,noctalia-shell,osk,session-gui,terminal}.nix`・`features/desktop-integration/{browser,org-protocol,termfilechooser}.nix` と、NixOS の `features/ai-tools.nix`
- Modify: `nix/modules/shared/features/{darwin-apps,desktop-integration,noctalia-shell,session-gui}.nix`（`platforms` を足す。「計画で決めたこと」19）
- Modify: `active` の `mkIf` を自分で書いている、ほかの実装（`implementFeature` で作る）。Home の `features/{darwin-apps,desktop-integration}.nix`・`features/ai-tools/{claude-code,codex,mcp}.nix`・`features/desktop-integration/mime-apps.nix`、NixOS の `features/{auto-rotation,dtm,game,osk,session-gui}.nix`、Darwin の `features/darwin-apps.nix`
- Modify: Home の `features/desktop-integration/portal.nix`（platform の assertion を消す）
- Delete: `nix/tests/home/terminal.nix`、`nix/tests/home/game.nix`
- Modify: `nix/checks.nix`（`terminal-home`・`game-home` と、desktop-integration-home に渡す `nixpkgs` を消す）、`nix/tests/home/{desktop-integration-fixture,desktop-integration,desktop-integration-mime,desktop-integration-wrapper,dtm,media}.nix`

**Interfaces:**

- 要求:

| 要求元             | Program                       | 条件                         |
| ------------------ | ----------------------------- | ---------------------------- |
| aiTools（Home）    | gh                            |                              |
| aiTools（NixOS）   | nix-agent                     |                              |
| desktopIntegration | `browser.provider` が選ぶもの | null でない                  |
| desktopIntegration | emacs                         | `orgProtocol.enable`         |
| desktopIntegration | yazi                          | termfilechooser を選んでいる |
| dtm（Home）        | reaper                        |                              |
| dtm（Home）        | geonkick                      | `geonkick.enable`            |
| game（Home）       | prismlauncher                 | `prismlauncher.enable`       |
| media              | mpv                           | `mpv.enable`                 |
| media              | krita                         | `graphics.krita.enable`      |
| media              | firefox                       | `firefoxIntegration.enable`  |
| noctaliaShell      | noctalia                      |                              |
| osk（Home）        | wvkbd                         |                              |
| sessionGui（Home） | niri                          |                              |
| terminal           | `provider` が選ぶもの         |                              |

- emacs・yazi・firefox への要求は新しい。今は、上流の `programs.<名前>.enable` を読むか、有効であることを前提にしている。termfilechooser の `fileManager.package` の説明から、`programs.yazi.enable` は要らないという文を消す。
- `orgProtocol.enable` と `firefoxIntegration.enable` の既定値は、「計画で決めたこと」21。
- 消す assertion
  - platform: Home の `desktop-integration.nix:22`、`dtm.nix:55`、`portal.nix:137`、`session-gui.nix:16`、`noctalia-shell.nix:243`、`darwin-apps.nix:33`、`media.nix:128`、NixOS の `session-gui.nix:66`
  - 必要な Program: Home の `browser.nix:58`、`terminal.nix:95`、`media.nix:93,104,115`、`session-gui.nix:20`、`org-protocol.nix:35`
  - NixOS の `session-gui.nix:70` は、上流の `programs.niri.enable` を見ていて、NixOS に niri Program がないので、4.3 まで残す。
- 見込みの drvPath の違い: ない。

- [x] **Step 1: 実装する**
- [x] **Step 2: テストを追従させる。** 「代わりの Program」は、`mkProgram` で interface だけを作った Program を指す。
  - `desktop-integration-fixture.nix`: emacs と yazi の代わりの Program を足す。
  - desktop-integration-home: `quoted` の `enable` の宣言を、代わりの Program に替える。`darwinStub` と、それだけが使う `darwin`・引数の `nixpkgs` を消す（desktopIntegration の `platforms` が置き換える）。
  - desktop-integration-wrapper: `recording` の `enable` の宣言を、代わりの Program に替える。
  - desktop-integration-mime: `evaluate` の `orgProtocol.enable = lib.mkOverride 1600 false` を消し、fixture の false に任せる。`hostDefaults` は `orgProtocol.enable = true` を明示する。`finalEmacsDisabled`・`missingEmacs` と、`emacsWithoutService` の org-protocol の assert 2 つを消す（既定値が上流の emacs に従わなくなり、emacs は要求が有効にするため）。
  - media-home: firefox の代わりの Program を足す。
  - dtm-home: `disabled REAPER still permits pw-jack for other clients` を消す（要求のある REAPER を `false` にすると、報告で止まるため）。
- [x] **Step 3:** Run: `rg -n 'is (Linux|Darwin)-only' nix/modules -g '*.nix'` — Expected: 何も出ない。Run: `rg -n 'mkIf \(?(cfg|aiToolsCfg|aiToolsConfig)\.active\b' nix/modules -g '**/features/**'` — Expected: 何も出ない（今は 22 行）
- [x] **Step 4:** `record t18`、`compare t17 t18` — Expected: 違いがない
- [x] **Step 5: 定義の衝突がなくなったことを 1 回示す。** `nix/profiles/hosts/x86_64-linux-a/home.nix` の `dotfiles.programs` に `gh.enable = false;`・`wvkbd.enable = false;`・`geonkick.enable = false;` を一時的に足し、`nix eval --no-update-lock-file --raw 'path:.#homeConfigurations."x86_64-linux-a--account-a--theme-dark--session-gui".activationPackage.drvPath'` を走らせる — Expected: `Failed assertions:` に 3 つの `… is false, but requested by: …` が並ぶ。`conflicting definition values` は出ない。元に戻す
- [x] **Step 6:** check を 1 つずつ build する: `media-home`、`dtm-home`、`desktop-integration-home`、`desktop-integration-wrapper`、`desktop-integration-mime`、`session-gui-home`、`session-gui-nixos`、`dtm-nixos`、`game-nixos`、`auto-rotation`、`recovery-boot`、`deployment-model`、`session-gui-hosts`、`desktop-integration-hosts`、`ci-contract` — Expected: PASS
- [x] **Step 7: Commit** `jj commit -m "refactor(features): request Programs instead of enabling them"`

### Task 19: desktopIntegration から sessionGui と terminal への要求

**Files:**

- Modify: `nix/modules/shared/features/desktop-integration.nix`（`fileChooser.provider` と 2 つの要求を足し、要求先の `session-gui.nix`・`terminal.nix` を import する）
- Modify: `nix/modules/home/features/desktop-integration/{portal,termfilechooser}.nix`（`fileChooser.provider` の宣言と、assertion の `portal.nix:142`・`termfilechooser.nix:75,84` を消す。`termfilechooser.nix` の `system` と `args@` も消す）
- Modify: `nix/profiles/hosts/{x86_64-linux-a,aarch64-linux-a}/{common,home}.nix`（`fileChooser.provider` を `common.nix` に移す）
- Modify: `nix/tests/home/desktop-integration.nix`（`tfcIntegratedPortalOff` を消す。sessionGui への要求が NixOS にも入り、niri の module が system の portal を有効にするため）

**Interfaces:**

- `dotfiles.features.desktopIntegration.fileChooser.provider : nullOr (enum [ "termfilechooser" ])`。既定値は null。全 target で宣言する（「計画で決めたこと」22）。
- desktopIntegration は、`fileChooser.provider` が null でなければ sessionGui を、`"termfilechooser"` なら terminal を要求する。
- 生成する file の条件（`terminal.enable`、`session.active`）は残す。要求があるのに Host が `false` にしたとき、ほかの評価の error より先に報告を出すため。
- 見込みの drvPath の違い: ない。

- [x] **Step 1: 実装する**
- [x] **Step 2:** `record t19`、`compare t18 t19` — Expected: 違いがない
- [x] **Step 3: 要求が NixOS にも入ることを 1 回示す。** `nix/profiles/hosts/x86_64-linux-a/common.nix` の `terminal.enable` を一時的に `false` にし、gui の NixOS 構成の `config.system.build.toplevel.drvPath` を評価する — Expected: `dotfiles.features.terminal.enable is false, but requested by: desktopIntegration (…)` で止まる。元に戻す
- [x] **Step 4:** check を 1 つずつ build する: `desktop-integration-home`、`desktop-integration-wrapper`、`desktop-integration-mime`、`media-home`、`session-gui-nixos`、`deployment-model`、`session-gui-hosts`、`desktop-integration-hosts` — Expected: PASS
- [x] **Step 5: Commit** `jj commit -m "feat(desktop-integration): request the session and terminal Features"`

### Task 20: cli Feature

**Files:**

- Create: `nix/modules/shared/features/cli.nix`、`nix/modules/home/features/cli.nix`
- Modify: 4 つの Host の `common.nix`（`cli.enable = true;` を足す）
- Delete: `nix/modules/home/base/cli.nix`

**Interfaces:**

- `dotfiles.features.cli.programs.<名前> : bool`（Home だけ。既定値は true、今の 21 個）。true のものを要求する（「計画で決めたこと」24）。
- 見込みの drvPath の違い: ない。

- [x] **Step 1: 実装する**
- [x] **Step 2:** `record t20`、`compare t19 t20` — Expected: 違いがない
- [x] **Step 3: 外し方を 1 回示す。** `nix/profiles/hosts/x86_64-linux-a/home.nix` の `dotfiles.features` に、次を一時的に足す。どちらも済んだら元に戻す。
  - `cli.programs = { emacs = false; yazi = false; };` で、gui の Home 構成の `activationPackage.drvPath` を評価する — Expected: `t20` の同じ構成と同じ drvPath（desktopIntegration の要求が残るため）。
  - `cli.programs.fd = false;` で、同じ構成の `config.dotfiles.programs.fd.enable` と `activationPackage.drvPath` を評価する — Expected: `false`。報告は出ず、drvPath は変わる。
- [x] **Step 4:** check を 1 つずつ build する: `deployment-model`、`session-gui-hosts`、`desktop-integration-hosts` — Expected: PASS
- [x] **Step 5: Commit** `jj commit -m "feat(cli): request the CLI Programs from a cli Feature"`

### Task 21: geonkick のパッケージを Program に移す

**Files:**

- Modify: `nix/modules/home/programs/geonkick/default.nix`（`home.packages` に `pkgs.geonkick` を足す）、`nix/modules/home/features/dtm.nix`（`linuxPackages` の既定値から geonkick を消す。`geonkick.enable` の説明を、パッケージも入れるという文にする）

**Interfaces:**

- `dtm.geonkick.enable = false` で、設定だけでなくパッケージも入らなくなる。今これを書く Host はない。
- 見込みの drvPath の違い: dtm を使う x86_64 の `home/*` と `nixos/*`（4 つずつ）だけで、home-manager-path の `paths` の中の geonkick の位置が変わる。dexed の直後から、kitty の直前（gui は krita の直後、tty は neovim の直後）へ前に動く。パッケージの数は変わらない。

- [x] **Step 1: 実装する**
- [x] **Step 2:** `record t21`、`compare t20 t21` — Expected: 上の 8 つだけが違う。`explain` で、x86_64 の home と nixos を 1 つずつ見て、違いが home-manager-path の `paths` の並びだけであることを確かめる
- [x] **Step 3:** check を 1 つずつ build する: `dtm-home`、`session-gui-hosts` — Expected: PASS
- [x] **Step 4: Commit** `jj commit -m "refactor(geonkick): install the package from its Program"`

### Task 22: Feature の書き込みの制限

**Files:**

- Create: `nix/lib/feature-module.nix`、`nix/tests/meta/feature-modules.nix`（check の名前は `meta-feature-modules`）
- Modify: `nix/lib/module-tree.nix`（`features` の層の file を包む）、`nix/checks.nix`（`nonVm` に `meta-feature-modules` を足す）

**Interfaces:**

- 包み方と止めるものは「計画で決めたこと」25。違反は、file 名と path を示す assertion で報告する（例: `Feature module '<file>': dotfiles.programs.mpv.enable is written; add a reason to requestedBy instead.`、`Feature module '<file>': dotfiles.programs.mpv.requestedBy is written at another priority.`）。
- テストは、偽の Feature module を包み、構成子で作った偽の Program・Feature と一緒に `lib.evalModules` で評価する。
  - 報告しない: 通常の優先度の `requestedBy`。`enable` という名前の、Feature の下位の option。`dotfiles` の外の option の `mkForce`。
  - 包んでも変わらない: 関数の module に `_module.args` の値が届く。定義の場所が file 名のまま。最上位が `mkIf` の module も評価できる。同じ path を、包んだ import と包まない import の両方から読んでも 1 回だけ読まれる。
  - 報告する: Program の `enable`（`mkDefault`）。ほかの Feature の `enable`。`mkIf false` の中。`mkMerge` の中。`imports` の中の module。`requestedBy` の全体の `mkForce`。要求 1 つの `mkDefault`。`dotfiles.programs` ごとの `mkForce`。
- 見込みの drvPath の違い: ない。

- [x] **Step 1: テストを書く**
- [x] **Step 2:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.meta-feature-modules` — Expected: FAIL（包む関数がない）
- [x] **Step 3: 実装する**
- [x] **Step 4:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.meta-feature-modules` — Expected: PASS
- [x] **Step 5:** `record t22`、`compare t21 t22` — Expected: 違いがない
- [x] **Step 6: 違反を 1 回示す。** `nix/modules/home/features/media.nix` の実装に、`dotfiles.programs.mpv.enable = lib.mkDefault true;` と `dotfiles.features.game.enable = lib.mkDefault true;` を一時的に足し、krita の要求を `requestedBy = lib.mkForce { media = "…"; }` にして、gui の Home 構成の `activationPackage.drvPath` を評価する — Expected: `media.nix` の名前と 3 つの path を示して止まる。元に戻す
- [x] **Step 7:** check を 1 つずつ build する: `media-home`、`session-gui-home`、`session-gui-nixos`、`deployment-model`、`session-gui-hosts`、`desktop-integration-hosts` — Expected: PASS
- [x] **Step 8: Commit** `jj commit -m "feat(features): stop Feature modules that write enable"`

### Task 23: 3 段の締め

- [ ] **Step 1: 止めて、利用者に全体の check を頼む。** `time nix flake check --no-update-lock-file path:.` の結果と経過時間を報告してもらう。
- [ ] **Step 2:** 結果と経過時間を「記録」に書き、「実装時の変更」を見直す。4 段の Task を、この計画の続きとして書く（「残りの段」）。
- [ ] **Step 3: Commit** `jj commit -m "docs: record step 3 of the structural consistency migration"`

## 残りの段

前の段が終わってから、その段の締めの Task で、次の段を Task に分ける。仕様の「移行」の順に従う。

- 4 段: 登録表と寄与表、層の読み書きの制限、allowlist。Browser の選択肢を Feature の interface に移す（「計画で決めたこと」4。FileChooser は Task 19 で移す）。preservation の寄与表で、`"dotfiles"` を `dotfiles.paths.repository` から作り（「計画で決めたこと」13）、NixOS の prismlauncher もこの表に移す（「計画で決めたこと」26）。noctalia のバーの項目を寄与表から作り、settings の中身を noctalia Program に移す（「計画で決めたこと」15）。media の `firefoxIntegration` が要るかを見直す（firefox Program が `ff2mpv-rust` を自分で足すようになったため）。media-home を消す変更で、mpv Program が、生成した `mpv.conf` を build 時に mpv に読ませるようにする（仕様の「`mpv.conf`」）。session-gui-home・desktop-integration-home の最初の 1 つを消す変更で、niri Program が、生成した設定を build 時に `niri validate` で検証するようにする（仕様の「`niri validate`」）。
- 5 段: 残りの単一の情報源（glide Program が直書きしている `dotfiles/nix/modules/home/programs/glide/config/` を含む）と、設定の上書きの方法（noctalia の settings を含む。「計画で決めたこと」15）。nix-index-database が自分で有効になるのをやめる（「計画で決めたこと」23）。
- 6 段: 検査の整理と、上流の値の書き手の検査。`meta-host-files`・`meta-constructors`・`meta-feature-modules` も directory から作る check に移す（「計画で決めたこと」17）。
- 7 段: allowlist の撤去と仕上げ。AGENTS.md の層の規則の項目を、評価が強制するという文に戻す。

## 記録

| 項目                                       | 値                                                                                                                                                                                       |
| ------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `drv-paths` の経過時間と最大 RSS（Task 1） | 4 分 23 秒、6.04 GiB（上限を超えた worker の作り直し 8 回）                                                                                                                              |
| `nix flake check` の経過時間（Task 4）     | 通った。4 分 32 秒（x86_64-linux だけ。aarch64-darwin・aarch64-linux は対象外）                                                                                                          |
| `nix flake check` の経過時間（Task 12）    | 通った。21 分 7 秒（x86_64-linux だけ）。うち約 13 分は installer の e2e の ISO の作り直しと VM テスト（「実装時の変更」の Task 12）                                                     |
| `nix flake check` の経過時間（Task 15）    | 通った。52 分 4 秒（x86_64-linux だけ）。check の前の GC（`nh clean all`）で前の check の出力が消え、前と同じ derivation の VM テスト 3 本などを作り直した（「実装時の変更」の Task 15） |

## 実装時の変更

- Task 1: `--max-memory-size` は 4096 ではなく 6144 にした。nix-eval-jobs 2.35.4 では、この値は worker を作り直す目安であるだけでなく上限でもあり、1 つだけでも上限を超える構成は評価に失敗する。x86_64 の gui の NixOS 構成は、nix-eval-jobs では 1 つだけで 4.5 GiB を使う（system の nix 2.37pre の `nix eval` では 2.8 GiB）。4096 では、この 2 構成が失敗した。
- Task 2: 層の規則の項目には、移行が終わるまで評価がすべての規則を強制しないことを書いた（利用者の判断）。仕様の文は移行後の姿で、移行中に読んだ agent が、評価が通れば規則を守れていると考えるおそれがあったため。7 段で、評価が強制するという文に戻す（仕様の「移行」と「AGENTS.md への追記」、この計画の「残りの段」に書いた）。
- Task 3: 仕様の「既存の文書の改訂」の表を直し、注は 8 か所ではなく 10 か所（Feature API 3、Media 7）にした（利用者の判断）。Media 設計の「用語」の「要求」は、置き換える内容が「同上」で、すぐ上の Provider の選択肢の行を指していたので、「Program の要求」の行と同じ文にした。表になかった Media 設計の 2 か所を足した。「設計原則と公開 API」のセッションごとの既定（variant をなくすと Host が選ぶ）と、「FileChooser」の `provider` の型（仕様は、Provider を足すときは Feature の interface も直すと決めている）。
- Task 4: 最初の全体の check は、`checks.x86_64-linux.treefmt` で落ちた（4 分 42 秒。Nix は最初の失敗で残りの build をやめるので、全体の時間ではない）。treefmt-nix の check は、ソースを新しい git repository に commit してから treefmt を走らせ、`git diff` で変更を見つける。`path:.` のソースは `.git` を含むので、check は写した repository をそのまま使い、作業コピーが空だと commit するものがなく失敗する。別の commit（`fix(checks): run the treefmt check on the source without .git`）で、上流の option `treefmt.projectRoot` に `.git` を除いたソースを渡し、`non-vm` の中の treefmt の check も同じソースにしてから、測り直した（利用者の判断）。この commit は構成に触れないので、基準の一覧は取り直していない（Task 5 の `compare base t5` が、この commit の分も含めて比べる）。
- Task 5: 組み立ての module（`runtimeModule`）は `profileModules` と同じく、`nix/flake/default.nix` から 3 つの組み立てに渡した。この file は「Files」になかった。
- Task 6: `nix/checks.nix` も直した（「Files」になかった）。session-gui-nixos は `dotfilesSystem` を消すと `preservation` を使わなくなるので、渡すのをやめた。
- Task 7: `nix/modules/shared/runtime.nix` は、entry module ではなく `nix/modules/{nixos,darwin}/default.nix` が import する。Task 5 は entry module に import させたが、この Task は entry module が `../modules/<target>` だけを import すると決めているため。option を宣言するだけの module なので、構成は変わらない。Home の entry module（`nix/home/default.nix`）は「Files」にないので、Task 5 のままにした。
- Task 8: Task 6 の関数は、もう全 target で `shared/base/` を読み込んでいたので、変えていない。
- Task 9: `nix/modules/darwin/base/users.nix` の `homeDirectory` の型を、`nullOr str`（既定値 null）から `str`（既定値なし）にした。`/Users/<name>` の計算を消すと null を扱う所がなくなり、null が来ると shell の path を組み立てる所でわかりにくい error になるため。値は組み立てがいつも渡す。NixOS の `homeDirectory` は「Files」になく、null なら NixOS の既定値に任せる今の扱いのまま残した。
- Task 10: 「Interfaces」の「module system は import の浅い順に定義を並べる」は誤りだった。nixpkgs の `lib/modules.nix` は、幅優先で集めた module の列を逆にしてから定義をまとめる（`mergeModules prefix (reverseList …)`）。そのため list では深い module の定義が先に来て、同じ深さでは後の module の定義が先に来る。見込みそのものは当たった。違いは wl-clipboard-rs の位置だけで、os の profile の位置（Home Manager 自身の module の定義の直前）から、`nix/home/base.nix` の package の末尾（`nix/pkg` の最後の gcc-wrapper の直後）へ、前に動いた。Task 11 の xwayland-satellite も、同じ理由で前に動く見込み。
- Task 11: 計画の不備が 2 つ見つかったので止め、利用者の判断に従って計画を直してから実装した。1 つ目は desktop-integration-hosts の `nullProvider` で、実構成を `extendModules` で変え、`fileChooser.provider = null` を通常の優先度で書いていた。Host が `"termfilechooser"` を `mkDefault` なしで書くと、`nullOr` の型が、同じ優先度の null と null 以外の定義を衝突として止める。テストのほうに `lib.mkForce` を付けることにし、「Global Constraints」の追従の種類と「計画で決めたこと」14 に書き足した。2 つ目は session-gui-home の、sessionGui だけを有効にした Home に xwayland-satellite がないことを確かめる assertion だった。仕様は Satellite を niri Program に持たせ、sessionGui は niri を有効にするので、確かめる性質が逆になる。この assertion を消すことを「Files」に足し、session-gui-home を Step 5 に足した。
- Task 11: `nix/runtime-contexts.nix` は、名前を鍵にした attrset の形を残し、各項目から `profiles` だけを消した。`nix/modules/shared/runtime.nix` の enum と `nix/lib/hosts.nix` の `hasAttr` を変えずに済むため。nix-agent Program は `mkProgram` を使わず、`lib.mkEnableOption` で宣言した（「計画で決めたこと」2）。`input-method.nix` と `boot.nix` は `dotfiles.runtime.session` を読むので、`nix/modules/shared/runtime.nix` を自分で import する。file を直接 import するテストでも option があるようにするためで、「計画で決めたこと」10 と同じ考え。tty の `systemd.defaultUnit` は、`boot.nix` の `dotfiles.nixos.boot.enable` の内側に置いた。variant は条件なしに書いていたが、実構成はどれも `enable` が既定値の true なので、構成は変わらない。resolver は Host の 2 つの file だけを返し、重なりがなくなったので、`lib.unique` を外した。xwayland-satellite は Task 10 の見込みどおり前に動いた。`paths` の中で、comma-with-db の直後（Home Manager 自身の module の定義の直前）から、neovim の直後・krita の直前（niri Program と同じ深さの Program の間）へ移った。Step 5 の check に加えて、変えた module や library を読み込む session-gui-nixos・desktop-integration-home・desktop-integration-wrapper・ci-contract・facter-readiness・installer-fixture も build し、すべて通った。
- Task 12: 全体の check は通ったが、Task 4 の 4 分 32 秒より 16 分 35 秒長かった。nix の build log の時刻で見ると、評価（ソースの複製を含む）は約 5 分で Task 4 とほぼ同じで、build が約 16 分だった。build の大半は、installer の e2e の ISO の作り直し（約 10 分）と VM テスト（約 3 分）だった。e2e の ISO は、fixture が写す file（`nix/configurations/nixos-bootstrap.nix`・`nix/modules/shared/base/paths.nix` など）と、それから組み立てた seed の構成を含む。Task 9 がこの 2 つを変えたので、作り直しになった。Task 4 の時間には、どちらも入っていない（store にある e2e の ISO は 12-03 のものと今回のものだけで、Task 4 は 12-03 のものを使った）。移行の前後で時間を比べるときは、この 2 つが store にあるかを揃える。
- Task 12: 2 段から後の Task は、2 段の分だけを書いた。もとの「2 段から後」の節が、前の段が終わってから次の段を Task に分けると決めていたため。3 段から後は、各段の締めの Task（2 段は Task 15）で書く。節の名前を「残りの段」に変え、計画で後の段に送った項目（「計画で決めたこと」1・2・4・13・15・17）を、その段の項目に書き足した。
- Task 13: Step 2 の rg は、noctalia Program の定義のほかに、同じ file の 2 行（`settings` の説明と、定義の前のコメント）も出した。どちらも上流の option の名前を `` ` `` で囲んで書いた文で、上流への書き込みではない。
- Task 14: テストに、計画の一覧にない「最上位の `mkOverride`（`mkDefault`）の中が `dotfiles` だけのもの」を、通るケースとして足した。「計画で決めたこと」16 で中を見ると決めた形のため。止まるケースはどれも、包まない module が評価できることも確かめ、包んだことだけで止まるようにした。
- Task 14: 「計画で決めたこと」16 の `mkOrder` は、module system が module の最上位では扱わない。nixpkgs の `lib/modules.nix` の `pushDownProperties` は `if`・`merge`・`override` だけの中を見る（`# FIXME: handle mkOrder?` とある）。そのため最上位の `mkOrder` は、包まなくても ``The option `_type' does not exist`` という error で評価が止まり、テストのケースにしなかった。包む関数は決めたとおり `mkOrder` の中も見るので、中の `dotfiles` 以外の鍵は、Host file の名前と鍵を示して止まる。
- Task 15: 全体の check は通ったが、52 分 4 秒かかった（Task 12 は 21 分 7 秒）。Task 14 の commit の後（01:14）に `nh clean all` が走り、GC root のない出力が消えていた。nix の build log の時刻で見ると、評価は約 6 分で、VM 以外の check の build は約 10 分だった（小さな derivation 約 800 個の作り直しを含む）。残りは VM テスト 3 本で、installer-e2e（ISO の中身の一覧が 04:23 に終わり、ISO の作り直しに約 13 分、VM テストに約 3 分）、impermanence-vm（約 13 分）、deployment-identity-vm（約 3 分）だった。3 本とも、同じ log が今回より前（Task 12 の check と 12 月 2 日）に作られていて、Task 13・14 で derivation は変わっていない。VM 以外の check が 04:04 に終わってから、ISO の中身の一覧が 04:23 に終わるまでの約 18 分は、e2e の build の log がなく、cache からの取り直しと見られる（EFI の image だけは 04:00 に作った）。check の間、Wi-Fi の既定の経路が約 2 分ごとに消えていた。Task 4・12・15 の時間は、store の状態がそろっていないので、そのままは比べられない。
- Task 15: 3 段の Task は、リポジトリの外の複製で試作してから書いた。試作したのは、構成子、新しい形の `mkProgram`（7 個。ほかの Program には要求表だけを足した）、Task 18 の要求、Feature 間の要求、cli Feature、Feature の書き込みの制限。x86_64 の gui と tty の Home、x86_64 の gui の NixOS、aarch64-darwin-a の Home と nix-darwin で、試作の前後の drvPath が同じだった。geonkick のパッケージの移動は別に試し、違いは Task 21 に書いた並びだけだった。影響する check は複製で評価し（build はしていない）、Task 17〜19 に挙げた追従で通ることを確かめた。Feature の実装を `implementFeature` に替える所は、cli だけで試した。
- Task 16: Step 1 の前に、値を写しただけの assert の扱いを利用者と決めた（「Global Constraints」と AGENTS.md）。media-home の `autofit-larger` の assert を消し、Host の上書きの assert は、既定値に依らない形にした。基準の `t15` は、この commit と、利用者の変更（`flake.lock` を含む）の commit の後で取った。
- Task 16: テストに、計画の一覧にない 2 つ（Program の `options` が `dotfiles.programs.<名前>` の下に入ること、Darwin だけの Feature の報告）を足した。`active` を書くケースは、構成子と同じ値を書く。違う値だと、`readOnly` がなくても定義の衝突で止まるため。構成子の複製を 10 通りに壊し、どれもテストが落ちることを確かめた。
- Task 16: `requests` が返す鍵（相手の Feature の名前）は、option の値で変えられない。module system は、option の値を決める前に定義の鍵を読むので、無限再帰になる。条件は、理由に `lib.mkIf` で付ける（構成子のコメントに書いた）。Task 19 もこの形で書く。
- Task 16: media-home は、option の値の確認に加えて、生成した `mpv.conf` を mpv に読ませ、mpv の知らない option があると落ちる。仕様は 4.3 で media-home を消すが、この確認の行き先を決めていなかった。利用者の判断で、`niri validate` と同じように、mpv Program が build 時に確かめることにした（仕様の「`mpv.conf`」）。
- Task 17: `niri validate` を走らせているのは session-gui-home と desktop-integration-home だけで、どちらも 4.3 で消える。仕様は 6 段で build に入れると決めていて、その間はどこでも走らなかった。利用者の判断で、4.3 に前倒しした（仕様の「`niri validate`」）。
- Task 17: 前の Task との間に Emacs の設定を 1 行直したので（`fix(emacs): call delete-other-windows`）、基準を `t16b` として取り直した（24 構成の drvPath が変わっていた）。
- Task 17: Task 16 の構成子は、Program の interface でも空の `dotfiles.features` を定義していた。Feature を読み込まない評価（session-gui-hosts の `independentPrograms`）では option がなく、評価が止まった。`requests` がない interface は `dotfiles.features` を定義しないように直し、Program だけの評価（Feature・実行時文脈・`pkgs` なし）を meta-constructors のケースに足した。
- Task 18: 基準は `t17b`（Task 17 の最後の記録）。Home の `features/desktop-integration.nix` は、platform の assertion のほかに実装がなかったので、`implementFeature` を使わず `imports` だけにした。
- Task 18: 代わりの Program は、4 つのテスト file が使うので `nix/tests/home/stand-in-program.nix` にまとめた。
- Task 18: 消した assertion の代わりも、scratch のコピーで 1 回ずつ示した。kitty・mpv・emacs を `false` にすると要求の報告、darwinApps を Linux で、sessionGui・noctaliaShell・desktopIntegration と geonkick を Darwin で有効にすると platform の報告で止まる。Darwin の `media.mimeApps.enable = true` は、Home Manager の `xdg.mimeApps` の assertion で止まる。
- Task 22: 違反は 1 つずつ別の assertion にした。テストには、計画の一覧にない 5 つを足した。`active` でない実装の中の `enable`、空の表での `mkForce`、`mkBefore` の中の要求 1 つの `mkDefault`、file でない module が import 元の場所を引き継ぐこと、module が自分の `key` を保つこと。包む関数を 20 通りに壊し、どれもテストが落ちることを確かめた。
- Task 22: 包んだ module に印を付けて評価し、読み込みの関数を通る Feature の file がすべて、ちょうど 1 回ずつ包まれることを確かめた（x86_64 の gui の Home で 31 個、gui の NixOS で 18 個、aarch64-darwin-a の nix-darwin で 13 個）。
- Task 22: 検査は条件が false の定義も読む。鍵は module system も条件に依らず読むので、止まる構成は増えない。要求の理由の文字列は検査だけが読むので、条件が false のときに評価できない値（null の属性など）を理由に埋め込まない。
