# 構造による一貫性の保証 実装計画

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 規則を AGENTS.md と基準の文書に記録し、全実構成の drvPath を比べる app を足す（0 段）。続けて profile を Host だけにする（1 段）。実行時文脈を読み取り専用の option にし、Feature の interface を全 target で宣言し、GUI が要るものを tty の構成で止め、単一の情報源を作り、os・systems・variants を消す。Host が上流を書かないようにし、評価で止める（2 段）。Feature が Program や他の Feature を `enable` せず、要求表に理由を足すようにし、`enable` の書き込みを評価で止める（3 段）。寄与表と登録表を base に置き、Feature の上流の読み書きを Program と base へ移し、Feature・Program・base の層の制限を評価で強制する（4 段）。Program の設定を Host が鍵ごとに変えられるようにし、OSK とエディタのコマンド、リポジトリの場所、flavor の対応を 1 か所にし、nix-index-database を cli の要求で有効にする（5 段）。テストを directory から check にして置き場所・名前・境界をそろえ、Program と base が統合しない上流の値を二重に書くと評価で止める（6 段）。

**Architecture:** 組み立て（`nix/configurations/`）が、実行時文脈 `dotfiles.runtime.*` とリポジトリの場所 `dotfiles.paths.repository` を構成ごとに 1 回だけ書く。Feature の interface は `nix/modules/shared/features/` に置き、構成子 `mkFeature`（`nix/lib/`）で作る。interface は全 target で読み込み、実装は target ごとの directory に残す。GUI が要る Feature・Program は tty の構成で `active` が false になり、実装は `active` のときだけ効く。Host は `common.nix` に選択を、`<target>.nix` に target 固有の値を書く。2 段では、noctalia Program が上流の `programs.noctalia` を書き、resolver が Host file を包んで、`dotfiles` 以外への書き込みを評価で止める。3 段では、構成子が要求表 `requestedBy`・`platforms`・報告・実装の `mkIf` を持つ。読み込みの関数（`nix/lib/module-tree.nix`）が Feature の module を包んで、`enable` の書き込みを評価で止める。4 段では、Program と base の module も包む。禁止した書き込みは assertion で、禁止した読み取りは throw で、file 名と path を示して止める。5 段では、Host が変える設定を持つ Program が `settings` を宣言し、自分の値を `nix/lib/settings.nix` の `defaults` で `mkDefault` にして書く。6 段では、`nix/lib/test-tree.nix` が `nix/tests/meta`・`nix/tests/behavior` の file から check を作り、meta のテストが実 module と Host の file を名指しすると止める。包む関数が Program と base の定義を記録し、`nix/lib/upstream-writers.nix` が、統合しない値を 2 つの module が書くと assertion で止める。

**Tech Stack:** Nix module system、Home Manager、NixOS、nix-darwin、nix-eval-jobs、jq、nix-diff

**Spec:** `docs/superpowers/specs/2026-12-03-structural-consistency-design.md`（「移行」の 0〜6 段）。7 段は、6 段が終わってから詳しくする（「残りの段」）。

## Global Constraints

- 仕様が縛るのは、公開 option・規則・受入条件だけとする。この計画に書いた内部の名前（file 名、関数名、引数名）は案で、実装者が決めてよい。
- 実装中に仕様や計画の不備を見つけたら、その Task を止めて、不備・選択肢・推奨を報告する。判断が出たら、仕様と計画を先に直してから実装する。
- 各 Task の終わりに `jj commit` で区切り、止めて報告する。次の Task には進まない。`main` は動かさない。
- commit の前に、変えた file を `nix fmt --no-update-lock-file -- <file>...` で整え、`deadnix` と `statix` の check を build する。
- 確かめ方は「確かめ方」に従う。構造だけの変更では drvPath を前後で比べ、違いをすべて説明する。違いが Task に書いた見込みと合わなければ、止めて報告する。
- 評価と build は 1 つずつ順に走らせる。並べると、メモリ不足で強制終了される。全体の `nix flake check` はエージェントは走らせず、各段の終わりに利用者に頼む（Task 4・Task 12・Task 15・Task 23・Task 34・Task 41・Task 48）。
- 手書きのテストは meta だけ足す（Task 1 の app、Task 14 の Host file の制限、Task 16 の構成子、Task 22 の Feature の書き込みの制限、Task 24 の寄与表、Task 26 の層の制限、Task 45 のテストの読み込み、Task 47 の上流の値の書き手の検査）。5 段では足さない（「計画で決めたこと」33）。Task 43 は、今の desktop-integration-wrapper のうち、偽の Terminal と Yazi でラッパーを動かす部分を behavior のテストに移すだけで、ケースを足さない。meta 以外の既存のテストは、評価が通るための追従（import、実行時文脈やリポジトリの場所の定義、`enable` から `active` への読み替え、実構成の Host の値を覆す定義に付ける `lib.mkForce`、要求される Program の代わりに置く interface だけの Program、`assertions` の宣言、既定値が変わる option の明示、表を宣言する base の file の import、移した file と option の場所の読み替え）だけ行い、ケースを足さない。ケースを消すのは、それを置き換える構造を足す Task で、Task に挙げたものだけとする。ただし、値を写しただけの assert が値の変更で落ちたら、期待値を直さずに消す（AGENTS.md）。
- シェルスクリプトに逃げない。新しいスクリプトは Task 1 の app と、そのテストが使う偽の nix-eval-jobs、Task 43 のテストが使う偽の Terminal と Yazi（今のテストから移す）だけとし、どれも `writeShellApplication` で作る。
- 消す option は宣言ごと消し、明示設定は `does not exist` に任せる。
- file を消すときは `rip` を使う。
- Linux CI の範囲（評価と非 VM の build）は変えない。新しい meta テストは `non-vm` に入る。6 段で check の名前が変わっても、Linux CI が評価し build するものは名前のほかは変わらない。Darwin では、手書きのテストを作らなくなる（「計画で決めたこと」40）。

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

- 各 Task の「前」は、直前の Task の記録とする（最初は Task 4 の `base`。3 段の最初は、Task 16 で取り直す `t15`。4 段の最初は、Task 22 の `t22`）。
- 違いを説明するときは、違う構成について `explain` を走らせ、違いが Task に書いた見込みのものだけであることを確かめる。同じ原因で違う構成は、種類（home・nixos・darwin）と system ごとに 1 つずつ見ればよい。
- 前の `.drv` が GC で消えていたら、そのリビジョンで app を走らせ直して作り直す: `nix run --no-update-lock-file "git+file://$PWD?rev=$(jj log --no-graph -r <リビジョン> -T commit_id)#drv-paths" >/dev/null`。
- 影響する check は `nix build --no-update-lock-file path:.#checks.x86_64-linux.<名前>` で 1 つずつ build する。
- 実リポジトリには、git が無視する Glide の profile（ログインを含む）が、利用者が移すまで残っている。`path:.` は無視された file も Nix store に写すので、実リポジトリでは `path:.` の代わりに、作業中の commit を `"git+file://$PWD?rev=$(jj log --no-graph -r @ -T commit_id)"` で指す。作業用の複製には profile がないので、`path:.` のままでよい。
- 違反が評価で止まることを示すときは、違反を一時的に書いて評価し、止まったら元に戻す（`jj diff` で戻ったことを確かめる）。示したものはテストとして残さない。

## Review Focus

1. tty の構成でも Host の選択（`enable`）は true のまま、GUI が要る Feature・Program の `active` は false になる。何も生成されず、エラーにもならない（Task 6・Task 11）。
2. Host などが `dotfiles.runtime.theme` や `dotfiles.features.<名前>.active` を書くと、評価が止まる（Task 5・Task 6）。
3. `drv-paths` は、評価に失敗した構成・欠けた構成・一覧にない構成があると、その名前を示して失敗する（Task 1）。
4. `common.nix` に Home にしかない option を書くと、NixOS と nix-darwin の評価が `does not exist` で止まる（Task 11）。
5. drvPath が変わるのは次の Task に限り、ほかの Task では変わらない。
   - list の並び: Task 7（NixOS・nix-darwin の base と、nix-hazkey の module の位置。起こりうる）、Task 10（wl-clipboard-rs）、Task 11（xwayland-satellite）、Task 21（geonkick）
   - 使われていない定義: Task 24（noctalia の `widget.osk`）
   - build 時の検証: Task 27（`niri validate`）、Task 30（`mpv.conf`）
   - Nix が渡す値を読む設定 file: Task 37（git・jujutsu の設定と nushell の `config.nu`）、Task 38（emacs の `init-paths.el`・`init-core.el` と nushell の `config.nu`）。どちらも home と nixos の 24 構成で、nix-darwin の 4 構成は Home Manager を含まないので変わらない
6. installer の契約は `dotfiles.paths.repository` を読み、installer の fixture が作る偽のリポジトリでも評価できる（Task 9）。
7. Host file が `dotfiles` 以外を書くと、file 名と鍵を示して評価が止まる。最上位の `mkIf`・`mkMerge` の中も、条件に関係なく止まる（Task 14）。
8. 上流の `programs.noctalia` を書くのは noctalia Program だけになる。Host のモニターごとの設定は、Program の `settings` を通る（Task 13）。
9. Host が要求のある Program・Feature を `false` にすると、定義の衝突ではなく、要求元と理由を並べた報告で評価が止まる（Task 18・Task 19）。
10. 要求は、要求元が `active` のときだけ入る。tty の構成には、GUI が要る Feature の要求が入らない（Task 16・Task 18）。
11. cli から外した Program も、ほかの Feature が要求していれば有効のまま残る（Task 20）。
12. Feature の module が `enable` を書くか、優先度を変えて `requestedBy` を書くと、file 名と path を示して評価が止まる。`mkIf` の中も、条件に関係なく止まる（Task 22）。
13. Feature が許されない上流を読み書きするか、Program が Feature や他の Program を、base が Feature や Program を読み書きすると、file 名と path を示して評価が止まる（Task 26）。Task 33 の後は allowlist がなく、例外はない。
14. `/persist` に残す directory は、項目も並びも変わらない（Task 25・Task 32）。
15. 生成した Niri の設定か `mpv.conf` が壊れていると、Home の build が失敗する（Task 27・Task 30）。
16. Host が Program の `settings` の鍵を 1 つ書くと、その値だけが変わり、ほかの鍵は Program の値のまま残る。list は全体が置き換わる（Task 35）。
17. `dotfiles.paths.repository` を変えると、glide・emacs・nushell・preservation・installer の契約が従う。`~/dotfiles` を直書きした所は残らない（Task 38）。
18. OSK の signal のコマンド、エディタのコマンド、flavor の対応が、それぞれ 1 か所にある（Task 36・Task 37・Task 40）。
19. `nix/tests/meta`・`nix/tests/behavior` の直下の `.nix` file は、手で並べなくても check になり、名前が `-vm` で終わるものだけが VM の組に入る。どちらも Linux だけで作る（Task 44）。
20. meta のテストの file（補助を含む）が `nix/modules/`・`nix/profiles/hosts/` の path を書くと、file と path を示して、meta の check がすべて評価で止まる（Task 45）。
21. Program と base の 2 つの file が統合しない上流の値を書くと、option と 2 つの module を示して評価が止まる。優先度は問わない。list・lines、attrset の別々の鍵、条件が false の `mkIf` の中は数えない（Task 47）。
22. check の drvPath は、名前が変わっても変わらない。変わるのは、Task 45 の installer の e2e テスト（fixture のリポジトリを作る derivation が変わる。中身は同じ）と、source を写すので commit ごとに変わる installer の ISO のテストだけ（Task 44・Task 45）。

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
15. noctalia Program は `mkProgram`（`gui = true`）で作り、「計画で決めたこと」2 の 3 つに加える。GUI が要り、今 gui の構成だけで有効だから（仕様の「GUI を必要とするもの」）。Program は `settings`（上流の `settings` の attrset の型）と `package`（noctaliaShell Feature から移す）を宣言し、上流の `programs.noctalia` を書く唯一の module になる。settings の中身は 2 段では Feature に残し、Feature が Program の `settings` に通常の優先度で書く。バーの項目が osk と ddc で変わり（Program は Feature を読めない）、項目を足す仕組みは 4.1 の寄与表で作るため。Feature が上流の `config.programs.noctalia` を読む所（avatar の path、`enable`、`systemd.enable`）は 4.3 まで残る。Feature が書いた値の 1 つを Host が変えると定義が衝突するのは、5 段で設定の上書きの方法を決めるまで変わらない（5 段の方法は「計画で決めたこと」33）。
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
23. nix-index-database も `mkProgram` で作る。自分で有効になるのをやめるのは 5 段なので、それまでは `always` に `enable = lib.mkDefault true` を書く（5 段は「計画で決めたこと」37）。
24. cli Feature の interface は `enable` だけとし、`programs.<名前>` は Home の実装が宣言する。要求する Program が Home にしかないため。要求の理由は `set dotfiles.features.cli.programs.<名前> = false to drop it from cli` とする。`base/cli.nix` の 2 つの NOTE は、一覧と一緒に移す。
25. Feature の書き込みの制限（Task 22）は `nix/lib/feature-module.nix` に置き、読み込みの関数が `features` の層の file を包む。
    - 止めるのは、`dotfiles.programs.<名前>.enable` と `dotfiles.features.<名前>.enable` の定義、優先度を変えた `requestedBy` の定義（要求の 1 つ、表の全体、それより上の段のどこを変えても）。Feature の下位の option（`dotfiles.features.media.mpv.enable` など）は止めない。
    - 包んだ module の `imports` も包む。path の module は、`key` と `_file` を path の文字列にする。同じ path を包まずに import する module があっても、1 回だけ読まれる。
    - Feature が自分の `active` の下で自分の `enable` を書いたときは、報告の前に無限再帰で止まる。
    - `features/impermanence`・`features/storage` は読み込みの関数を通らないので、包まない。4.3 で base に移る。
26. NixOS の prismlauncher は `preserveData` だけを持ち、`enable` がない。4.2 で preservation の寄与表に移すまで、今の形のままにする。
27. 寄与表の仕組み（Task 24）は `nix/lib/tables.nix` に置く。`tableOf`（項目ごとに `enable` を持つ表の型）、`enabled`（有効な項目）、`uniqueField`（有効な項目の 2 つ以上が同じ値を持つと止める assertion）の 3 つとし、`dotfiles.session` の `startup`・`binds`・`windowRules`・`barButtons` に使う。ほかの寄与表（`session.portals`、`mimeApps.defaultApplications`、`nixos.preservation`、`nixos.inputMethod.addons`）と登録表の項目は `enable` を持たない。寄与元の option で切れるため。
28. 表は base だけが宣言し、Feature と Program は表の file を import しない。読み込みの関数が base も読み込むので、実構成では要らない。import すると、その file は import した側の層として包まれ、上流を書く base の file が Feature の規則で止まる。手で組み立てるテストは、要る表を自分で import する。`base/impermanence`・`base/storage` は `nixos-bootstrap.nix` が読み込むので、包まない。preservation の表は、上流の `preservation` を書く file と分ける。bootstrap を読み込まないテスト（recovery-boot）でも、表に足す Program を評価できるようにするため。
29. 層の制限（Task 26）は `nix/lib/layer-module.nix` に置く。書き込みと宣言は assertion にして、違反をすべて並べる。読み取りは throw にして、最初の 1 つで止まる。

    | 層      | 書けない・宣言できない                                                                                                                                                    | 読めない                                                               |
    | ------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------- |
    | Feature | 「計画で決めたこと」25 のもの。`dotfiles` の外（`assertions`・`warnings`・`home.packages`・`environment.systemPackages` を除く。報告は `programs.mpv` のように 2 段まで） | `config` の `dotfiles` 以外、`osConfig`・`nixosConfig`・`darwinConfig` |
    | Program | `dotfiles.features`（書き込みも宣言も）、自分以外の `dotfiles.programs.*`                                                                                                 | `dotfiles.features`、自分以外の `dotfiles.programs.*`                  |
    | base    | `dotfiles.features`（書き込みも宣言も）、`dotfiles.programs.*`                                                                                                            | `dotfiles.features`、`dotfiles.programs`                               |

    - Program と base の書き込みは、仕様にはなかったが止める。`enable` の所有者は Host で、Program 同士の配線は Feature が行うと決めているため。今の違反は 0 件。
    - Program の「自分」は、`programs/` の下の directory の名前とする。
    - module の引数 `options` を通して値を読むことは止めない。今使っている module はない。
