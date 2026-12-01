# Feature・Program・Provider の設計

**状態:** 未実装。[media の設計](./2026-11-21-media-desktop-integration-design.md) より先に実装する。

## 目的

このリポジトリの設定を、次の流れで組み立てる。

- Host は、使うものを選び、ハードウェアの事実を示す。設定は定義しない。
- Program は、1 つのソフトウェアの導入と設定を持つ。Feature は読まず、他の Program とは、動くのに必要なものを有効にする関係だけを持つ。
- Feature は、必要な Program を有効にし、登録された Provider の中から選び、それらをつなぐ設定を書く。
- 既定値は Feature・Program・base モジュールが持つ。

狙いは 3 つある。

1. Host が書いた値への反応を、Feature によらず同じにする。今は、Feature が使う Program を Host が false にすると、黙って外れる（game、dtm）、理由付きの assertion で止まる（Home の sessionGui）、定義の衝突で止まる（terminal）の 3 通りがある。
2. 文脈を知らない人が、リポジトリだけから何を指しているかを読み取れるようにする。文書の言葉はコードの識別子に合わせ、文書にしかない用語を作らない。
3. 規則に当てはまらない特別扱いを作らない。どうしても必要なものは 1 か所（`nix/exceptions/`）に集め、理由を書く。

## 言葉と識別子

| 言葉          | 指すもの                                                                                                                           |
| ------------- | ---------------------------------------------------------------------------------------------------------------------------------- |
| Host          | `nix/profiles/hosts/<host>/meta.nix`                                                                                               |
| OS の profile | `nix/profiles/os/<os>.nix`                                                                                                         |
| ターゲット    | Host の `meta.nix` の `targets` に並ぶもの（`home`、`nixos`、`darwin`）                                                            |
| Feature       | `dotfiles.features.<名前>`                                                                                                         |
| Program       | `dotfiles.programs.<名前>`。1 つのソフトウェアの導入と設定。導入をリポジトリの外（devshell など）に任せる Program は設定だけを持つ |
| Provider      | `dotfiles.<領域>Providers.<名前>` に登録された選択肢                                                                               |
| exception     | `nix/exceptions/<名前>/`。Host が選ぶ、Host 固有の定義                                                                             |

外部のプロジェクトは名前で書く（Home Manager、nixpkgs、nix-darwin、nix-agent）。

## 規則

### Host と OS の profile は選ぶだけ

- Host（`meta.nix`）と OS の profile は、module ではなくデータにする。
  - Host は、今の `system`・`hostName`・`targetHost`・`aliases`・`accounts`・`targets`・`deployments`・`defaultDeployment`・`runtime` に加えて、`dotfiles` と `exceptions` だけを持つ。使われていない `roles` と `accounts.<名前>.roles` は消す。
  - OS の profile は `dotfiles` だけを持つ。選ぶものがない OS（今は Linux）の profile は作らない。
  - `dotfiles` には、`dotfiles` 以下の option に入れる値を書く。使う Feature・Program、既定と違う選択、ハードウェアの事実を、option と同じパスで書く（例: `dotfiles.features.game.enable = true`、`dotfiles.programs.noctalia.enable = true`、`dotfiles.hardware.internalDisplay = "eDP-1"`）。
  - `exceptions` には、その Host が使う exception のパスを並べる。
- `dotfiles` の外の option（Home Manager・NixOS・nix-darwin）は書けない。
- OS の profile の値と Host の値は合わせて使い、同じ option があれば Host が勝つ。
- 値を適用するのは、全ターゲットが読む 1 つの module。各ターゲットで、その option が宣言されていれば値を渡し、宣言されていなければ渡さない。
- 渡さなかった値はエラーにならない。各ターゲットの評価からは自分の option しか見えないので、Host の全ターゲットを評価する check を置き、どのターゲットでも宣言されていない値（書き間違い、別の OS や GUI にしかない Feature・Program、改名前の名前など）があれば失敗させる。
- ハードウェアの事実は `dotfiles.hardware.*` の option にする（例: `internalDisplay`、`accelerometer`）。全ターゲットが読む module で宣言し、Feature や Program が既定値に使う。
- Host のターゲットごとのファイル（`home.nix`、`nixos.nix`）、variant（`nix/profiles/variants/` と、使われていない `accounts.<名前>.variants`）、systems の profile（`nix/profiles/systems/`）は廃止する。`deployments.<名前>.modules` は今のまま残す。

### 既定値

