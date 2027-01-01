# 上流にあるのに、まだ自作しているもの（案）

状態：**承認待ち**。`nix/` の構造を変えた後に残る、自作の道具・テスト・設定を挙げる。どれも振る舞いが変わるので、進めるものを利用者が選び、1 つずつ別の変更にする。済んだものと、しないと決めたものは、ここから消す。何も残らなければ、この file も消す。

行数は、コメントと空行を除いたもの（2027-01-02）。

## 最初に勧めるもの：theme を specialisation に移し、`update` を nh に替える

自作の `update`（本体 379 行、テスト 661 行）がしているのは、input の更新、構成を選ぶこと、build、切り替え。すでに入っている nh（4.5.2）の `nh os switch --update` と `nh home switch --update` が、同じことをする（`--help` で確かめた）。

nh が構成を見つけられないのは、名前に theme が入っているから。theme だけが違う構成を、NixOS と Home Manager にある `specialisation` に移すと、18 構成が 9 になり、theme は `-s light` で選べる。Mac の system は、今も light と dark で drvPath が同じ（確かめた）。

失うもの：

- build が通ってから `flake.lock` を書く順（69e62381）。nh では、build に失敗しても `flake.lock` は新しいまま残り、`jj restore flake.lock` で戻すことになる。
- 時刻で theme を選ぶこと（6〜17 時は light）。
- 1 つの command で、Home と Mac の system の両方を切り替えること。

始める前に決めること：theme は今、引数 `identity` で渡している。specialisation は引数を変えられないので、option に移す形を先に設計する。2 つの theme をいつも一緒に評価して build するので、1 回の切り替えに掛かる時間が延びる。どれだけ延びるかは、まだ測っていない。

構成の名前が、もう 1 度変わる。自動更新は名前で構成を探すので、これを先に済ませてから main に push すれば、機器を手で切り替えるのは 1 度で済む。

## 道具を減らす

| 候補                                                                                                         | 減る行 | 気をつけること                                                                                                                                      |
| ------------------------------------------------------------------------------------------------------------ | ------ | --------------------------------------------------------------------------------------------------------------------------------------------------- |
| CI の workflow を Nix で作るのをやめ、YAML を直接書く                                                        | 351    | 作られた YAML は 272 行で、同じ手順の繰り返しが多い。CI の Nix の版が、nixpkgs に揃わなくなる（c4dd7b69）                                           |
| `build-installer` をやめ、`nix build .#installers.<system>.<構成>` を使う                                    | 214    | 新しい file を jj に取り込ませる手順（`jj util snapshot`）が、なくなる                                                                              |
| `drv-paths` のテストを消す                                                                                   | 125    | 構成が欠ければ、前後の比較に出る                                                                                                                    |
| installer を偽の program で動かすテスト（`runtime`）を減らす                                                 | 599    | disk に触る前に止まる 12 の例は、ここにしかない。減らすなら、その例だけを残す。VM のテストと `metadata` のテストは減らさない                        |
| `nix run .#fix` をやめ、deadnix・statix・tombi を、treefmt-nix の module（`programs.<名前>.enable`）で動かす | 約 23  | 直す command が `nix fmt` の 1 つになる。`nix fmt` が、使っていない束縛も消すようになる。check の `statix` は残す（自動では直せない指摘があるため） |
| `projectRootFile = ".git/config"` を消す                                                                     | 1      | 上流の既定は `flake.nix`。今の値は、git の worktree と、`.git` のない jj の workspace で見つからない                                                |

## Program を、上流に寄せる

| 候補                                                                                          | 減る行 | 場所と、気をつけること                                                                                                                                                |
| --------------------------------------------------------------------------------------------- | ------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| file を選ぶ画面の wrapper をやめ、上流の daemon に `TERMCMD=xdg-terminal-exec` を渡す         | 168    | `programs/termfilechooser`。a150f886 が、理由を書かずに上流の形をやめた。先に実機で試す                                                                               |
| mpv の MIME type の表をやめ、Home Manager の `xdg.mimeApps.defaultApplicationPackages` を使う | 約 100 | `programs/mpv/values.nix`。option があることは確かめた。mpv の desktop entry にない 6 つと画像は、表に残る                                                            |
| portal の登録を、NixOS の `xdg.portal.extraPortals` に任せる                                  | 64     | `programs/niri/home/portals.nix`。Home の側で登録すると決めた、前の設計を変える                                                                                       |
| terminal の `mkCommand` をやめ、`xdg-terminal-exec` を使う                                    | 約 70  | `programs/kitty`・`programs/terminal-exec`。まだ試していない                                                                                                          |
| Emacs の macOS の部分を、上流の `services.emacs` と `launchd.agents` に任せる                 | 約 50  | `programs/emacs/home`。Mac で確かめる                                                                                                                                 |
| 色を `programs/catppuccin` から読み、使わない theme の file を消す                            | 約 120 | `programs/alacritty`・`ghostty` など。alacritty の `newt-*.toml` は、import がコメントになっていて使われない（確かめた）                                              |
| key と起動する command の表（`library/tables.nix`）を key で引き、重なりを型で止める          | 約 130 | `programs/niri`。Niri の設定の並び順が変わる                                                                                                                          |
| Niri の設定の生成と検査を、Home Manager の `wayland.windowManager.niri` に任せる              | 約 60  | `programs/niri/home/configuration.nix`。上の行と一緒にする。module があることは確かめた。`config/` の file を `include` したときに、検査が通るかは、まだ試していない  |
| Codex の skill を、上流の `programs.codex.skills` に直接書く                                  | 約 45  | `programs/codex`。3 つの入れ方のうち、上流にないのは「頼まれなくても使ってよい」だけ。どの skill を入れるかを、Feature `ai-tools` ではなく Program が決めることになる |
| bat を、`programs.bat.enable` で入れる                                                        | 0      | `programs/bat`。Catppuccin の theme が付き、見た目が変わる                                                                                                            |

「約」の付いた行数は見積もり。

自作のまま残すもの：`programs/duti`、`programs/xdg-env/darwin.nix`、`programs/impermanence/root-device.sh`。上流を使わない理由は、それぞれの file に書いてある。

## 利用者に聞くこと

- `base/home/home.nix` の環境変数 `DOTFILES_*` 5 つは、リポジトリの中に読む所がない。shell などから使っていなければ、消せる。
- 本体に残る TODO のコメント 3 つ（`programs/kitty/home.nix`・`programs/nushell/home.nix`・`tools/update/plan.nix`）は、「TODO のコメントで残さない」という規則に反する。直すか、やめるか、exception に移すか。`update` を nh に替えれば、1 つは消える。
- `programs/nushell/home.nix` の `CLAP_PATH` は、DAW の plugin を探す path で、nushell の設定ではない。REAPER には、reaper-flake が Nix の profile の path を渡す。ほかの DAW で使っていなければ、消せる。
- `flake.nix` の nix-agent は、後の revision で package のテストが落ちるので、古い revision に固定してある。一時的な措置なのに、期限がない。固定をやめ、落ちるテストを exception `nix-agent-timeouts` の `disabledTests` に足せば、期限が付く。
- 使っていないもの 2 つを残すか：REAPER の theme `reaclassical`（選べるが、選んでいない）と、`features/ai-tools/skills/`（中身は `.keep` だけ）。
- `hosts/aarch64-linux-a/deployments/qemu/facter.json` は、仮想化を `parallels` と報告していて、Parallels の報告の写しに見える。このため、QEMU の deployment にも、Parallels 用の設定が入る。QEMU の上で取り直せば直る。
