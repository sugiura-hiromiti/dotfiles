# Firefox を元にした browser の Glide。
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
      # 設定は、store に写さず、リポジトリの working copy を使う。
      configDirectory = "${config.dotfiles.base.paths.repository}/nix/layers/programs/glide/config";
      homeConfigDirectory = lib.removePrefix "${config.home.homeDirectory}/" configDirectory;
      # Glide の profile。login の情報が入っている。
      profilesDirectory = "${config.dotfiles.base.paths.dataHome}/glide";
    in
    {
      imports = [ glide.homeModules.default ];

      dotfiles.base.preservation.directories = [ profilesDirectory ];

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

          # Linux の既定の ~/.config/glide は、リポジトリへの link（下の
          # xdg.configFile）なので使わない。`path:.` は、リポジトリの無視
          # される file まで、どの利用者でも読める store に写し、profile の
          # login の情報も入ってしまう。
          # 上流は、home directory からの path を取る。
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
    };
}