30. allowlist（Task 26）は `nix/lib/upstream-allowlist.nix` に、file の一覧として置く。残る違反は「Feature の上流の読み書き」の 1 種類なので、仕様の（file、規則）の組にはしない。上流を書かなくなった file か、存在しない file が載っていると止まる。Task 33 で 0 件になるので、7 段を待たずに仕組みごと消す。
31. Feature から移る option と消す option（`dotfiles.` と `features.` を省いて書く）。Host が使っているのは `autoRotation` の 2 つだけで、x86_64 の `nixos.nix` を直す。

    | 今の option                                       | 行き先                                                                        | Task |
    | ------------------------------------------------- | ----------------------------------------------------------------------------- | ---- |
    | `impermanence.enable`・`preservation.enable`      | 消す。どの NixOS 構成でも bootstrap が有効にしている                          | 25   |
    | NixOS の `programs.prismlauncher.preserveData`    | 消す。game Feature が preservation の寄与表に足す                             | 25   |
    | `aiTools.{claudeCode,codex}.*`（`enable` を除く） | `programs.{claude-code,codex}`                                                | 28   |
    | `aiTools.agentSkills.*`                           | 消す。codex Program が `agents/skills` を `~/.agents/skills` に置く           | 28   |
    | `dtm.{alsaTuning,buffer}.*`                       | `nixos.audio.{alsaTuning,buffer}`。既定では無効で、dtm が有効にする           | 29   |
    | `media.firefoxIntegration.*`                      | 消す。firefox Program が、同じ `ff2mpv-rust` を自分で登録している             | 30   |
    | `autoRotation.{monitor,pollingSensorName}`        | `programs.iio-niri`                                                           | 31   |
    | `sessionGui.greeter.tuigreet.*`                   | `programs.tuigreet`                                                           | 32   |
    | `desktopIntegration.termfilechooser.*`            | `programs.termfilechooser`                                                    | 33   |
    | `desktopIntegration.portal.selectedProviders`     | 消す。`session.portals`（portal の interface から Provider への対応）に替える | 33   |
    | `desktopIntegration.orgProtocol.emacsPackage`     | 消す。emacs Program の package を使う                                         | 33   |

32. `mpv.conf` の検証（Task 30）は、Home の `home.checks` に入れ、Linux だけで走らせる。Darwin の build の中で mpv が動くかを、この環境では確かめられないため。
33. 設定の上書き（Task 35）。
    - 補助関数は `nix/lib/settings.nix` の `defaults` 1 つとする。attrset でない値（derivation を含む）に `mkDefault` を付ける。list も 1 つの値として扱う。
    - Host が変える設定を持つ Program は、`settings` を上流の型の attrset の形で宣言し（既定値は `{ }`）、自分の値を `defaults` を通して `settings` に書き、`settings` を上流の option に渡す。Host が同じ鍵を書くと、その値だけが置き換わる。list は全体が置き換わる（利用者の判断）。
    - 使うのは、仕様が挙げた mpv・noctalia・claude-code・codex と、もう `settings` を持つ geonkick の 5 つ。ほかの Program に `settings` を足すのは、Host が要るようになってからにする。
    - mpv は、上流の型を module の引数 `options` から読む（「計画で決めたこと」29 のとおり、止めない）。
    - `defaults` のテストは書かない。meta のコードではないため（AGENTS.md）。Host の値が勝つことは、Task 35 で 1 回示す。
34. OSK の signal のコマンド（Task 36）は、wvkbd Program の directory の `signals.nix` に置く。signal を受ける service を作るのが wvkbd Program だから。NixOS の osk Feature は、この file を path で import し、fcitx5 の add-on の `ActivateCmd`・`DeactivateCmd` に使う。Program の directory からは `default.nix` だけが読み込まれるので、`signals.nix` が module として読まれることはない。層の制限が見るのは option の読み書きで、値を返す file の import は対象ではない。
35. エディタのコマンド（Task 37）は、emacs Program が `home.sessionVariables` の `EDITOR`・`VISUAL` に書くものだけにする（利用者の判断）。git と jujutsu はエディタを書かずに `VISUAL` を使い、nushell の `buffer_editor` も消して、nushell の既定（`VISUAL`、`EDITOR` の順）に任せる。git の `core.editor` と jujutsu の `ui.editor` は `VISUAL` より強いので、残すと直書きが勝つ。yazi の `edit` と nushell の `e` は、待たずに Emacs の tab で開く別のコマンドなので、そのままにする。環境変数のない起動での違いは、仕様の「振る舞いの変化」。
36. リポジトリの場所（Task 38）は、1.3 で残った直書きを `dotfiles.paths.repository` から作る（利用者の判断）。
    - glide Program は、`home.file` の鍵（home からの相対 path）を `lib.removePrefix` で作る。Home Manager は鍵から store の名前を作るので、鍵の文字列が同じなら drvPath も変わらない。
    - emacs Program は、`init-paths.el` に `my/dotfiles-repository` を足し、`init-core.el` の `trusted-content` がそれを使う。
    - nushell Program は、`DOTFILES_REPOSITORY` を `environmentVariables` に書く。読むのは `config.nu` の `u` だけなので、base の session 変数にはしない。`u` は、それと `~/.config/nix` だけを探す（`~/dotfiles/nix` には flake がない）。
    - `config.nu` は、エディタ・リポジトリ・壁紙の既定値を持たず、Nix が渡す環境変数だけを読む（利用者の判断）。壁紙は、base と nushell Program が渡す `WALLPAPER_DIR` をそのまま使う。`update-launcher-lock-safety` は `config.nu` をそのまま nushell に読ませるので、テストが `DOTFILES_REPOSITORY` を渡す。
    - installer は、`runtimePath` が `~/dotfiles` であることを確かめるのをやめる（利用者の判断）。`runtimePath` は契約が `dotfiles.paths.repository` から作り、場所の規則は組み立て（`nix/configurations/common.nix`）にだけ残る。
37. nix-index-database（Task 39）は、cli が要求すると有効になる（「計画で決めたこと」23 の続き）。全 Host が cli を有効にしているので、構成は変わらない。firefox の `addons.packages` の `defaultText` に、既定値にある `ublock-origin` を足す（仕様の監査の表）。
38. flavor の対応（Task 40）。glide と qutebrowser は、flavor が `latte` かどうかで light・dark を決めていた。Theme の対応を逆に引くので、2 つ目の情報源になる。noctalia と同じく `dotfiles.runtime.theme` を読む。試作の途中で見つけたもので、仕様の「移行」の 5 段と監査の表に書き足した。kitty は、仕様どおり今の対応（dark で Mocha）を保つ。
    - 範囲の外（利用者の判断）: Emacs・WezTerm・Neovim・Ghostty は、OS の外観に合わせて自分で色を切り替えるので、light と dark の flavor を自分の設定 file に書いている（Ghostty の dark は Mocha）。Alacritty は Macchiato に固定している。どれも Nix の Theme とは別の仕組みで、そろえると色が変わるものもあるので、扱わない。仕様の受入条件の「flavor の対応が 1 か所にある」も、これらには求めない（仕様の「Theme」）。
39. 範囲の外: NixOS の `base/impermanence/preservation.nix` は、`Downloads/awa` と `Downloads/media` を直書きしている。Home の `dotfiles.paths.workspaceRoot`・`mediaDirectory` の既定値と同じ場所だが、どちらも Home の option で NixOS からは読めず、仕様の「単一の情報源」の表にもない。5 段では扱わず、7 段で扱いを決める（「残りの段」）。決めたことは 47。
40. テストの置き場所と登録（Task 44）。
    - `nix/lib/test-tree.nix` が、群（`meta`・`behavior`）の directory の直下の `.nix` file を、`<群>-<file 名>` の check にする。下の directory とほかの file は補助で、check にならない。名前が `-vm` で終わる check は VM の組に入る（仕様の「テストの置き場所・登録・名前」）。
    - テストの file は関数で、`nix/checks.nix` が渡す引数のうち、自分が名前を挙げたものだけを受け取る（`builtins.functionArgs`）。手で並べていたときの、check ごとの引数の渡し方をなくすため。
    - 群のテストは Linux だけで作る（利用者の判断。理由は仕様）。今は Darwin でも作っている 5 つ（deployment-model と meta の 4 つ）を、Darwin では作らなくなる。どれも評価だけのテストで、Linux で作る deployment-model も Darwin の target を評価する。
    - meta の 4 つ（`meta-constructors`・`meta-host-files`・`meta-layer-modules`・`meta-tables`）も directory から作る（「計画で決めたこと」17 の続き）。名前は変わらない。
    - derivation の名前（`deployment-model-test` など）は変えない。新しいテストの derivation は、check と同じ名前にする。
41. check の名前と file の移動（Task 43・Task 44）。

    | 今の check                  | 新しい check                     | file（`nix/tests/` から）                                                                  |
    | --------------------------- | -------------------------------- | ------------------------------------------------------------------------------------------ |
    | bootstrap                   | meta-bootstrap                   | `nixos/bootstrap.nix` → `meta/bootstrap.nix`                                               |
    | ci-contract                 | meta-ci-contract                 | `nixos/ci.nix` → `meta/ci-contract.nix`                                                    |
    | deployment-identity-vm      | meta-deployment-identity-vm      | `nixos/deployment-identity-vm.nix` → `meta/deployment-identity-vm.nix`                     |
    | deployment-model            | meta-deployment-model            | `system/deployment.nix` → `meta/deployment-model.nix`                                      |
    | facter-readiness            | meta-facter-readiness            | `nixos/readiness.nix` → `meta/facter-readiness.nix`                                        |
    | installer-e2e               | meta-installer-e2e-vm            | `installer/e2e.nix` → `meta/installer-e2e-vm.nix`                                          |
    | installer-fixture           | meta-installer-fixture           | `installer/fixture-contract.nix` → `meta/installer-fixture.nix`                            |
    | installer-iso               | meta-installer-iso               | `installer/iso.nix` → `meta/installer-iso.nix`                                             |
    | installer-runtime           | meta-installer-runtime           | `installer/runtime.nix` → `meta/installer-runtime.nix`                                     |
    | impermanence-vm             | behavior-impermanence-vm         | `nixos/impermanence-vm.nix` → `behavior/impermanence-vm.nix`                               |
    | root-device                 | behavior-root-device             | `nix/checks.nix` の中 → `behavior/root-device.nix`（`nixos/root-device.py` も移す）        |
    | desktop-integration-wrapper | behavior-termfilechooser-wrapper | `home/desktop-integration-wrapper.nix` → `behavior/termfilechooser-wrapper.nix`（Task 43） |

    - installer の補助（`facter.json`・`fake-nix.sh`・`fixture.nix`・`run.sh`・`target.nix`）は、`meta/installer/` に移す。
    - installer-iso は `self` を受け取り、`self.outPath` を自分で source にする（今は `nix/checks.nix` が渡す）。deployment-model は、引数の名前を `nix/checks.nix` の名前（`deploymentNixosTargetEntries`・`deploymentDarwinTargetEntries`）にそろえる。
    - CI の生成（`nix/ci/default.nix`）と ci-contract の期待は、e2e の check の名前を直す。workflow は `render-workflows` で作り直す。
42. 境界の検査（Task 45、利用者の判断）。
    - `test-tree.nix` は、群ごとに `forbidden`（directory の list）を取る。meta は `nix/modules`・`nix/profiles/hosts` で、behavior にはない。
    - 群の `.nix` file（補助を含む）から、上へ向かう相対 path（`../` で始まるもの）を読み、file の directory から解いて、`forbidden` の下にあれば違反とする。文字列やコメントの中も数える。import だけを見分けるには Nix の構文を解くことになるので、多めに止めるほうを選んだ。
    - 違反があると、その群の check がすべて、file と path を並べた error で止まる。
    - 境界を越えていた 4 つを直す。bootstrap は installer の fixture の `facter.json` を、ci-contract は fixture の Host（`nix/tests/fixtures/hosts`）を使う。facter-readiness は、実 Host を読む 6 つの assert（aarch64-linux-a の既定の deployment、parallels・qemu の `facterReady`、qemu の target の一覧）を消す（仕様の「守られなくなる性質」）。installer の fixture は、bootstrap の構成が読む file を、組み立ての一覧 `nix/configurations/nixos-bootstrap-files.nix` から写す。
    - 一覧から漏れた file は、e2e テスト（VM）でしか見つからない。fixture の check（`meta-installer-fixture`）は、source の closure を作るだけだから。
    - 全実構成を見る deployment-model は、構成を引数で受け取るので、境界に触れない（仕様）。
43. fcitx5 の入力メソッド（Task 46、利用者の判断）。今は base が既定の入力メソッドと 1 つ目の項目を `mkDefault` で書き、hazkey Program がそれを上書きしているので、Task 47 の検査で止まる。base の inputMethod に `inputMethods`（キーボードの後に並ぶ入力メソッドの list。最初が既定）を足し、base が `[ "skk" ]` を書く。hazkey Program は `lib.mkBefore [ "hazkey" ]` で足す。`Groups/0` の `DefaultIM` と項目は、base がこの list から作る。Program が base の option に書くのは、ほかの寄与表と同じく層の規則に合う。
44. 上流の値の書き手の検査（Task 47、利用者の判断）。決めたことは、仕様の「上流の値の書き手」。
    - 仕組みは `nix/lib/upstream-writers.nix` に置く。包む関数（`layer-module.nix`）が、Program と base の module の定義を `dotfiles.meta.upstreamWrites` に記録し、検査の module を import する。
    - 型のたどり方: `listOf`・`separatedString`（`lines`）・`deferredModule` は数えない。`attrsOf`・`lazyAttrsOf`・`anything`・`attrs` は鍵ごとに数える。submodule（freeform の型を含む）と `nullOr`・`either`・`coercedTo` は中をたどる。ほかの型は 1 つの値と数える。
    - 報告は、`<option> is written by Program module '<file>' and base module '<file>'; a value that does not merge has one owner.` の形にする（module は名前順）。
45. termfilechooser のラッパー（Task 43、利用者の判断）。
    - `nix/modules/home/programs/termfilechooser/wrapper.nix` は、`{ lib, pkgs }` と `{ package, fileManager, terminal }` を取り、今と同じ中身のラッパーを返す。Program もテストもこれを呼び、構成の drvPath は変わらない。
    - ラッパーは `writeShellScript` のままにする。`writeShellApplication` にするのは、仕様の「振る舞いの変化」。
    - テストは、上流の Yazi のラッパー（shebang を sandbox で動くものに替える）と、偽の Terminal・Yazi を渡す。4 つの mode で、引数と選んだ path の受け渡しを確かめる。今のテストの option の値の確認と、Terminal ごとのコマンド（kitty・alacritty・wezterm）で動かす確認は消す（仕様。kitty の部分も消すのは利用者の判断）。
    - 消したテストだけが使っていた `nix/tests/home/{desktop-integration-fixture,stand-in-program}.nix` と、`nix/checks.nix` の `catppuccin` の引数も消す。
