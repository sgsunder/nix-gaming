{...}: {
  flake.modules.homeManager.gaming = {
    config,
    osConfig,
    ...
  }: let
    link = path: config.lib.file.mkOutOfStoreSymlink "${osConfig.my.gaming.directory}/${path}";
  in {
    config.home.file = {
      ".local/share/Steam".source = link "Steam";
      ".config/PCSX2".source = link "Emulators/PCSX2";
      ".config/rpcs3".source = link "Emulators/RPCS3";
      ".config/Ryujinx".source = link "Emulators/Ryujinx";
    };
  };
}
