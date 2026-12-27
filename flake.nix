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
      # これより後の revision には、package のテストがまだ使う CI の
      # workflow がない。
      url = "github:JEFF7712/nix-agent/4302bd65a87b9831f0d0dbc01e773ff61cc2995a";
    };
  };

  outputs =
    inputs@{ flake-parts, nixpkgs, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      # flake が出力を持つ system。Host からは作らず、決まった list にする。
      # Host から作ると、Host の誤りで、devShell と formatter まで止まる
      # （`nix/loader/default.nix` の 4.3）。
      systems = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ];
      # 仕組み（`nix/loader/default.nix` の 3）。`nix/library/`・
      # `nix/layers/`・`nix/exception/` を読み、flake の出力を作る。
      imports = [
        (import ./nix/loader { inherit (nixpkgs) lib; } {
          root = ./.;
          inherit inputs;
        })
        ./nix/loader/flake-parts.nix
      ];
    };
}