46. 範囲の外: CI の生成（`nix/ci/default.nix`）の Darwin の job は、Host の名前（`aarch64-darwin-a`）を直書きしている。ci-contract は Darwin の job を確かめない（今も同じ）ので、Host の名前が変わっても check では気づけない。6 段では扱わず、7 段で扱いを決める（「残りの段」）。決めたことは 48。
47. 作業場所とメディアの場所（Task 49、利用者の判断。39 の扱い）。
    - Home の `dotfiles.paths.downloads`・`mediaDirectory`・`workspaceRoot` の宣言を、shared の `nix/modules/shared/base/paths.nix` に移す。`downloads` は、リポジトリの場所と同じく組み立て（`nix/configurations/common.nix`）が、構成の account の home ディレクトリから書く（`<home>/Downloads`）。`mediaDirectory`・`workspaceRoot` の既定値は今と同じ（`downloads` の下の `media`・`awa`）。
    - NixOS の preservation は、リポジトリの場所と同じく、`workspaceRoot`・`mediaDirectory` を home ディレクトリからの相対 path にして永続化する。
    - Home の残りの path（org・壁紙・スクリーンショット）と session 変数は、Home の `paths.nix` に残す。
    - 組み立てを通らずに NixOS の構成を作るテスト（`dotfiles.paths.repository` を自分で書くもの）は、`downloads` も書く。
    - 仕様の「単一の情報源」の表に、作業場所とメディアの場所を足す。
48. CI の Darwin の job の Host（Task 50、利用者の判断。46 の扱い）。
    - `nix/ci/default.nix` は、system が Darwin の Host を registry から名前順に並べ、最初の Host を代表にする。代表の Host の darwin と home の既定の構成を build するのは今と同じ。今の実 Host では代表は `aarch64-darwin-a` のままなので、workflow は変わらない。
    - Darwin の Host がない registry では、Darwin の job を作る評価が、理由を書いて止まる。
    - ci-contract は、偽の registry で Darwin の job のコマンドを確かめる。Darwin の Host が 2 つあるときは名前が前の Host を選ぶこと、1 つもないときは止まることも確かめる。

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

- [x] **Step 1: 止めて、利用者に全体の check を頼む。** `time nix flake check --no-update-lock-file path:.` の結果と経過時間を報告してもらう。
- [x] **Step 2:** 結果と経過時間を「記録」に書き、「実装時の変更」を見直す。4 段の Task を、この計画の続きとして書く（「残りの段」）。
- [x] **Step 3: Commit** `jj commit -m "docs: record step 3 of the structural consistency migration"`

## 4 段

この段の Task は、作業用の複製で最後まで試作してから書いた（「実装時の変更」の Task 23）。見込みの drvPath の違いは、試作で見たもの。

### Task 24: 寄与表と登録表

**Files:**

- Create: `nix/lib/tables.nix`、`nix/tests/meta/tables.nix`（check の名前は `meta-tables`）
- Create: `nix/modules/home/base/providers.nix`（`browserProviders`・`portalProviders`・`terminalProviders` の宣言を、`features/desktop-integration/{browser,portal}.nix` と `features/terminal.nix` から移す）
- Modify: `nix/modules/home/base/session.nix`（表の型を `tables.nix` で作り、`barButtons` と重複キーの報告を足す）、`nix/modules/home/programs/niri/default.nix`（重複キーの assertion を消す）
- Modify: `nix/modules/home/features/{noctalia-shell,osk}.nix`（osk がバーのボタンを表に足し、noctaliaShell が表からバーを作る）
- Modify: `nix/modules/shared/features/desktop-integration.nix`（`browser.provider` の選択肢を列挙する）、`nix/modules/home/programs/{firefox,glide,qutebrowser}/default.nix`（型の再宣言を消す）、Linux の 2 つの Host の `{common,home}.nix`（`browser.provider` を `common.nix` に移す）
- Modify: `nix/checks.nix`（`nonVm` に `meta-tables` を足す）、`nix/tests/home/{desktop-integration-fixture,session-gui}.nix`（`base/providers.nix` を import する）
- Modify: `docs/superpowers/specs/2026-12-02-session-contributions-design.md`（重複キーを止めるのが Niri Program ではなくなるという注）

**Interfaces:**

- `nix/lib/tables.nix` は「計画で決めたこと」27。報告の例: `dotfiles.session.binds has the same key in more than one item (Mod+Space: browser, launcher); set enable = false on all but one of them, or change the key.`
- `dotfiles.session.barButtons.<名前> = { enable; glyph; tooltip; command; }`（Home）。
- `dotfiles.features.desktopIntegration.browser.provider : nullOr (enum [ "firefox" "glide" "qutebrowser" ])`。既定値は null。全 target で宣言する。
- テストは、2 つの module が項目を足す偽の表で、次を確かめる。有効な項目が名前順に並ぶ。Host が 1 つを切り、別の 1 つの値を変えられる。同じ値の項目が 2 つあると報告する（文の全体を比べる）。値が違うとき、片方が切られているときは報告しない。
- 見込みの drvPath の違い: aarch64-linux の gui（`home/*` 2 つ、`nixos/*` 4 つ）だけ。noctalia の `config.toml` から、使われていない `widget.osk` の定義が消える。今は osk を使わない Host にも定義だけが入り、バーには出ていない。

- [x] **Step 1: テストを書く**
- [x] **Step 2:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.meta-tables` — Expected: FAIL（`nix/lib/tables.nix` がない）
- [x] **Step 3: 実装する**
- [x] **Step 4:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.meta-tables` — Expected: PASS
- [x] **Step 5:** `record t24`、`compare t22 t24` — Expected: 上の 6 つだけが違う。`explain` で home と nixos を 1 つずつ見て、違いが `widget.osk` だけであることを確かめる
- [x] **Step 6: 重複キーを 1 回示す。** `nix/profiles/hosts/x86_64-linux-a/home.nix` に `dotfiles.session.binds.terminal.key = "Mod+Space";` を一時的に足し、gui の Home 構成の `activationPackage.drvPath` を評価する — Expected: `Mod+Space` と 2 つの項目の名前を示して止まる。元に戻す
- [x] **Step 7:** check を 1 つずつ build する: `session-gui-home`、`desktop-integration-home`、`desktop-integration-mime`、`desktop-integration-wrapper`、`media-home`、`session-gui-hosts`、`desktop-integration-hosts` — Expected: PASS
- [x] **Step 8: Commit** `jj commit -m "refactor(home): declare the contribution and Provider tables in base"`

### Task 25: preservation の寄与表と、impermanence・storage

**Files:**

- Create: `nix/modules/nixos/base/preservation.nix`（寄与表の宣言だけ）
- Move: `nix/modules/nixos/features/{impermanence,storage}/` → `nix/modules/nixos/base/`
- Modify: `nix/modules/nixos/base/impermanence/{impermanence,preservation}.nix`（`enable` を消す。寄与表を読み、`"dotfiles"` を `dotfiles.paths.repository` から作る。「計画で決めたこと」13）
- Modify: `nix/configurations/nixos-bootstrap.nix`（2 つの `enable` を消す。契約の impermanence の確認は、`enable` の代わりに reset service があることを見る）
- Modify: `nix/modules/nixos/features/game.nix`（PrismLauncher のデータを寄与表に足す）
- Delete: `nix/modules/nixos/programs/prismlauncher/default.nix`、`nix/tests/nixos/game.nix`（`game-nixos`）
- Modify: 移した file を使う `nix/checks.nix`、`nix/installer/script.nix`、`nix/tests/installer/fixture.nix`（`base/preservation.nix` も写す）、`nix/tests/nixos/{impermanence,impermanence-vm,storage-provisioning}.nix`、`nix/tests/nixos/root-device.py`

**Interfaces:**

- `dotfiles.nixos.preservation.directories`（上流の `preserveAt.<path>.directories` の項目）と `userDirectories`（primary account の home からの相対 path）。どちらも list。この表だけを宣言する file に置く（「計画で決めたこと」28）。
- 見込みの drvPath の違い: ない。

- [x] **Step 1: 実装する**
- [x] **Step 2:** Run: `rg -n 'nixos/features/(impermanence|storage)|features\.(impermanence|preservation)|preserveData' nix README.org` — Expected: 何も出ない
- [x] **Step 3:** `record t25`、`compare t24 t25` — Expected: 違いがない
- [x] **Step 4:** check を 1 つずつ build する: `bootstrap`、`impermanence`、`storage-provisioning`、`root-device`、`installer-fixture`、`installer-runtime`、`session-gui-nixos`、`recovery-boot` — Expected: PASS。`nix eval --no-update-lock-file --raw path:.#checks.x86_64-linux.impermanence-vm.drvPath` は、Task 24 の commit と同じ値
- [x] **Step 5: Commit** `jj commit -m "refactor(nixos): move impermanence and storage to base"`

### Task 26: 層の制限

**Files:**

- Create: `nix/lib/layer-module.nix`（`nix/lib/feature-module.nix` を置き換える）、`nix/lib/upstream-allowlist.nix`（下の 15 個）、`nix/tests/meta/layer-modules.nix`（check の名前は `meta-layer-modules`。`feature-modules.nix` のケースを引き継ぐ）
- Delete: `nix/lib/feature-module.nix`、`nix/tests/meta/feature-modules.nix`
- Modify: `nix/lib/module-tree.nix`（Feature・Program・base を、それぞれの層の規則で包む）、`nix/home/default.nix`（`./base.nix` を base として包む）、`nix/checks.nix`

**Interfaces:**

- 止めるものと報告の仕方は「計画で決めたこと」29、allowlist は 30。
- 書き込みと宣言の報告の例（assertion。すべての違反が並ぶ）
  - `Feature module '<file>': programs.mpv is written; move it to a Program or to base.`
  - `Program module '<file>': dotfiles.features.media is declared.`
  - `Program module '<file>': dotfiles.programs.firefox is written; only Hosts and Features write it.`
- 読み取りの error の例（throw。最初の 1 つで止まる）
  - `Feature module '<file>' reads config.home; a Feature reads only dotfiles.`
  - `Program module '<file>' reads dotfiles.features.media; a Program reads no Feature and no other Program.`
  - `base module '<file>' reads dotfiles.programs.mpv; base reads no Feature and no Program.`
- allowlist に載せる file（15 個）: Home の `features/{ai-tools,dtm,media,noctalia-shell}.nix`・`features/ai-tools/{claude-code,codex,mcp}.nix`・`features/desktop-integration/{mime-apps,org-protocol,portal,termfilechooser}.nix`、NixOS の `features/{auto-rotation,dtm,osk,session-gui}.nix`
- テストは、Task 22 のケースに次を足す。
  - 通る: Feature が `home.packages`・`assertions` を書く（`mkForce` も）、ほかの Feature と Program の option を読む。Program が自分の entry と上流を読み書きする。Feature を読み込まない評価でも Program が動く。base が上流を読み書きする。
  - 報告する: Feature が上流を書く（`mkIf false` の中も）。Program がほかの Program・Feature を書く、`imports` の中で Feature に option を宣言する。base が Program を書く。
  - 止まる（`builtins.tryEval`。包まない module は評価できることも確かめる）: Feature が上流・`osConfig` を読む。Program が Feature・ほかの Program を読む。base が Program・Feature を読む。
  - allowlist: 載っている file は上流を読み書きできる。上流を書かない file と、存在しない file が載っていると止まる。
- 見込みの drvPath の違い: ない。

- [x] **Step 1: テストを書く**
- [x] **Step 2:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.meta-layer-modules` — Expected: FAIL（`nix/lib/layer-module.nix` がない）
- [x] **Step 3: 実装する**
- [x] **Step 4:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.meta-layer-modules` — Expected: PASS
- [x] **Step 5:** `record t26`、`compare t25g t26` — Expected: 違いがない
- [x] **Step 6: 違反を 1 回ずつ示す。** 次を一時的に足し、x86_64 の gui の Home 構成の `activationPackage.drvPath` を評価する。済んだら元に戻す。
  - 書き込みと宣言（1 回の評価）: Home の `features/game.nix` の実装に `programs.fd.hidden = true;`、`programs/fd/default.nix` に `imports = [ { options.dotfiles.features.game.sample = lib.mkEnableOption "sample"; } ];` を足す。`programs/fd/default.nix` の実装と `base/paths.nix` の両方に、`dotfiles.programs.bottom.enable = lib.mkDefault true;` と `dotfiles.features.game.enable = lib.mkDefault true;` も足す — Expected: 6 つの違反が、file 名と path とともに並ぶ
  - 読み取り（1 つずつ評価する）: `features/game.nix` が `config.home.homeDirectory` を、`programs/fd/default.nix` が `config.dotfiles.features.game.active` か `config.dotfiles.programs.bottom.active` を、`base/paths.nix` が `config.dotfiles.features.game.active` か `config.dotfiles.programs.fd.active` を読む — Expected: 5 つとも、file 名と読んだ path を示して止まる
- [x] **Step 7:** check を 1 つずつ build する: `meta-constructors`、`session-gui-home`、`desktop-integration-home`、`deployment-model`、`session-gui-hosts`、`desktop-integration-hosts` — Expected: PASS
- [x] **Step 8: Commit** `jj commit -m "feat(lib): restrict what Features, Programs and base read and write"`

### Task 27: noctalia の設定と `niri validate`

**Files:**

- Modify: `nix/modules/home/programs/noctalia/default.nix`（settings の中身、avatar-sync の unit、`ddc.enable` を Feature から移す）、`nix/modules/home/features/noctalia-shell.nix`（Program の要求、`ddcutil`、session への寄与だけを残す）
- Modify: `nix/modules/home/programs/niri/default.nix`（生成した設定を build の中で `niri validate` に通す。設定の配布を見る assertion を消す）
- Modify: `nix/lib/upstream-allowlist.nix`（`noctalia-shell.nix` を消す）
- Delete: `nix/tests/home/session-gui.nix`（`session-gui-home`）
- Modify: `nix/checks.nix`、`nix/tests/system/session-gui.nix`（assertion だけを見る `relevantAssertions`・`assertContracts` を消す。実構成の assertion は `build-*` がすべて評価する）
- Modify: `docs/superpowers/specs/2026-12-02-session-contributions-design.md`（3 か所の注。設定の配布を見る assertion がなくなる。noctaliaShell の寄与の条件が、Feature が有効なことだけになる。非目標の `niri validate` が、テストではなく全構成の build で走る）

**Interfaces:**

- `dotfiles.programs.noctalia.ddc.enable`。noctaliaShell が `mkDefault` で、自分の `ddc.enable` を写す。
- 今は、上流の `programs.noctalia` が無効なら session に寄与せず、上流の systemd の service を使うなら startup に足さない。どちらの場合も実構成にない。無効にすると要求の報告で止まり、service を使う option は Program にないので、2 つの条件を消す。
- 見込みの drvPath の違い: gui の `home/*` 4 つと `nixos/*` 6 つ（Linux）だけ。`niri-config` の build に、`niri` の入力と検証の段階が入る。noctalia の移動では何も変わらない。