- 既定値は、Feature・Program・base の option の既定値が持つ。テーマや OS で変わるものは specialArgs の `theme`・`os` から、Host ごとの機械の違いは `dotfiles.hardware.*` から決める。
- Feature の `enable` を既定で true にするのは、宣言されている環境ではいつも使うものだけにする（graphicalSession、desktopIntegration、inputMethod、theme、darwinApps）。それ以外は Host か OS の profile が選ぶ。
- 既定の選択（terminal の kitty、graphicalSession の niri、inputMethod の skk など）は、Feature の選択の option の既定値に置く。
- OS ごとの定義は、OS ごとの base モジュール（例: `nix/modules/home/base/darwin.nix`）に置き、`os` で読み込む。

### 選べない環境では宣言しない

- OS と `ui`（GUI か TTY か）で選べないものは宣言しない。Feature・Program・子 option・Provider のどれも同じにする。値はそのターゲットに渡らないだけなので、Host や OS の profile は条件を書かずに済む。
  - Linux の GUI でだけ宣言する Feature: graphicalSession、desktopIntegration、inputMethod、osk、autoRotation。desktopIntegration は、media の設計で GUI で宣言するように変わる（Browser の選択を Darwin でも使うため）。
  - OS によらず GUI でだけ宣言する Feature: terminal、media、dtm（Home と NixOS）、Home の game。ほかにも GUI の Program を有効にする Feature は GUI でだけ宣言する。NixOS の game は全 NixOS のターゲットで宣言する（preservation が読むため）。
  - Darwin でだけ宣言する Feature: darwinApps。
  - Program も同じ。GUI でだけ使うもの（kitty、prismlauncher、reaper など）は GUI で、Linux の GUI でだけ使うもの（niri、noctalia、wvkbd など）は Linux の GUI でだけ宣言する。
  - ハードウェアの事実（`dotfiles.hardware.*`）は選択ではないので、全ターゲットで宣言する。
- Feature や Program が有効にする・読む・書く相手（Program、Feature、それらの option）は、自分が宣言されるどの環境でも宣言されているものに限る。一部だけが狭い環境の相手を使うなら、その部分（子 option など）も同じ環境でだけ宣言する（例: dtm の Geonkick は Linux の GUI でだけ）。守らないと、評価が「option がない」というエラーで止まる。
- 読み込みの分岐は specialArgs の `os` と `hasGui` で行う。`pkgs`・`config`・`_module.args` から来る値で `imports` や option の宣言を分けると無限再帰になるので使わない。
- NixOS に組み込んだ Home Manager にも、Host 単位で全アカウントに共通な値（`os`、`hasGui` など）を `home-manager.extraSpecialArgs` で渡す。アカウントごとの値（`accountName`、`account`）は、今の `_module.args` に残す。

### Feature と Program

- Program は、1 つのソフトウェアの導入と設定だけを持つ。読むのは、自分の option（そのソフトの Home Manager・NixOS の option を含む）、base の option（`dotfiles.paths.*`、`dotfiles.hardware.*` など）、specialArgs だけにする。Feature の値は読まず、Provider の登録先（`dotfiles.<領域>Providers`）にも書かない。他の Program とは、下の「依存の向き」のとおり有効にする関係だけを持つ。
- Program は、外から値を受け取る option を、そのソフトの設定の名前で持つ（例: niri の `spawnAtStartup`・`binds`・`windowRules`）。つなぐ相手の名前の option（例: 今の niri の `terminal.*`）は作らない。
- 2 つ以上のソフトや選択をつなぐ設定は、それらを組み立てる Feature が書く。その Feature は相手の値を読み、Program の受け取る option や、Home Manager・NixOS の option に書く。
  - セッションをつなぐ設定（コンポジタのキー・起動・window rule、バーのウィジェット）は graphicalSession が書く。
  - 永続化するもの（`preservation.preserveAt`）は preservation が書く。
  - Provider の登録は、その領域を選ぶ Feature が書く（次の節）。
- Feature は、使う Program を `lib.mkDefault true` で有効にする。最終的な値（`config` から読める値）が false なら、理由付きの assertion で止める。Host が Program 側で false にしても、`lib.mkForce false` にしても止まる。
- この規則は、Feature が自分の機能のために有効にする Home Manager・NixOS の `programs.*` と `services.*` にも当てはめる。
- assertion のメッセージには、外すための option を書く。
- Program を外せるようにするには、有効にする側（Feature か Program）に子 option を用意する。
  - 名前は `<feature>.<program>.enable` に揃え、説明には何を止めるかを書く。
  - 子 option を作るのは、外せる構成要素だけにする。Feature の本体にあたる Program は、Feature の `enable` か選択で切る。
  - 粒度はケースごとに決める。必要になったときに足し、不要になったら消す。
