#!/usr/bin/env bash
# WiVRn/Monado の steamvr_lh が読む SteamVR の「ビュー」を作る。
#
# SteamVR 本体のディレクトリは触らない。SteamVR は pressure-vessel
# (Steam Linux Runtime 4, glibc 2.41) の中で動くが、このパッケージの
# ドライバは nixpkgs の glibc 2.44 と Ceres でビルドされているため、
# コンテナ内では dlopen できない (version `GLIBC_2.43' not found)。
# ネイティブの WiVRn からは問題なくロードできる。
#
# そこで $XDG_DATA_HOME/openhouse/steamvr に SteamVR のシンボリック
# リンクファームを作り、ドライバだけこのビルドのものに差し替える。
# WiVRn 側は STEAMVR_PATH でここを指す。
set -euo pipefail

driver_dir="@driverDir@"
farm="${XDG_DATA_HOME:-$HOME/.local/share}/openhouse/steamvr"

find_steamvr() {
  if [[ -n "${STEAMVR_DIR:-}" ]]; then
    printf '%s\n' "$STEAMVR_DIR"
    return 0
  fi
  for d in \
    "$HOME/.local/share/Steam/steamapps/common/SteamVR" \
    "$HOME/.steam/steam/steamapps/common/SteamVR" \
    "$HOME/.steam/root/steamapps/common/SteamVR"; do
    if [[ -d "$d/drivers/lighthouse" ]]; then
      readlink -f "$d"
      return 0
    fi
  done
  return 1
}

steamvr=""
if ! steamvr="$(find_steamvr)"; then
  echo "openhouse: SteamVR が見つからないので、ファームを作りません。" >&2
  exit 0
fi

target="$farm/drivers/lighthouse/bin/linux64/driver_lighthouse.so"
if [[ -f "$target" ]] && cmp -s "$driver_dir/driver_lighthouse.so" "$target"; then
  echo "openhouse: $farm は最新です。"
  exit 0
fi

# ファイルは実体へのシンボリックリンクで並べる (数 GB をコピーしない)。
rm -rf "$farm"
mkdir -p "$farm"
cp -as "$steamvr/." "$farm/"

# ドライバだけ差し替える。
d="$farm/drivers/lighthouse/bin/linux64"
rm -f "$d/driver_lighthouse.so"
install -m755 "$driver_dir/driver_lighthouse.so" "$d/driver_lighthouse.so"

# openhouse はヘッドセットの表示に SteamVR 純正ドライバを使うので、
# そのバックアップ (.stock) を実体に向けておく。
stock="$steamvr/drivers/lighthouse/bin/linux64/driver_lighthouse.so.stock"
if [[ -f "$stock" ]]; then
  ln -sf "$stock" "$d/driver_lighthouse.so.stock"
fi

echo "openhouse: $farm を作成しました (driver: master build)。"
echo "openhouse: WiVRn 側は STEAMVR_PATH=$farm で起動してください。"