- [x] **Step 1: 実装する**
- [x] **Step 2:** `record t27`、`compare t26 t27` — Expected: 上の 10 個だけが違う。`explain` で x86_64 と aarch64 の home と nixos を 1 つずつ見て、違いが `niri-config` の検証だけであることを確かめる
- [x] **Step 3: 検証が止めることを 1 回示す。** `nix/profiles/hosts/x86_64-linux-a/home.nix` に `dotfiles.session.binds.terminal.key = "Mod+NoSuchKey";` を一時的に足し、gui の Home 構成を build する — Expected: 評価は通り、`niri-config` の build が `niri validate` の error で失敗する。元に戻す
- [x] **Step 4:** check を 1 つずつ build する: `desktop-integration-home`、`desktop-integration-mime`、`desktop-integration-wrapper`、`session-gui-hosts` — Expected: PASS。gui の Home 構成を 1 つ build し、生成した `config.kdl` の中身が前と同じことを確かめる
- [x] **Step 5: Commit** `jj commit -m "refactor(noctalia): move the settings to the Program"`

### Task 28: aiTools

**Files:**

- Move: `nix/modules/home/features/ai-tools/{claude-code,codex,mcp}.nix` → `nix/modules/home/programs/{claude-code,codex,mcp}/default.nix`（`mkProgram` で作る）
- Modify: `nix/modules/home/features/ai-tools.nix`（3 つの Program と gh の要求だけにする）、`nix/lib/upstream-allowlist.nix`（4 つを消す）

**Interfaces:**

- `dotfiles.features.aiTools.{claudeCode,codex}.enable` は、要求のスイッチとして残る（既定値は true）。ほかの option（package・context・settings・acp・serena の context）は、`dotfiles.programs.{claude-code,codex}` に移る。
- `agentSkills.*` は消し、codex Program が `agents/skills` を `~/.agents/skills` に置く。Codex を要求しなければ置かれなくなるが、今そうする Host はない。
- 見込みの drvPath の違い: ない。

- [x] **Step 1: 実装する**
- [x] **Step 2:** `record t28`、`compare t27 t28` — Expected: 違いがない
- [x] **Step 3:** check を 1 つずつ build する: `deployment-model` — Expected: PASS
- [x] **Step 4: Commit** `jj commit -m "refactor(ai-tools): move the agents to Programs"`

### Task 29: dtm

**Files:**

- Modify: `nix/modules/home/programs/reaper/default.nix`（`packages` を足す）、`nix/modules/home/features/dtm.nix`（`programs.reaper.packages` の代わりに、Program の option に書く）
- Modify: `nix/modules/nixos/base/audio.nix`（`alsaTuning`・`buffer` を足す）、`nix/modules/nixos/features/dtm.nix`（2 つを有効にし、`services.pipewire` を書かない）、`nix/modules/shared/features/dtm.nix`（`jack.enable` の説明）
- Modify: `nix/lib/upstream-allowlist.nix`（2 つを消す）
- Delete: `nix/tests/home/dtm.nix`（`dtm-home`）、`nix/tests/nixos/dtm.nix`（`dtm-nixos`）
- Modify: `nix/checks.nix`、`nix/flake/{checks,default}.nix`（dtm-home に渡していた `reaper-flake` を消す）

**Interfaces:**

- `dotfiles.nixos.audio.alsaTuning.{enable,periodSize,headroom}` と `buffer.{enable,defaultRate,allowedRates,quantum,minQuantum,maxQuantum}`。既定では無効で、dtm が 2 つの `enable` を `mkDefault true` にする。数値の既定値は、今の `dtm.{alsaTuning,buffer}` と同じ。
- dtm の NixOS 側は、`services.pipewire.enable` と `audio.enable` を書かなくなる。1 つ目は base audio が有効にし、2 つ目は、ALSA か PulseAudio の互換が有効なら上流が有効にするため。
- 見込みの drvPath の違い: ない。

- [x] **Step 1: 実装する**
- [x] **Step 2:** `record t29`、`compare t28 t29` — Expected: 違いがない
- [x] **Step 3:** check を 1 つずつ build する: `deployment-model`、`session-gui-hosts` — Expected: PASS
- [x] **Step 4: Commit** `jj commit -m "refactor(dtm): write PipeWire and REAPER through their owners"`

### Task 30: media と `mpv.conf` の検証

**Files:**

- Create: `nix/modules/home/base/mime-apps.nix`（既定のアプリの寄与表。上流の `xdg.mimeApps` を書く）
- Modify: `nix/modules/home/features/media.nix`（既定のアプリを寄与表に足し、`firefoxIntegration` を消す）、`nix/modules/home/programs/mpv/default.nix`（`home.checks` に `mpv-conf-check` を足す）
- Modify: `nix/lib/upstream-allowlist.nix`（`media.nix` を消す）
- Delete: `nix/tests/home/media.nix`（`media-home`）
- Modify: `nix/checks.nix`、`nix/tests/home/desktop-integration-fixture.nix`（`base/mime-apps.nix` を import する）

**Interfaces:**

- `dotfiles.mimeApps.defaultApplications`（型は上流と同じ）。1 つでもあれば `xdg.mimeApps.enable` を true にする。
- `firefoxIntegration` は「計画で決めたこと」31、`mpv.conf` の検証は 32。
- 見込みの drvPath の違い: Linux の `home/*` 8 つと `nixos/*` 12 個。home-manager-generation の build に `mpv-conf-check` が入る。Darwin は変わらない。

- [x] **Step 1: 実装する**
- [x] **Step 2:** `record t30`、`compare t29 t30` — Expected: 上の 20 個だけが違う。`explain` で、x86_64 と aarch64 の home と nixos を 1 つずつ見て、違いが `mpv-conf-check` だけであることを確かめる
- [x] **Step 3: 検証が止めることを 1 回示す。** `nix/modules/home/programs/mpv/default.nix` の `config` に、mpv の知らない option（`no-such-option = "yes"`）を一時的に足し、Home 構成を build する — Expected: 評価は通り、`mpv-conf-check` が option の名前を出して失敗する。元に戻す
- [x] **Step 4:** check を 1 つずつ build する: `desktop-integration-home`、`desktop-integration-mime`、`desktop-integration-wrapper`、`desktop-integration-hosts` — Expected: PASS
- [x] **Step 5: Commit** `jj commit -m "refactor(media): add the default applications through base"`

### Task 31: autoRotation と osk

**Files:**

- Create: `nix/modules/nixos/programs/iio-niri/default.nix`
- Modify: `nix/modules/nixos/features/auto-rotation.nix`（iio-niri の要求だけにする）、`nix/profiles/hosts/x86_64-linux-a/nixos.nix`（`monitor`・`pollingSensorName` を `dotfiles.programs.iio-niri` に移す）
- Modify: `nix/modules/nixos/base/input-method.nix`（`addons` の寄与表を足す）、`nix/modules/nixos/features/osk.nix`（`i18n.inputMethod.fcitx5` の代わりに、寄与表に足す）
- Modify: `nix/lib/upstream-allowlist.nix`（2 つを消す）、`nix/checks.nix`
- Delete: `nix/tests/nixos/auto-rotation.nix`（`auto-rotation`）

**Interfaces:**

- `dotfiles.programs.iio-niri.monitor : nonEmptyStr`（既定値なし。書かないと、`monitor` に値がないという error で止まる）、`pollingSensorName : nullOr (strMatching "[A-Za-z0-9_.-]+")`。今の 2 つの assertion は、この型になる。
- `dotfiles.nixos.inputMethod.addons.<名前> = { package; globalSection; }`
- 見込みの drvPath の違い: ない。

- [x] **Step 1: 実装する**
- [x] **Step 2:** `record t31`、`compare t30 t31` — Expected: 違いがない
- [x] **Step 3:** check を 1 つずつ build する: `session-gui-nixos`、`deployment-model` — Expected: PASS
- [x] **Step 4: Commit** `jj commit -m "refactor(nixos): move iio-niri and the input method add-on to their owners"`

### Task 32: NixOS の session と Greeter

**Files:**

- Create: `nix/modules/nixos/programs/{niri,noctalia-greeter,tuigreet}/default.nix`
- Modify: `nix/modules/nixos/features/session-gui.nix`（session と Greeter の Program を要求し、session の情報を Greeter に渡す）、`nix/modules/nixos/base/impermanence/preservation.nix`（noctalia-greeter の項目を、Program が寄与表に足す形に替える）
- Modify: `nix/lib/upstream-allowlist.nix`（`session-gui.nix` を消す）、`nix/checks.nix`
- Delete: `nix/tests/nixos/session-gui.nix`（`session-gui-nixos`）
- Modify: `nix/tests/nixos/recovery-boot.nix`（3 つの Program と `base/preservation.nix` を import する）

**Interfaces:**

- niri Program（NixOS）は、読み取り専用の `session.desktopName`・`session.command` を持つ。sessionGui がそれを読み、選んだ Greeter の Program（`noctalia-greeter.defaultSession`、`tuigreet.sessionCommand`）に `mkDefault` で書く。
- `sessionGui.greeter.tuigreet.*` は、tuigreet Program の option（`package`・`user`）に移る。`user` が存在することを確かめる assertion は残す（自分の option の値の確認）。
- 見込みの drvPath の違い: ない。`/persist` の項目の並びも変わらない。

- [x] **Step 1: 実装する**
- [x] **Step 2:** `record t32`、`compare t31 t32` — Expected: 違いがない
- [x] **Step 3: 使っていない tuigreet も 1 回評価する。** x86_64 の gui の NixOS 構成に `dotfiles.features.sessionGui.greeter.backend = lib.mkForce "tuigreet";` を一時的に足して、`config.system.build.toplevel.drvPath` を評価する — Expected: 評価が通る。元に戻す
- [x] **Step 4:** check を 1 つずつ build する: `recovery-boot`、`deployment-model`、`session-gui-hosts` — Expected: PASS
- [x] **Step 5: Commit** `jj commit -m "refactor(session-gui): move the NixOS session and greeters to Programs"`

### Task 33: desktopIntegration

**Files:**

- Create: `nix/modules/home/programs/termfilechooser/default.nix`、`nix/modules/home/programs/niri/portals.nix`、`nix/modules/home/features/desktop-integration/file-chooser.nix`
- Delete: `nix/modules/home/features/desktop-integration/{portal,termfilechooser}.nix`
- Modify: `nix/modules/home/base/session.nix`（`portals` を足す）、`nix/modules/home/features/desktop-integration/{mime-apps,org-protocol}.nix`、`nix/modules/home/features/desktop-integration.nix`、`nix/modules/home/programs/{emacs,niri,yazi}/default.nix`（org-protocol の desktop entry、`portals.nix` の import、読み取り専用の `package`）
- Delete: `nix/lib/upstream-allowlist.nix`。`nix/lib/layer-module.nix` と `nix/tests/meta/layer-modules.nix` から allowlist の仕組みを消す（「計画で決めたこと」30）
- Delete: `nix/tests/home/{desktop-integration,desktop-integration-mime,stub-portal-provider}.nix`（`desktop-integration-home`・`desktop-integration-mime`）
- Modify: `nix/checks.nix`、`nix/flake/{checks,default}.nix`（desktop-integration-home に渡していた `glide` を消す）、`nix/tests/home/{desktop-integration-fixture,desktop-integration-wrapper}.nix`（emacs と termfilechooser の実物の Program を使う）、`nix/tests/system/desktop-integration.nix`（assertion だけを見る `assertContracts` と、`portal.selectedProviders` の 2 つの確認を消す。生成した file の中身は今どおり確かめる）

**Interfaces:**

- `dotfiles.session.portals : attrsOf str`。portal の interface から、session が使う Provider（`dotfiles.portalProviders` の名前）への対応。niri Program が、選ばれた Provider を登録し、`niri-portals.conf` を書く。
- termfilechooser Program は `package`・`fileManager.package`・`terminal.{package,command}` を持ち、自分を `portalProviders` に登録する。desktopIntegration が、Yazi の package と、terminal が選んだ Terminal のコマンドを `mkDefault` で書く。
- emacs Program の `orgProtocol.enable` が、org-protocol の desktop entry を作る。
- なくなる option: `desktopIntegration.portal.selectedProviders`（`session.portals` が代わり）、`desktopIntegration.orgProtocol.emacsPackage`（emacs Program の package を使う）。`desktopIntegration.termfilechooser.*` は Program に移る。
- 見込みの drvPath の違い: ない。

- [x] **Step 1: 実装する**
- [x] **Step 2:** Run: `rg -n 'allowlist' nix` — Expected: 何も出ない
- [x] **Step 3:** `record t33`、`compare t32 t33` — Expected: 違いがない
- [x] **Step 4:** check を 1 つずつ build する: `meta-layer-modules`、`desktop-integration-wrapper`、`deployment-model`、`session-gui-hosts`、`desktop-integration-hosts` — Expected: PASS
- [x] **Step 5: Commit** `jj commit -m "refactor(desktop-integration): move the portal and MIME settings to their owners"`

### Task 34: 4 段の締め

- [x] **Step 1: 止めて、利用者に全体の check を頼む。** `nix flake check --no-update-lock-file path:.` の結果を報告してもらう。Task 25 が installer の e2e の fixture を変えるので、e2e の ISO と VM テストの作り直しが入る。
- [x] **Step 2:** 結果を「記録」に書き、「実装時の変更」を見直す。5 段の Task を、この計画の続きとして書く（「残りの段」）。
- [x] **Step 3: Commit** `jj commit -m "docs: record step 4 of the structural consistency migration"`

## 5 段

この段の Task は、作業用の複製で最後まで試作してから書いた（「実装時の変更」の Task 34）。見込みの drvPath の違いは、試作で見たもの。nix-darwin の構成は Home Manager を含まないので、Home だけの変更では変わらない。

### Task 35: 設定の上書き

**Files:**

- Create: `nix/lib/settings.nix`
- Modify: `nix/modules/home/programs/{mpv,noctalia,claude-code,codex,geonkick}/default.nix`

**Interfaces:**

- `defaults` と、それを使う Program は「計画で決めたこと」33。
- mpv Program に `settings` を足す。型は上流の `programs.mpv.config` と同じで、上流の `config` に `settings` を渡す。
- claude-code Program に `settings`（JSON の型）を足し、上流の `settings` に渡す。codex Program の `settings` は、型を TOML の型にし、`recursiveUpdate` をやめて上流にそのまま渡す。geonkick Program の `settings` は、既定値を `{ }` にし、今の値を実装に移す。
- 5 つとも、今の値を `defaults` を通して自分の `settings` に書く。noctalia は今、通常の優先度で書いている。
- 見込みの drvPath の違い: ない。

- [x] **Step 1: 実装する**
- [x] **Step 2:** `record t35`、`compare t33 t35` — Expected: 違いがない
- [x] **Step 3: Host が鍵ごとに変えられることを 1 回示す。** `nix/profiles/hosts/x86_64-linux-a/home.nix` に `dotfiles.programs.mpv.settings.autofit-larger = "50%x50%";` と `dotfiles.programs.noctalia.settings.bar.main.auto_hide = true;` を一時的に足し、gui の Home 構成で、上流の `programs.mpv.config` と `programs.noctalia.settings.bar.main` を評価する — Expected: 2 つの値が Host のものになり、ほかの鍵（mpv の `ytdl`、noctalia の `smart_auto_hide` と、Host が書くモニターごとの設定）は残る。Task 34 の commit では、noctalia の 1 行だけでも定義の衝突で止まり、mpv には `settings` がない。元に戻す
- [x] **Step 4:** check を 1 つずつ build する: `deployment-model`、`session-gui-hosts` — Expected: PASS
- [x] **Step 5: Commit** `jj commit -m "refactor(home): let Hosts change Program settings key by key"`

