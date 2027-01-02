# Shared helper to wrap omp with immutable config, rules, MCP servers, and skills
# while keeping mutable auth, OAuth, and session state in $HOME.
{
  pkgs,
  lib,
  ompPackage,
  settings ? { },
  rulesText ? "",
  mcpServers ? { },
  skillsDir ? null,
  createEmptySkillsDir ? false,
}:
let
  mcpLib = import ../mcp/_render.nix { inherit lib; };

  hasSettings = settings != { };
  hasRules = rulesText != "";
  hasMcp = mcpServers != { };
  needPluginDir = hasMcp || skillsDir != null || createEmptySkillsDir;

  configFile = (pkgs.formats.yaml { }).generate "omp-config.yml" settings;
  rulesFile = pkgs.writeText "omp-rules.md" rulesText;
  mcpJsonFile = pkgs.writeText "omp-mcp.json" (builtins.toJSON (mcpLib.renderMcpConfig mcpServers));

  pluginDir = pkgs.runCommand "omp-default-plugin" { } (
    ''
      mkdir -p "$out/.claude-plugin"
      printf '{"name":"agents-nix","version":"0.1.0"}\n' > "$out/.claude-plugin/plugin.json"
    ''
    + lib.optionalString hasMcp ''
      ln -s ${mcpJsonFile} "$out/.mcp.json"
    ''
    + (
      if skillsDir != null then
        ''
          ln -s ${skillsDir} "$out/skills"
        ''
      else if createEmptySkillsDir then
        ''
          mkdir -p "$out/skills"
        ''
      else
        ""
    )
  );

  addFlags =
    lib.optionals hasSettings [
      "--config"
      "${configFile}"
    ]
    ++ lib.optionals hasRules [
      "--append-system-prompt"
      "${rulesFile}"
    ]
    ++ lib.optionals needPluginDir [
      "--plugin-dir"
      "${pluginDir}"
    ];
in
if addFlags == [ ] then
  ompPackage
else
  pkgs.symlinkJoin {
    name = "omp-wrapped-${ompPackage.version or "0"}";
    paths = [ ompPackage ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      rm -f "$out/bin/omp"
      makeWrapper ${lib.escapeShellArg "${ompPackage}/bin/omp"} "$out/bin/omp" \
        ${lib.concatMapStringsSep " " (flag: "--add-flags ${lib.escapeShellArg flag}") addFlags}
    '';
    meta = (ompPackage.meta or { }) // {
      mainProgram = "omp";
    };
  }
