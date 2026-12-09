{
  lib,
  fetchurl,
  appimageTools,
}: let
  versionJSON = lib.importJSON ../../versions/opengoal-launcher.json;
  pname = "OpenGOAL-Launcher";
  version = versionJSON.rev;

  src = fetchurl {inherit (versionJSON) url hash;};

  appimageContents = appimageTools.extract {inherit pname version src;};
in
  appimageTools.wrapType2 {
    inherit pname version src;

    extraInstallCommands = ''
      install -m 444 -D ${appimageContents}/${pname}.desktop -t $out/share/applications
      substituteInPlace $out/share/applications/${pname}.desktop \
        --replace-warn 'Exec=AppRun' 'Exec=${pname}'
      cp -r ${appimageContents}/usr/share/icons $out/share
    '';

    meta = with lib; {
      description = "A launcher for the OpenGOAL Project to simplify usage and installation ";
      homepage = "https://opengoal.dev/";
      license = licenses.isc;
      platforms = ["x86_64-linux"];
      mainProgram = pname;
    };
  }
