# Runs the termfilechooser wrapper (`values.nix`) with the pinned upstream
# Yazi wrapper, a fake Terminal and a fake Yazi, through paths with spaces,
# quotes and `$`.
{ config, lib, ... }:
{
  layers.programs.termfilechooser.tests.wrapper =
    pkgs:
    let
      # The pinned upstream wrapper, with a shebang that the sandbox can run.
      chooserPackage = pkgs.runCommandLocal "termfilechooser-test-package" { } ''
        mkdir -p "$out/share/xdg-desktop-portal-termfilechooser"
        cp ${pkgs.xdg-desktop-portal-termfilechooser.src}/contrib/yazi-wrapper.sh \
          "$out/share/xdg-desktop-portal-termfilechooser/yazi-wrapper.sh"
        substituteInPlace "$out/share/xdg-desktop-portal-termfilechooser/yazi-wrapper.sh" \
          --replace-fail '#!/usr/bin/env sh' '#!${pkgs.runtimeShell}'
        chmod +x "$out/share/xdg-desktop-portal-termfilechooser/yazi-wrapper.sh"
      '';
      terminalPackage = pkgs.writeShellApplication {
        name = "selected-terminal";
        text = ''
          printf '%s\0' "$@" > "$TERMINAL_LOG"
          printf '%s' "$(command -v selected-terminal)" > "$TERMINAL_PATH_LOG"
          shift 2
          exec "$@"
        '';
      };
      fileManagerPackage = pkgs.writeShellApplication {
        name = "yazi";
        text = ''
          printf '%s\0' "$@" > "$YAZI_LOG"
          printf '%s' "$(command -v yazi)" > "$YAZI_PATH_LOG"
          cwd=
          for arg in "$@"; do
            case "$arg" in
              --chooser-file=*) chooser="''${arg#--chooser-file=}" ;;
              --cwd-file=*) cwd="''${arg#--cwd-file=}" ;;
            esac
          done
          if [ -n "$cwd" ]; then
            : > "$chooser"
            printf '%s\n' "$SELECTED_PATH" > "$cwd"
          else
            printf '%s\n' "$SELECTED_PATH" > "$chooser"
          fi
        '';
      };
      wrapper = config.layers.programs.termfilechooser.values.wrapper pkgs {
        package = chooserPackage;
        fileManager = fileManagerPackage;
        terminal = {
          package = terminalPackage;
          command = lib.escapeShellArgs [
            "selected-terminal"
            "--wait"
            "title with 'quotes' and $literal"
          ];
        };
      };
    in
    pkgs.runCommandLocal "behavior-termfilechooser-wrapper" { } ''
      export TERMINAL_LOG="$PWD/terminal-args"
      export TERMINAL_PATH_LOG="$PWD/terminal-path"
      export YAZI_LOG="$PWD/yazi-args"
      export YAZI_PATH_LOG="$PWD/yazi-path"
      export SELECTED_PATH="$PWD/selected 'file' with spaces"
      input="$PWD/input 'quoted' and \$literal"
      output="$PWD/output with spaces"

      for mode in open multiple directory save; do
        multiple=0 directory=0 save=0
        case "$mode" in
          multiple) multiple=1 ;;
          directory) directory=1 ;;
          save) save=1 ;;
        esac
        # The daemon's trailing argv must not replace the Terminal command.
        ${lib.getExe wrapper} "$multiple" "$directory" "$save" "$input" "$output" 0 \
          ${pkgs.runtimeShell} -c 'exit 93'
        printf '%s\0' --wait "title with 'quotes' and \$literal" yazi \
          "--chooser-file=$output" > expected-terminal
        printf '%s\0' "--chooser-file=$output" > expected-yazi
        if [ "$mode" = directory ]; then
          printf '%s\0' "--cwd-file=$output.1" >> expected-terminal
          printf '%s\0' "--cwd-file=$output.1" >> expected-yazi
          test ! -e "$output.1"
        fi
        printf '%s\0' "$input" >> expected-terminal
        printf '%s\0' "$input" >> expected-yazi
        cmp expected-terminal "$TERMINAL_LOG"
        cmp expected-yazi "$YAZI_LOG"
        test "$(cat "$TERMINAL_PATH_LOG")" = ${terminalPackage}/bin/selected-terminal
        test "$(cat "$YAZI_PATH_LOG")" = ${fileManagerPackage}/bin/yazi
        printf '%s\n' "$SELECTED_PATH" > expected-selection
        cmp expected-selection "$output"
      done
      touch "$out"
    '';
}
