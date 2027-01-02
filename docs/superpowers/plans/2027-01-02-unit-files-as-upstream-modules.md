# 単位の file を上流の module にする変更の、実装の計画

設計：`docs/superpowers/specs/2027-01-01-unit-files-as-upstream-modules-design.md`（2027-01-02 に承認）。進み具合は、ここの checkbox で示す。終わったら、設計と一緒に消す。

**範囲：** 設計の「進める順」の 1 まで。先に `session-tty` の構成を外す（使っていないと、利用者が答えた）。道具を減らすことと、Program を上流に寄せることは、振る舞いが変わるので入れない。

## 守ること

- 構造の変更では、振る舞いを変えない。18 構成の drvPath を前後で比べ、違いをすべて説明する。
- テストと assertion は増やさない。違反が止まることは、1 回だけ示す。
- 重い評価と build は、1 つずつ動かす。
- 入れ替えるまで、リポジトリは使える状態に保つ。新しい形は、リポジトリの外（`~/Downloads/awa/dotfiles-prototype/`）で組み立てる。
- commit と push は、頼まれてからする。

## 特に見るところ

テストでは確かめていないが、外すと困るもの。作業 5 で 1 回ずつ示す。

1. 古い名前（`…--session-gui`）で動いている機器で `update` を動かすと、新しい名前の構成を選ぶ。
2. 単位の構文エラー・期限の過ぎた exception があっても、`nix fmt` と `nix develop` は動く。
3. 機器の報告（`facter.json`）のない deployment は、flake の出力に入らず、installer だけができる。
4. CI が build する check の一覧（`ciJobs`）から、抜けるものがない。
5. path を文字列で持つ所（glide・installer・workflow）に、古い path が残らない。

## 作業 0：`session-tty` を外す

今の仕組みの上で、別の変更として行う。仕組みの中の session（option の `sessions`、`interface.gui` など）は、作業 1 で仕組みごとなくなるので、ここでは触らない。

- 直す：`nix/layers/hosts/{x86_64-linux-a,aarch64-linux-a}/interface.nix`（`sessions` を消す）、`nix/layers/tools/update/`（`--session`・`--system-session` と、plan の session の段）、`nix/layers/tools/installer/`（`build.nu` と、テストの名前）
- 結果：構成の名前は `<host>--<account か deployment>--theme-<theme>`。plan の `home` は account → theme、`system.targets` は deployment → theme の順に引く。

- [ ] 直して、`update`・`build-installer` の check と、`update-plan`・`installer-runtime` のテストを通す
- [ ] `drv-paths` で 18 構成の一覧を取り、`compare/before-18.txt` に置く
- [ ] 外す前の同じ構成との違いを、`nix-diff` で説明する（名前の分だけのはず）

## 作業 1：仕組みと層

- 直す（試作の中で）：`nix/loader/{default,hosts}.nix`、Host 2 つの `gui/`
- `identity` は `{ name, host, deployment, account, targets, theme }`。Host の `interface` から `runtime` をなくす（どの Host も、2 つの theme の構成を持つ）。
- 道具が読む option `configurations.<class>.<名前>` は、今と同じ形：`{ identity, system, default, ready, configuration, attrPath, check }` と、NixOS だけの `report`。
- 単位のテストは、Linux の check だけにする（今と同じ）。

- [ ] 18 構成の drvPath を `before-18.txt` と比べ、違いを説明する

## 作業 2：道具

- 作る（試作の中で）：`nix/tools/{builds,dev-shells,formatting}.nix`、`nix/tools/{ci,drv-paths,installer,update}/`。1 つずつ flake-parts の module で、関数と script は同じ directory の file に置く。中身は変えない。
- `flake.nix`：`nix fmt` と `nix develop` に要る 2 つだけを上に置き、残りは partition に入れる。
- installer の fixture は、`compare/installer-fixture/` の形にする。

- [ ] `formatter`・`devShells`・`fix` の drvPath が、今と同じ
- [ ] 道具の check とテスト（VM 以外）が通る
- [ ] `ciJobs` が挙げるものを、今のものと比べて説明する
- [ ] `render-workflows` の差分を説明する

## 作業 3：lint

- 作る：`nix/tools/lint/`。rule は `only-host-prioritizes`・`os-installs-no-app`・`system-writes-no-home`。deadnix・statix と並ぶ check にする。
- [ ] 違反の見本を入れると止まり、外すと通る（1 回だけ示す）

## 作業 4：リポジトリに入れる

- 入れ替える：`flake.nix`・`nix/`。kdeconnect への、利用者の未 commit の変更（GUI の session だけで使う）は、GUI の session しかなくなるので、新しい形でも同じ意味になる。
- 直す：`nix/loader/default.nix` の冒頭の規則（設計の「規則の変更」のとおりに、短く書き直す）、`AGENTS.md`（なくなる file への参照）
- [ ] 古い path と、なくなった名前を検索して、残りがない

## 作業 5：確かめる

- [ ] `nix flake check --no-update-lock-file`（VM のテストを含む）
- [ ] 18 構成の drvPath を、もう 1 度比べる
- [ ] 「特に見るところ」を 1 つずつ示す
- [ ] 実機の構成（`x86_64-linux-a--deployment-native--theme-dark`）を build し、今の system と `nix store diff-closures` で比べる（切り替えはしない）
- [ ] 変更の全体を、もう 1 度読み直す

## 作業 6：片付け

- [ ] 設計と計画を消す。残す理由は、規則のコメントに移っていることを確かめる
- [ ] 報告：push の後、次の自動更新（04:40）までに 1 度、手で切り替えること。試作の directory を消してよいこと。まだ確かめていないこと（実機での切り替え、Mac での build）
