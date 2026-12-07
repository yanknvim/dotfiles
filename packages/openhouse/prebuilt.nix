# openhouse: SteamVR の lighthouse ドライバを置き換えるドライバ。
# 上流の Linux 向けリリース (driver_lighthouse.so + lh-libs + tools) をそのまま
# 使う。ドライバ本体は $ORIGIN/lh-libs を RUNPATH に持つ自己完結したバイナリで、
# SteamVR (pressure-vessel 内) からも、WiVRn/Monado (NixOS ネイティブ) からも
# dlopen される。ここで patchelf すると SteamVR 側で壊れるので、ドライバには
# 触らず、スタンドアロンのツールだけ NixOS 向けにリンカ/RPATH を直す。
{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  patchelf,
  glfw,
  libglvnd,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "openhouse";
  version = "1.0.3";

  src = fetchurl {
    url = "https://github.com/YusufOzmen01/openhouse/releases/download/v${finalAttrs.version}/openhouse-driver-linux.tar.gz";
    hash = "sha256-5DTR3E4OAR5tMmfGQrf+aqIP7LVDZooUbHnw2T8uGC4=";
  };

  nativeBuildInputs = [ patchelf ];

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;
  dontPatchELF = true;
  dontAutoPatchelf = true;

  installPhase = ''
    runHook preInstall

    # ドライバは無加工で置く。インストーラが SteamVR の
    # drivers/lighthouse/bin/linux64/ にコピーし、$ORIGIN/lh-libs が効くように
    # lh-libs も一緒に並べる。
    mkdir -p $out/share/openhouse/driver
    install -m755 driver_lighthouse.so $out/share/openhouse/driver/
    cp -a lh-libs $out/share/openhouse/driver/
    install -m644 settingsschema.vrsettings $out/share/openhouse/

    # スタンドアロンのツール (openhouse-viewer など)。プリビルドなので
    # NixOS のリンカと、同梱ライブラリ + glfw/glvnd を指す RPATH を与える。
    mkdir -p $out/bin $out/lib
    install -m755 \
      tools/lhcapture \
      tools/lhtool \
      tools/openhouse-check \
      tools/openhouse-compare \
      tools/openhouse-viewer \
      $out/bin/
    install -m755 tools/liblh.so.1 $out/lib/
    cp -a lh-libs/. $out/lib/

    # ツールごとの依存 (liblh.so.1, libglog, libgflags, libudev) は $out/lib に
    # まとめたので、RPATH は $ORIGIN/../lib で足りる。
    rpath="$out/lib:${lib.makeLibraryPath [ glfw libglvnd stdenv.cc.cc.lib ]}"
    for exe in $out/bin/*; do
      patchelf \
        --set-interpreter ${stdenv.cc.libc}/lib64/ld-linux-x86-64.so.2 \
        --set-rpath "$rpath" \
        "$exe"
    done
    # liblh.so.1 は RUNPATH を持たないので、隣のライブラリを引けるようにする。
    # (DT_RUNPATH は推移的に継承されないため、これがないと lhtool が起動しない)
    patchelf --set-rpath '$ORIGIN' $out/lib/liblh.so.1

    install -m755 ${./install.sh} $out/bin/openhouse-install
    substituteInPlace $out/bin/openhouse-install \
      --replace-fail '@driverDir@' "$out/share/openhouse/driver" \
      --replace-fail '@schema@' "$out/share/openhouse/settingsschema.vrsettings"

    runHook postInstall
  '';

  meta = {
    description = "Improved drop-in replacement for SteamVR's lighthouse driver";
    homepage = "https://github.com/YusufOzmen01/openhouse";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "openhouse-install";
  };
})
