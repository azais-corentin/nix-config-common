# agy-tern, a Tern frontend for the Antigravity CLI (`agy`) over ACP. Its
# release archive carries a self-contained Bun bundle, so it only needs Bun.
# agy stays mise's: the launcher runs under `antigravity-cli@latest`, which
# mise installs on first use. The bundle's self-updater can't replace a store
# path, so its startup update check is off; update via
# `mise run update:apps agy-tern`.
{
  lib,
  stdenvNoCC,
  fetchurl,
  runtimeShell,
  bun,
  mise,
}:
let
  source = lib.importJSON ./source.json;
in
stdenvNoCC.mkDerivation {
  pname = "agy-tern";
  inherit (source) version;

  src = fetchurl {
    url = "https://github.com/oktavsm/agy-tern/releases/download/v${source.version}/agy-tern-v${source.version}.tar.gz";
    inherit (source) hash;
  };

  installPhase = ''
    runHook preInstall
    share=$out/share/agy-tern
    mkdir -p $share $out/bin
    cp -r dist package.json tern-plugin $share/
    cat > $out/bin/agy-tern <<EOF
    #!${runtimeShell}
    export AGY_TERN_NO_UPDATE_CHECK=1
    exec ${lib.getExe mise} exec antigravity-cli@latest -- ${lib.getExe bun} $share/dist/cli.js "\$@"
    EOF
    chmod +x $out/bin/agy-tern
    runHook postInstall
  '';

  meta = {
    description = "Tern frontend for the Antigravity CLI over ACP";
    homepage = "https://github.com/oktavsm/agy-tern";
    license = lib.licenses.mit;
    mainProgram = "agy-tern";
    platforms = lib.platforms.linux;
  };
}
