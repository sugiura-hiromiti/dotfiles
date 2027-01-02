# 上流にあるのに、まだ自作しているもの（案）

状態：**利用者が後で選ぶ**（2027-01-02）。どれも振る舞いが変わるので、選んだものを、1 つずつ別の変更にする。済んだものと、しないと決めたものは、ここから消す。何も残らなければ、この file も消す。

行数が減るだけでは、進める理由にならない。理由になるのは、次のどれかがなくなること。

- **写し**：上流の内容を、手で写したもの。上流が変わると、黙って古くなる。
- **約束**：型でも構造でも守れず、説明の文章か assertion に頼っているもの。
- **再発明**：上流がしている仕事を、自分でもしていて、保守し続けるもの。
- **余り**：実際の構成では、使われないもの。

## Program

| 候補                                                                                                                       | なくなるもの                                                                                                                                   | 失うものと、先に確かめること                                                                                                                                                |
| -------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| mpv で開く MIME type の表をやめ、Home Manager の `xdg.mimeApps.defaultApplicationPackages` を使う（`programs/mpv`）        | 写し：表の 109 種類のうち 101 は、mpv の desktop entry を手で写したもので（突き合わせて確かめた）、比べる仕組みがない                          | desktop entry にない 6 つと、画像の 2 つは、表に残る。entry が宣言する `application/*` の 21 種類も加わるが、いまも mpv で開くので、変わらない（x86_64-linux-a で確かめた） |
| Glide と Alacritty の色を、`programs/catppuccin` から取る                                                                  | 写し：`glide.ts` の 52 色と `catppuccin-macchiato.toml` の 16 色は、Catppuccin の palette と同じ値（確かめた）                                 | `glide.ts` から、palette の JSON を読めるか                                                                                                                                 |
| Niri の key の表を、項目の名前ではなく、key で引く（`programs/niri`）                                                      | 約束：1 つの key に 2 つ割り当てないことを、assertion で守っている。key で引けば、型が止める                                                   | Niri の設定の並び順が変わる                                                                                                                                                 |
| terminal の `mkCommand` をやめ、`xdg-terminal-exec` を使う（`programs/terminal-exec`）                                     | 約束：関数を渡す option なので、引数の意味を型で確かめられない。terminal ごとの flag は、上流の desktop entry が持っている（kitty で確かめた） | Alacritty と WezTerm の desktop entry も、application ID の flag を持つか                                                                                                   |
| file を選ぶ画面の wrapper をやめ、上流の daemon に `TERMCMD` を渡す（`programs/termfilechooser`）                          | 再発明：wrapper は、daemon が渡す terminal を捨て、自分のものに替えている                                                                      | a150f886（fix termfilechooser to work）が、上流の形を今の形に替えた。何が動かなかったかは、書かれていない。先に実機で試す                                                   |
| Niri の設定の生成と検査を、Home Manager の `wayland.windowManager.niri` に任せる（`programs/niri/home/configuration.nix`） | 再発明：KDL の文字列を自分で組み立て、`config.kdl` の中の印と置き換えている                                                                    | `config/` の file を `include` したときに、検査が通るか。key の表と一緒に変える                                                                                             |
| portal の登録を、NixOS の `xdg.portal.extraPortals` に任せる（`programs/niri/home/portals.nix`）                           | 再発明：D-Bus service と systemd の unit を、package の中から自分で探している                                                                  | 登録が NixOS の側に移る。Home の側で登録すると決めた、前の設計を変えることになる                                                                                            |
| Mac の Emacs の daemon を、Home Manager の `services.emacs` に任せる（`programs/emacs/home/darwin-app.nix`）               | 再発明：上流の module も、launchd で daemon を起動する（確かめた）                                                                             | 上流は、`Emacs.app` ではなく `bin/emacs` を起動する。GUI の frame が開くかを、Mac で確かめる。file を渡す app は残る                                                        |
| bat を、`programs.bat.enable` で入れる（`programs/bat`）                                                                   | 規則とのずれ：Program は上流の option で設定すると決めたのに、package だけを入れている                                                         | Catppuccin の theme が付き、見た目が変わる                                                                                                                                  |

## 道具

| 候補                                                                                          | なくなるもの                                                                                                                                                                  | 失うものと、先に確かめること                                                                            |
| --------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------- |
| `update` が Host を決める手がかりを、機器の identity と `--host` だけにする（`tools/update`） | 余り：identity がないときに、`DOTFILES_HOST`（どこでも設定していない）・hostname・account から Host を推測する処理と、そのための表（`plan.nix` の `aliases`・`defaultHosts`） | 初めて切り替える機器で、`--host` を省けること。どの Host も identity を書くので、2 度目からは変わらない |

## 今のままがよいと見たもの

- CI の workflow を、Nix から作ること（`tools/ci`）。作られた YAML には、同じ手順が job の数だけ並ぶが、人が書くのは Nix の側の 1 か所だけ。手で書くと、その繰り返しと、Nix の版を nixpkgs に揃えること（c4dd7b69）を、自分で保つことになる。
- Codex の skill を渡す option（`programs/codex/options.nix`）。どの skill を入れるかは Feature が決め、Feature は上流の option を書けないので、渡す option は要る。
- `programs/duti`・`programs/xdg-env/darwin.nix`・`programs/impermanence/root-device.sh`。上流を使わない理由は、それぞれの file に書いてある。

## 利用者に聞くこと

- `base/home/home.nix` の環境変数 `DOTFILES_*` 5 つは、リポジトリの中に読む所がない。shell などから使っていなければ、消せる。
- TODO のコメントが 9 つ残っていて、「TODO のコメントで残さない」という規則に反する。Nix の file に 3 つ（`programs/kitty/home.nix`・`programs/nushell/home.nix`・`tools/update/plan.nix`）、app の設定に 6 つ（Emacs 3・Neovim 2・nushell 1）。直すか、やめるか。app の設定のものは、自分用の覚え書きに見えるので、規則のほうを「Nix の file では」と言い直す手もある。
- `programs/nushell/home.nix` の `CLAP_PATH` は、DAW の plugin を探す path で、nushell の設定ではない。REAPER には、reaper-flake が Nix の profile の path を渡す。ほかの DAW で使っていなければ、消せる。
- `flake.nix` の nix-agent は、後の revision で package のテストが落ちるので、古い revision に固定してある。一時的な措置なのに、期限がない。固定をやめ、落ちるテストを exception `nix-agent-timeouts` の `disabledTests` に足せば、期限が付く。
- 使っていないもの 3 つを残すか：REAPER の theme `reaclassical`（選べるが、選んでいない）、`features/ai-tools/skills/`（中身は `.keep` だけ）、Alacritty の `newt-*.toml`（import がコメントになっている）。
- `hosts/aarch64-linux-a/deployments/qemu/facter.json` は、仮想化を `parallels` と報告していて、Parallels の報告の写しに見える。このため、QEMU の deployment にも、Parallels 用の設定が入る。QEMU の上で取り直せば直る。