- 「無効」とみなすのは `enable = false` だけにする。`package = null` は、本体をリポジトリの外から入れる正当な書き方（例: cargo）なので、無効とはみなさない。
- Feature の `enable` が false なら、その Feature は何も設定しない。Program は Host や他の Feature が自由に使える。
- Program は、単独で有効にしても使える状態にする。本体は Program が入れる（例: kitty は Home Manager の `programs.kitty.package` を使う）。Feature が Program の本体を `home.packages` に直接入れることはしない。
- 依存の向き:
  - Feature → Program: 上の規則で有効にする、値を読む、受け取る option に書く。
  - Feature → Feature: 読むだけにする。他の Feature の option には書かない。
  - Program → Program: 自分が動くのに必要な Program を、上の規則で有効にすることだけ。
  - Program → Feature: 作らない。
  - 値の循環は作らない。ある値を決めるのにその値自身が要ると、評価が無限再帰で止まる（例: 互いの `enable` を条件に、互いを有効にする）。互いの別の値を読むのは構わない（例: graphicalSession は desktopIntegration の `browser.selected` を、desktopIntegration は graphicalSession の `selected` を読む）。

### Provider と選択

- Provider は、選択肢として `dotfiles.<領域>Providers.<名前>` に登録されたもの。Program とは別の概念で、登録する中身は領域ごとに決める。
- 登録は、その領域を選ぶ Feature が行う。Program は自分を登録しない。登録内容の値（`package` など）は、Program の option から読む。
- Provider が Program を必要とするなら、登録内容の `program` 欄にその Program の名前（`dotfiles.programs` の名前）を書く。Program を持たない Provider は書かない。
- 共通の関数は「Provider 1 つ」を単位にする。渡された Provider の `program` を `lib.mkDefault true` で有効にし、最終的な値が false なら assertion で止める。名前が登録されているかは、型（enum）で確かめる。
- 選択の形は 2 つ。どちらも同じ関数を組み合わせる。
  - 1 つ選ぶ: `provider`（null を許す）と、読み取り専用の `selected`（`provider` と同じ enum、null を許す）。関数を 1 回呼ぶ。
  - 複数選ぶ: `providers`（順序付きの一覧）と、読み取り専用の `selected`（同じ enum の一覧）。要素ごとに関数を呼ぶ。
- どちらの形にするかは、Feature が選ばれたものをすべて同時に使うか（一覧）、1 つだけを使うか（1 つ）で決める。今ある領域では、terminal は 1 つ、graphicalSession と inputMethod は一覧にする。Browser とファイル選択は、media の設計で 1 つ選ぶ形にしている。
- Feature が無効なら、`selected` は null か空の一覧。null や空の一覧なら、その Feature は選択に関わる設定を何もしない。
- 選択の option と `selected` の宣言、登録した名前を enum に足す処理も小さな関数にする。
- 既定の選択は、Feature の選択の option の既定値に置く。

### 権限（暫定）

- nix-agent の設定は、新しく作る NixOS の aiTools の Feature だけに書く。nix-agent のモジュール（flake input `nix-agent`）も、そのファイルで読み込む。
- そのファイルに、Feature の `enable` の外で検査を置く。`options.programs.nix-agent.privilegedAutomation.enable.files`（最終的な値を決めた定義のファイル）に、次のどちらでもないファイルが含まれていたら、評価を止める。
  - aiTools の Feature のファイル
  - 同じ option の `declarations`（既定値を宣言している nix-agent のファイル）
- Host が設定するのは `dotfiles.features.aiTools.nixAgent.privilegedAutomation.enable`。既定は nix-agent と同じく false にし、使う Host が `meta.nix` で明示的に true にする。
- この検査で守れるのは、nix-agent の option を経由する権限だけ。`security.sudo.extraRules` に直接書かれたものは対象外。

### exceptions

- 選択でも事実でもなく、Feature・Program・base のどこにも置けない Host 固有の定義は、`nix/exceptions/<名前>/` に置く。中には `<ターゲット>.nix` を置き、今の profile と同じようにターゲットごとに読む。
- Host が `meta.nix` の `exceptions` にパスで並べて選ぶ。自動では適用しない。
- 各 exception の説明には、なぜ他の場所に置けないかと、いつ消せるかを書く。
- 最初の 1 件は、x86_64-linux-a のカーネルの差し替え（最新カーネルでの v4l2loopback の修正）。X12 の `boot.extraModulePackages` に v4l2loopback がなくなったら消す。

