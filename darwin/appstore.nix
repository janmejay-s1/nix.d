{ lib, ... }:
{
  # With onActivation.cleanup = "zap", a non-empty masApps makes `brew bundle`
  # run `mas uninstall` on every App Store app NOT listed here, so any App Store
  # app worth keeping on this machine must be listed.
  #
  # Requires being signed into the App Store app; an app never obtained on this
  # Apple ID needs "Get" clicked once before mas can install it.
  homebrew.masApps = {
    # Not redistributable, so it can't come from nixpkgs.
    Xcode = 497799835;
    "AdBlock for Safari" = 1402042596;
    "Noir - Dark Mode for Safari" = 1592917505;
    Pages = 361309726;
    Keynote = 361285480;
  };

  # Guarded so the first activation (before mas finishes) and machines where
  # Xcode was removed don't fail the rebuild.
  system.activationScripts.postActivation.text = lib.mkAfter ''
    if [ -d /Applications/Xcode.app ]; then
      echo "configuring Xcode..." >&2
      /usr/bin/xcode-select -s /Applications/Xcode.app/Contents/Developer
      /usr/bin/xcodebuild -license accept
      /usr/bin/xcodebuild -runFirstLaunch
    fi
  '';
}
