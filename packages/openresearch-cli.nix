# OpenResearch CLI の公式配布バイナリ。
#
# なぜ自前ビルドではなく公式バイナリか:
# `orx exp run` は実際にはローカルのサーバー経由で実行され、そこで orx-host という
# 補助バイナリを探す。探索先は (1) orx 本体に埋め込まれた host、(2) 環境変数
# ORX_HOST_BIN_DIR の2つだけ (src/engine/transport/ssh.rs の binary())。
# llm-agents.nix の openresearch はソースからビルドするため host を埋め込んでおらず、
# ORX_HOST_BIN_DIR も設定しないので `--backend local` が必ず
#   No orx-host for linux-x86_64
# で失敗する。公式の musl リリースは host を埋め込んだ静的バイナリで、そのまま動く。
#
# 更新するときは version と hash を上げる:
#   nix hash file <(curl -sL <url>)   # または nix-prefetch-url
# `orx update` は store が読み取り専用なので使えない。
{
  lib,
  stdenv,
  fetchurl,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "openresearch-cli";
  version = "0.2.32";

  src = fetchurl {
    url = "https://github.com/alphaXiv/OpenResearch/releases/download/v${finalAttrs.version}/openresearch-cli-x86_64-unknown-linux-musl.tar.gz";
    hash = "sha256-ficVFr1ji/qriwGm/43sCRNX+uB6MY1VmdyKH0D6228=";
  };

  sourceRoot = "openresearch-cli-x86_64-unknown-linux-musl";

  dontBuild = true;
  dontStrip = true;
  dontPatchELF = true;
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 orx $out/bin/orx
    runHook postInstall
  '';

  meta = {
    description = "OpenResearch CLI (official static musl release, orx-host embedded)";
    homepage = "https://openresearch.sh";
    mainProgram = "orx";
    platforms = [ "x86_64-linux" ];
  };
})
