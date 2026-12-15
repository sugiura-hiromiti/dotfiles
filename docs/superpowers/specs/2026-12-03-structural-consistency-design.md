# 構造による一貫性の保証 — 設計

**状態:** 実装済み（2026-12-11）。[Phase 3–4 計画](../plans/2026-11-30-media-desktop-integration-phase3-4.md) の Phase 3 より前にすべて入れた。手順と検証の結果を記した実装計画（`docs/superpowers/plans/2026-12-03-structural-consistency.md`）は、移行の後に消した。commit `cf12ece1` で読める。

**基準:** [Feature API と内部 Composition](./2026-11-10-feature-capability-provider-contract-design.md)、[Media / desktopIntegration / fileAssociations リファクタリング設計](./2026-11-21-media-desktop-integration-design.md)、[GUI セッションへの寄与](./2026-12-02-session-contributions-design.md)。食い違う箇所はこの文書を優先する（「既存の文書の改訂」）。

**目的:** 正しさを、テストではなく構造・一貫性・責務の分離で保証する。

## 問題

2026-12-03 の監査で見つかったもの。

- **同じ値を複数の module が書く。** 定義の衝突が 6 か所ある: catppuccin（`nix/home/base.nix:17`。このため `theme.nix:56` は効かない）、gh（`ai-tools.nix:51`）、greetd と noctalia-greeter（NixOS `session-gui.nix:117,140`）、wvkbd（`osk.nix:24`）、geonkick（`dtm.nix:88-90`）、上流の `programs.noctalia`（`noctalia-shell.nix:256-262`）。Host が `false` を書くと衝突で止まるもの、`mkForce false` で一部だけ止まるもの、優先度で黙って負けるものが混在する。
- **依存の向きが逆、または層をまたぐ。** Program が Feature を読む（`nixos/programs/prismlauncher/default.nix:20`）。Browser の 3 Program（firefox・glide・qutebrowser）が、Feature の option `browser.provider` の enum に自分の名前を宣言する（`firefox/default.nix:60` など）。Feature が上流を読み書きする（例: `org-protocol.nix:17,35` と `mime-apps.nix:33` が読み、ai-tools の `claude-code.nix:56`・`codex.nix:161`・`mcp.nix:34-52` が書く。上流を読む Feature の file は 11 個）。Host が上流を書く（x86_64 の `home.nix:8-21` の `programs.noctalia`、`nixos.nix` の `boot.kernelPackages`）。Provider の登録表（`dotfiles.terminalProviders`・`dotfiles.portalProviders`）を Feature の file が宣言し、Program がそこへ書く。
- **同じことに複数の方法がある。** Program の有効化（`mkDefault`、通常の優先度、Program 自身）、設定の上書き（mpv `:15-17` の独自 option、noctalia と claude-code の通常優先度、codex `:163` の `recursiveUpdate`）、テーマの情報源（specialArg の `theme` と `catppuccin.flavor`）、Linux 限定の書き方、Darwin アプリの導入元（3 か所）。
- **情報源が重複している、または無い。** OSK の signal コマンド（`wvkbd/default.nix:16-22` と NixOS `osk.nix:10,27,59`）、homeDirectory の計算（4 か所）、リポジトリの場所 `~/dotfiles` の直書き（glide `:99`、`codex.nix:79`、`variants/ai-tools/nixos.nix:18`、`nixos-bootstrap.nix:16`）、git・jujutsu の `emacsclient`（`:29`）。kitty は dark で Mocha を使うが、flavor は Frappé（`kitty/default.nix:55`。quick access は `:78` で Frappé 固定）。
- **profile の種類が多く、上流を書く。** os・systems・variants・hosts の 4 種類が `common.nix` と `<target>.nix` を重ねる。上流を書く profile file は 11 個（variant 7、os 2、Host 2）。variant は実行時文脈（theme・session）と Feature の選択を兼ね、specialArg の `hasGui`・`theme`・`session` で分岐する。
- **テストが配線を一つずつ保証している。** 手作りの Home・NixOS を評価して option の値を確かめるテストが 17 本ある（Feature 単位 12、全 Host 単位 2、impermanence・storage-provisioning・recovery-boot）。Feature 単位と全 Host 単位の 14 本だけで 16 file・3,479 行あり、評価に約 130 秒（Feature 単位）と約 80 秒（全 Host 単位）かかる。module の assertion 33 件のうち 28 件は防御的（「assertion の行き先」）。配線を足すたびにテストと assertion が増え、エージェントもそれを真似る。
- **meta の処理が meta 以外の file にある。** Provider の登録表の宣言、Niri の重複キー検出（`niri/default.nix:106`）。`niri validate` はテストの中でしか走らない。module の中でスクリプトを作る 8 か所のうち 6 か所は shellcheck を通していない。

## 方針

1. **値ごとに所有者を 1 つにする。** 他の層は、所有者が用意した入口（option・要求表・寄与表）を通して影響する。
2. **依存は一方向。** Host → Feature → Program → 上流。Feature 同士の要求も循環させない。Feature は Program の情報を、Program の読み取り専用 option からだけ得る。
3. **規則は import 時に module を包んで強制する。** 違反は評価で止まる。事後の検査は、パスの直書きを探す text lint だけにする。
4. **手書きのテストは meta だけ。** meta 以外は、meta が強制する構造、全実構成への検査、実際に動かすテストで保証する。保証するのは、実構成が使う組み合わせだけ。
5. **構造だけの変更は、全構成の drvPath を前後で比べて確かめる。**
6. **シェルスクリプトに逃げない。** 設定と処理は、Nix の option・上流の module・パッケージで宣言する。スクリプトは、命令を渡すしかない所（portal の `cmd=` など）にだけ置き、`writeShellApplication` で作る。

### meta とそれ以外

|                  | meta                                                                                     | meta 以外                                                                                                     |
| ---------------- | ---------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------- |
| 意味             | 構成を組み立て、一貫性を保つ側                                                           | その上に載る構成そのもの                                                                                      |
| 例               | 組み立て（hosts・targets）、層の制限、要求表、寄与表、登録表、CI の生成、apps、installer | Feature、Program、Host の設定、base（boot・storage・impermanence を含む）                                     |
| 保証             | 偽の入力による手書きのテスト。違反する場合も含める                                       | 構造、全実構成への検査（build・`niri validate` など）、実際に動かすテスト（VM、偽コマンドでのスクリプト実行） |
| 手書きの値テスト | 書く                                                                                     | 書かない                                                                                                      |

### 用語

| 用語       | 意味                                                                                                                                         |
| ---------- | -------------------------------------------------------------------------------------------------------------------------------------------- |
| 実構成     | flake が出力する構成。今は 28（NixOS 12、Home 12、nix-darwin 4）                                                                             |
| 要求表     | Feature が Program や他の Feature を必要とする理由を書く表（`dotfiles.programs.<name>.requestedBy`・`dotfiles.features.<name>.requestedBy`） |
| 寄与表     | 複数の寄与元が項目を足し、1 つの読み手が使う表（session の表など）。base で宣言する                                                          |
| 登録表     | Provider が自分を登録する寄与表（`terminalProviders`・`portalProviders` など）                                                               |
| 構成子     | Program・Feature の宣言と共通の報告を作る関数（`nix/lib/`）                                                                                  |
| 実行時文脈 | theme（light・dark）と session（gui・tty）。組み立てが構成ごとに決める                                                                       |
| allowlist  | 移行中だけ置く、層の制限の違反の一覧                                                                                                         |

## 層と所有者

### 値の所有者

