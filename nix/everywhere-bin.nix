{ lib
, stdenv
, fetchurl
, autoPatchelfHook
, makeWrapper
, zstd
, python3
, desktop-file-utils
, xdg-utils
, grim
, wl-clipboard
, release
, icu
, openssl
, zlib
, fontconfig
, freetype
, libx11
, libice
, libsm
, libxext
, libxcb
, libxrandr
, libxrender
, libxi
, libxcursor
, libxkbcommon
, wayland
, glib
, at-spi2-core
, libsecret
, libGL
, libnotify
, lttng-ust_2_12
}:

let
  asset = "Everywhere-Linux-x64-${release.tag}.tar.zst";
  libraries = [
    stdenv.cc.cc.lib icu openssl zlib fontconfig freetype libx11 libice libsm libxext
    libxcb libxrandr libxrender libxi libxcursor libxkbcommon wayland glib at-spi2-core
    libsecret libGL libnotify lttng-ust_2_12
  ];
in stdenv.mkDerivation {
  pname = "everywhere-bin";
  version = lib.removePrefix "v" release.tag;

  src = fetchurl {
    url = "https://github.com/${release.source_repository}/releases/download/${release.tag}/${asset}";
    sha256 = release.sha256.${asset};
  };

  nativeBuildInputs = [ autoPatchelfHook makeWrapper zstd desktop-file-utils ];
  buildInputs = libraries;
  # OAuth opens Environment.ProcessPath directly, bypassing the PATH wrapper.
  # The .NET native libraries also need to resolve dlopen dependencies such as ICU.
  appendRunpaths = [ (lib.makeLibraryPath [ icu openssl ]) ];
  dontUnpack = true;
  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/bin" "$out/lib/everywhere"
    tar --zstd -xf "$src" -C "$out/lib/everywhere"
    app="$out/lib/everywhere"
    chmod +x "$app/Everywhere" "$app/Everywhere.Watchdog"
    makeWrapper "$app/Everywhere" "$out/bin/Everywhere" \
      --prefix PATH : ${lib.makeBinPath [ python3 glib xdg-utils desktop-file-utils grim wl-clipboard ]} \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath libraries}
    ln -s Everywhere "$out/bin/ew"
    install -Dm644 "$app/Everywhere-icon.png" "$out/share/icons/hicolor/256x256/apps/Everywhere.png"
    install -Dm644 "$app/LICENSE" "$out/share/licenses/everywhere-bin/LICENSE"
    mkdir -p "$out/share/applications"
    cat > "$out/share/applications/com.Sylinko.Everywhere.desktop" <<DESKTOP
    [Desktop Entry]
    Type=Application
    Name=Everywhere
    Exec=$out/bin/Everywhere %U
    Icon=Everywhere
    Terminal=false
    Categories=Utility;
    DESKTOP
    desktop-file-validate "$out/share/applications/com.Sylinko.Everywhere.desktop"
    runHook postInstall
  '';

  meta = {
    description = "Context-aware AI assistant for the Linux desktop";
    homepage = "https://github.com/Sylinko/Everywhere";
    license = lib.licenses.agpl3Only;
    platforms = [ "x86_64-linux" ];
    mainProgram = "Everywhere";
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
