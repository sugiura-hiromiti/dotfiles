{ identity, ... }:
{
  stateVersion = 6;
  primaryUser = identity.account;
  # nix-darwin には Power Nap の option がない。nix-darwin が実行する
  # activation script も、決まった名前のものだけ。
  activationScripts.postActivation.text = ''
    /usr/bin/pmset -a powernap 1
  '';
  defaults = {
    NSGlobalDomain = {
      AppleICUForce24HourTime = true;
      AppleShowAllExtensions = true;
      AppleShowAllFiles = true;
      InitialKeyRepeat = 8;
      KeyRepeat = 1;
      NSAutomaticCapitalizationEnabled = false;
      NSAutomaticDashSubstitutionEnabled = false;
      NSAutomaticPeriodSubstitutionEnabled = false;
      NSAutomaticSpellingCorrectionEnabled = false;
      NSAutomaticWindowAnimationsEnabled = false;
      NSDocumentSaveNewDocumentsToCloud = false;
      NSTableViewDefaultSizeMode = 1;
      _HIHideMenuBar = false;
      "com.apple.mouse.tapBehavior" = 1;
    };

    SoftwareUpdate.AutomaticallyInstallMacOSUpdates = true;

    dock = {
      autohide = true;
      mru-spaces = false;
      orientation = "right";
      static-only = true;
      tilesize = 16;
      wvous-bl-corner = 4;
      wvous-br-corner = 2;
      wvous-tl-corner = 1;
      wvous-tr-corner = 1;
    };

    finder = {
      FXPreferredViewStyle = "clmv";
      ShowPathbar = true;
    };

    menuExtraClock.Show24Hour = true;

    trackpad = {
      Clicking = true;
      FirstClickThreshold = 0;
      SecondClickThreshold = 0;
    };

    ".GlobalPreferences"."com.apple.mouse.scaling" = 2.0;
  };
}