### 名前

- `sessionGui` を `graphicalSession` に改名する（systemd の `graphical-session.target` と同じ言葉）。選択の option `session` は `providers` にし、`selected` を足す。
- runtime の軸 `session`（値は `gui` / `tty`）を `ui` に改名する。値はそのまま。
  - 一覧を表す名前は `themes` に合わせて複数形にする: `meta.nix` の `runtime.sessions` → `runtime.uis`、`nix/runtime-contexts.nix` の `sessions` → `uis`。
  - それ以外は単数にする: `targetAxes.session` → `targetAxes.ui`、`defaults.session` → `defaults.ui`、`sessionName` → `uiName`、ターゲット名の `--session-<値>` → `--ui-<値>`。
- 使われていない specialArgs の `session` は消す。モジュールが読んでいるのは `hasGui` だけ。
- 「Registry」「Capability」「Composition」「上流」のような、コードにない言葉は使わない。

### 規則の置き場所と文書

- 規則の正はコードに置く。共通の関数とその説明、option の説明、テスト（テストの名前で規則を述べる）。
- エージェント向けの作業規則は AGENTS.md に書く。Codex と、CLAUDE.md がない場合の Claude Code がこれを読む。
  - 文書の言葉には、リポジトリ内の識別子か外部プロジェクトの名前を使う。新しい用語は作らず、必要ならコードに名前を作る。
  - assertion に当たったら、assertion を外さず、有効にしている側に子 option を足す。
  - Host 固有の定義は `nix/exceptions/` にだけ置く。
  - Program は Feature を読まない。他の Program は、動くのに必要なものを有効にするだけにする。2 つ以上のものをつなぐ設定は、組み立てる Feature に書く。
  - 選べない環境では宣言しない。Feature や Program が使う相手は、自分が宣言されるどの環境でも宣言されているものに限る。
  - 文書はその場で直す。不要になった文書は消す（履歴は jj にある）。
- 文書は、実装が終わるまではその場で直し、終わったら消す。

## 変更の範囲

### 今の profile と Host のファイルの移し先

| 今の場所                                                             | 中身                                                     | 移し先                                                                                                                      |
| -------------------------------------------------------------------- | -------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------- |
| `meta.nix` の `variants` が選ぶ ai-tools、dtm、game、media、terminal | Feature の `enable`                                      | `meta.nix` の `dotfiles.features.<名前>.enable`                                                                             |
| 同上の noctalia-shell                                                | noctaliaShell の `enable`                                | `meta.nix` の `dotfiles.programs.noctalia.enable`                                                                           |
| `variants/ai-tools/nixos.nix`                                        | nix-agent の設定                                         | NixOS の aiTools の Feature（権限の節）                                                                                     |
| `variants/terminal/home.nix`                                         | `provider = "kitty"`                                     | terminal の `provider` の既定値                                                                                             |
| `variants/noctalia-shell/home.nix`                                   | `ddc.enable = true`                                      | noctalia の Program の `ddc.enable` の既定値                                                                                |
| `variants/desktop-integration/*`                                     | `enable`                                                 | desktopIntegration の `enable` の既定値                                                                                     |
| `variants/session-gui/home.nix`                                      | `enable`、`session = "niri"`                             | graphicalSession の既定値                                                                                                   |
| 同上                                                                 | `dotfiles.programs.libskk.enable`                        | inputMethod の Provider `skk`（Home 側の `program`）                                                                        |
| 同上                                                                 | `home.packages` の `xwayland-satellite`                  | niri の Program                                                                                                             |
| `variants/session-gui/nixos.nix`                                     | `enable`、`session`、`greeter`                           | graphicalSession の既定値                                                                                                   |
| 同上                                                                 | `dotfiles.nixos.inputMethod.enable`                      | inputMethod の Feature（`dotfiles.nixos.inputMethod` は廃止）                                                               |
| 同上                                                                 | `dotfiles.nixos.boot.noGuiSpecialisation.enable`         | NixOS の base（`hasGui` のときの既定値）                                                                                    |
| `variants/session-tty/nixos.nix`                                     | `systemd.defaultUnit = "multi-user.target"`              | NixOS の base（`hasGui` が false のとき）                                                                                   |
| `variants/theme-{dark,light}`                                        | `dotfiles.features.theme.enable`、`catppuccin.flavor`    | theme の Feature と NixOS の base（どちらも `theme` から flavor を決める）                                                  |
| `os/linux/home.nix`                                                  | `home.homeDirectory` の既定値、`wl-clipboard-rs`         | `nix/modules/home/base/linux.nix`                                                                                           |
| `os/darwin/home.nix`                                                 | `home.homeDirectory` の既定値、`darwinApps.enable`       | `nix/modules/home/base/darwin.nix`、darwinApps の既定値                                                                     |
| `os/darwin/darwin.nix`                                               | `dotfiles.darwin.homebrew` の `enable`・`casks`・`taps`  | Darwin の OS の profile（`nix/profiles/os/darwin.nix`）                                                                     |
| `systems/*`                                                          | すべて空                                                 | 削除                                                                                                                        |
| `hosts/x86_64-linux-a/home.nix`                                      | noctalia のバーの設定（`eDP-1` で隠さない）              | noctalia の Program の option（内蔵画面でバーを隠さない）を `meta.nix` で選ぶ。画面名は `dotfiles.hardware.internalDisplay` |
| 同上                                                                 | `osk.enable`                                             | `meta.nix` の `dotfiles.features.osk.enable`                                                                                |
| 同上                                                                 | niri の `absoluteInputOutput`                            | niri の Program の既定値（`dotfiles.hardware.internalDisplay`）                                                             |
| `hosts/x86_64-linux-a/nixos.nix`                                     | カーネルの差し替え                                       | exception                                                                                                                   |
| 同上                                                                 | `dotfiles.programs.hazkey.enable`                        | `meta.nix` の `dotfiles.features.inputMethod.providers`                                                                     |
| 同上                                                                 | autoRotation の `enable`・`monitor`・`pollingSensorName` | `enable` は `meta.nix` で選ぶ。`monitor`・`pollingSensorName` は `dotfiles.hardware.*` からの既定値                         |
| 両 Linux Host の `nixos.nix`                                         | `dotfiles.nixos.boot.performanceTuning.enable`           | `meta.nix` の選択                                                                                                           |

