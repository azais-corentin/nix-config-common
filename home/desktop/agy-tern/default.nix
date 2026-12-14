# agy-tern and its companion Tern plugin (agy-tern-bridge). Tern's settings
# stay as `desktop.tern` writes them: Tern's agent remains omp, and Ctrl+A
# stays with the shell.
{ config, pkgs, ... }:
let
  agy-tern = pkgs.callPackage ./package.nix { mise = config.programs.mise.package; };
in
{
  imports = [ ../../cli/mise ];

  home.packages = [ agy-tern ];

  # A real directory of store links, where agy-tern's --doctor looks for it.
  xdg.configFile."tern/plugins/agy-tern-bridge" = {
    source = "${agy-tern}/share/agy-tern/tern-plugin/agy-tern-bridge";
    recursive = true;
  };
}