| 値                                     | 所有者                    | 他の層からの影響のさせ方          |
| -------------------------------------- | ------------------------- | --------------------------------- |
| Program の有効化                       | Host                      | Feature は要求表に理由を足す      |
| Feature の有効化                       | Host                      | 他の Feature は要求表に理由を足す |
| 上流の option（`programs.*` など）     | その Program、または base | Host は Program の option を書く  |
| 寄与表・登録表                         | 表（base で宣言）         | 寄与元が項目を足す。読み手は 1 つ |
| 上流を直接書くハードウェア・配置の設定 | deployment                | —                                 |
| 実行時文脈                             | 組み立て                  | 読み取り専用の option として読む  |

### 層ごとの制限

| 層         | 置き場所                                            | 書けない                                                                       | 読めない                                              |
| ---------- | --------------------------------------------------- | ------------------------------------------------------------------------------ | ----------------------------------------------------- |
| Host       | `nix/profiles/hosts/<name>/{common,<target>}.nix`   | `dotfiles` 以外のすべて                                                        | —                                                     |
| Feature    | `nix/modules/<target>/features/` と共通の interface | `dotfiles.programs.*.enable`、`dotfiles.features.*.enable`、上流（例外は下記） | 上流（例外は下記）                                    |
| Program    | `nix/modules/<target>/programs/`                    | `dotfiles.features`、自分以外の `dotfiles.programs.*`                          | `dotfiles.features`、自分以外の `dotfiles.programs.*` |
| base       | `nix/modules/<target>/base/`、`nix/home/base.nix`   | `dotfiles.features`、`dotfiles.programs`                                       | `dotfiles.features`、`dotfiles.programs`              |
| deployment | `nix/profiles/hosts/<name>/deployments/`            | —                                                                              | —                                                     |

決定: Program は `dotfiles.features` に option も宣言しない。今は Browser の 3 Program が、`browser.provider` の enum に型を再宣言して自分の名前を足している（Feature API の設計）。これは Program から Feature への依存になる。選択肢は Feature の interface が列挙し、Provider の Program は登録表（`dotfiles.browserProviders`）に自分を登録するだけにする。Provider を足すときは Feature の interface も直す。包み方で、Program の module が `options.dotfiles.features` を宣言したら止める。

#### Feature が触れてよい上流

決定（厳格）: Feature は上流を読み書きしない。例外として書いてよい上流は次だけにする。読めるのは `dotfiles.*` だけで、`osConfig` も読まない（system 側は、同じ Feature の NixOS 側の実装が扱う）。home・XDG・リポジトリの場所は base の `dotfiles.paths` から読む。

| 書いてよい上流                                | 理由                                                 |
| --------------------------------------------- | ---------------------------------------------------- |
| `assertions`・`warnings`                      | 自分の option の値の確認を報告する                   |
| `home.packages`・`environment.systemPackages` | 設定のないパッケージを足すだけで、所有者のいない一覧 |

今の上流の読み書きは、次の移動先へ移る。上流を読む 11 file は、どれも上流を書く file なので、書き込みと一緒に移る。

| Feature                        | 今書いている上流                                                                                                 | 移動先                                                                                                                                                                    |
| ------------------------------ | ---------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| aiTools                        | `programs.claude-code`・`programs.codex`・`programs.mcp`・`mcp-servers`・`home.file.".agents/skills"`            | claude-code・codex・mcp の Program（新設）。skills は codex Program へ                                                                                                    |
| aiTools（NixOS。今は variant） | `programs.nix-agent`                                                                                             | nix-agent Program（NixOS、新設）                                                                                                                                          |
| desktopIntegration             | `xdg.mimeApps`、Portal の設定 file と `dbus.packages`、termfilechooser の設定、`xdg.desktopEntries.org-protocol` | mime は base の寄与表（Phase 3 の fileAssociations はこれに寄与する）、Portal の方針は session の Program、termfilechooser Program（新設）、org-protocol は emacs Program |
| dtm                            | `programs.reaper.packages`                                                                                       | reaper Program の option                                                                                                                                                  |
| dtm（NixOS）                   | `services.pipewire.*`                                                                                            | base audio の option                                                                                                                                                      |
| media                          | `programs.firefox.nativeMessagingHosts`、`xdg.mimeApps`                                                          | firefox は消す（firefox Program が同じ `ff2mpv-rust` を自分で登録している）、mime は base の寄与表                                                                        |
| noctaliaShell                  | `programs.noctalia.*`、`systemd.user.*`                                                                          | noctalia Program（新設）                                                                                                                                                  |
| theme                          | `catppuccin.*`、`home.pointerCursor`                                                                             | base（「Theme」）                                                                                                                                                         |
| autoRotation（NixOS）          | `services.iio-niri.*`、`services.udev.extraRules`                                                                | iio-niri Program（NixOS、新設）                                                                                                                                           |
| osk（NixOS）                   | `i18n.inputMethod.fcitx5`                                                                                        | base inputMethod の option                                                                                                                                                |
| sessionGui（NixOS）            | `programs.niri.*`、`services.greetd.*`、`services.displayManager.noctalia-greeter`                               | niri Program（NixOS、新設）、Greeter の Program（noctalia-greeter・tuigreet、新設）                                                                                       |
| impermanence・storage（NixOS） | `boot.initrd.*`、`fileSystems.*`、`preservation.*`、disko                                                        | NixOS base。どの NixOS 構成でも bootstrap が有効にしている（installer の契約）ので、常に有効な土台になる。各所有者の preservation の要求は base の寄与表へ                |

代案（採らない）: 上流の namespace ごとに所有者（Program・base・Feature）を宣言し、所有者以外の書き込みを止める。変更は少ないが、「Feature は上流を読み書きしない」が崩れ、上流を書く層が 2 つになる。

#### 読み取りの規則

決定済みの「Program は `dotfiles.features` を読まない」に、次を足す。どちらも今の違反は 0 件。

- Program は自分以外の `dotfiles.programs.*` を読まない。Program 同士の配線は Feature が行う（Feature が Program の読み取り専用 option を読み、別の Program の option に書く）。
- base は `dotfiles.features`・`dotfiles.programs` を読まない。base は全員が使う土台で、読むのは実行時文脈と自分の option だけ。

#### 上流の値の書き手

層の制限のあとで上流を書くのは、Program・base・deployment だけになる。これらの間の二重の書き込み（例: `nix/home/base.nix` と Theme の catppuccin）は、層の制限では見つからない。

決定: 入れる。包んだ module（base・Program）が書いた上流の path を記録し、統合しない値（真偽値・文字列など）を 2 つ以上の module が書いたら、評価で止める。一覧（`listOf`・`lines`）と、鍵ごとに統合される attrset の別々の鍵は対象外。option の型を見て submodule の中までたどり、`mkIf` の条件を評価する（選ばれていない Provider の書き込みを数えない）。仕組みは一番大きくなるので、6 段で入れる。

2026-12-10 の試作で、次も決めた（利用者の判断）。

- 優先度は問わない。`mkDefault` の値を別の module が上書きしていても、書き手は 2 つと数える。統合しない値の所有者は 1 つだから。
- 1 つの file を 1 つの書き手と数える。同じ file の中の 2 つの定義は止めない。
- 包む関数が、記録する module ごとに検査の module を import する（module system は、同じ key の module を 1 回だけ読む）。包んだ module を読み込む評価では、組み立てに関係なく検査が働く。
- 型を知らない option（`dagOf` など）は、値の全体を 1 つの値と数える。attrset でない定義（submodule に渡す関数など）の中はたどらない。
- Host と deployment の書き込みは数えない。Host は `dotfiles` だけを書き（2 段）、deployment は包まない。

### 包み方

