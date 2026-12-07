#!/usr/bin/env bash
# openhouse の lighthouse ドライバを SteamVR にインストールする。
#
# SteamVR の drivers/lighthouse/bin/linux64/driver_lighthouse.so を openhouse の
# ものに差し替え、純正ドライバを driver_lighthouse.so.stock として残す。
# openhouse はヘッドセットの表示に純正ドライバを使うため、このバックアップが要る。
#
# SteamVR を更新するとドライバが純正品に戻るので、そのときは再実行する
# (dotfiles 側では home-manager switch のたびに実行している)。
#
# STEAMVR_DIR を設定すると、そのディレクトリの SteamVR を使う。
set -euo pipefail

driver_dir="@driverDir@"
schema_src="@schema@"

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
      # ~/.steam/steam は ~/.local/share/Steam への symlink なので実体に寄せる。
      readlink -f "$d"
      return 0
    fi
  done
  return 1
}

steamvr=""
if ! steamvr="$(find_steamvr)"; then
  echo "openhouse: SteamVR が見つからないので、ドライバのインストールを飛ばします。" >&2
  exit 0
fi

# ドライバを読み込んでいる (読み込もうとしている) プロセスがあると、上書きで
# 落ちることがある。閉じてからやり直してもらう。
runtimes=""
if command -v pgrep >/dev/null 2>&1; then
  for p in vrserver vrmonitor vrcompositor monado-service wivrn-server; do
    if pgrep -x "$p" >/dev/null 2>&1; then
      runtimes+=" $p"
    fi
  done
fi
if [[ -n "$runtimes" ]]; then
  echo "openhouse: 実行中のプロセスがあるのでインストールを中止しました:$runtimes" >&2
  echo "          閉じてから openhouse-install を実行し直してください。" >&2
  exit 1
fi

dir="$steamvr/drivers/lighthouse/bin/linux64"
target="$dir/driver_lighthouse.so"
marker="liblh session started"

if [[ ! -f "$target" ]]; then
  echo "openhouse: $target に lighthouse ドライバがありません。" >&2
  exit 1
fi

if ! grep -qa "$marker" "$target"; then
  if [[ -f "$target.stock" ]] && grep -qa "$marker" "$target.stock"; then
    echo "openhouse: SteamVR 側のドライバが openhouse のものに置き換わっていて、純正のバックアップがありません。" >&2
    echo "          Steam で SteamVR のファイルを検証してから実行し直してください。" >&2
    exit 1
  fi
  cp -pf "$target" "$target.stock"
  echo "openhouse: SteamVR 純正ドライバを $target.stock に退避しました。"
fi

# 既に同じものなら何もしない (home-manager switch のたびのコピーを避ける)。
# 同梱ライブラリ (lh-libs) があるビルドでは、それも揃っているか見る。
libs_ok=1
if [[ -d "$driver_dir/lh-libs" ]] && [[ ! -f "$dir/lh-libs/libudev.so.1" ]]; then
  libs_ok=0
fi
if cmp -s "$driver_dir/driver_lighthouse.so" "$target" && [[ $libs_ok -eq 1 ]]; then
  echo "openhouse: ドライバは最新です。"
else
  # ソースビルドは Nix の RPATH で依存を解決するので lh-libs を持たない。
  # リリースバイナリのときだけ同梱ライブラリを並べる。
  if [[ -d "$driver_dir/lh-libs" ]]; then
    mkdir -p "$dir/lh-libs"
    # Steam クライアントがライブラリを掴んだままの可能性があるので、上書きせず
    # 新しいファイルを作ってから rename する。
    for lib in "$driver_dir"/lh-libs/*; do
      name="${lib##*/}"
      install -m755 "$lib" "$dir/lh-libs/$name.new"
      mv -f "$dir/lh-libs/$name.new" "$dir/lh-libs/$name"
    done
  fi
  install -m755 "$driver_dir/driver_lighthouse.so" "$target.new"
  mv -f "$target.new" "$target"
  echo "openhouse: ドライバを $steamvr にインストールしました。"
fi

# SteamVR の設定画面に openhouse のページを出す。
schema="$steamvr/drivers/lighthouse/resources/settings/settingsschema.vrsettings"
mkdir -p "${schema%/*}"
if [[ -f "$schema" ]] && ! grep -q driver_openhouse "$schema"; then
  cp -p "$schema" "$schema.stock"
fi
install -m644 "$schema_src" "$schema"

# 設定の既定値。SteamVR の default.vrsettings の先頭の { の直後に 1 行足す。
# 既に別バージョンの行があれば消してから入れ直す。
defaults="${schema%/*}/default.vrsettings"
if [[ -f "$defaults" ]]; then
  line='"driver_openhouse": { "predictWithAcceleration": true, "positionSmoothingMs": 60, "rotationSmoothingMs": 60, "hideLostDevices": false, "useSteamVRRooms": true, "record": false, "resetRoom": false, "mixedLight": false, "mixedLightControllers": true, "mixedLightTrackers": true, "mixedLightScout": true },'
  if ! grep -qF "$line" "$defaults"; then
    tmp="$defaults.openhouse-tmp"
    # 古いバージョンの行 (先頭が同じ) を取り除く
    awk 'index($0, "\"driver_openhouse\": {") != 1' "$defaults" > "$tmp"
    # 波括弧の直後 (= 最初の { を含む行の次) に足す。CRLF を保つ。
    awk -v line="$line" '{ print } !done && /\{/ { cr = sub(/\r$/, "") ? "\r" : ""; print line cr; done = 1 }' "$tmp" > "$tmp.new"
    cat "$tmp.new" > "$defaults"
    rm -f "$tmp" "$tmp.new"
  fi
fi

echo "openhouse: 完了。SteamVR を再起動するか、WiVRn (use-steamvr-lh 有効) を起動してください。"
