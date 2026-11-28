# MCP server registry. Consumers add their own servers (the
# `programs.mcp.servers` attrset merges across modules).
{ config, lib, ... }:
{
  programs.mcp.enable = true;

  home.file.".omp/agent/mcp.json" = lib.mkIf (config.programs.mcp.servers != { }) {
    source = config.xdg.configFile."mcp/mcp.json".source;
  };
}