2026-12-03 の試作で確かめた方法。

- **読み取りの制限:** 包んだ module に渡す `config` のうち、禁止した path を、読むと file 名付きで throw する値に置き換える。遅延評価なので、読まなければ何も起きない。
- **書き込みの制限:** module が返した定義を、`mkIf`・`mkMerge`・`mkOverride`・`mkOrder` を透過して pattern（例: `dotfiles.programs.<任意>.enable`）でたどる。見つかれば、file 名と path を示す assertion で止める。module 自身の定義を見るので、Host の値に隠れた `mkDefault` の書き込みも見つかる。無限再帰を避けるため、assertion として遅延評価する。
- **Host の制限:** resolver が Host file を、関数の引数を保ったまま（`lib.setFunctionArgs`）包む。最上位の鍵が `dotfiles` 以外なら throw する（`mkIf` などは透過する）。
- **包む単位:** directory。`features/` は Feature、`programs/` は Program、`base/` は base。NixOS も Home と同じく directory から読み込む（今は `nix/modules/nixos/default.nix` に列挙している）。包んだ module の `imports` も同じ層として包む。外部の module（catppuccin など）は包まない。
- **制約:** `_type` の印に頼る。pattern より深い書き込みは、throw ではなく assertion で報告する。
- **置き場所:** 仕組みは `nix/lib/`（meta）。テストは偽の module で、許す場合と止める場合の両方を確かめる。

### allowlist

- 層の制限を入れたとき、残る違反を file の一覧で載せる（残るのは「Feature の上流の読み書き」だけ）。移行中だけ置く。
- 新しい項目は足さない。違反しなくなった項目が残っていれば失敗する。
- 0 件になったら（4 段の最後）仕組みごと消す。恒久的な例外は、理由とともにこの文書の規則に書く。

## 要求表

Feature は Program や他の Feature の `enable` を書かず、要求表に理由を足す。要求表は依存グラフの辺（誰が・なぜ必要とするか）を、そのままデータとして持つ。

```nix
dotfiles.programs.mpv.requestedBy.media = "media plays video files with mpv";
dotfiles.features.terminal.requestedBy.desktopIntegration = "termfilechooser opens Yazi in the terminal";
```

- `enable` の既定値は「要求がある」（`requestedBy != { }`）。
- Host の `enable = false` は、定義の衝突なしに勝つ。要求が残っていれば、assertion で評価を止め、要求元と理由を列挙する（例: `dotfiles.programs.mpv.enable is false, but requested by: media (media plays video files with mpv)`）。
- Host は、要求がなくても `enable = true` で有効にできる。
- 鍵は要求元の Feature 名。Feature の中で分けるときは `media.video` のようにする。
- 要求は、要求元が `active` のときだけ入る（構成子が `mkIf` を入れる）。
- 要求表に書くときは優先度を変えない。表を `mkForce` などで上書きすると他の要求を消せるので、包み方が止める。
- 名前: 試作では `requests` だったが、「Program が要求する」と読み違えないよう `requestedBy` にする。

### Feature の要求

- 意味: Program への要求は「この Program が要る」。Feature への要求は「この機能が要る。実装は Host の選択に従う」。
- 要求された Feature の選択（例: `terminal.provider`）は Host が書く。書いていなければ、module system が「値が定義されていない」で止める。依存の確認ではなく、決定を求めている。
- Feature 間の要求は、Feature の共通の interface に書く。選択と同じく全 target に入るので、NixOS と Home で食い違わない（例: 「他の Feature が有効かを見る assertion」の `termfilechooser.nix:84`）。
- 要求は循環させない。循環すると、module system が infinite recursion で止まる。
- 今ある Feature 間の要求は 2 本: desktopIntegration → sessionGui（Portal Provider を選んだとき）、desktopIntegration → terminal（termfilechooser を選んだとき）。

### `enable` を書かない理由

`enable = true` を直接書いても module system は動く。それでも要求表にするのは、`enable` が 1 つの真偽値で、書き手が複数いると値を取り合うから（「上流の値の書き手」と同じ考え）。

- 取り合いは優先度で黙って決まる。今の Feature は `mkDefault true` で書くので、Host の `false` が黙って勝つ。そのため各 Feature が「必要な Program が有効か」を assertion で確かめている（8 件。理由は `terminal.nix:91-93` のコメント）。逆に Host の `mkForce false` は Feature の `true` に黙って勝ち、負けた定義は `definitionsWithLocations` にも残らない。
- `enable` を書けるなら `false` も書けるので、Feature が別の Feature の必要なものを止められる。
- 要求表なら `enable` を書くのは Host だけになる。構成子が最終的な `enable` と要求を突き合わせるので、優先度に関係なく止まる。直接書く形で同じことを保証するには、包み方が値（`true` か）と優先度まで調べる必要がある。
- module system の衝突エラーは file と値を並べるだけで、直し方に `lib.mkForce`・`lib.mkDefault` を勧める。要求表の報告は、要求元と理由を並べる。

### 構成子

Program と Feature の interface は、共通の構成子（`nix/lib/`）で作る。

| 構成子      | 宣言するもの                                                                                                                                | 報告                                           |
| ----------- | ------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------- |
| `mkProgram` | `enable`、`requestedBy`、`description`、`platforms`、GUI が必要か、読み取り専用の `active`                                                  | 要求があるのに無効、対応しない platform で有効 |
| `mkFeature` | `enable`、`requestedBy`、`description`、`platforms`、GUI が必要か、読み取り専用の `active`、target に依らない option、他の Feature への要求 | 要求があるのに無効、対応しない platform で有効 |

- `active` は「`enable` で、かつ実行時文脈が要件を満たす」。実装は `active` で有効になる。実装の構成子が `mkIf` を入れ、実装は自分で `mkIf cfg.enable` を書かない。
- 宣言の書き方（`enable` の文言、`description` の言い回し、`defaultText`）は構成子が揃える。

### base の CLI Program

`base/cli.nix` は 21 個の Program を `mkDefault true` で有効にする。base が要求表に書くと、Host がどれかを `false` にしたとき assertion で止まる。

決定: cli Feature を作る。`dotfiles.features.cli.programs.<name>`（真偽値、既定 true、今の 21 個）を持ち、true のものを要求する。Host は `common.nix` で cli を選び、要らない Program は `cli.programs.<name> = false` で外す。要求の理由に、この外し方を書く。21 個はすでにそれぞれ Program（`nix/modules/home/programs/<name>/`）なので、変わるのは要求する側だけ。emacs と yazi は desktopIntegration も使う（org-protocol・termfilechooser）ので、desktopIntegration も要求する。cli から外しても、desktopIntegration が有効なら有効のまま。

代案（採らない）: Program の構成子に「既定で有効」を持たせる。Program の有効化の所有者が Host でなくなり、有効化の方法が 2 つになる。

`cli.nix` の 2 つの NOTE（noctalia の依存だったもの、nushell で使わないもの）は、この一覧を減らす変更として別に扱う。

## Profile: Host だけ、`dotfiles.*` だけ

variant・os・systems の profile を消す。残るのは次のもの。

```text
nix/profiles/
  hosts/<name>/
    meta.nix          Host の定義（data）
    common.nix        全 target で宣言された option だけを書く（Feature の選択など）
    <target>.nix      target 固有の option（Program の有効化など）
    deployments/<d>/  ハードウェアと配置。制限なし
  identities/         account の identity（data。module ではないので制限の対象外）
```

