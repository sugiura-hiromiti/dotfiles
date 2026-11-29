# ~/dotfiles/flake.nix
# -----------------------------------------------------------------------------
# 概要
# - nix/profiles/hosts/<host>/meta.nix が system/accounts/targets/deployments/roles/variants/runtime を定義
# - nix/home/ が Home Manager、nix/nixos/ が NixOS、nix/nix-darwin/ が macOS 設定の入口
# - nix/profiles/{os,systems,hosts} は各target入口から解決して取り込み
# - nix/runtime-contexts.nix が theme/session と runtime profile の対応を定義
# - nix/lib/target-names.nix が公開 flake target 名の形式を定義
#
# 使い方
# 1) 新しい端末を追加:
#    nix/profiles/hosts/<host>/meta.nix を作成し system/accounts/targets を指定
#    system target には deployments.<name>.modules を定義
#    NixOS installer: nix run .#build-installer -- --host <host> --deployment <deployment>
#    deployments/<deployment>/facter.json はインストーラーが対象端末で生成します。
#    Facter 未取得でも installer は生成できます。通常の NixOS 更新には取得済み report が必要です。
# 2) まとめて更新/反映:
#    nix run --no-write-lock-file path:.#update -- --host <host> --account <account> --theme <theme> --session <session>
#    - account は未指定なら current user を使う
#    - theme/session は未指定なら実行時に検出する
#    - deployment は --deployment で指定、または /etc/dotfiles/identity.json と host の defaultDeployment から解決
#    - macOS なら nix-darwin / NixOS なら nixos-rebuild も実行
# 3) 直接 switch:
#    - Home Manager target:
#      <targetHost>--account-<account>[--theme-<theme>][--session-<session>]
#    - NixOS / macOS target:
#      <targetHost>--deployment-<deployment>[--theme-<theme>][--session-<session>]
#    - Home Manager: nix run nixpkgs#home-manager -- switch --flake path:.#<target>
#    - NixOS: sudo nixos-rebuild switch --flake path:.#<target>
#    - macOS: sudo -H nix --extra-experimental-features "nix-command flakes" run nix-darwin -- switch --flake path:.#<target>
# -----------------------------------------------------------------------------
{

  description = "nixxxxxxxxxxxxxxxxxxxxxxxx";

  inputs = {
    fcitx-virtualkeyboard-adapter = {
      url = "github:horriblename/fcitx-virtualkeyboard-adapter";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    nix-hazkey = {
      url = "github:aster-void/nix-hazkey";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
        home-manager = {
          follows = "home-manager";
        };
      };
    };
    glide = {
      url = "github:glide-browser/glide.nix";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
        home-manager = {
          follows = "home-manager";
        };
      };
    };
    disko = {
      url = "github:nix-community/disko";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    preservation = {
      url = "github:nix-community/preservation";
    };
    nix = {
      url = "github:NixOS/nix";
    };
    nixpkgs = {
      url = "github:NixOS/nixpkgs/nixos-unstable";
    };
    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/master";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    reaper-flake = {
      url = "github:9Prestidigitator/reaper-flake";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
        flake-parts = {
          follows = "flake-parts";
        };
      };
    };
    catppuccin = {
      url = "github:catppuccin/nix";
    };
    nur = {
      url = "github:nix-community/NUR";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
    };
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    i-have-adhd = {
      url = "github:ayghri/i-have-adhd?ref=main";
      flake = false;
    };
    interview-me = {
      url = "github:addyosmani/agent-skills?ref=main";
      flake = false;
    };
    urd = {
      url = "github:krzysztofdudek/UrdSkill?ref=main";
      flake = false;
    };
    actions-nix = {
      url = "github:nialov/actions.nix";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
        flake-parts = {
          follows = "flake-parts";
        };
      };
    };
    mcp-servers-nix = {
      url = "github:natsukium/mcp-servers-nix";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    nix-agent = {
      # Later revisions remove the CI workflow still required by the package tests.
      url = "github:JEFF7712/nix-agent/4302bd65a87b9831f0d0dbc01e773ff61cc2995a";
    };
  };

  outputs =
    inputs@{ self, flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } (import ./nix/flake { inherit inputs self; });
}