Darwin の OS の profile は、ghostty の Program（`dotfiles.programs.ghostty.enable`）も選ぶ。

### そのほかの変更

- **値の適用と検査:** `meta.nix` と OS の profile の `dotfiles` を各ターゲットに渡す module と、どのターゲットでも宣言されていない値を見つける check を作る。`dotfiles.hardware.*` を宣言する module を作る。
- **Program の有効化:** 通常の優先度で Program や `programs.*`・`services.*` を true にしている Feature を、前述の形に揃える。分かっているものは terminal、dtm の Geonkick、aiTools の gh と Claude Code・Codex・MCP、osk の wvkbd、NixOS の sessionGui の `programs.niri`、NixOS の dtm の `services.pipewire`。実装時に残りを洗い出す。
  - media の `programs`（名前の一覧で glide・krita を `lib.mkDefault true` にし、assertion がない）は、media の設計で Browser の選択と `media.krita.enable` に置き換えるので、この設計では触らない。
- **宣言の条件:** OS や GUI に限られる Program と、それを使う Feature に、読み込みの条件を書く。
  - 今ある Linux 専用・Darwin 専用の assertion（sessionGui、desktopIntegration、noctaliaShell、darwinApps、dtm の Geonkick など）は、宣言の条件に置き換えて消す。
  - omniwm・ironbar・fcitx5 にも同じ規則で条件を書く（消すかどうかは対象外のまま）。
- **つなぐ設定と依存の向き:** Program が Feature や他の Program を読んでいる箇所と、Program が Provider を登録している箇所を直す。
  - niri の Program（`programs/niri/default.nix`）から、terminal の Feature と `programs.noctalia` を読む処理と、`terminal.*`・`noctalia.*` の option を消す。受け取る option `spawnAtStartup`・`binds`・`windowRules` を足し、テンプレートの `@terminalStartup@` などの置き換えをそこから作る。
  - Home の graphicalSession が、niri を使うときに次を niri に書く。
    - terminal の Feature の `selected` と `role` から: 起動時に tiled の terminal を開く、floating の appId に当てる window rule、`Mod+T`。`selected` が null なら書かない。
    - `dotfiles.programs.noctalia.enable` が true なら: Noctalia の起動（Home Manager の `programs.noctalia.systemd.enable` が false のとき）と、Noctalia を呼ぶキー 10 個。
  - graphicalSession が、noctalia の Program と osk の Feature の両方が有効なら、Noctalia のバーに `osk` を足す（今は noctaliaShell が osk を読んでいる）。
  - NixOS の prismlauncher の Program（`nixos/programs/prismlauncher/default.nix`。`preserveData` だけを持つ）を消す。preservation が NixOS の game の `enable` と `prismlauncher.enable` を読み、`.local/share/PrismLauncher` を永続化する。今の preservation が `services.tailscale.enable` などを読むのと同じ書き方。
  - NixOS の game は option だけを持つ Feature になる。preservation が読むので、全 NixOS のターゲットで宣言する（永続化するディレクトリを UI によらず揃える）。
  - kitty・alacritty・wezterm の Program にある `dotfiles.terminalProviders` への登録を、terminal の Feature に移す。
