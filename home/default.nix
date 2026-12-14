# Opt-in home-manager feature paths. Each value is a path so the consumer's
# module system handles the import (and `inputs`/`pkgs` arrive via its args).
# desktop.ghostty is the exception: it needs this flake's own ghostty input.
{ ghostty }:
{
  cli = {
    bat = ./cli/bat.nix;
    btop = ./cli/btop.nix;
    claude-usage-estimator = ./cli/claude-usage-estimator.nix;
    codex = ./cli/mise/codex.nix;
    direnv = ./cli/direnv.nix;
    fish = ./cli/fish.nix;
    fzf = ./cli/fzf.nix;
    gh = ./cli/gh.nix;
    git = ./cli/git.nix;
    gpg = ./cli/gpg.nix;
    helix = ./cli/helix.nix;
    mcp = ./cli/mcp.nix;
    mise = ./cli/mise;
    mise-oh-my-pi = ./cli/mise/oh-my-pi.nix;
    nix-search-tv = ./cli/nix-search-tv.nix;
    qalculate = ./cli/qalculate.nix;
    ssh = ./cli/ssh.nix;
    worktrunk = ./cli/mise/worktrunk.nix;
    zellij = ./cli/zellij.nix;
  };
  desktop = {
    agy-tern = ./desktop/agy-tern;
    firefox = ./desktop/firefox.nix;
    ghostty = {
      _file = ./desktop/ghostty.nix;
      # Dedupes repeated imports the way a path import would.
      key = toString ./desktop/ghostty.nix;
      imports = [ (import ./desktop/ghostty.nix { inherit ghostty; }) ];
    };
    kicad = ./desktop/kicad.nix;
    losslesscut = ./desktop/losslesscut.nix;
    mpv = ./desktop/mpv.nix;
    plasma = ./desktop/plasma.nix;
    qalculate = ./desktop/qalculate.nix;
    scrcpy = ./desktop/scrcpy.nix;
    spotifast = ./desktop/spotifast;
    tailscale-systray = ./desktop/tailscale-systray.nix;
    tern = ./desktop/tern;
    vscode = ./desktop/vscode.nix;
    zapfast = ./desktop/zapfast.nix;
  };
  stylix-theme = ./stylix-theme.nix;
}
