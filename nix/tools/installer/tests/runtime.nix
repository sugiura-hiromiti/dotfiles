# disk を変える前の失敗。installer の script（`install.nu`）を偽の program で
# 動かし、どこで失敗しても、Disko まで進まないことを確かめる。本物の install の
# 中（`e2e-vm.nix`）では、起こせないもの。
{ lib, pkgs }:
let
  directory = "/build/installer";
  alias = directory + "/dev/target";
  reached = directory + "/disko-ran";

  # 本物の代わりに動く program。`FAIL` が名指したものは、失敗する。
  fakes =
    lib.mapAttrs
      (
        name: text:
        pkgs.writeShellScript name ''
          case "${name} $1" in "$FAIL"*) exit 1 ;; esac
          ${text}
        ''
      )
      {
        CP = ''cp "$@"'';
        LN = ''ln "$@"'';
        FACTER = ''echo '{}' > "$2"'';
        LSBLK = ''echo "$DISKS"'';
        NIX_STORE = "";
        NIX = ''
          case "$1" in
            store) echo "$3" ;;
            eval) echo "$METADATA" ;;
            build) echo ${pkgs.writeShellScript "disko" "touch ${reached}"} ;;
          esac
        '';
        NMCLI = ''
          case "$*" in
            *"device status") echo "$DEVICES" ;;
            *"connection show id "*) echo uuid ;;
            *"connection show") echo "uuid:$PROFILE" ;;
          esac
        '';
      };
  installer = import ../script.nix {
    inherit lib pkgs;
    host = "host";
    target = "target";
    primaryAccount = "alice";
    source = pkgs.emptyDirectory;
    facterRelativePath = "facter.json";
    efiArch = "X64";
    targetAlias = alias;
    runtimeRoot = directory + "/run";
    toolOverrides = fakes;
  };

  metadata =
    changes:
    builtins.toJSON (
      lib.recursiveUpdate {
        primaryUser.name = "alice";
        networkManagerEnabled = true;
        boot.efiArch = "X64";
      } changes
    );
  disks =
    paths:
    builtins.toJSON {
      blockdevices = map (path: {
        inherit path;
        type = "disk";
        rm = false;
        hotplug = false;
      }) paths;
    };

  # Disko まで進む入力。Wi-Fi の機器がないものと、あるもの。
  wired = {
    FAIL = "none";
    DEVICES = "ethernet";
    PROFILE = builtins.toFile "wifi.nmconnection" "";
    METADATA = metadata { };
    DISKS = disks [ "/dev/vda" ];
  };
  wireless = wired // {
    DEVICES = "wifi";
  };
  # そのどちらかと 1 つだけ違い、Disko の前に止まる入力。
  stops =
    lib.mapAttrs (_: changes: wired // changes) {
      copy.FAIL = "CP";
      facter.FAIL = "FACTER";
      root.FAIL = "NIX_STORE";
      lock.FAIL = "NIX eval";
      build.FAIL = "NIX build";
      alias.FAIL = "LN";
      malformed.METADATA = "{";
      account.METADATA = metadata { primaryUser.name = "bob"; };
      firmware.METADATA = metadata { boot.efiArch = "AA64"; };
      no-disk.DISKS = disks [ ];
      two-disks.DISKS = disks [
        "/dev/vda"
        "/dev/vdb"
      ];
    }
    // lib.mapAttrs (_: changes: wireless // changes) {
      no-profile.PROFILE = "/none";
      no-network-manager.METADATA = metadata { networkManagerEnabled = false; };
    };

  # 問いに答える。Nushell は、1 文字ごとに prompt を描き直すので、SSID は 1 度
  # だけ送る。
  answer = pkgs.writeText "answer.exp" ''
    set timeout 60
    set ssid "network\r"
    spawn -noecho ${installer}
    expect {
      "Wi-Fi SSID (leave empty to skip): " { send -- $ssid; set ssid ""; exp_continue }
      "Administrator password: " { send "secret\r"; exp_continue }
      "Confirm administrator password: " { send "secret\r"; exp_continue }
      timeout { exit 1 }
      eof
    }
  '';
  run =
    input:
    "env ${
      lib.escapeShellArgs (lib.mapAttrsToList (name: value: "${name}=${value}") input)
    } expect ${answer}";
in
pkgs.runCommandLocal "installer-runtime-check" { nativeBuildInputs = [ pkgs.expect ]; } ''
  stopped() {
    if test -e ${reached}; then
      echo "$1: Disko の前に止まらなかった" >&2
      exit 1
    fi
  }
  ${lib.concatMapAttrsStringSep "\n" (name: input: ''
    ${run input}
    stopped ${name}
  '') stops}
  # 入れる先の disk に向ける symbolic link の path に、別のものがあれば、消さずに
  # 止まる。
  install -D /dev/null ${alias}
  ${run wired}
  stopped occupied
  test -f ${alias}
  rm ${alias}

  # 失敗が残したものの上で、もう 1 度動かすと、Disko まで進む。
  ${run wired}
  rm ${reached}
  ${run wireless}
  rm ${reached}
  touch "$out"
''