- **terminal:**
  - 1 つ選ぶ形にする。`provider` の既定値は `"kitty"`。`selected` は enum。
  - `home.packages = [ selected.package ]` を消す。
  - kitty・alacritty・wezterm・ghostty の Provider を terminal の Feature で登録し、`program` を足す。`package` は Program の package を指す（kitty なら `config.programs.kitty.package`）。説明文の "installed by this feature" を直す。
  - alacritty と wezterm も本体を Program で入れる。Home Manager の `programs.alacritty` / `programs.wezterm` に移すか、package の option を持たせる。
  - `role`（tiled と floating の appId）は、graphicalSession が読む値として残す。
  - GUI のターゲットでだけ宣言する。
- **Ghostty:** ghostty の Program が本体（Darwin では `pkgs.ghostty-bin`）を入れる。Provider は terminal の Feature が登録する。darwinApps の既定の一覧から `ghostty-bin` を外す。
- **niri:** niri の Program が xwayland-satellite の package を持ち、niri の設定の `xwayland-satellite` の `path` にそのパスを渡す。子 option `xwaylandSatellite.enable`（既定 true）が false なら、niri の設定で連携を `off` にする。NixOS にも `dotfiles.programs.niri` を作り、nixpkgs の `programs.niri` をまとめる。
- **graphicalSession:** Home と NixOS で改名し、一覧で選ぶ形にする。先頭を greeter の既定のセッションにする。Home 側は、niri・terminal・Noctalia・osk をつなぐ設定を書く（上記）。
- **inputMethod:** Home と NixOS に新しく作る。fcitx5 の設定は NixOS 側に置く。Provider は `skk`（NixOS 側は fcitx5 のアドオン、Home 側は `program = "libskk"`）と `hazkey`（NixOS 側、`program = "hazkey"`）。一覧で選ぶ形にし、先頭を fcitx5 の既定にする。既定値は `[ "skk" ]`。
- **Noctalia:** Program `dotfiles.programs.noctalia`（`nix/modules/home/programs/noctalia/`）を作り、noctaliaShell をなくす。
  - Program に置くもの: Home Manager の `programs.noctalia` の `package` と `settings`、`ddc.enable`（ddcutil とバーの `brightness`）、`noctalia-avatar-sync`、内蔵画面でバーを隠さない option（画面名は `dotfiles.hardware.internalDisplay` から取る）、バーに足すウィジェットを受け取る option。
  - niri とつなぐ設定と、バーの `osk` は graphicalSession が書く（上記）。
  - Linux の GUI でだけ宣言する。
  - NixOS の greeter の noctalia-greeter は別のソフトなので、今の場所（graphicalSession）のまま。
- **dtm:** `dtm.reaper.enable` を足し、README の REAPER の節を直す。
- **aiTools:** NixOS の Feature を新しく作る（権限の節）。
- **exceptions:** `nix/exceptions/` を作り、カーネルの差し替えを移す。
- **改名に伴う変更:** `nix/lib/{target-names,hosts,runtime,targets}.nix`、`nix/runtime-contexts.nix`、各 `meta.nix` とテスト用の Host、`nix/apps/update`（`--session` → `--ui`、`--system-session` → `--system-ui`）、テストの中のターゲット名、README と `flake.nix` の冒頭の説明、CI のワークフロー（`nix/ci` から作り直す）。
- **profile の読み込み:** Host と OS の profile の値は `nix/lib/hosts.nix` がデータとして読む。`nix/lib/resolve-profiles.nix` は、exception のモジュールを返す `nix/lib/exceptions.nix` に置き換える。`nix/runtime-contexts.nix` から `profiles` を消す。
- **テスト:**
  - game と dtm の「Program を false にしても Feature が有効なまま通る」テストは、評価が止まることを確かめるテストに変える。
  - variant を読み込んでいる game のテストは、Feature の既定値のテストに変える。
  - noctaliaShell を有効にしている session-gui のテスト、niri の `noctalia.enable` を見ているテスト、`preserveData` を見ている game のテストは、新しい形（Noctalia の Program、graphicalSession がつなぐ設定、preservation の読み取り）に合わせて直す。
  - Host ごとのテスト（`session-gui-hosts`、`desktop-integration-hosts`）で、今の Host の最終的な設定が、次の節に挙げた変化を除いて変わらないことを確かめる。