### Task 36: OSK のコマンド

**Files:**

- Create: `nix/modules/home/programs/wvkbd/signals.nix`
- Modify: `nix/modules/home/programs/wvkbd/default.nix`（`toggleCommand` の既定値）、`nix/modules/nixos/features/osk.nix`（`controlCommand` を消す）

**Interfaces:**

- `signals.nix` は `{ pkgs }` を取り、wvkbd の service に signal を送る `show`（SIGUSR2）・`hide`（SIGUSR1）・`toggle`（SIGRTMIN）のコマンドを返す。置き場所は「計画で決めたこと」34。
- 見込みの drvPath の違い: ない。

- [x] **Step 1: 実装する**
- [x] **Step 2:** Run: `rg -n 'kill-whom' nix` — Expected: `signals.nix` の 1 行だけ
- [x] **Step 3:** `record t36`、`compare t35 t36` — Expected: 違いがない
- [x] **Step 4:** check を 1 つずつ build する: `deployment-model`、`session-gui-hosts` — Expected: PASS
- [x] **Step 5: Commit** `jj commit -m "refactor(osk): define the wvkbd signal commands once"`

### Task 37: エディタのコマンド

**Files:**

- Modify: `nix/modules/home/programs/{git,jujutsu}/default.nix`（`core.editor`・`ui.editor` を消す）、`nix/modules/home/programs/nushell/config/config.nu`（`buffer_editor` を消す）

**Interfaces:**

- エディタのコマンドは、emacs Program が書く `EDITOR`・`VISUAL` だけになる（「計画で決めたこと」35）。
- 見込みの drvPath の違い: home と nixos の 24 構成。git・jujutsu の設定から editor が消え、nushell の `config.nu` から `buffer_editor` の行が消える。

- [x] **Step 1: 実装する**
- [x] **Step 2:** Run: `rg -n 'core\.editor|ui\.editor|buffer_editor' nix` — Expected: 何も出ない
- [x] **Step 3:** `record t37`、`compare t36 t37` — Expected: 上の 24 個だけが違う。`explain` で、x86_64 と aarch64 の home と nixos、aarch64-darwin の home を 1 つずつ見て、違いが `hm_gitconfig`・`jujutsu-config`・nushell の `config.nu` だけであることを確かめる
- [x] **Step 4:** check を 1 つずつ build する: `update-launcher-lock-safety` — Expected: PASS
- [x] **Step 5: Commit** `jj commit -m "refactor(home): take the editor from VISUAL"`

### Task 38: リポジトリの場所

**Files:**

- Modify: `nix/modules/home/programs/glide/default.nix`（`dotfiles/…` の直書きを、`dotfiles.paths.repository` から作る）
- Modify: `nix/modules/home/programs/emacs/default.nix`（`init-paths.el` に `my/dotfiles-repository`）、`nix/modules/home/programs/emacs/config/lisp/init-core.el`（`trusted-content`）
- Modify: `nix/modules/home/programs/nushell/default.nix`（`DOTFILES_REPOSITORY`）、`nix/modules/home/programs/nushell/config/config.nu`（`u` の候補と、壁紙の既定値）
- Modify: `nix/installer/install.nu`（`~/dotfiles` の確認を消す）、`nix/apps/update/tests/launcher.sh`（`DOTFILES_REPOSITORY` を渡す）

**Interfaces:**

- 「計画で決めたこと」36。
- 見込みの drvPath の違い: home と nixos の 24 構成。emacs の `init-paths.el` と設定の directory（`init-core.el`）、nushell の `config.nu` が変わる。glide の file の名前と中身は変わらない。

- [x] **Step 1: 実装する**
- [x] **Step 2:** Run: `rg -n '~/dotfiles|HOME\)/dotfiles|home\)/dotfiles|"dotfiles/' nix/modules nix/installer` — Expected: `nix/modules/shared/base/paths.nix` の冒頭のコメント（module は `~/dotfiles` を書かずに読む、という文）だけ
- [x] **Step 3:** `record t38`、`compare t37 t38` — Expected: 上の 24 個だけが違う。`explain` で、x86_64 と aarch64 の home と nixos、aarch64-darwin の home を 1 つずつ見て、違いが上のものだけであることを確かめる
- [x] **Step 4: 情報源が 1 つであることを 1 回示す。** `nix/configurations/common.nix` の `paths.repository` を一時的に `<home>/src/dotfiles` に変え、次を評価する — Expected: すべて `src/dotfiles` を使う。元に戻す
  - x86_64 の gui の Home: glide の `tsconfig.json` の `home.file` の鍵と `xdg.configFile.glide` の link 先、`emacs/lisp/init-paths.el` の `my/dotfiles-repository`、nushell の `DOTFILES_REPOSITORY`
  - aarch64-darwin-a の Home: `programs.glide-browser.configPath`（Darwin の profile は、まだリポジトリの中にある）
  - x86_64 の gui の NixOS: preservation の primary account の directory と、`dotfiles.installer.metadata.preservation.runtimePath`
- [x] **Step 5:** check を 1 つずつ build する: `update-launcher-lock-safety`、`installer-runtime`、`installer-fixture`、`bootstrap`、`desktop-integration-wrapper`、`deployment-model` — Expected: PASS。`installer-e2e` は drvPath を評価するだけにする（VM テストは全体の check に任せる）
- [x] **Step 6: Commit** `jj commit -m "refactor(home): build the repository paths from dotfiles.paths.repository"`

### Task 39: nix-index-database と firefox の `defaultText`

**Files:**

- Modify: `nix/modules/home/programs/nix-index-database/default.nix`（`always` の `enable` を消す）、`nix/modules/home/features/cli.nix`（一覧に足す）
- Modify: `nix/modules/home/programs/firefox/default.nix`（`addons.packages` の `defaultText`）

**Interfaces:**

- 「計画で決めたこと」37。要求の理由は、ほかの cli の Program と同じ文になる。
- 見込みの drvPath の違い: ない。

- [x] **Step 1: 実装する**
- [x] **Step 2:** `record t39`、`compare t38 t39` — Expected: 違いがない
- [x] **Step 3:** check を 1 つずつ build する: `deployment-model` — Expected: PASS
- [x] **Step 4: Commit** `jj commit -m "refactor(home): request nix-index-database from cli"`

### Task 40: flavor の対応

**Files:**

- Modify: `nix/modules/home/programs/{glide,qutebrowser}/default.nix`（`dotfiles.runtime.theme` を読む）

**Interfaces:**

- 「計画で決めたこと」38。
- 見込みの drvPath の違い: ない。

- [x] **Step 1: 実装する**
- [x] **Step 2:** Run: `rg -n 'theme\.flavor' nix/modules` — Expected: Theme（`shared/base/theme.nix` と、`home/base/theme.nix` のコメント）と kitty だけ
- [x] **Step 3:** `record t40`、`compare t39 t40` — Expected: 違いがない
- [x] **Step 4: 使っていない qutebrowser も 1 回評価する。** x86_64 の dark の gui の Home 構成に、`extendModules` で `dotfiles.programs.qutebrowser.enable = true;` を足し、`programs.qutebrowser.settings.colors.webpage` を評価する — Expected: `preferred_color_scheme` が `dark`、`darkmode.enabled` が true
- [x] **Step 5: Commit** `jj commit -m "refactor(home): read light or dark from the runtime theme"`

### Task 41: 5 段の締め

- [x] **Step 1: 止めて、利用者に全体の check を頼む。** `nix flake check --no-update-lock-file path:.` の結果を報告してもらう。Task 38 が installer の script を変えるので、e2e の ISO と VM テストの作り直しが入る。
- [x] **Step 2:** 結果を「記録」に書き、「実装時の変更」を見直す。仕様の受入条件のうち、flavor の対応・home ディレクトリ・リポジトリの場所・OSK のコマンドが 1 か所にあることを確かめて書く。6 段の Task を、この計画の続きとして書く（「残りの段」）。
- [x] **Step 3: Commit** `jj commit -m "docs: record step 5 of the structural consistency migration"`

## 6 段

この段の Task は、作業用の複製で最後まで試作してから書いた（「実装時の変更」の Task 41）。見込みの drvPath の違いは、試作で見たもの。28 構成の drvPath は、どの Task でも変わらない。check の新しい名前は「計画で決めたこと」41 にあり、Task 44 から後の手順は新しい名前で書いた。

### Task 42: 移行のあとで消すテスト

**Files:**

- Delete: `nix/tests/system/{session-gui,desktop-integration}.nix`、`nix/tests/nixos/{impermanence,storage-provisioning,recovery-boot}.nix`
- Modify: `nix/checks.nix`（5 つの登録を消す）

**Interfaces:**

- session-gui-hosts・desktop-integration-hosts は、仕様の「今の検査の行き先」が、移行のあとで消すと決めたもの。impermanence・storage-provisioning・recovery-boot が確かめていた性質の行き先は、仕様の「守られなくなる性質」（VM テストが確かめるか、確かめない）。
- 見込みの drvPath の違い: ない。

- [x] **Step 1: 実装する**
- [x] **Step 2:** Run: `rg -n 'session-gui-hosts|desktop-integration-hosts|recovery-boot|storage-provisioning|tests/nixos/impermanence\.nix' nix .github` — Expected: 何も出ない
- [x] **Step 3:** `record t42`、`compare t41 t42` — Expected: 違いがない
- [x] **Step 4:** x86_64-linux の check の名前を評価する: `nix eval --no-update-lock-file --json path:.#checks.x86_64-linux --apply builtins.attrNames` — Expected: 5 つの名前だけが消えている
- [x] **Step 5: Commit** `jj commit -m "test: remove the value tests of Hosts and base"`

### Task 43: termfilechooser のラッパーを実際に動かすテスト

**Files:**

- Create: `nix/modules/home/programs/termfilechooser/wrapper.nix`、`nix/tests/behavior/termfilechooser-wrapper.nix`（check の名前は `behavior-termfilechooser-wrapper`）
- Modify: `nix/modules/home/programs/termfilechooser/default.nix`（ラッパーを `wrapper.nix` で作る）、`nix/checks.nix`（登録を替え、`catppuccin` の引数を消す）、`nix/flake/{checks,default}.nix`（`catppuccin` を渡さない）
- Delete: `nix/tests/home/{desktop-integration-wrapper,desktop-integration-fixture,stand-in-program}.nix`

**Interfaces:**

- 「計画で決めたこと」45。Task 44 までは、`nix/checks.nix` の Linux の組に手で並べる。
- 見込みの drvPath の違い: ない。ラッパーの中身は前と同じ。

- [x] **Step 1: 実装する**
- [x] **Step 2:** `record t43`、`compare t42 t43` — Expected: 違いがない
- [x] **Step 3:** check を build する: `behavior-termfilechooser-wrapper` — Expected: PASS
- [x] **Step 4: 壊れたラッパーでテストが落ちることを 1 回示す。** `wrapper.nix` の 6 つの入力（`"$1"`〜`"$6"`）の引用符を一時的に外し、`behavior-termfilechooser-wrapper` を build する — Expected: FAIL（空白を含む path が分かれる）。元に戻す
- [x] **Step 5: Commit** `jj commit -m "test(termfilechooser): run the wrapper with a fake Terminal and Yazi"`

### Task 44: テストの置き場所と登録

**Files:**

- Create: `nix/lib/test-tree.nix`、`nix/tests/behavior/root-device.nix`（`nix/checks.nix` の中の root-device の check を移す）
- Move: 「計画で決めたこと」41 の表の file と、installer の補助
- Modify: `nix/checks.nix`（手で並べた登録を消し、`test-tree.nix` で作る）、移した file の中の相対 path、`nix/tests/meta/deployment-model.nix`（引数の名前）、`nix/tests/meta/installer-iso.nix`（`self` を受け取る）
- Modify: `nix/ci/default.nix`・`nix/tests/meta/ci-contract.nix`（e2e の check の名前）、`.github/workflows/{ci,eval-nix-version,full-build}.yml`（`render-workflows` で作り直す）

**Interfaces:**

- 「計画で決めたこと」40・41。
- 見込みの drvPath の違い: 28 構成はない。check は名前だけが変わり、VM テスト 3 本の drvPath も前と同じ。

- [x] **Step 1: 実装する**
- [x] **Step 2:** Run: `nix run --no-update-lock-file path:.#render-workflows`、`jj diff --stat .github` — Expected: 3 つの workflow で、e2e の check の名前の 1 行ずつだけが変わる
- [x] **Step 3:** `record t44`、`compare t43 t44` — Expected: 違いがない
- [x] **Step 4:** x86_64-linux と aarch64-darwin の check の名前を評価する — Expected: Linux では「計画で決めたこと」41 のとおりに名前が変わり、ほかは同じ。Darwin では deployment-model と meta の 4 つがなくなり、ほかは同じ
- [x] **Step 5:** VM テスト 3 本（`meta-installer-e2e-vm`・`behavior-impermanence-vm`・`meta-deployment-identity-vm`）の drvPath を評価する — Expected: Task 43 の `installer-e2e`・`impermanence-vm`・`deployment-identity-vm` と同じ
- [x] **Step 6:** check を 1 つずつ build する: `meta-bootstrap`、`meta-ci-contract`、`meta-constructors`、`meta-deployment-model`、`meta-facter-readiness`、`meta-host-files`、`meta-installer-fixture`、`meta-installer-runtime`、`meta-layer-modules`、`meta-tables`、`behavior-root-device`、`behavior-termfilechooser-wrapper` — Expected: PASS。`meta-installer-iso` と VM テストは全体の check に任せる
- [x] **Step 7: Commit** `jj commit -m "test: make the checks from the test directories"`

### Task 45: テストの境界

**Files:**

- Create: `nix/tests/meta/test-tree.nix`（check の名前は `meta-test-tree`）、`nix/tests/fixtures/test-tree/`（偽のテストの directory）、`nix/configurations/nixos-bootstrap-files.nix`
- Modify: `nix/lib/test-tree.nix`（群ごとの `forbidden`）、`nix/checks.nix`（meta の群は `nix/modules`・`nix/profiles/hosts` を禁じる）
- Modify: `nix/tests/meta/installer/fixture.nix`（一覧から写す）、`nix/tests/meta/bootstrap.nix`（fixture の `facter.json`）、`nix/tests/meta/ci-contract.nix`（fixture の Host）、`nix/tests/meta/facter-readiness.nix`（実 Host を読む 6 つの assert を消す）

**Interfaces:**

- 「計画で決めたこと」42。
- error の例（throw。meta の check がすべて止まる）: `The meta tests do not name nix/modules or nix/profiles/hosts: nix/tests/meta/ci-contract.nix names nix/profiles/hosts.`
- テストのケース（偽の directory）:
  - 通る: 直下の `.nix` file だけが check になり、下の directory の file と `.nix` でない file はならない。`-vm` で終わる file は VM の組に入る。file は名前を挙げた引数だけを受け取る（挙げていない引数は、評価すると止まる値にする）。`forbidden` のない群では、同じ file が止まらない。
  - 止まる: 群の 1 つの file が `forbidden` の file を名指しすると、名指ししていない file の check も止まる。
