# openhouse: SteamVR の lighthouse ドライバを置き換えるドライバ。
#
# v1.0.3 のリリースバイナリではなく、上流 master (5f4f6ee) をソースからビルドする。
# v1.0.3 には「ドングルを開いた後に接続したデバイスを拾い直せない」不具合があり、
# 後から接続したトラッカーが "invalid config chunk" でアタッチされない。
# master にはその修正 (#92, device check の再実行) が入っている。
#
# ドライバは SteamVR (pressure-vessel コンテナ) と WiVRn/Monado (NixOS ネイティブ)
# の両方から dlopen される。NixOS の Steam はコンテナ内に /nix を見せるので、
# Nix の RPATH のままで両方動く。
{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  ninja,
  pkg-config,
  eigen,
  ceres-solver,
  nlohmann_json,
  zlib,
  udev,
  glfw,
  libGL,
  openvr,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "openhouse";
  version = "1.0.3-unstable-2026-11-14";

  src = fetchFromGitHub {
    owner = "YusufOzmen01";
    repo = "openhouse";
    rev = "5f4f6eed876f5cce3b0971c61f933749950722ff";
    hash = "sha256-f9dJ7KLBEjE6qFR2GnjtCJCE8BqO2b9HyHkU+SjsnxE=";
  };

  nativeBuildInputs = [
    cmake
    ninja
    pkg-config
  ];

  buildInputs = [
    eigen
    ceres-solver
    nlohmann_json
    zlib
    udev
    glfw
    libGL
    openvr
  ];

  cmakeFlags = [
    (lib.cmakeBool "LH_BUILD_TESTS" false)
    (lib.cmakeBool "LH_BUILD_ORACLE_TESTS" false)
    (lib.cmakeBool "LH_BUILD_VIEWER" true)
    (lib.cmakeBool "LH_BUILD_USB" true)
    (lib.cmakeBool "LH_BUILD_TOOLS" true)
    # インストール後のバイナリに Nix のライブラリパスを焼き込む。
    (lib.cmakeFeature "CMAKE_INSTALL_RPATH"
      (lib.makeLibraryPath [ ceres-solver zlib udev glfw libGL stdenv.cc.cc.lib ]))
  ];

  installPhase = ''
    runHook preInstall

    cmake --install . --prefix $out

    # driver_lighthouse.so は install() されない (リリース用に
    # scripts/package-driver.py が固める) ので、ビルドツリーから拾う。
    install -Dm755 openvr/lighthouse/bin/linux64/driver_lighthouse.so \
      $out/share/openhouse/driver/driver_lighthouse.so
    # openhouse-check も install() されない
    install -Dm755 openhouse-check $out/bin/openhouse-check
    install -Dm644 ${finalAttrs.src}/packaging/settingsschema.vrsettings \
      $out/share/openhouse/settingsschema.vrsettings

    # WiVRn (Monado の steamvr_lh) 用のビューを作る。SteamVR 本体には
    # 触らない (コンテナの glibc 2.41 ではこのビルドはロードできないため)。
    install -Dm755 ${./farm.sh} $out/bin/openhouse-steamvr-farm
    substituteInPlace $out/bin/openhouse-steamvr-farm \
      --replace-fail '@driverDir@' "$out/share/openhouse/driver"

    runHook postInstall
  '';

  meta = {
    description = "Improved drop-in replacement for SteamVR's lighthouse driver (master build)";
    homepage = "https://github.com/YusufOzmen01/openhouse";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "openhouse-install";
  };
})
