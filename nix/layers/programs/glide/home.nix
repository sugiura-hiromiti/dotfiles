# Firefox を元にした browser の Glide。glide の input から取る。
# Firefox を元にした browser が共有するもの（firefox の `values`）と、
# リポジトリの working copy にある設定（`config/`）を使う。
# 選ばれていなくても、browser の Provider と、web page の handler として
# 登録する。
{ config, glide, ... }:
let
  firefox = config.layers.programs.firefox.values;
in
{
  layers.programs.glide.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      shared = firefox.shared pkgs;
      # リポジトリの working copy にある、この Program の設定。2 つ目は、
      # 同じ場所を home directory からの path で書いたもので、
      # home.file に渡す。
      configDirectory = "${config.dotfiles.base.paths.repository}/nix/layers/programs/glide/config";
      homeConfigDirectory = lib.removePrefix "${config.home.homeDirectory}/" configDirectory;
      # Glide の profile。login の情報が入っている。
      profilesDirectory = "${config.dotfiles.base.paths.dataHome}/glide";
    in
    {
      imports = [ glide.homeModules.default ];

      config = lib.mkMerge [
        {
          dotfiles.base.providers = {
            browser = {
              glide = {
                command = lib.escapeShellArg (lib.getExe config.programs.glide-browser.finalPackage);
              };
            };
            handler.glide = {
              linux = {
                desktopId = "glide.desktop";
                mimeTypes.browser = shared.mimeTypes;
              };
              darwin = {
                app = "${config.programs.glide-browser.finalPackage}/Applications/Glide.app";
                schemes.browser = shared.urlSchemes;
              };
            };
          };
        }
        (lib.mkIf config.dotfiles.programs.glide.active {
          dotfiles.base.preservation.directories = [ profilesDirectory ];

          home = {
            file = {
              "${homeConfigDirectory}/tsconfig.json".text = builtins.toJSON {
                include = [ "glide.ts" ];
                compilerOptions = {
                  target = "ESNext";
                  module = "ESNext";
                  moduleDetection = "force";
                  lib = [
                    "DOM"
                    "DOM.Iterable"
                    "DOM.AsyncIterable"
                    "ESNext"
                  ];
                  types = [ "./glide.d.ts" ];
                  strict = true;
                  noEmit = true;
                  skipLibCheck = true;
                  erasableSyntaxOnly = true;
                };
              };
            };
          };
          programs = {
            glide-browser = {
              enable = true;

              inherit (shared) policies;

              # Glide は、どの platform でも、profile をここに置く。
              # 上流は、既定以外の path なら、どれも Glide に渡す。
              # Linux の既定は ~/.config/glide の中だが、これはリポジトリへの
              # link（下の xdg.configFile）で、profile には login の情報が
              # 入っている。`path:.` は、リポジトリの無視される file まで
              # Nix store に写し、store はどの利用者でも読める。
              # NixOS では、base の単位 `preservation` が、この directory を
              # 起動をまたいで残す（上の定義）。上流は、home directory からの
              # path を取る。
              configPath = lib.removePrefix "${config.home.homeDirectory}/" profilesDirectory;

              profiles = {
                dflt = {
                  isDefault = true;

                  settings = shared.settings // {
                    "dotfiles.glide.theme" = config.dotfiles.base.identity.runtime.theme;
                  };

                  extensions = {
                    force = true;
                    packages = shared.extensions;
                  };
                };
              };
            };
          };

          xdg = {
            configFile = {
              "glide" = {
                source = config.lib.file.mkOutOfStoreSymlink configDirectory;
              };
            };
          };
        })
      ];
    };
}