- 見込みの drvPath の違い: 28 構成はない。check では `meta-installer-e2e-vm` が変わる（fixture のリポジトリを作る derivation が変わる。中身は同じ）。

- [x] **Step 1: テストを書く**
- [x] **Step 2:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.meta-test-tree` — Expected: FAIL（`test-tree.nix` が `groups` を取らない）
- [x] **Step 3: 実装する**
- [x] **Step 4:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.meta-test-tree` — Expected: PASS
- [x] **Step 5:** `record t45`、`compare t44 t45` — Expected: 違いがない
- [x] **Step 6: 境界が止めることを 1 回示す。** `nix/tests/meta/ci-contract.nix` の `hostDir` を一時的に `../../profiles/hosts` に戻し、`meta-ci-contract` と `meta-tables` の drvPath を評価する — Expected: どちらも上の例の error で止まる。元に戻す
- [x] **Step 7: fixture のリポジトリの中身が変わらないことを確かめる。** e2e テストの derivation が使う `dotfiles-installer-e2e-source` を、Task 44 と Task 45 で build し、`diff -r` で比べる — Expected: 違いがない
- [x] **Step 8:** check を 1 つずつ build する: Task 44 の Step 6 の meta の check — Expected: PASS
- [x] **Step 9: Commit** `jj commit -m "test: keep the meta tests away from the real modules and Hosts"`

### Task 46: fcitx5 の入力メソッドの書き手

**Files:**

- Modify: `nix/modules/nixos/base/input-method.nix`（`inputMethods` を宣言し、`Groups/0` を作る）、`nix/modules/nixos/programs/hazkey/default.nix`（`inputMethods` に足す）

**Interfaces:**

- 「計画で決めたこと」43。
- 見込みの drvPath の違い: ない。生成する fcitx5 の設定は前と同じ。

- [x] **Step 1: 実装する**
- [x] **Step 2:** `record t46`、`compare t45 t46` — Expected: 違いがない
- [x] **Step 3:** x86_64 と aarch64 の gui の NixOS 構成で、`i18n.inputMethod.fcitx5.settings.inputMethod` を評価する — Expected: Task 45 と同じ。x86_64 では既定が hazkey で、項目は keyboard-us・hazkey・skk の順。aarch64 では既定が skk で、項目は keyboard-us・skk
- [x] **Step 4: Commit** `jj commit -m "refactor(nixos): let hazkey add its input method to the base list"`

### Task 47: 上流の値の書き手の検査

**Files:**

- Create: `nix/lib/upstream-writers.nix`、`nix/tests/meta/upstream-writers.nix`（check の名前は `meta-upstream-writers`）
- Modify: `nix/lib/layer-module.nix`（Program と base の定義を記録し、検査の module を import する）

**Interfaces:**

- 「計画で決めたこと」44。
- テストのケース（偽の option と module）:
  - 数える: 文字列、attrset の鍵ごと（`attrsOf`・`anything`・`attrs`）、submodule の中の値、freeform の型と `either` の中の値、`nullOr` の null、`coercedTo` の変換前の値（全体）と変換後の値（鍵ごと）、`mkMerge`・`mkBefore`・`mkDefault`・条件が true の `mkIf` の中
  - 数えない: list、lines、`deferredModule`、`dotfiles` の下、条件が false の `mkIf` の中
  - 包む関数を通す: base の `mkDefault` と Program の通常の優先度は、2 つの書き手として報告する。設定から条件を決める `mkIf` は、条件が成り立つときだけ報告する。統合する値、別々の値、包まない module、同じ file の 2 つの定義は報告しない
- 見込みの drvPath の違い: ない（Task 46 の後は、どの実構成にも二重の書き込みがない）。

- [x] **Step 1: テストを書く**
- [x] **Step 2:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.meta-upstream-writers` — Expected: FAIL（`nix/lib/upstream-writers.nix` がない）
- [x] **Step 3: 実装する**
- [x] **Step 4:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.meta-upstream-writers` — Expected: PASS
- [x] **Step 5:** `record t47`、`compare t46 t47` — Expected: 違いがない
- [x] **Step 6: 違反を 1 回示す。** hazkey Program の実装に `i18n.inputMethod.fcitx5.settings.inputMethod."Groups/0".DefaultIM = "hazkey";` を一時的に足し、x86_64 の gui の NixOS 構成の `config.system.build.toplevel.drvPath` を評価する — Expected: `i18n.inputMethod.fcitx5.settings.inputMethod."Groups/0".DefaultIM is written by Program module '<source>/nix/modules/nixos/programs/hazkey' and base module '<source>/nix/modules/nixos/base/input-method.nix'; a value that does not merge has one owner.` で止まる。元に戻す
- [x] **Step 7:** check を 1 つずつ build する: `meta-layer-modules`、`meta-constructors`、`meta-host-files`、`meta-tables` — Expected: PASS
- [x] **Step 8: Commit** `jj commit -m "feat(lib): stop two writers of an upstream value that does not merge"`

### Task 48: 6 段の締め

- [x] **Step 1: 止めて、利用者に全体の check を頼む。** `nix flake check --no-update-lock-file path:.` の結果を報告してもらう。Task 45 で installer の fixture のリポジトリを作る derivation が変わるので、e2e の ISO と VM テストの作り直しが入る。ほかの VM テスト 2 本は、名前が変わっても derivation が同じなので、store に残っていれば作り直さない。
- [x] **Step 2:** 結果を「記録」に書き、「実装時の変更」を見直す。仕様の受入条件のうち、base・Program が統合しない上流の値を二重に書くと評価で止まることを 1 回示したこと（Task 47）を確かめて書く。7 段の Task を、この計画の続きとして書く（「残りの段」）。
- [x] **Step 3: Commit** `jj commit -m "docs: record step 6 of the structural consistency migration"`

## 7 段

この段の Task は、試作せずに今のコードから書いた。見込みの drvPath の違いは、コードを読んで決めたもの。見込みと違ったら止めて報告する。この段の最初の「前」は、Task 49 の Step 1 で Task 48 のリビジョンから取る `t48`。

### Task 49: 作業場所とメディアの場所を 1 か所にする

**Files:**

- Modify: `nix/modules/shared/base/paths.nix`（`downloads`・`mediaDirectory`・`workspaceRoot` を宣言する）、`nix/modules/home/base/paths.nix`（3 つの宣言を消す）、`nix/configurations/common.nix`（`downloads` を書く）、`nix/modules/nixos/base/impermanence/preservation.nix`（`Downloads/awa`・`Downloads/media` の直書きを、2 つの option から作る）
- Modify: `dotfiles.paths.repository` を自分で書くテストの構成（`nix/tests/meta/bootstrap.nix`、`nix/tests/meta/installer/target.nix`、`nix/tests/behavior/impermanence-vm.nix`）
- Modify: 仕様の「単一の情報源」の表

**Interfaces:**

- 「計画で決めたこと」47。
- 見込みの drvPath の違い: 28 構成はない（値は前と同じ）。check では、fixture のリポジトリが写す file（shared の `paths.nix`・preservation）と `target.nix` が変わるので、`meta-installer-fixture`・`meta-installer-e2e-vm` が変わる。`meta-installer-iso` は、リポジトリ全体を読むので変わる。

- [x] **Step 1:** Task 48 のリビジョンで `record t48` を取る（この段の基準）
- [x] **Step 2: 実装する**
- [x] **Step 3:** Run: `rg -n 'Downloads/(awa|media)' nix` — Expected: niri の `config.kdl` と、それを置き換える `niri/default.nix` の `--replace-fail` のほかに出ない
- [x] **Step 4:** `record t49`、`compare t48 t49` — Expected: 違いがない
- [x] **Step 5:** meta の check を 1 つずつ build する（`meta-installer-iso` と VM テストのほかのすべて） — Expected: PASS。`meta-installer-iso` と VM テストは全体の check に任せる
- [x] **Step 6: Commit** `jj commit -m "refactor(paths): let the preservation read the workspace and media directories"`

### Task 50: CI の Darwin の job の Host を registry から選ぶ

**Files:**

- Modify: `nix/ci/default.nix`（代表の Darwin の Host を registry から選ぶ）、`nix/tests/meta/ci-contract.nix`（Darwin の job を確かめる）
- Modify または Create（要るときだけ）: ci-contract が使う偽の Host

**Interfaces:**

- 「計画で決めたこと」48。
- テストのケース（偽の registry）:
  - 通る: Darwin の job が、代表の Host の darwin と home の既定の構成を build する。Darwin の Host が 2 つあるときは、名前が前の Host が代表になる。
  - 止まる: Darwin の Host がない registry で、Darwin の job のコマンドを評価すると止まる。
- 見込みの drvPath の違い: ない。`.github/workflows` も変わらない。

- [x] **Step 1: テストを書く**
- [x] **Step 2:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.meta-ci-contract` — Expected: FAIL（CI の生成が `aarch64-darwin-a` を名指しし、偽の registry にその Host がない）
- [x] **Step 3: 実装する**
- [x] **Step 4:** Run: `nix build --no-update-lock-file path:.#checks.x86_64-linux.meta-ci-contract` — Expected: PASS
- [x] **Step 5:** Run: `nix run --no-update-lock-file path:.#render-workflows` の後で `jj diff --stat .github` — Expected: 違いがない
- [x] **Step 6:** `record t50`、`compare t49 t50` — Expected: 違いがない
- [x] **Step 7:** 偽の Host を変えたときは、同じ Host を読む meta の check（`meta-facter-readiness`・`meta-deployment-model` など）を 1 つずつ build する — Expected: PASS
- [x] **Step 8: Commit** `jj commit -m "ci: choose the representative Darwin Host from the registry"`

### Task 51: Phase 3–4 計画を書き換える

**Files:**

- Modify: `docs/superpowers/plans/2026-11-30-media-desktop-integration-phase3-4.md`

**Interfaces:**

- 仕様の「既存の文書の改訂」の Phase 3–4 計画の行。variant の記述（仕様を書いた時の `:14,46,50,97`）は Host の `common.nix` に、Yazi の `mkDefault` による要求（`:56`）は要求表に、値テストによる受入条件は構造と全実構成への検査に書き換える。行番号は仕様を書いた時のものなので、中身で探す。
- 見込みの drvPath の違い: ない（文書だけ）。

- [x] **Step 1: 書き換える**
- [x] **Step 2:** Run: `rg -n -i 'variant|mkDefault' docs/superpowers/plans/2026-11-30-media-desktop-integration-phase3-4.md` — Expected: variant を使う記述と `mkDefault` による要求が出ない（置き換えたことを書いた文を除く）。値テストによる受入条件は、読んで残っていないことを確かめる
- [x] **Step 3: Commit** `jj commit -m "docs: align the phase 3-4 plan with the structural consistency design"`

### Task 52: 完了条件を確かめる

**Files:**

- Modify: この計画の「記録」（バロメータの最後の数）と「実装時の変更」

**Interfaces:**

- 仕様の「バロメータと完了条件」と「受入条件」。`nix flake check` が通ることと AGENTS.md の最後の項目は、Task 53 で扱う。
- 見込みの drvPath の違い: ない（文書だけ）。

- [x] **Step 1: バロメータを数える。**
  - meta 以外の手書きの値テスト: `nix/tests/behavior` の各テストを読み、何かを動かすテスト（VM テスト、偽のコマンドや入力に対するスクリプト）であることを確かめる — Expected: 0
  - module の防御的な assertion: Run: `rg -n 'assertion' nix/modules nix/configurations nix/home` — Expected: 自分の option 値の確認、共通の仕組み（`nix/lib/`）の報告、bootstrap の契約（8 件）のほかにない
  - allowlist の項目: Run: `rg -n -i allowlist nix` — Expected: 何も出ない（仕組みも消えている）
- [x] **Step 2: 受入条件を 1 つずつ確かめる。** profile と specialArg の 2 つは、`ls nix/profiles` と `rg` で確かめる。評価で止まる違反、構成子、単一の情報源、drvPath の比較は、それぞれを満たした Task を「実装時の変更」から挙げる。基準の文書と Phase 3–4 計画は、仕様の「既存の文書の改訂」の表と照らす — Expected: `nix flake check` と AGENTS.md の最後の項目のほかは、すべて満たす
- [x] **Step 3:** 結果を「記録」と「実装時の変更」に書く。Commit `jj commit -m "docs: confirm the completion conditions of the structural consistency migration"`

### Task 53: 7 段の締め（移行の終わり）

- [x] **Step 1: 止めて、利用者に全体の check を頼む。** `nix flake check --no-update-lock-file path:.` の結果を報告してもらう。Task 49 で fixture のリポジトリが変わるので、installer の e2e の ISO と VM テストの作り直しが入る。
- [x] **Step 2:** 結果を「記録」に書き、「実装時の変更」を見直す。仕様の受入条件の「`nix flake check --no-update-lock-file path:.` が通る」を確かめて書く。
- [x] **Step 3:** AGENTS.md の層の規則の項目を、仕様の「AGENTS.md への追記」の 7 段の文に置き換える。
- [x] **Step 4: Commit** `jj commit -m "docs: record the end of the structural consistency migration"`

## 残りの段

前の段が終わってから、その段の締めの Task で、次の段を Task に分ける。仕様の「移行」の順に従う。

7 段が最後の段で、その Task は Task 48 で「7 段」に書いた。Task 53 で移行は終わる。

## 記録