- **文書:**
  - `docs/superpowers/` から、この spec と media の設計以外をすべて消す（spec 7、plan 9、evidence 3）。どれも実装済みで、コード・README・CI からの参照はない。
  - AGENTS.md に作業規則を足す。

## 意図した挙動の変化

- Feature が使う Program を Host が false にすると、評価が止まる。game の PrismLauncher と dtm の REAPER は、Program 側では外せなくなる。外すには `game.prismlauncher.enable` と、新しく作る `dtm.reaper.enable` を使う。
- Linux のターゲット名が `--session-gui` / `--session-tty` から `--ui-gui` / `--ui-tty` に変わる。
- `privilegedAutomation` の既定が false になる。今の Linux の 2 つの Host は、`meta.nix` で `dotfiles.features.aiTools.nixAgent.privilegedAutomation.enable = true` を書いて今の挙動を保つ。
- kitty・alacritty・wezterm は、Program だけを有効にしても本体が入るようになる。
- TTY のターゲットでは、GUI でだけ使う Feature と Program が宣言されなくなる。Linux の Host の TTY のターゲットに今は入っている kitty、Noctalia、REAPER、PrismLauncher、Glide、Krita、media の CLI ツール（ffmpeg、yt-dlp など）と mpv、NixOS の dtm の PipeWire（JACK）の設定が入らなくなる。
- Darwin では、Ghostty を ghostty の Program が入れるようになる。リポジトリにある Ghostty の設定も配置されるようになる。
- Host が、どのターゲットにもない option を選ぶと、評価では止まらず、check で失敗する。

これ以外では、今の Host の最終的な設定を変えない。

## 検討した方式