- Host file が `dotfiles` 以外を書くと、評価が止まる（resolver が包む。試作済み）。deployment は制限しない。
- `common.nix` に target 固有の option を書くと、他の target で未宣言の option になり評価が止まる。追加の仕組みは要らない。
- 選択（Feature の有効化と Provider の選択）は Host が書く。選択でない既定値（その Feature が有効なら、どの Host でも同じ値）は所有者の既定値にする。
- 今の違反は 2 件（どちらも x86_64）:
  - `home.nix` の `programs.noctalia.settings.bar.main.monitor."eDP-1"` → noctalia Program（新設）の option。
  - `nixos.nix` の `boot.kernelPackages` → `deployments/native/nixos.nix`（`deployments.native.modules`）。

## Variant の撤去

### 実行時文脈

- 実行時文脈は、組み立てが 1 回だけ設定する読み取り専用の option にする: `dotfiles.runtime.theme`（`light`・`dark`）、`dotfiles.runtime.session`（`gui`・`tty`）。名前は `nix/runtime-contexts.nix` の用語に合わせた。
- specialArg の `theme`・`session`・`hasGui` を消す。今 `theme` を読むのは kitty と noctalia-shell だけ、`hasGui` は profile だけで、`session` は誰も読まない。
- `nix/runtime-contexts.nix` の theme・session は `profiles` と `hasGui` を失い、名前だけになる。`targetAxes` は残す。

### Feature の interface

- Feature の選択は `common.nix` で 1 回書く。そのため、Feature の interface（`enable` と、target に依らない option）を全 target で宣言する。実装は target ごとに残す。
- interface は `nix/modules/shared/features/<name>.nix`、実装は `nix/modules/<target>/features/<name>.nix`。target 固有の option は実装の側で宣言し、Host は `<target>.nix` に書く。Darwin も interface を読み込む（実装がなければ何もしない）。
- 今 Home と NixOS で別々に宣言している option（game・sessionGui など）は、interface の 1 つにまとめる。

### GUI を必要とするもの

Linux の Host には、session が gui の構成と tty の構成がある（例: `x86_64-linux-a--deployment-native--theme-dark--session-gui` と `…--session-tty`）。今は gui の構成にだけ session-gui などの variant が入り、Host と variant は `hasGui` で分岐して GUI のものを有効にする（`hosts/x86_64-linux-a/home.nix:8,26,30` など）。variant を消すと、Host の `common.nix` に書いた選択（`dotfiles.features.noctaliaShell.enable = true;` など）は、gui と tty の両方の構成に入る。

- 決定: GUI を必要とする Feature・Program はそれを宣言し、共通の仕組みが tty の構成で止める。Host は `hasGui` で分岐しない。
- 決定: 「止める」は、`enable`（Host の選択）を true のまま、`active` を false にすること。実装は `active` のときだけ効くので、tty の構成には何も生成しない。エラーにはしない。エラーにすると、GUI の Feature を選んだ Host の tty の構成が必ず評価で止まり、避けるには Host が session で分岐するしかないため。
- GUI が要る Feature・Program は、GUI の要らない Feature から要求されても、tty では `active` にならない（例: media が要求する krita）。
- 宣言する先: 今 gui の構成だけで有効なものに限り、drvPath を変えない。
  - Feature: noctaliaShell、osk、autoRotation、sessionGui、desktopIntegration。
  - Program: hazkey（NixOS）、libskk、krita。
  - base: `inputMethod.enable`・`boot.noGuiSpecialisation.enable` の既定値と、tty での `systemd.defaultUnit = "multi-user.target"` を、`dotfiles.runtime.session` から決める。
- terminal・dtm・game・media は今 tty の構成でも有効なので、宣言しない。tty で止めるのは振る舞いの変更なので、ここでは行わない。

### variant と os の中身の移動先

target に依らない option は Host の `common.nix`、target 固有の option は `<target>.nix` に書く。