| 項目                                           | 値                                                                                                                                                                                       |
| ---------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `drv-paths` の経過時間と最大 RSS（Task 1）     | 4 分 23 秒、6.04 GiB（上限を超えた worker の作り直し 8 回）                                                                                                                              |
| `nix flake check` の経過時間（Task 4）         | 通った。4 分 32 秒（x86_64-linux だけ。aarch64-darwin・aarch64-linux は対象外）                                                                                                          |
| `nix flake check` の経過時間（Task 12）        | 通った。21 分 7 秒（x86_64-linux だけ）。うち約 13 分は installer の e2e の ISO の作り直しと VM テスト（「実装時の変更」の Task 12）                                                     |
| `nix flake check` の経過時間（Task 15）        | 通った。52 分 4 秒（x86_64-linux だけ）。check の前の GC（`nh clean all`）で前の check の出力が消え、前と同じ derivation の VM テスト 3 本などを作り直した（「実装時の変更」の Task 15） |
| `nix flake check` の経過時間（Task 23）        | 通った。54 分 25 秒、最大 RSS 12.2 GiB（x86_64-linux だけ）。Task 15 と同じく、GC の後で VM テスト 3 本と ISO を作り直した（「実装時の変更」の Task 23）                                 |
| `nix flake check`（Task 34）                   | 通った（x86_64-linux だけ）                                                                                                                                                              |
| `nix flake check`（Task 41）                   | 通った（x86_64-linux だけ）                                                                                                                                                              |
| `nix flake check`（Task 48）                   | 通った（x86_64-linux だけ）                                                                                                                                                              |
| `drv-paths` の経過時間と最大 RSS（6 段の試作） | 上流の値の書き手の検査があると 5 分 39 秒、6.07 GiB。検査のない Task 46 の状態では 5 分 34 秒、6.06 GiB（「実装時の変更」の Task 41）                                                    |
| meta 以外の手書きの値テスト（Task 52）         | 0（仕様を書いた時は 17 本）。`nix/tests/behavior` の 3 本は、どれも何かを動かすテスト                                                                                                    |
| module の防御的な assertion（Task 52）         | 0（仕様を書いた時は 28 件）。残るのは、bootstrap の契約 8 件、自分の option 値の確認 2 件、共通の仕組みの報告 1 件                                                                       |
| allowlist の項目（Task 52）                    | 0（仕様を書いた時は 15 file）。仕組みもない                                                                                                                                              |
| `nix flake check`（Task 53）                   | 通った（x86_64-linux だけ）。`path:.` の代わりに commit を `git+file` で指した（「実装時の変更」の Task 53）                                                                             |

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
- Task 23: 全体の check は通り、54 分 25 秒かかった。Task 15 の check の後に GC が 2 回走り（12-07 00:00 の `nh-clean.timer` と、12-08 05:48 の `nh clean all --optimise`）、3 段の始めに flake inputs も更新していた（`7f953ea3`）ので、VM テスト 3 本と ISO を作り直した。nix の build log の時刻で見ると、評価が約 7 分、VM 以外の check が約 8 分（小さな derivation 約 740 個を含む）、deployment-identity-vm が約 1 分、impermanence-vm が約 6 分、e2e の ISO が約 13 分、その VM テストが約 4 分だった。残りの約 16 分は build の log がない。うち VM 以外の check の直後の約 8 分は、cache からの取り直しと見られる。
- Task 23: 4 段の Task は、リポジトリの外の複製で Task 33 まで試作してから書いた。Task ごとに commit を分け、途中に残る古いテストも、その commit で build して通した。最後の状態で 28 構成の drvPath を取ると、`t22` と違うのは Linux の 20 構成だけで、違いは Task 24・27・30 に書いたものだけだった（Darwin の 8 構成は同じ）。Task 24 の重複キー、Task 26 の違反、Task 27・30 の検証、Task 32 の tuigreet も、試作で 1 回ずつ確かめた。session-gui-hosts・desktop-integration-hosts・deployment-model は、最後の状態でだけ build した。installer-e2e は評価だけで、installer-iso は評価もしていない。試作は `/tmp` にあるので、再起動すると消える。
- Task 23: 試作に合わせて、仕様を直した。Program と base が Feature や他の Program を書くことも止める（「計画で決めたこと」29）。allowlist は file の一覧とし、4 段の最後に消す（30）。media の `firefoxIntegration` は移さずに消す（31）。`mpv.conf` の検証は Linux だけにする（32）。drvPath が変わる変更に、Task 24 の `widget.osk` を足した。
- Task 23 の後: 利用者の指摘で、`nix flake check` の時間の計測と比較をやめた。これまでの 4 回の差は、GC や flake inputs の更新の後の作り直しでほとんど決まり、移行の効果が分からないため。段の終わりの全体の check は続け、結果だけを記録する。仕様の指標、0 段と 6 段、受入条件からも消した。
- Task 24: 試作のとおりに実装した。`t22` と違うのは見込みの 6 構成だけで、aarch64 の gui の Home で生成前の値を比べると、消えたのは `widget.osk` だけだった。重複キーの報告は `Mod+Space: noctalia-launcher, terminal` を示して止まった。terminal Feature の `selected`（読み取り専用）は、表の項目をそのまま持つので、型を `raw` にした。
- Task 25: 試作のとおりに実装した。28 構成と impermanence-vm の drvPath は、Task 24 と同じだった。Step 2 の `README.md` は `README.org` の誤りだったので直した。
- Task 25 の後（別の変更）: Linux の Glide のプロファイルを、リポジトリの外（`~/.local/share/glide`）に移した。`path:.` は ignore した file も store に写すので、プロファイル（cookie など）が全ユーザーに読める状態だった。NixOS では、desktopIntegration が preservation の寄与表に足す。選んだ Browser には依らない（Host は Glide を選ばずに有効にもできるため）。違うのは Linux の gui の 10 構成だけだった。Darwin の 2 つの Host は、まだリポジトリの中を使う。Task 26 の比較の基準は、この変更の後に取った `t25g` とする。
- Task 26: 試作のとおりに実装した。28 構成の drvPath は `t25g` と同じだった。Program の報告と error は、Program の directory（`…/programs/fd`）を名前に使う。module system も、`imports` に入れた directory をその名前で呼ぶ。Task 22 のケース「mkForce outside dotfiles」は、架空の上流 `effects` を書いていたが、Feature が書ける上流は限られるので、`home.packages` を `mkForce` で書く「packages and a report」に含めた。Step 6 の読み取りは、Feature と Program では `always`、base では `config` の `assertions` に置いた。Feature や Program が有効でなくても評価されるため。
- Task 27: 試作のとおりに実装した。違うのは見込みの 10 構成だけで、x86_64 と aarch64 の home と nixos を `explain` で見ると、違いは `niri-config` に `niri` の入力と検証の 1 行が入ったことだけだった。`niri validate` は `invalid key: NoSuchKey` を示して build を止めた。生成した `config.kdl` は前と同じだった。仕様の注は、計画の 1 か所に、同じ Task で古くなる 2 か所（noctaliaShell の寄与の条件と、非目標の `niri validate`）を足して 3 か所にした（利用者の判断）。
- Task 28: 試作のとおりに実装した。28 構成の drvPath は `t27` と同じだった。
- Task 29: 試作のとおりに実装した。28 構成の drvPath は `t28` と同じだった。
- Task 30: 試作のとおりに実装した。違うのは見込みの 20 構成だけで、x86_64 と aarch64 の home と nixos（gui と tty を混ぜた）を `explain` で見ると、違いは home-manager-generation に `mpv-conf-check` が入ったことだけだった。mpv の知らない option を足すと、`mpv-conf-check` が `Error parsing option no-such-option (option not found)` を示して build を止めた。計画にない確認として、x86_64 の gui の Home 構成を build し、実際の `mpv.conf` で検証が通ることも確かめた。
- Task 31: 試作のとおりに実装した。28 構成の drvPath は `t30` と同じだった。計画には手順がなかったが、AGENTS.md の規則に従い、2 つの assertion の代わりになる型が止めることを 1 回ずつ示した。x86_64 の Host から `monitor` を消すと「`dotfiles.programs.iio-niri.monitor` was accessed but has no value defined」で、`pollingSensorName` を `"accel broken"` にすると、Host の file と値を示す型の error で、評価が止まった。
- Task 32: 試作のとおりに実装した。28 構成の drvPath は `t31` と同じだった。Step 3 では file を書き換えず、リポジトリのテストと同じく `extendModules` で module を足して評価した。評価は通り、greetd は tuigreet を `greeter` で動かし、`--cmd` には niri Program の `niri-session` が入っていた。計画には手順がなかったが、AGENTS.md の規則に従い、消した assertion の代わりになる書き込みの制限が違反を止めることを 1 回示した。sessionGui Feature に `programs.niri.enable = true` を一時的に足すと、「`programs.niri is written; move it to a Program or to base.`」という assertion で評価が止まった。
- Task 33: 試作のとおりに実装した。違うのは、`nix/tests/home/desktop-integration-fixture.nix` の `in` の前に残った空行を消したことだけで、構成には響かない。28 構成の drvPath は `t32` と同じだった。計画には手順がなかったが、AGENTS.md の規則に従い、消した assertion の代わりになる構造が止めることを 1 回ずつ示した。x86_64 の gui の Home 構成で、file chooser の Feature に `xdg.portal.enable = true` を一時的に足すと「`xdg.portal is written; move it to a Program or to base.`」という assertion で、`termfilechooser.fileManager.package` に null を渡すと型の error で、評価が止まった。
- Task 34: 全体の check は通った。5 段の Task は、リポジトリの外の複製で Task 40 まで試作してから書いた。28 構成の drvPath は、Task 35・36・39・40 では前と同じで、Task 37・38 では home と nixos の 24 構成が変わった。nix-darwin の 4 構成は Home Manager を含まないので、どちらでも変わらなかった。`explain` で見た違いは、Task 37・38 に書いたものだけだった。Task 35 の Host の上書きと、Task 38 の情報源が 1 つであることも、試作で 1 回ずつ確かめた。仕様が決めていなかった 5 つを利用者に確かめた。settings の list は全体を置き換える。エディタは emacs Program の `EDITOR`・`VISUAL` だけにする。1.3 で残ったリポジトリの場所の直書きは 5 段で直す。`config.nu` は既定値を持たず、Nix が渡す環境変数だけを読む。installer の `~/dotfiles` の確認は消す。これに合わせて、仕様の「移行」の 5 段、監査の表、「振る舞いの変化」を直した。glide・qutebrowser の flavor の読み方は、試作の途中で見つけて 5 段に足した（「計画で決めたこと」38）。試作の patch は、`/tmp` が消えても残るように `~/Downloads/awa/stage5-prototype/` に置いた。
- Task 35: 試作の patch をそのまま当てた。28 構成の drvPath は `t33` と同じだった。Step 3 では、Host の 2 行を足した x86_64 の gui の Home 構成で、mpv の `autofit-larger` が `50%x50%`、noctalia の `bar.main.auto_hide` が true になった。ほかの鍵（mpv の残りの 17 個と catppuccin が足す `include`、noctalia の `smart_auto_hide` と Host の `monitor`）は残った。Host の file は `jj restore` で戻した。利用者は、「計画で決めたこと」38 の範囲の外を、範囲の外のままとした。38 と仕様の「Theme」にそう書いた。「確かめ方」に、実リポジトリでは `path:.` の代わりに `git+file` の rev を使うことを書いた。Glide の profile を store に写さないためで、この Task の記録・評価・check もそうした。
- Task 36: 試作の patch をそのまま当てた。`kill-whom` は `signals.nix` の 1 行だけになり、`controlCommand` を使う所も残っていない。28 構成の drvPath は `t35` と同じだった。
- Task 37: 試作の patch をそのまま当てた。違うのは見込みの 24 構成だけで、記録は試作の Task 37 の後のものと同じだった。x86_64 と aarch64 の home と nixos（gui と tty、light と dark を混ぜた）と aarch64-darwin の home を `explain` で見た。消えたのは、git の設定の `[core] editor`、jujutsu の設定の `ui.editor`、`config.nu` の `buffer_editor` の行だけだった。Darwin の Home では、`config.nu` が source の `hm_config.nu` としても現れる。実リポジトリでは、`explain` の `nix shell --inputs-from path:.` の代わりに、nix-diff を直接使った。
- Task 38: 試作の patch をそのまま当てた。rg が見つけたのは `paths.nix` のコメントだけだった。違うのは見込みの 24 構成だけで、記録は試作の Task 38 の後のものと同じだった。Task 37 とは別の組み合わせで、x86_64 と aarch64 の home と nixos と aarch64-darwin の home を `explain` で見た。違いは、`init-paths.el` に足した `my/dotfiles-repository`、`init-core.el` の `trusted-content`、`config.nu`（`load-env` の `DOTFILES_REPOSITORY`、`u` の候補、消した壁紙の既定値の行）だけで、glide の derivation は変わらなかった。Step 4 では、7 つの値がすべて `src/dotfiles` に従った。組み立ての file は `jj restore` で戻した。
- Task 39: 試作の patch をそのまま当てた。28 構成の drvPath は `t38` と同じだった。firefox の既定値は、`firefox-common.nix` の 3 つ（bitwarden・darkreader・ublock-origin）に 4 つを足した 7 つで、`defaultText` の 7 つと合う。計画にない確認として、aarch64-darwin の Home 構成を評価した。nix-index-database は有効で、要求元は cli だけだった。
- Task 40: 試作の patch をそのまま当てた。rg が見つけたのは、Theme（`shared/base/theme.nix` と、`home/base/theme.nix` のコメント）と kitty だけだった。28 構成の drvPath は `t39` と同じで、試作の最後の記録とも同じだった。Step 4 では、dark の構成で `preferred_color_scheme` が `dark`、`darkmode.enabled` が true になった。計画にない確認として light の構成も評価し、`light` と false になった。計画にない check として、glide を読む実構成のテスト `session-gui-hosts`・`desktop-integration-hosts` も build した。
- Task 41: 全体の check は通った。仕様の受入条件のうち、4 つの情報源が 1 か所にあることを確かめた。flavor の対応は、`nix/modules/shared/base/theme.nix` の 2 行（light は latte、dark は frappe）だけにある。kitty は仕様どおり、dark で Mocha を自分で選ぶ。omniwm の `settings.toml` の `mode = "dark"` は外観の固定で、flavor の対応ではない。home ディレクトリの既定値は `nix/lib/hosts.nix` の 1 か所で補い、Home では `nix/home/base.nix` がそれを書く。リポジトリの場所は、`nix/configurations/common.nix` だけが作る。OSK の signal のコマンドは、wvkbd Program の `signals.nix` だけにある。エディタのコマンドも、emacs Program の `EDITOR`・`VISUAL` だけになった（nushell は Home の session 変数を写すだけ）。ほかに見つかった値は、テストの fixture のものだけだった。
- Task 41: 6 段の Task は、リポジトリの外の複製で Task 47 まで試作してから書いた。28 構成の drvPath は、Task 46 の後も Task 47 の後も Task 40 と同じだった。上流の値の書き手の検査は、Task 46 で直す fcitx5 のほかに、二重の書き込みを見つけなかった。check の drvPath は、Task 44 で名前が変わっても VM テスト 3 本とも変わらず、Task 45 で e2e テストだけが変わった（fixture のリポジトリの中身は同じ）。Task 43 のテストが壊れたラッパーで落ちること、Task 45 の境界と Task 47 の検査が違反を止めることも、試作で 1 回ずつ確かめた。drv-paths の時間とメモリは、検査があってもほとんど変わらなかった（「記録」）。仕様が決めていなかった 4 つと、仕様と違っていた 1 つを、利用者に確かめた。手書きのテストは Linux だけで作る（利用者は、Darwin で走らせないという余計な規則にならないかを気にしたので、規則ではなく理由を仕様に書いた）。境界は補助の file とコメントの中まで見て、installer の fixture が写す file は組み立ての一覧に置き、facter-readiness の実 Host を読む assert は消す。書き手の検査は優先度を問わず、file を 1 つの書き手とし、包む関数が検査を持ち込む。fcitx5 は、hazkey Program が base の一覧に足す。termfilechooser のラッパーは、スクリプト file ではなく Nix の関数にする。試作のテストは、仕様が残すとしていた kitty のコマンドで動かす確認も消していたが、利用者の判断でそのままにした（値の確認に近く、ラッパーの引数の受け渡しは偽の Terminal で確かめるため）。これに合わせて、仕様の「上流の値の書き手」「テストの置き場所・登録・名前」「今の検査の行き先」「守られなくなる性質」と、「移行」の 6 段、監査の表を直した。試作の patch は `~/Downloads/awa/stage6-prototype/` に置いた。
- Task 41 の後（利用者の変更）: flake inputs を更新した（`chore(flake): update inputs`）。28 構成の drvPath がすべて変わったので、Task 42 の比較の基準は、この変更の後に取った `t41` とする。
- Task 42: 試作の patch をそのまま当て、5 つの file は `rip` で消した。5 つのテストは実 module だけを読み、補助の file をほかのテストと共有していなかったので、ほかに消す file はなかった。rg は何も出さなかった。28 構成の drvPath は `t41` と同じだった。x86_64-linux の check は 42 個から 37 個になり、消えたのは 5 つの名前だけだった。
- Task 43: 試作の patch をそのまま当て、3 つの file と、空になった `nix/tests/home` を `rip` で消した。新しいテストは、今のテストのうち 4 つの mode でラッパーを動かす部分と同じ中身で、偽の Terminal と Yazi を `writeShellApplication` で作ることだけが違う。28 構成の drvPath は `t42` と同じだった。Step 3 では、同じ derivation の出力がすでに store にあったので、`--rebuild` で走らせ直して通ることも確かめた。Step 4 では、空白を含む入力の path が分かれて引数がずれ、上流のラッパーが `$literal` をコマンドとして実行しようとして、build が exit 127 で止まった。`wrapper.nix` は親の commit にないので、`jj restore` ではなく退避した写しから戻し、`jj diff --from` で Step 2 の tree と同じであることを確かめた。
- Task 44: 試作の patch を `.github` の 3 つの workflow を除いて当て、workflow は Step 2 の `render-workflows` で作り直した。結果は試作の patch と同じになった。patch（2.8.1）は、空になった `nix/tests/{nixos,system,installer}` を自分で消した。古い check の名前と古いテストの path を指す所は、計画と仕様のほかに残っていない。28 構成の drvPath は `t43` と同じだった。Step 4 では、Linux の check は 37 個のままで、「計画で決めたこと」41 の 11 個だけが名前を変えた。Darwin では deployment-model と meta の 4 つだけがなくなった（22 個から 17 個）。Step 6 の check は、derivation が名前の変更の前と同じものは store の出力をそのまま使い、新たに build したのは `meta-installer-fixture` だけだった。評価の時に走るテストは、この評価で走った。
- Task 45: 試作の patch を、テスト（`nix/tests/meta/test-tree.nix` と `nix/tests/fixtures/test-tree/`）と実装に分けて当てた。結果は試作の patch と同じになった。Step 2 は、`test-tree.nix` が `directories` を求める error で止まった。28 構成の drvPath は `t44` と同じだった。Step 6 では、`meta-ci-contract` と `meta-tables` が、どちらも例の error で止まった。`ci-contract.nix` は、親の commit の版が違反している版なので、`jj restore` ではなく退避した写しから戻した。Step 7 では、`dotfiles-installer-e2e-source` の derivation は変わったが、出力は `diff -r` でも file の mode でも同じだった。テストの check の drvPath を Task 44 と比べると、見込みの `meta-installer-e2e-vm` と新しい `meta-test-tree` のほかに、2 つが変わった。`meta-installer-fixture` は、同じ fixture のリポジトリを読むので変わった。`meta-installer-iso` は、リポジトリ全体（`self.outPath`）を読むので、どの変更でも変わる（2 つの derivation で違う入力は、それぞれの版のリポジトリだけだった）。Step 8 で新たに build したのは `meta-installer-fixture` だけだった。
- Task 45 の後: 利用者の指示で、`drv-paths` の時間とメモリの計測をやめた。Task 46 と Task 47 の `record` も、ほかの Task と同じく測らずに走らせる。「記録」の 6 段の試作の値は、そのまま残す。
- Task 46: 試作の patch をそのまま当てた。28 構成の drvPath は `t45` と同じだった。Step 3 では、gui の NixOS 構成 6 つ（x86_64 の 2 つと aarch64 の 4 つ）で、`i18n.inputMethod.fcitx5.settings.inputMethod` の全体が Task 45 と同じだった。ほかに `Groups/0` を持つのは `nix/modules/home/programs/fcitx5/config/profile`（既定は mozc）だけで、どの Nix の file も読まないので、値の書き手ではない。この Task では触らなかった。
- Task 46 の後（利用者の変更）: 利用者が、どの Nix の file も読まない `nix/modules/home/programs/fcitx5/config/` を消した。Task 47 の作業コピーに入っていたので、Task 47 の前の別の commit（`chore(fcitx5): remove the profile that nothing reads`）にした。28 構成の drvPath は、Task 47 の Step 5 の `compare t46 t47` で、この変更と合わせて確かめた。
- Task 47: 試作の patch を、テスト（`nix/tests/meta/upstream-writers.nix`）と実装に分けて当てた。結果は試作の patch と同じになった。Step 2 は、`nix/lib/upstream-writers.nix` がない error で止まった。28 構成の drvPath は `t46` と同じで、`drv-paths` の評価で error は出なかった。flake inputs を更新した後でも、検査はどの実構成も止めなかった。Step 6 では、計画の例と同じ error で止まり、ほかの assertion は出なかった。元に戻し、tree が Step 4 と同じであることを確かめた。Step 7 の 4 つの check は、derivation が前と同じなので store の出力をそのまま使った。評価の時に走るテストは、この評価で走った。
- Task 48: 全体の check は通った。仕様の受入条件のうち、base・Program が統合しない上流の値を二重に書くと評価で止まることは、Task 47 の Step 6 で 1 回示した（hazkey Program が fcitx5 の既定の入力メソッドを書くと、base の input-method と 2 つの書き手になって止まった）。7 段で扱いを決めるとしていた 2 つを、利用者に確かめた。「計画で決めたこと」39 は 1 か所にすることにし（47）、46 は Darwin の Host を registry から選ぶことにした（48）。7 段の Task は、試作せずに書いた。6 段の試作の directory（`~/Downloads/awa/stage6-prototype/`）は、利用者の判断で、この Task の commit の後に `rip` で消す。
- Task 49: 計画のとおりに実装した。Step 3 では、niri の 2 行のほかに出なかった。28 構成の drvPath は `t48` と同じだった。テストの check の drvPath を Task 48 と比べると、変わったのは見込みの `meta-installer-fixture`・`meta-installer-e2e-vm`・`meta-installer-iso` だけで、保つ値が同じ `behavior-impermanence-vm` と `meta-bootstrap` は変わらなかった。ほかに、リポジトリ全体を読む `deadnix`・`statix`・`treefmt` と、非 VM の check をまとめる `non-vm` が変わった。Step 5 で新たに build したのは `meta-installer-fixture` だけだった。
- Task 49 の後（作業コピーに入った更新）: Task 50 の作業中に、flake inputs の `mcp-servers-nix` と `NUR` を更新した `flake.lock` が作業コピーに入った。どの Task も書いていない変更なので、前の例にならって、Task 50 の前の別の commit（`chore(flake): update inputs`）にした。Task 50 の Step 6 の `record t50` はこの更新を含んでいて、28 構成の drvPath は `t49` と同じだった。
- Task 50: テスト（`nix/tests/meta/ci-contract.nix`）を先に書いた。ci-contract は fixture の Host（`nix/tests/fixtures/hosts`）を読むのをやめ、CI の生成に、偽の registry と偽の `defaultTarget`（頼まれた Host と target をそのまま名前にする）を直接渡す。偽の registry は、名前が最初の Linux の Host と、system が違う Darwin の Host 2 つからなる。fixture に Darwin の Host を足すと、同じ Host を読む `meta-facter-readiness` の darwin の構成の一覧が変わるので、偽の Host の file は変えなかった。そのため Step 7 で build するものはなかった。Step 2 は、見込みどおり `attribute 'aarch64-darwin-a' missing` で止まった。Darwin の Host がない registry では、Darwin の job のコマンドが、実装に書いた理由で止まることも確かめた。Step 5 では `.github` に違いがなく、代表は `aarch64-darwin-a` のままだった。28 構成の drvPath は `t49` と同じだった。check の drvPath を Task 49 と比べると、変わったのはリポジトリ全体を読む `deadnix`・`statix`・`treefmt`・`meta-installer-iso` と、`non-vm` だけだった。`meta-ci-contract` は、確かめることを評価のときにするので、変わらなかった。
- Task 51: 計画の 3 つ（variant の記述、Yazi の `mkDefault` による要求、値テストによる受入条件）のほかに、次を書き換えた。前提に、選択・要求・確かめ方が仕様に従うことを足した。Phase 3 の前の 2 節（`media.programs` の撤去と Terminal の Program 要求）は、Phase 1–2 のレビュー対応で実装済みで、Task 18 で要求表と構成子の `platforms` に置き換わっていたので、今の形を書き、実装した時の形は経緯の 1 文にした。Terminal の `provider` は、各 Terminal Program が名前を足す enum ではなく、interface が列挙する enum にし（仕様の「層ごとの制限」の決定）、Host は選択を `common.nix` に移す。対象から variant と値のテストの path を消し、今はない `portal.nix`・`termfilechooser.nix`・`portal.selectedProviders` を、`file-chooser.nix`・termfilechooser Program・`dotfiles.session.portals` にした。mpv と合成・共存の 2 つの表は消した。合成の規則を `nix/lib/` の寄与表の仕組みに置き、2 つの表を偽の入力で確かめる meta のテストにする案も出したが、利用者の判断で足さないことにした。合成の規則も、実構成の組み合わせを動かして確かめるだけにする。fileAssociations は、仕様の「Feature が触れてよい上流」のとおり、base の MIME の寄与表（`dotfiles.mimeApps.defaultApplications`）に寄与する。実構成が使わない組み合わせ（Alacritty・WezTerm・Qutebrowser、package null、Radicle などの外部の寄与、`defaultApplicationPackages`、Fixture の editor、Browser の切り替えなど）は確かめないと明記し、Phase 4 の表からも外した。Phase 4 では、Feature は `home.activation` を書けないので、既定設定のノードは base の寄与表か新設の Program の読み手が書くことにした（どちらにするかは着手時に決める）。ノードの順序は、生成した activation を見る代わりに activation の DAG で表す。要求の循環は、仕様の「Feature の要求」では infinite recursion で止まるとしているが、構成子で作った偽の Feature で評価すると、Host が循環のどれかの `enable` を書いた構成では止まらなかった。計画にはこの形を書いた。仕様の文も、循環を止める仕組みも、利用者の判断で今のままにする。Step 2 で出たのは、置き換えを書いた 3 文（5・24・35 行）だけだった。文書だけの変更なので、check は `treefmt` を build して確かめた。
- Task 52: バロメータは 3 つとも 0 だった（「記録」）。`nix/tests/behavior` の 3 本は、偽の `blkid` で root-device のスクリプトを動かすテスト、偽の Terminal と Yazi で termfilechooser の wrapper を動かすテスト、impermanence の VM テストだった。仕様の「assertion の行き先」で自分の option 値の確認とした 5 件のうち、Home の terminal の `provider` と、NixOS の sessionGui から tuigreet Program に移った `user` の 2 件は assertion のまま残り、termfilechooser の `fileManager.package` と iio-niri の `monitor`・`pollingSensorName` の 3 件は型になった。共通の仕組みの報告として残るのは、session の binds の重複を `uniqueField` で報告する 1 件だった。受入条件は、Task 53 で扱う 2 つ（`nix flake check` と AGENTS.md の最後の項目）のほかは、すべて満たしていた。`nix/profiles` には `hosts` と `identities` だけがあり、`rg -w 'variants|roles|variant' nix` が出したのは、niri の `config.kdl` と nvim の `heirline.lua` のコメントだけだった。組み立てが渡す specialArg と `_module.args` に `theme`・`session`・`hasGui` はなく、実行時文脈は `dotfiles.runtime.*` にある（Task 5）。評価で止まる違反は、Host file が `dotfiles` 以外を書くことを Task 14 の Step 7 で、Feature が `enable` を書くことと要求表を優先度を変えて書くことを Task 22 の Step 6 で、Feature による上流の読み書き、Program による Feature の読み書きと宣言、Program による他の Program の読み書き、base による Feature・Program の読み書きを Task 26 の Step 6（書き込みと宣言の 6 つ、読み取りの 5 つ）で、統合しない上流の値の二重の書き込みを Task 47 の Step 6 で示した。構成子は Task 6 で作って Feature の interface に使い、Task 16 で要求表を足し、Task 17 で全 Program に使った。今も `programs/<name>/default.nix` と `shared/features/<name>.nix` は、どれも構成子で作る（`home/programs/firefox-common.nix` は firefox と glide が import する値で、module ではない）。要求のある Program を Host が `false` にすると止まることは Task 18 の Step 5 で、Feature では Task 19 の Step 3 で示した。flavor の対応は `shared/base/theme.nix`（Task 8・40。kitty は仕様のとおり今の対応のまま）に、home ディレクトリの既定値は `nix/lib/hosts.nix`（Task 9）に、リポジトリの場所は組み立てが書く `dotfiles.paths.repository`（Task 9・38）に、OSK のコマンドは wvkbd Program の `signals.nix`（Task 36）に、それぞれ 1 か所だけある。受入条件にない作業場所とメディアの場所（Task 49）と、エディタのコマンド（Task 37）も 1 か所にある。drvPath は、Task 5 から Task 50 までの段の締めでない Task が、どれも `record`・`compare` の Step で比べ、違いを Step の Expected とこの節で説明した。Task 52 より前の Step で、済んでいないものはない。AGENTS.md の規則は Task 2 で書いた。仕様の「既存の文書の改訂」の表の 11 行のうち、Feature API の 3 行と Media の 7 行には、それぞれの箇所に Task 3 の注があり、Phase 3–4 計画の 1 行は Task 51 で書き換えた。表にない session contributions の設計の 4 つの注は、Task 24 と Task 27 が足した。受入条件の外で、1 つ気づいた。Feature の実装で `implementFeature` を使わないのは、import だけの `home/features/desktop-integration.nix` と、`desktop-integration/browser.nix` だった。browser.nix は、`active` でない時も null として読める `browser.selected` を `cfg.active` から自分で決め、要求をその値で包む。層の規則は import を通して browser.nix にもかかり、受入条件は interface についてなので、変えなかった。文書だけの変更なので、check は `treefmt` を build して確かめた。
- Task 52 の後（Feature の実装の構成子）: 利用者の判断で、Task 52 で気づいた 2 つの file も `implementFeature` で作るようにした。`desktop-integration/browser.nix` は、`browser.selected` を `always` に、Browser Program への要求と session が起動するコマンドを `implementation` に書き、`active` の条件を構成子に任せる。前の条件 `selected != null` は「`active` で provider がある」ことなので、要求と起動のコマンドが効く条件は変わらない。import だけだった `home/features/desktop-integration.nix` も、ほかの Feature の file と同じく、interface と部品を `implementFeature` の `imports` に渡す。これで、Feature の実装の file はどれも `implementFeature` で作る。28 構成の drvPath は `t50` と同じだった（Task 51・52 は文書だけ）。評価の警告も `t50` と同じだった。check は `deadnix`・`statix`・`treefmt` を build した。
- Task 53: 全体の check は通った（x86_64-linux だけ）。実リポジトリには git が無視する Glide の profile がまだ残っているので、利用者は `path:.` の代わりに、Browser の実装を揃えた commit（`67bc41b4`）を `git+file` で指して走らせた。`path:.` と違い、git が追跡しない file を含まない。仕様の受入条件の「`nix flake check --no-update-lock-file path:.` が通る」は、この形で確かめた。これで受入条件はすべて満たした。Task 52 の後、利用者の判断で、Feature の実装が `implementFeature` を使うことを評価で止める仕組みは足さないことにした。止められるのは構成子を呼んだかという形までで、`always` に書いたものは条件の外に残るうえ、印の付け方のために構成子の結果が包みなしでは評価できなくなり、`meta-constructors` と `meta-layer-modules` の作り直しも要るため。AGENTS.md の層の規則の項目は、仕様の 7 段の文に置き換えた。層の規則の表の制限は、どれも Task 14・22・26・47 で評価で止まることを示した。「実装時の変更」を見直し、後の段に回した約束は、どれもこの Task までに果たしたことを確かめた。文書だけの変更なので、check は `treefmt` を build して確かめた。
- Task 53 の後: 利用者が、実リポジトリに残っていた Glide の profile（`nix/modules/home/programs/glide/config/glide/`）を消した。利用者の判断で、仕様の「状態」を実装済みにした。
