{ config, lib, ... }:
let
  cfg = config.dotfiles.features.desktopIntegration;
  inherit (cfg.browser) selected;
in
{
  options = {
    dotfiles = {
      browserProviders = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.submodule {
            options = {
              command = lib.mkOption {
                type = lib.types.str;
                description = ''
                  Shell-escaped command that starts the Browser, derived from its
                  Program's final package.
                '';
              };
            };
          }
        );
        default = { };
        description = ''
          Browser Providers, named after their dotfiles.programs entry. Each
          Browser Program registers itself here and adds its name to
          dotfiles.features.desktopIntegration.browser.provider.
        '';
      };
      features = {
        desktopIntegration = {
          browser = {
            provider = lib.mkOption {
              # Each Browser Program adds its name by re-declaring only the type.
              type = lib.types.nullOr (lib.types.enum [ ]);
              default = null;
              description = "Browser that desktop integration selects; null selects none.";
            };
            selected = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              readOnly = true;
              description = "Effective Browser: provider while desktop integration is enabled, otherwise null.";
            };
          };
        };
      };
    };
  };

  config = lib.mkMerge [
    {
      dotfiles.features.desktopIntegration.browser.selected =
        if cfg.enable then cfg.browser.provider else null;
    }
    (lib.mkIf (selected != null) {
      assertions = [
        {
          assertion = config.dotfiles.programs.${selected}.enable;
          message = ''dotfiles.features.desktopIntegration.browser.provider = "${selected}" requires dotfiles.programs.${selected}.enable; set dotfiles.features.desktopIntegration.browser.provider = null to use desktopIntegration without a Browser.'';
        }
      ];

      dotfiles = {
        programs.${selected}.enable = lib.mkDefault true;
        # The session starts the selected Browser. A Host turns off only this
        # with dotfiles.session.startup.browser.enable = false.
        session.startup.browser.command = lib.mkDefault [
          "sh"
          "-lc"
          config.dotfiles.browserProviders.${selected}.command
        ];
      };
    })
  ];
}