| 論点                                | 検討したもの                                                                                                         | 採用                                                          | 理由                                                                                                                                                                                                                                                                                             |
| ----------------------------------- | -------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Host が Program を false にしたとき | 黙って外す（game、dtm）／他の公開値が依存するときだけエラー／常にエラー                                              | 常にエラー                                                    | 規則が 1 つで済む。Feature の値と実際の設定が常に一致し、外す手段が子 option に集まる                                                                                                                                                                                                            |
| 権限の false                        | false なら最終値も off を保証する例外を足す／定義できる場所を 1 つに限る                                             | 場所を限る（暫定）                                            | Feature の規則に例外を足さずに済む                                                                                                                                                                                                                                                               |
| 既定値の置き場所                    | variant を残して書き方を規約で縛る／variant をなくす                                                                 | なくす                                                        | 既定値の出どころが減り、同じ優先度での衝突やリスト型の問題が起きない                                                                                                                                                                                                                             |
| 既定の選択                          | Feature の既定値に置く／Host に明示させる                                                                            | Feature の既定値                                              | 既定と違う Host だけが書けばよい                                                                                                                                                                                                                                                                 |
| Host の形                           | Host の `common.nix` に書く／ターゲットごとのファイルに書く／`meta.nix` のデータを宣言のあるターゲットにだけ適用する | `meta.nix` のデータ                                           | `common.nix` は Feature 側に何もしない option の宣言を強いる。ターゲットごとのファイルは両方にある Feature を 2 回書かせ、書き漏れに気づけない                                                                                                                                                   |
| 選択の書き方                        | 新しい名前（`choices`）の下に書く／`dotfiles` の下に option と同じパスで書く                                         | `dotfiles`                                                    | option のパスと一致し、新しい言葉を作らない                                                                                                                                                                                                                                                      |
| OS の profile                       | なくして中身を base と Feature に分ける／選択のデータとして残す                                                      | 選択のデータとして残す                                        | 同じ OS で共通にしたい選択を 1 か所にまとめられる。定義は OS ごとの base に置く                                                                                                                                                                                                                  |
| Host 固有の定義                     | Host のファイルに残す／`nix/exceptions/` に集めて Host が選ぶ                                                        | exceptions                                                    | Host は選ぶだけのままにでき、特別扱いが 1 か所にまとまる                                                                                                                                                                                                                                         |
| exception の選び方                  | 名前で選ぶ／パスで選ぶ                                                                                               | パス                                                          | `deployments.<名前>.modules` と同じ形。書き間違いはファイルが見つからないエラーで止まる                                                                                                                                                                                                          |
| Provider                            | Program の一種にする／別の概念にし、`program` 欄で関係を書く                                                         | 別の概念                                                      | 今の Provider がたまたま Program だという経緯を、意味にしない                                                                                                                                                                                                                                    |
| 選択の数                            | 1 つだけ／一覧だけ／Provider 1 つを単位にする関数を組み合わせる                                                      | 組み合わせる                                                  | 1 つと複数のどちらにも同じ関数で対応でき、どちらも特別扱いにならない                                                                                                                                                                                                                             |
| 選べない環境                        | 理由付きの assertion で止める／option を宣言しない                                                                   | 宣言しない（OS と `ui`。Feature にも Program にも当てはめる） | 何を選べるかが、モジュールの読み込み条件と型から読める。Program だけを全ターゲットで宣言すると、Host が直接選んだ GUI の Program が TTY のターゲットにも渡る                                                                                                                                     |
| つなぐ設定                          | つなぎたい側の Feature が、相手の受け取る option に書く／組み立てる Feature が、相手を読んで書く                     | 組み立てる Feature                                            | 今の preservation（`services.*` の `enable` を読む）や desktopIntegration（terminal を読む）と同じ書き方。書く Feature が 1 つなので、順番に意味のあるリスト（バーのウィジェット、起動）の順番を 1 か所で決められ、何がつながっているかを 1 か所で読める。terminal や osk が niri を知らずに済む |
| Provider の登録                     | Program が自分を登録する／選ぶ Feature が登録する                                                                    | 選ぶ Feature                                                  | Program が Feature を知らずに済む。選べる候補が、選ぶ Feature のファイルだけで読める                                                                                                                                                                                                             |
| Program が受け取る option の名前    | つなぐ相手の名前（今の niri の `terminal.*`）／そのソフトの設定の名前（`spawnAtStartup` など）                       | そのソフトの設定の名前                                        | つなぐものが増えても Program を直さずに済む。名前からそのソフトの文書を引ける                                                                                                                                                                                                                    |
| Noctalia                            | Feature のまま／Program にし、graphicalSession の子 option で選ぶ／Program にし、Host が直接選ぶ                     | Host が直接選ぶ                                               | 中身は Noctalia 1 つの導入と設定。Program も選べない環境では宣言しないので、Host の値は Linux の GUI のターゲットにだけ渡る。子 option を「足す」ために使わずに済む                                                                                                                              |
| media の宣言                        | 全ターゲットで宣言し、GUI の部分だけ GUI で宣言する／GUI でだけ宣言する                                              | GUI でだけ                                                    | 単純になる。TTY のターゲットでは media の CLI ツールと mpv を使わない                                                                                                                                                                                                                            |
| xwayland-satellite                  | 独立した Program／必要な Program が宣言したときだけ入れる／niri の Program の中                                      | niri の Program の中                                          | niri だけが使う依存で、宣言の仕組みは新しい横断的な仕組みになる。niri は X11 のクライアントが接続したときだけ起動する                                                                                                                                                                            |
| 文書                                | 決めるたびに新しい文書で置き換える／その場で直し、終わったら消す                                                     | その場で直す                                                  | 差分は jj が持つ。ファイルが増えるとノイズになる                                                                                                                                                                                                                                                 |

## 対象外

- [media の設計](./2026-11-21-media-desktop-integration-design.md) の内容（Browser、Portal、fileAssociations）。規則と言葉はこの設計に合わせてある。この設計を実装した後、media の設計から計画を作って進める。
- omniwm、ironbar、fcitx5 の Program を消すか残すか（どこからも有効にされていない）。宣言の条件は、この設計の規則どおりに書く。
- niri のテンプレートに直接書かれている `spawn-at-startup "glide"`。niri が他のソフトを知っている依存なので、media で Browser の選択を作るときに、graphicalSession が Browser の選択を読んで書く形に直す。
- Homebrew で入れているアプリを Program にすること。この設計では、`dotfiles.darwin.homebrew` の一覧を Darwin の OS の profile に移すだけにする。
- Home Manager と NixOS の値を自動で揃える仕組み。

## 実装で決めること

- 共通の関数の名前と置き場所。名前がそのまま用語になるので、何をするかが分かる名前にする。
- 値を適用する module と check の置き場所。
- assertion のメッセージの文面。外すための option 名は必ず含める。
- noctalia の Program の option の名前（内蔵画面でバーを隠さない option、バーに足すウィジェットを受け取る option）。
- niri が受け取る option の型（KDL の文字列か、型の付いた値か）。
- 読み込みの条件の書き方（ディレクトリで分けるか、各モジュールで `os`・`hasGui` を見て読み込むか）と、各 Program・Feature の条件の一覧。
- テストの分け方。