| 今の場所                     | 中身                                                                                                  | 移動先                                                                                                  |
| ---------------------------- | ----------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------- |
| variants/ai-tools            | `aiTools.enable`                                                                                      | 4 Host                                                                                                  |
| variants/ai-tools/nixos.nix  | `programs.nix-agent` 一式                                                                             | aiTools の NixOS 実装が nix-agent Program（新設）を要求する。flake の場所は `dotfiles.paths.repository` |
| variants/desktop-integration | `desktopIntegration.enable`、`browser.provider = "glide"`、`fileChooser.provider = "termfilechooser"` | Linux Host                                                                                              |
| 同上                         | Darwin の `programs.glide.enable`                                                                     | Darwin Host の `home.nix`（Phase 4 で `browser.provider` 経由に置き換える予定のまま）                   |
| variants/dtm                 | `dtm.enable`                                                                                          | x86_64                                                                                                  |
| variants/game                | `game.enable`                                                                                         | x86_64・aarch64-linux・aarch64-darwin-a                                                                 |
| variants/media               | `media.enable`                                                                                        | 4 Host                                                                                                  |
| variants/noctalia-shell      | `noctaliaShell.enable`、`ddc.enable`                                                                  | Linux Host                                                                                              |
| variants/session-gui         | `sessionGui.enable`、`media.graphics.krita.enable`、`programs.libskk.enable`                          | Linux Host                                                                                              |
| 同上                         | `sessionGui.session = "niri"`、`greeter.enable`、`greeter.backend = "noctalia"`                       | 所有者の既定値                                                                                          |
| 同上                         | `home.packages = [ xwayland-satellite ]`                                                              | niri Program                                                                                            |
| 同上                         | `inputMethod.enable`、`boot.noGuiSpecialisation.enable`                                               | base の既定値（実行時文脈から）                                                                         |
| variants/session-tty         | `systemd.defaultUnit`                                                                                 | base の boot（実行時文脈から）                                                                          |
| variants/terminal            | `terminal.enable`、`terminal.provider = "kitty"`                                                      | 4 Host                                                                                                  |
| variants/theme-*             | `theme.enable`、`catppuccin.flavor`                                                                   | Theme（「単一の情報源」）                                                                               |
| os/darwin/darwin.nix         | `homebrew.enable`、casks、taps                                                                        | darwinApps の Darwin 実装                                                                               |
| os/*/home.nix                | `home.homeDirectory`                                                                                  | base（account から）                                                                                    |
| os/darwin/home.nix           | `darwinApps.enable`                                                                                   | Darwin Host                                                                                             |
| os/linux/home.nix            | `home.packages = [ wl-clipboard-rs ]`                                                                 | Home base（Linux のとき）                                                                               |
| systems/*                    | 空                                                                                                    | 削除                                                                                                    |

ほかに消すもの: meta.nix と account の `variants`・`roles`、resolver の variant の分岐、`effectiveVariants`・`effectiveRoles`、game テストの variant の部分、`nix/lib/hosts.nix` の TODO の role/variant の項目。

## 単一の情報源

| 情報                     | 情報源                                                                                                                                                    | 今                                                                                             |
| ------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------- |
| 色（flavor）             | Theme。light・dark から flavor への対応はここだけ                                                                                                         | specialArg の `theme` と `catppuccin.flavor`                                                   |
| home ディレクトリ        | account。既定値（Linux は `/home/<name>`、Darwin は `/Users/<name>`）の補完は 1 か所で、base が書く                                                       | 4 か所で計算                                                                                   |
| リポジトリの場所         | `dotfiles.paths.repository`（新設、全 target）                                                                                                            | 4 か所で `~/dotfiles` を直書き                                                                 |
| 作業場所とメディアの場所 | `dotfiles.paths.workspaceRoot`・`mediaDirectory`（全 target。`downloads` はリポジトリの場所と同じく組み立てが書く）。Home と NixOS の preservation が読む | Home の既定値と、NixOS の preservation の直書き（`Downloads/awa`・`Downloads/media`）の 2 か所 |
| OSK の signal コマンド   | 1 つの定義を Home と NixOS が使う                                                                                                                         | 2 か所                                                                                         |
| エディタのコマンド       | emacs Program の `EDITOR`・`VISUAL`                                                                                                                       | git・jujutsu が `emacsclient` を直書き                                                         |

### Theme

決定: 色の情報源は Theme の 1 か所。light・dark から flavor への対応は Theme にだけ置く。Theme は Feature ではなく base に置く。Theme はすべての Home 構成で有効で、仕事は上流（`catppuccin.*`・`home.pointerCursor`）を書くことだから。

flavor は全 target 共通の読み取り専用 option `dotfiles.theme.flavor` にし、Home・NixOS・Darwin の base が `catppuccin.flavor` に書く。色が要る Program は `dotfiles.theme.flavor` を読む（Program は Feature を読めない）。

範囲の外: Emacs・WezTerm・Neovim・Ghostty は、OS の外観に合わせて実行中に色を切り替えるので、light と dark の flavor を自分の設定 file に書いている。Alacritty は 1 つの flavor に固定している。どれも構成の実行時文脈で色が決まるものではないので、Theme の対応にも受入条件にも含めない（利用者の判断）。

kitty は、構造の変更の間は今の対応（dark で Mocha）を保つ。flavor に従わせるのは別の変更にする。

## テストと assertion

### 手書きのテストは meta だけ

- meta のテストは偽の入力を使い、違反する場合も含める。
- meta 以外には、option の値を確かめる手書きのテストを書かない。
- 実構成が使う組み合わせだけを保証する。alacritty・wezterm・qutebrowser・tuigreet だけのためのテストは置かない。
- meta 以外の file にある meta の処理は meta に移し、そこでテストする: Provider の登録表の宣言、Niri の重複キー検出。

### 全実構成への検査

| 検査            | 内容                                                                                    | 状態                       |
| --------------- | --------------------------------------------------------------------------------------- | -------------------------- |
| `build-*`       | 全実構成を build する                                                                   | 既存                       |
| `niri validate` | niri Program が、生成した設定を build 時に検証する。全構成の build で走る               | 新設（今はテストの中だけ） |
| `mpv.conf`      | mpv Program が、生成した設定を build 時に mpv に読ませる。Linux の全構成の build で走る | 新設（今はテストの中だけ） |
| shellcheck      | 残るスクリプトを `writeShellApplication` で作り、build 時に走らせる                     | 新設（別の変更）           |

#### `niri validate`

niri Program が、生成した設定を build 時に `niri validate` で検証する。今はテスト（session-gui-home・desktop-integration-home）の中でしか走らないので、この 2 つを消す 4.3 で、先に入れる。生成物の中身は変わらない（drvPath は変わる）。

#### `mpv.conf`

mpv Program が、生成した `mpv.conf` を build 時に mpv に読ませ、mpv の知らない option や読めない値があれば build を止める。今は media-home の中でしか走らないので、media-home を消す変更（4.3）で入れる。Darwin の build の中で mpv が動くかは確かめていないので、Linux だけにする。生成物の中身は変わらない（drvPath は変わる）。

#### スクリプト

方針 6（シェルスクリプトに逃げない）に従う。module の中でスクリプトを作る file は 8 個ある。Home は `ai-tools/claude-code.nix`、`desktop-integration/termfilechooser.nix`、`noctalia-shell.nix`、`features/osk.nix`、`emacs/darwin-app.nix`、`emacs/default.nix`。NixOS は `impermanence/impermanence.nix`、`features/osk.nix`。うち 6 個は shellcheck を通していない。

- まず減らす。スクリプトごとに、上流の option・module・パッケージで置き換えられないかを見る。
- 残るものは `writeShellApplication` で作り、依存は `runtimeInputs` に書く。build 時に shellcheck が走る。
- どちらも振る舞いが変わる（`writeShellApplication` は既定で `set -o errexit -o nounset -o pipefail` を足す）。構造の移行（0–7 段）には入れず、スクリプトごとに動かして確かめる別の変更にする（「振る舞いの変化」）。

### テストの置き場所・登録・名前

| 置き場所                          | 中身                                                              | check の名前        |
| --------------------------------- | ----------------------------------------------------------------- | ------------------- |
| `nix/tests/meta/<仕組み>.nix`     | meta の手書きテスト（installer を含む）                           | `meta-<仕組み>`     |
| `nix/tests/behavior/<名前>.nix`   | meta 以外を実際に動かすテスト（VM、偽コマンドでのスクリプト実行） | `behavior-<名前>`   |
| `nix/apps/<app>/tests/`           | app の meta テスト                                                | 今のまま            |
| `nix/checks.nix` が実構成から作る | 全実構成への検査                                                  | `build-<構成>` など |

- `behavior` は「実際に動かして振る舞いを確かめる」の意味。`runtime` にしないのは、実行時文脈の `dotfiles.runtime` と、installer の `installer-runtime` に重なるため。
- `nix/checks.nix` は directory の中身をそのまま check にする（手で並べない）。directory の直下の `.nix` file が 1 つの check になり、下の directory とほかの file は補助になる（installer の補助は `nix/tests/meta/installer/`）。VM を使うものは、名前を `-vm` で終え、VM の組に入る。
- この 2 つの directory のテストは、Linux だけで作る（利用者の判断）。評価だけのテストはどの platform でも結果が同じで、Darwin の振る舞いは platform を偽って確かめる（`meta-constructors`）。ほかのテストは Linux のプログラムか VM を動かす。Darwin で動かすテストが要るようになったら、そのときに仕組みを足す。
- 境界は静的な検査で強制する: `nix/tests/meta/` の file は、`nix/modules/`・`nix/profiles/hosts/` の file を直接 import しない（構成が要るときは fixture の Host から組み立てる）。補助の file も含めて、上へ向かう相対 path（`../`）をすべて数える。文字列やコメントの中のものも数え、1 つでもあれば meta の check がすべて止まる。全実構成を見る meta のテスト（deployment-model）は、構成を `nix/checks.nix` から引数で受け取る。
- installer の fixture は、bootstrap の構成が読む file を、組み立てが持つ一覧（`nix/configurations/nixos-bootstrap-files.nix`）から写す。一覧から漏れた file は、installer の e2e テストで見つかる。
- 今の check の名前を変えると、CI の生成と ci-contract も直す。

### 今の検査の行き先

| 行き先                         | 検査                                                                                                                                                                                                                                  |
| ------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 残す（meta）                   | treefmt、deadnix、statix、ci-contract、facter-readiness、deployment-model、embedded-home-manager-*、bootstrap、installer の 4 本（iso・runtime・fixture・e2e）、apps の 2 組、deployment-identity-vm                                  |
| 残す（meta 以外）              | build-*、root-device、impermanence-vm                                                                                                                                                                                                 |
| 実際に動かすテストに変える     | desktop-integration-wrapper（下記）                                                                                                                                                                                                   |
| 移行のあとで消す               | session-gui-hosts、desktop-integration-hosts                                                                                                                                                                                          |
| 置き換える構造と同じ変更で消す | Feature 単位の 11 本（dtm-home、dtm-nixos、game-home、game-nixos、media-home、terminal-home、session-gui-home、session-gui-nixos、desktop-integration-home・-mime、auto-rotation）、impermanence、storage-provisioning、recovery-boot |

それぞれを消す変更は「移行」に書く。

desktop-integration-wrapper: このテストは option の値の確認に加えて、ラッパーを偽の Terminal と Yazi で実際に動かし、空白・引用符・`$` を含むパスの受け渡しを確かめている。これは meta 以外に許した「実際に動かすテスト」なので、消さずに `nix/tests/behavior/` へ移す。ラッパーを作る Nix の関数を termfilechooser Program の directory の file（`wrapper.nix`）にし、Program とテストが同じ関数を呼ぶ（利用者の判断）。ラッパーは Nix が埋め込む値（`PATH`、上流のラッパー、Terminal のコマンド）からできていて、関数にすれば中身を変えずに済む。テストは Home を組み立てず、偽の Terminal と Yazi を渡して直接動かす。option の値の確認と、Terminal ごとのコマンド（kitty・alacritty・wezterm）で動かす確認は除く（利用者の判断）。alacritty と wezterm は実構成が使わない。実 Host がすべて使う kitty の確認は、kitty Program が返すコマンドの文字列を、受け取った引数をそのまま実行するだけの偽の kitty で確かめるもので、値の確認に近い。ラッパーの引数の受け渡しは、kitty のコマンドより込み入った偽の Terminal のコマンドで確かめ続ける。通常の起動で確かめていた空白を含む app-id は、実構成が使わない。ラッパーは、portal が命令を受け取るために残すスクリプト（方針 6）。

### 守られなくなる性質

テストを消すと、次の性質は値として確かめなくなる。

| 性質                                                                                                             | 今のテスト                                 | 置き換え                                                                                                                                                    |
| ---------------------------------------------------------------------------------------------------------------- | ------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------- |
| JACK 互換のライブラリが、全体のライブラリ検索パスに漏れない                                                      | dtm-home・dtm-nixos                        | pipewire の所有者が base audio だけになり、dtm は base の option を通す（構造で弱く守る）                                                                   |
| 非推奨の PipeWire JACK option で warning が出ない                                                                | dtm-nixos                                  | 確かめない（warning は評価のたびに表示される）                                                                                                              |
| 回復用の起動で tty1 に getty が出て、greetd は autovt を隠したまま                                               | recovery-boot                              | 確かめない。greetd が隠すのは tty1 だけなので、壊れても tty1 が空になるだけで、tty2 でログインできる                                                        |
| 引用符を含む値の KDL の escape                                                                                   | session-gui-home・desktop-integration-home | 実構成の値は build 時の `niri validate` が確かめる。実構成にない値は確かめない                                                                              |
| impermanence の reset service の順序、storage の layout                                                          | impermanence・storage-provisioning         | impermanence-vm と installer-e2e が、実際に動かして確かめている                                                                                             |
| 実 Host の deployment（aarch64-linux-a の parallels・qemu）が facter.json を持ち、評価できる構成になる           | facter-readiness                           | facter.json が消えると、その deployment の構成が drv-paths の一覧から消えるので、前後の比較で気づける。既定の deployment の名前は Host の値なので確かめない |
| Terminal ごとのコマンド（kitty・alacritty・wezterm）で、ラッパーが子のコマンドを渡し、通常の起動が app-id を渡す | desktop-integration-wrapper                | ラッパーの引数の受け渡しは、偽の Terminal で確かめる。Terminal ごとのコマンドの文字列と、空白を含む app-id は確かめない（実構成の app-id に空白はない）     |

### assertion の行き先

module の assertion 33 件（15 file）の行き先。防御的な assertion は、「自分の option 値」以外の 28 件。

| 種類                         | 件数 | 場所                                                                                                                                                                                                    | 行き先                                                                                        |
| ---------------------------- | ---- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------- |
| 対応する platform            | 9    | `desktop-integration.nix:30`、`dtm.nix:70`、`media.nix:128`、`portal.nix:137`、`session-gui.nix:24`、`noctalia-shell.nix:247`、`darwin-apps.nix:33`、NixOS `session-gui.nix:72`、`krita/default.nix:23` | 構成子の `platforms`                                                                          |
| 必要な Program が有効か      | 8    | `browser.nix:58`、`terminal.nix:94`、`media.nix:93,104,115`、`session-gui.nix:28`、`org-protocol.nix:35`、NixOS `session-gui.nix:76`                                                                    | 要求表                                                                                        |
| 上流の値を他が変えていないか | 7    | `portal.nix:146,150,156`、`niri/default.nix:102`、NixOS `session-gui.nix:80,106,129`                                                                                                                    | 書き込みの制限で不要になり、消す                                                              |
| 他の Feature が有効か        | 3    | `portal.nix:142`、`termfilechooser.nix:75,84`                                                                                                                                                           | 要求表（Feature の要求）。下記                                                                |
| 自分の option 値             | 5    | `terminal.nix:87`、`termfilechooser.nix:79`、`auto-rotation.nix:32,36`、NixOS `session-gui.nix:102`                                                                                                     | 残す（数えない）。型で表せるものは型にする（`terminal.nix:87` は Phase 3 計画で enum にする） |
| meta の処理                  | 1    | `niri/default.nix:106`（重複キー）                                                                                                                                                                      | 寄与表の仕組み（`nix/lib/`）へ移す                                                            |

`nix/configurations/nixos-bootstrap.nix` の 8 件は、installer が構成に求める契約（meta）なので残す。

#### 他の Feature が有効かを見る assertion

Feature が、別の Feature や system 側が有効であることを前提にし、それを assertion で確かめているもの。決定: 確かめるのをやめ、必要な Feature を要求表で有効にする（「Feature の要求」）。3 件は 2 本の要求になる。今の実構成では、desktopIntegration が入る gui の構成にどれも sessionGui と terminal が入っているので、drvPath は変わらない。

| 場所                     | 確かめていること                                                                                                                           | 置き換え                                                                                                                                                                            |
| ------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `portal.nix:142`         | Portal Provider（termfilechooser）を選んだら、sessionGui が有効。選択は session の portal 設定に入るので、session がないと黙って無視される | Portal Provider を選ぶと、desktopIntegration が sessionGui を要求する。選択は base の寄与表（session の portal の方針）に足し、session の Program が書く                            |
| `termfilechooser.nix:84` | NixOS に埋め込まれた Home で、system の portal service（`osConfig.xdg.portal.enable`）が有効                                               | 上の要求は共通の interface にあるので、NixOS にも入る。NixOS の sessionGui が niri を有効にし、nixpkgs の niri module が `xdg.portal.enable` を `mkDefault true` にする             |
| `termfilechooser.nix:75` | termfilechooser を選んだら、terminal が有効。Yazi を Terminal の中で開く                                                                   | termfilechooser を選ぶと、desktopIntegration が terminal を要求する。terminal が選んだ Terminal のコマンドを、desktopIntegration が termfilechooser Program（新設）の option に書く |

代案（採らない）: 確かめ方だけを変える（読み手のいない寄与表を報告する、既定値のない option で止める）。依存を満たさずに止めるだけなので、Host が必要な Feature を自分で書き足すことになる。

## バロメータと完了条件

完了は、次の 3 つがすべて 0 になったとき。

| 数                                                                                | 今      | 目標                      |
| --------------------------------------------------------------------------------- | ------- | ------------------------- |
| meta 以外の手書きの値テスト                                                       | 17 本   | 0                         |
| module の防御的な assertion（自分の option 値の確認と、共通の仕組みの報告を除く） | 28 件   | 0                         |
| allowlist の項目                                                                  | 15 file | 0（その後、仕組みを消す） |

`nix flake check` の時間は比べない。store に残っている出力と flake inputs の更新でほとんど決まり、移行の効果が分からないため。

## 変更の確かめ方

- 構造だけの変更は、全実構成の drvPath を前後で比べ、違いをすべて説明する。全実構成の drvPath を一覧で出す app（meta）を足し、前後の出力を比べる。
- テストや assertion は、それを置き換える構造を足す変更でだけ消す。その変更には何が置き換えるかを書き、違反が評価で止まることを 1 回示す。示したものはテストとして残さない。
- 変更ごとには、drvPath の比較と、影響する check の build で確かめる。全体の `nix flake check` は各段の終わりに走らせる。エージェントの実行環境では評価がメモリ不足で止まる（RAM 15 GiB で、`installer-iso` の評価中に止まった）ので、利用者が走らせる。

## 移行

順に入れる。各段は 1 つ以上の変更からなる。構造だけの変更では drvPath が変わらないことを確かめる。

0. **規則の記録と確かめ方の準備。** AGENTS.md に規則を足す（「AGENTS.md への追記」）。基準の文書に、この文書が置き換える箇所を書く（「既存の文書の改訂」）。全実構成の drvPath を一覧で出す app を足す（「変更の確かめ方」）。
1. **profile の整理。** variant 7 個と os 2 個の違反 file がなくなり、残る違反は Host の 2 か所になる。
   1. 実行時文脈を `dotfiles.runtime.*` にし、specialArg の `theme`・`session`・`hasGui` を消す。
   2. 構成子 `mkFeature`、全 target の Feature の interface、GUI が必要かの宣言と `active`。NixOS も directory から読み込む。
   3. profile の撤去に要る単一の情報源: Theme の flavor、homeDirectory、`dotfiles.paths.repository`。catppuccin の定義の衝突がなくなる。
   4. os・systems の中身を所有者へ移し、消す。
   5. variant の中身を Host と所有者へ移し、消す。meta.nix・account・resolver・`nix/lib/targets.nix`・`nix/lib/hosts.nix` の TODO から variant と role を消す。
2. **Host の書き込みの制限。** noctalia Program を作り、`boot.kernelPackages` を deployment へ移し、resolver が Host file を包む。違反を 1 回示す。上流の `programs.noctalia` の定義の衝突がなくなる。
3. **構成子と要求表。** 全 Program を `mkProgram` で作り、`mkFeature` に要求表を足す。Feature の `enable` の書き込みを `requestedBy` に置き換え、Feature の `dotfiles.programs.*.enable`・`dotfiles.features.*.enable` の書き込みを止める。Feature 間の要求（desktopIntegration → sessionGui・terminal）を足す。cli Feature を作り、geonkick のパッケージを geonkick Program へ移す。gh・wvkbd・geonkick の定義の衝突がなくなる。消すもの: 構成子と要求表で置き換わる assertion（platform の確認、対象の Program がすでにある「必要な Program が有効か」、「他の Feature が有効か」の 3 件）、terminal-home、game-home。
4. **読み書きの層の制限。**
   1. 登録表と寄与表を base で宣言し、仕組みを `nix/lib/` へ移す（重複キーの検出を含む）。preservation とバーの寄与表を足す。Browser の選択肢を Feature の interface に移し、Program が `dotfiles.features` を宣言したら止める。
   2. Program の `dotfiles.features` の読み取りを止める（prismlauncher は preservation の寄与表へ）。消すもの: game-nixos。
   3. Feature の上流の読み書きを止め、残る違反を allowlist に載せる。Feature ごとに、上流の読み書きを Program・base へ移し、allowlist から消す。各変更で、その Feature の値テストと防御的な assertion を消す（dtm-home、dtm-nixos、media-home、session-gui-home、session-gui-nixos、desktop-integration-home・-mime、auto-rotation と、残りの assertion）。greetd・noctalia-greeter の定義の衝突がなくなる。media-home を消す変更で `mpv.conf` の検証を、session-gui-home・desktop-integration-home の最初の 1 つを消す変更で `niri validate` を、build へ移す。allowlist が 0 件になったら、仕組みごと消す。
5. **残りの単一の情報源と設定の上書き。** OSK のコマンド、エディタのコマンド、設定の上書きの方法を 1 つにする（共通の補助関数）、`nix-index-database` が自分で有効になるのをやめる。1.3 で残ったリポジトリの場所の直書き（glide・emacs・nushell・installer）を消す。glide・qutebrowser が flavor から light・dark を逆に引くのをやめ、実行時文脈を読む。
6. **検査の整理。** テストの置き場所・登録・名前と境界の検査、上流の値の書き手の検査。desktop-integration-wrapper を実際に動かすテストに変える。session-gui-hosts、desktop-integration-hosts、impermanence、storage-provisioning、recovery-boot を消す。境界に合わせて、meta のテストが実 Host と実 module の file を読む所を、fixture と組み立ての一覧に替える。書き手の検査の前に、fcitx5 の既定の入力メソッドを base だけが書くようにする（hazkey Program は base の一覧に足す）。
7. **仕上げ。** 完了条件を確かめる。Phase 3–4 計画の variant、`mkDefault` による要求、値テストによる受入条件を、この文書の方法に書き換える。AGENTS.md の層の規則の項目を、評価が強制するという文に戻す（「AGENTS.md への追記」）。

## 監査で見つかった問題の割り当て

| 問題                                                                                                           | 段                                                       |
| -------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------- |
| 定義の衝突: catppuccin                                                                                         | 1.3                                                      |
| 定義の衝突: 上流の `programs.noctalia`                                                                         | 2                                                        |
| 定義の衝突: gh、wvkbd、geonkick                                                                                | 3                                                        |
| 定義の衝突: greetd・noctalia-greeter                                                                           | 4.3                                                      |
| Host が上流を書く                                                                                              | 2                                                        |
| Program が Feature の option を宣言する（Browser の 3 Program）                                                | 4.1                                                      |
| Provider の登録表が Feature の file にある                                                                     | 4.1                                                      |
| prismlauncher が Feature を読む                                                                                | 4.2                                                      |
| org-protocol・mime-apps が上流を読む、aiTools が上流を書く                                                     | 4.3                                                      |
| テーマの情報源が 2 つ                                                                                          | 1.3（残りは 5）                                          |
| homeDirectory が 4 か所、`~/dotfiles` の直書き                                                                 | 1.3（残りは 5）                                          |
| Darwin アプリの導入元が 3 か所                                                                                 | 1.4（darwinApps の Darwin 実装）。アプリごとの所有は後で |
| Linux 限定の書き方がばらばら、宣言の書き方（enable・description・defaultText）がばらばら                       | 3（構成子）                                              |
| geonkick のパッケージが dtm にある                                                                             | 3                                                        |
| noctalia: settings を通常の優先度で丸ごと書く、`package` が Feature にある、`mkForce false` で一部だけ止まる   | 2・3                                                     |
| バーが `features.osk.enable` を読む（`noctalia-shell.nix:136`）                                                | 4.1（osk Feature がバーの寄与表に足す）                  |
| `auto-rotation.nix:29-39` の assertion の置き場所                                                              | 4.3                                                      |
| OSK のコマンドが 2 か所、git・jujutsu の `emacsclient`                                                         | 5                                                        |
| 設定の上書きの方法が 3 つ、`nix-index-database` の自己有効化、firefox の `defaultText` に ublock-origin がない | 5                                                        |
| import の書き方がばらばら                                                                                      | 1.2（directory からの読み込み）                          |
| 検査の名前がばらばら                                                                                           | 6                                                        |
| fcitx5 の既定の入力メソッドを、base と hazkey Program の両方が書く                                             | 6                                                        |
| TODO（`nix/lib/hosts.nix` の role/variant）                                                                    | 1.5                                                      |
| kitty の Mocha と quick access の Frappé 固定、noctalia の cachix が無条件（`nixos/base/core.nix:50-53`）      | 別の変更（「振る舞いの変化」）                           |

Phase 3–4 計画がすでに扱う項目（Terminal の provider の enum など）は、7 段で計画を書き換えたうえで、Phase 3 で行う。

## AGENTS.md への追記

0 段で、次を足す。

```markdown
- Hand-write tests only for meta code: configuration assembly, layer
  restrictions, the request table, contribution and Provider tables,
  CI generation, apps, and the installer. Give them fake inputs and include
  cases that must fail.
- Do not hand-write tests or assertions that check option values of
  Features, Programs, Hosts, or base settings. The structure that meta code
  enforces, checks over every real configuration, and tests that run
  something (VM tests, scripts against fake commands) cover them. Only
  combinations that real configurations use are guaranteed.
- If structure cannot enforce a property, propose a mechanism and ask before
  adding a test.
- Verify a structure-only change by comparing the drvPath of every
  configuration before and after it, and explain every difference.
  `nix run --no-update-lock-file path:.#drv-paths` lists them.
- Remove a test or assertion only in the change that adds the structure
  replacing it. Show once that a violation fails to evaluate, and do not keep
  that demonstration as a test. When a value change breaks an assertion that
  only repeats that value, delete the assertion instead of updating it.
- Avoid shell scripts. Express configuration and logic with Nix options,
  upstream modules, and packages. Write a script only where a program takes
  a command, and build it with `writeShellApplication`.
- The layer rules are in
  `docs/superpowers/specs/2026-12-03-structural-consistency-design.md`.
  Until the migration in that document ends, evaluation does not enforce
  all of them; follow them even where evaluation accepts a violation.
```

評価が層の規則を強制する仕組みは移行の段ごとに入るので、最後の項目には移行中であることを書く。7 段で、次の文に置き換える。

```markdown
- The layer rules are in
  `docs/superpowers/specs/2026-12-03-structural-consistency-design.md`, and
  evaluation enforces them.
```

## 既存の文書の改訂

0 段で、基準の文書の次の箇所に「[構造による一貫性の保証](./2026-12-03-structural-consistency-design.md) が置き換える」と書く。Phase 3–4 計画は 7 段で書き換える。

| 文書                            | 箇所                                                                                                                                                            | 置き換える内容                                                                                       |
| ------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------- |
| Feature API と内部 Composition  | 「原則」4 の「矛盾を検出する方法は各 Feature で決める」                                                                                                         | 共通の仕組み（構成子・要求表・寄与表）が報告する                                                     |
| 同上                            | 「Provider の選択 API」の「Program の要求」                                                                                                                     | `mkDefault true` による要求と Feature ごとの理由付き assertion → 要求表と、その共通の assertion      |
| 同上                            | 「Provider の選択 API」の `provider`（各 Provider が型を再宣言して enum に名前を足す）                                                                          | Feature の interface が選択肢を列挙する                                                              |
| Media / desktopIntegration 設計 | 「用語」の「要求」                                                                                                                                              | `mkDefault true` による要求と Feature ごとの理由付き assertion → 要求表と、その共通の assertion      |
| 同上                            | 「設計原則と公開 API」の「Profile（variant）/ Host が…所有する」                                                                                                | Host（`common.nix`）が所有する                                                                       |
| 同上                            | 「設計原則と公開 API」の「他 Feature 全体を暗黙に起動しない」                                                                                                   | Feature は必要な Feature を要求表で要求する                                                          |
| 同上                            | 「設計原則と公開 API」のセッションごとの既定（gui セッションの Home では既定で desktopIntegration を有効にし、Glide を選ぶ。tty では GUI 向けの既定を入れない） | Host の `common.nix` が選ぶ。tty の構成では、GUI が要る Feature・Program の `active` が false になる |
| 同上                            | 「Portal Provider」の前提（Session・Terminal と、統合 Home の `osConfig.xdg.portal.enable` を確かめる）                                                         | desktopIntegration が sessionGui・terminal を要求する                                                |
| 同上                            | 「FileChooser」の `provider` の型（各 Portal Provider が型を再宣言して名前を足す。Provider を足しても desktopIntegration は変えない）                           | Feature の interface が選択肢を列挙する。Provider を足すときは interface も直す                      |
| 同上                            | 「FileChooser」の Linux の gui セッションの既定                                                                                                                 | Host の `common.nix`                                                                                 |
| Phase 3–4 計画                  | variant の記述（`:14,46,50,97`）、Yazi の `mkDefault` による要求（`:56`）、値テストによる受入条件                                                               | Host の `common.nix`、要求表、構造と全実構成への検査                                                 |

## 振る舞いの変化

構造の変更（0–7 段）では、下の 5 段の例外を除いて振る舞いを変えない。drvPath が変わるのは、list の並びだけが変わる変更、4.1 のバーの寄与表（osk を使わない構成の noctalia の設定から、使われていない `widget.osk` が消える）、4.3 の `niri validate` と `mpv.conf` の検証（build に検証の段階が入る）、ラッパーを独立した file に出す変更、5 段のエディタのコマンドとリポジトリの場所（git・jujutsu・emacs・nushell の設定 file）だけとする。

5 段の例外: エディタとリポジトリの場所は、Nix が渡す環境変数から読むようになる。環境変数のない起動（Darwin で `XDG_CONFIG_HOME` のない起動など）では、git は vi、jujutsu は nano、nushell は自分の既定のエディタを使い、nushell の `u` は止まる。installer は、`dotfiles.paths.repository` が `~/dotfiles` でなくても止まらなくなる。

次は別の変更で行う。

- kitty の色を flavor に従わせる（dark が Mocha から Frappé になる）。quick access の Frappé 固定もやめる。
- noctalia の cachix を、noctalia を使う構成だけに置く。
- module の中のスクリプトを減らし、残るものを `writeShellApplication` にする（「スクリプト」）。

## 受入条件

- `nix/profiles/` に variants・os・systems がない。meta.nix と account に `variants`・`roles` がなく、resolver に variant の分岐がない。
- specialArg に `theme`・`session`・`hasGui` がない。実行時文脈は `dotfiles.runtime.*` から読む。
- 次のどれも評価で止まり、それぞれ 1 回示した: Host file が `dotfiles` 以外を書く、Feature が `dotfiles.programs.*.enable`・`dotfiles.features.*.enable` を書く、Feature が要求表を優先度を変えて書く、Feature が許されない上流を読み書きする、Program が `dotfiles.features` を読む・書く・宣言する、Program が他の Program を読む・書く、base が Feature・Program を読む・書く、base・Program が統合しない上流の値を二重に書く。
- すべての Program と Feature の interface を構成子で作っている。Host が、要求のある Program・Feature を `false` にすると、要求元と理由を列挙して止まる。
- flavor の対応、home ディレクトリ、リポジトリの場所、OSK のコマンドが、それぞれ 1 か所にある。
- バロメータの 3 つが 0 で、allowlist の仕組みがない。
- 構造の変更ごとに drvPath を比べ、違いを説明した。
- `nix flake check --no-update-lock-file path:.` が通る。
- AGENTS.md に規則がある。基準の文書と Phase 3–4 計画が、この文書に合っている。

## 非目標

- 振る舞いの変更（「振る舞いの変化」に挙げたもの、tty で terminal・dtm・game・media を止めること）。
- Phase 3–4 の内容（fileAssociations、Darwin adapter など）。
- 実構成が使わない組み合わせの保証。使われていない Provider（alacritty・wezterm・qutebrowser・tuigreet など）は残すが、どの実構成でも評価されない。消すかどうかは別に決める。
- Darwin アプリのアプリごとの所有（krita の cask など）。
- deployment の制限。
