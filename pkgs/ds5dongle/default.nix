{
  lib,
  stdenv,
  cmake,
  fetchFromGitHub,
  gcc-arm-embedded,
  libxcrypt,
  ncurses,
  ninja,
  pico-sdk,
  picotool,
  python3,
  runCommand,
  xz,
  zstd,
}: let
  versionJSON = lib.importJSON ../../versions/ds5dongle.json;

  # https://github.com/NixOS/nixpkgs/issues/577189
  gccArmEmbedded = gcc-arm-embedded.overrideAttrs {
    preFixup = ''
      find $out -type f | while read f; do
        patchelf "$f" > /dev/null 2>&1 || continue
        patchelf --set-rpath ${lib.makeLibraryPath ["$out" stdenv.cc.cc ncurses xz zstd libxcrypt]} "$f" || true
        patchelf --set-interpreter $(cat ${stdenv.cc}/nix-support/dynamic-linker) "$f" || true
      done
    '';
  };

  # withSubmodules also pulls in tinyusb, btstack, cyw43-driver, lwip, pioasm.
  picoSdk = pico-sdk.override {withSubmodules = true;};

  # firmware requires exactly tinyusb 0.20.0, SDK bundle is older
  tinyusb = fetchFromGitHub {
    owner = "hathach";
    repo = "tinyusb";
    rev = "0.20.0";
    fetchSubmodules = false;
    hash = "sha256-ullUCVAd2XmEP35cFITyE7NHaV2J8jaXkqY0hUlEOSU=";
  };

  # patch newer tinyusb into pico-sdk
  picoSdkPatched = runCommand "pico-sdk-patched" {} ''
    mkdir $out
    cp -r --no-preserve=mode,ownership ${picoSdk}/lib/pico-sdk/. $out/
    rm -rf $out/lib/tinyusb
    cp -r --no-preserve=mode,ownership ${tinyusb}/. $out/lib/tinyusb/
  '';
in
  stdenv.mkDerivation {
    pname = "ds5dongle";
    version = lib.removePrefix "v" versionJSON.rev;

    # fetchSubmodules brings in lib/WDL and lib/opus.
    src = fetchFromGitHub {
      inherit (versionJSON) owner repo rev hash fetchSubmodules;
    };

    nativeBuildInputs = [
      cmake
      ninja
      python3
      gccArmEmbedded
      picotool
    ];

    # manual cmake so that we don't force -DCMAKE_C_COMPILER=clang
    dontUseCmakeConfigure = true;

    configurePhase = ''
      runHook preConfigure
      cmake -B build -S . -G Ninja \
        -DPICO_SDK_PATH=${picoSdkPatched} \
        -DPICO_TOOLCHAIN_PATH=${gccArmEmbedded} \
        -DCMAKE_BUILD_TYPE=Release \
        -DENABLE_WAKE_HID=ON \
        -DPICOTOOL_FETCH_FROM_GIT=0 \
        -Dpicotool_DIR=${picotool}/lib/cmake/picotool \
        -DVERSION=${versionJSON.rev}
      runHook postConfigure
    '';

    buildPhase = ''
      runHook preBuild
      cmake --build build --target ds5-bridge
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      mkdir -p $out
      cp build/ds5-bridge.uf2 $out/ds5dongle.uf2
      cp build/ds5-bridge.elf $out/ds5dongle.elf 2>/dev/null || true
      runHook postInstall
    '';

    # ARM firmware, don't strip/patchelf
    dontFixup = true;
    enableParallelBuilding = true;

    meta = {
      description = "DualSense wireless BT dongle firmware (ds5-bridge.uf2) for Raspberry Pi Pico 2 W";
      homepage = "https://github.com/awalol/DS5Dongle";
      license = lib.licenses.mit;
      platforms = lib.platforms.unix;
    };
  }
