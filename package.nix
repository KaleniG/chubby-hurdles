{ lib
, stdenv
, fetchurl
, makeWrapper
, makeDesktopItem
, copyDesktopItems
, qemu_kvm
, libarchive
, cpio
, coreutils
, e2fsprogs
, gnugrep
, libnotify
, util-linux
, zenity
  # Where the game and its progress are kept, e.g. "$HOME/Games/ChubbyHurdles".
  # null: ~/.local/share/chubby-hurdles
, gameFolder ? null
}:

let
  # A free Android for PCs. Version 7.1, the newest one there is for 32-bit
  # processors: the game has no 64-bit code.
  android = fetchurl {
    url = "https://downloads.sourceforge.net/project/android-x86/Release%207.1/android-x86-7.1-r5-k419.iso";
    name = "android-x86-7.1-r5-k419.iso";
    hash = "sha256-zBGDpWYUa1c69LbMSmbIcOngrssYuqAYNFYBNFC2Htg=";
  };

  wrapperArgs = [
    "--set" "CHUBBYHURDLES_PACKAGED" "1"
    "--prefix" "PATH" ":" (lib.makeBinPath [ qemu_kvm coreutils e2fsprogs gnugrep libnotify util-linux zenity ])
  ] ++ lib.optionals (gameFolder != null) [
    # Double quotes, so that $HOME in it works.
    "--run" ''export CHUBBYHURDLES_DIR="''${CHUBBYHURDLES_DIR:-${gameFolder}}"''
  ];
in
stdenv.mkDerivation {
  pname = "chubby-hurdles";
  version = "1.0.0";

  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [ ./chubby-hurdles ./icon.png ./android ];
  };

  nativeBuildInputs = [ makeWrapper copyDesktopItems libarchive cpio ];
  hardeningDisable = [ "all" ]; # controls.c has no C library to go with it
  dontConfigure = true;

  desktopItems = [
    (makeDesktopItem {
      name = "chubby-hurdles";
      desktopName = "Chubby Hurdles";
      comment = "Run and jump as far as you can";
      exec = "chubby-hurdles choose";
      icon = "chubby-hurdles";
      categories = [ "Game" ];
      startupWMClass = "qemu";
      actions.full = { name = "Play in Full Screen"; exec = "chubby-hurdles play"; };
      actions.window = { name = "Play in a Small Window"; exec = "chubby-hurdles window"; };
    })
  ];

  buildPhase = ''
    runHook preBuild
    mkdir system
    bsdtar -xf ${android} -C system kernel initrd.img
    chmod u+w system/*
    mv system/initrd.img system/initrd-android.img
    CC=$CC TIME=1 bash android/build.sh system
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    install -Dm755 chubby-hurdles $out/bin/chubby-hurdles
    install -Dm644 icon.png $out/share/icons/hicolor/256x256/apps/chubby-hurdles.png
    system=$out/share/chubby-hurdles
    install -Dm644 -t $system system/kernel system/initrd.img
    install -Dm755 -t $system system/gamepad system/window.so
    ln -s ${android} $system/android.iso
    runHook postInstall
  '';

  postFixup = ''
    wrapProgram $out/bin/chubby-hurdles --set CHUBBYHURDLES_SYSTEM $out/share/chubby-hurdles ${lib.escapeShellArgs wrapperArgs}
  '';

  meta = {
    description = "Plays the Android game Chubby Hurdles on a PC, with keyboard, mouse or gamepad; the game itself is not included";
    homepage = "https://github.com/KaleniG/chubby-hurdles";
    license = lib.licenses.mit;
    mainProgram = "chubby-hurdles";
    platforms = [ "x86_64-linux" ];
  };
}
