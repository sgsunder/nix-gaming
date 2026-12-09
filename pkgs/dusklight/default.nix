{
  lib,
  fetchurl,
  appimageTools,
}: let
  versionJSON = lib.importJSON ../../versions/dusklight.json;
  pname = "Dusklight";
  version = versionJSON.rev;
  src = fetchurl {inherit (versionJSON) url hash;};
  appimageContents = appimageTools.extract {inherit pname version src;};
in
  appimageTools.wrapType2 {
    inherit pname version src;

    extraInstallCommands = ''
      install -m 444 -D ${appimageContents}/dev.twilitrealm.dusk.desktop -t $out/share/applications
      cp -r ${appimageContents}/usr/share/icons $out/share
    '';

    meta = with lib; {
      description = "A reverse-engineered reimplementation of Twilight Princess.";
      homepage = "https://github.com/TwilitRealm/dusklight";
      license = licenses.cc0;
      platforms = ["x86_64-linux"];
      mainProgram = pname;
    };
  }
