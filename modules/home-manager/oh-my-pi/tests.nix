{ pkgs }:
let
  inherit (pkgs) lib;

  mcpSchemaUrl = "https://raw.githubusercontent.com/can1357/oh-my-pi/main/packages/coding-agent/src/config/mcp-schema.json";

  # The shared feature is a real home-manager module: besides home.file it also
  # declares home.packages and a home.activation DAG entry. This harness runs on
  # bare lib.evalModules, so stand in for the home-manager options it touches and
  # for lib.hm.dag (same entry shape as home-manager's modules/lib/dag.nix).
  homeModule = { lib, ... }: {
    options.home = {
      file = lib.mkOption {
        type = lib.types.attrsOf lib.types.anything;
        default = { };
      };
      packages = lib.mkOption {
        type = lib.types.listOf lib.types.anything;
        default = [ ];
      };
      activation = lib.mkOption {
        type = lib.types.attrsOf lib.types.anything;
        default = { };
      };
    };
  };

  hmLib = lib.extend (
    _: _: {
      hm.dag = {
        entryAnywhere = data: {
          inherit data;
          before = [ ];
          after = [ ];
        };
        entryAfter = after: data: {
          inherit data after;
          before = [ ];
        };
        entryBefore = before: data: {
          inherit data before;
          after = [ ];
        };
      };
    }
  );

  miseGlobalConfigModule = { lib, ... }: {
    options.programs.mise.globalConfig = lib.mkOption {
      type = lib.types.attrsOf lib.types.anything;
      default = { };
    };
  };

  evaluate =
    declaration:
    lib.evalModules {
      specialArgs = { inherit pkgs; };
      modules = [
        ./default.nix
        homeModule
        { oh-my-pi = declaration; }
      ];
    };

  sharedFeature = lib.evalModules {
    specialArgs = {
      inherit pkgs;
      lib = hmLib;
    };
    modules = [
      homeModule
      miseGlobalConfigModule
      ../../../home/cli/mise/oh-my-pi.nix
    ];
  };

  main = evaluate {
    enable = true;

    settings = {
      personality = "pragmatic";
      task.disabledAgents = [
        "scout"
        "oracle"
      ];
      todo.remindersMax = 5;
      dev.autoqaConsent = "granted";
      tools.commands = false;
      bash.patterns = [
        {
          match = "git status*";
          approval = "allow";
        }
        {
          path = "/tmp/proj";
          patterns = [
            {
              match = "rm *";
              approval = "deny";
            }
          ];
        }
      ];
      toolInterceptor.rules = [
        {
          paths = [ "/tmp/proj" ];
          rules = [
            {
              tools = "eval";
              pattern = "fetch\\(";
              message = "scoped rule";
            }
          ];
        }
      ];
      task.prewalk = true;
      modelRoleStorage = "project";
      hindsight = {
        requestTimeoutMs = 31000;
        reflectTimeoutMs = 121000;
        recallTimeoutMs = 32000;
        retainTimeoutMs = 61000;
      };
      providers = {
        fetch = "firecrawl";
        kimiApiFormat = "auto";
        "openai-codex".daybreak = false;
      };
      computer.enabled = true;
      tui.titleState = false;
      workspace.additionalDirectories = [ "/tmp/x" ];
      bash.direnv = "off";
      retry.usageReservePolicy = "auto";
      tui.resizeScrollback = "append";
      edit.mode = "sloppy";
      edit.autoRepair.enabled = true;
      task.agentAdvisor.scout = "off";
      compaction.methodOrder = [
        "snapcompact"
        "soft"
      ];
      features.unexpectedStopDetection = "smart";
      task.agentCompactionThresholdOverrides = {
        scout = 90000;
        reviewer = "80%";
      };
      auth.accountPolicies = [
        {
          provider = "anthropic";
          account.email = "work@example.invalid";
          priority = 10;
          reservePct = 12.5;
        }
      ];
      modelPresets.cheap = {
        modelRoles.default = "@smol";
        defaultThinkingLevel = "low";
      };
      task.agentModelOverrides.scout = [
        "anthropic/claude-sonnet-5-6"
        "openai/gpt-5.2"
      ];
      enabledModels = [
        "openai/*"
        {
          paths = [ "/tmp/proj" ];
          models = [ "anthropic/*" ];
        }
      ];
    };

    models.providers.local = {
      baseUrl = "http://default.invalid";
      api = "openai-completions";
      compat = {
        supportsEagerToolInputStreaming = false;
        allowAnthropicHeaderOverrides = true;
        supportsContextManagement = true;
        supportsSteering = true;
      };
      guardrailTrace = "enabled";
      discovery = {
        type = "openai-models-list";
        injectV1 = false;
      };
      models = [
        {
          id = "local-model";
          contextWindow = 200000;
          maxContextWindow = 1000000;
          promptCache = {
            short = 300;
            long = 3600;
          };
        }
        {
          id = "no-warm";
          promptCache = { };
        }
      ];
      modelOverrides.no-warm.promptCache = { };
    };
    models.providerIcons.local = "cpu";

    keybindings."app.session.new" = "ctrl+n";
    ssh.hosts.dev.host = "dev.invalid";
    skills.shared = "shared skill";
    commands.shared = "default command";
    rules.shared = "shared rule";
    agents.shared = "shared agent";
    prompts.shared = "shared prompt";
    instructions.shared = "shared instruction";
    themes.shared = "shared theme";
    tools.shared = "shared tool";
    hooks.pre.shared = "shared pre-hook";
    hooks.post.shared = "shared post-hook";
    agentsMd = "shared agents document";
    systemPrompt = "shared system prompt";
    systemPromptTemplate = "shared system prompt template";
    rulesMd = "shared rules document";
    extensions."shared.ts" = "export default () => {};\n";
    lsp = {
      idleTimeoutMs = 12345;
      servers.nixd.disabled = true;
    };
    watchdog = {
      instructions = "Shared reviewer baseline";
      advisors = [
        {
          name = "Nix reviewer";
          model = "openai-codex/gpt-5.6-sol:xhigh";
          tools = [ ];
          instructions = "Review Nix module behavior.";
          enabled = false;
          scope = "main";
          includeReasoning = false;
        }
      ];
    };
    appendSystemPrompt = "Append system fixture\n";
    titleSystemPrompt = "Title system fixture\n";
    watchdogPrompt = "Watchdog prompt fixture\n";
    personalityPrompt = "Personality fixture\n";
    dap.adapters.custom-gdb = {
      command = "gdb";
      args = [ "--interpreter=dap" ];
      languages = [
        "c"
        "cpp"
      ];
      fileTypes = [
        "c"
        "cpp"
      ];
      rootMarkers = [ "CMakeLists.txt" ];
      launchDefaults.stopAtEntry = false;
      attachDefaults.skipAttachRequest = true;
      connectMode = "tcp";
      acceptsDirectoryProgram = true;
    };
    dap.adapters.gdb.connectMode = "tcp";

    profiles = {
      personal = { };

      work = {
        settings = {
          personality = null;
          task.disabledAgents = [ "oracle" ];
        };
        models.providers.local.baseUrl = "http://work.invalid";
        commands.shared = "work command";
        skills = lib.mkForce { };
        mcp.mcpServers.local = {
          type = "stdio";
          command = "local-mcp";
          env.TOKEN = "local";
          requestIdFormat = "string";
          instructions = false;
        };
      };

      "work-2.0_a".mcp = {
        "$schema" = "https://example.invalid/mcp-schema.json";
        mcpServers = { };
      };
    };
  };

  profileNameSucceeds =
    name:
    let
      evaluated = evaluate { profiles.${name} = { }; };
    in
    (builtins.tryEval (builtins.deepSeq evaluated.config.oh-my-pi.profiles true)).success;

  mcpServerSucceeds =
    server:
    let
      evaluated = evaluate { profiles.probe.mcp.mcpServers.probe = server; };
    in
    (builtins.tryEval (builtins.deepSeq evaluated.config.oh-my-pi.profiles true)).success;

  settingsSucceed =
    settings:
    let
      evaluated = evaluate { inherit settings; };
    in
    (builtins.tryEval (builtins.deepSeq evaluated.config.oh-my-pi.settings true)).success;

  name64 = builtins.concatStringsSep "" (lib.replicate 64 "a");
  name65 = builtins.concatStringsSep "" (lib.replicate 65 "a");
  invalidProfileNames = [
    ""
    "."
    ".."
    "default"
    "Work"
    "../work"
    "work/team"
    "work."
    " work "
    "con"
    "lpt1.bak"
    name65
  ];
  validProfileNames = [
    "work-2.0_a"
    name64
  ];

  disabledFiles =
    (evaluate {
      enable = false;
      profiles.work.settings.personality = "pragmatic";
    }).config.home.file;

  emptyFiles =
    (evaluate {
      enable = true;
      profiles.personal = { };
    }).config.home.file;

  homeFiles = main.config.home.file;
  resourcePaths = [
    "AGENTS.md"
    "APPEND_SYSTEM.md"
    "PERSONALITY.md"
    "RULES.md"
    "SYSTEM.md"
    "SYSTEM_TEMPLATE.md"
    "TITLE_SYSTEM.md"
    "WATCHDOG.md"
    "WATCHDOG.yml"
    "agents/shared.md"
    "extensions/shared.ts"
    "commands/shared.md"
    "dap.json"
    "hooks/post/shared"
    "hooks/pre/shared"
    "instructions/shared.md"
    "keybindings.yml"
    "lsp.json"
    "models.yml"
    "prompts/shared.md"
    "rules/shared.md"
    "skills/shared/SKILL.md"
    "ssh.json"
    "themes/shared"
    "tools/shared"
  ];
  prefixPaths = prefix: paths: map (path: "${prefix}/${path}") paths;
  expectedPaths = lib.sort builtins.lessThan (
    prefixPaths ".omp/agent" resourcePaths
    ++ prefixPaths ".omp/profiles/personal/agent" resourcePaths
    ++ prefixPaths ".omp/profiles/work/agent" (
      builtins.filter (path: path != "skills/shared/SKILL.md") resourcePaths
    )
    ++ [ ".omp/profiles/work/agent/mcp.json" ]
    ++ prefixPaths ".omp/profiles/work-2.0_a/agent" resourcePaths
    ++ [ ".omp/profiles/work-2.0_a/agent/mcp.json" ]
  );

  sharedDefaultConfig = ''"$shared_home/.omp/agent/config.yml"'';

  defaultConfig = ''"$HOME/.omp/agent/config.yml"'';
  personalConfig = ''"$HOME/.omp/profiles/personal/agent/config.yml"'';
  workConfig = ''"$HOME/.omp/profiles/work/agent/config.yml"'';
  defaultModels = homeFiles.".omp/agent/models.yml".source;
  workModels = homeFiles.".omp/profiles/work/agent/models.yml".source;
  workMcp = homeFiles.".omp/profiles/work/agent/mcp.json".source;
  work2Mcp = homeFiles.".omp/profiles/work-2.0_a/agent/mcp.json".source;
  defaultLsp = homeFiles.".omp/agent/lsp.json".source;
  personalLsp = homeFiles.".omp/profiles/personal/agent/lsp.json".source;
  workLsp = homeFiles.".omp/profiles/work/agent/lsp.json".source;
  defaultDap = homeFiles.".omp/agent/dap.json".source;
  personalDap = homeFiles.".omp/profiles/personal/agent/dap.json".source;
  defaultWatchdog = homeFiles.".omp/agent/WATCHDOG.yml".source;
  personalWatchdog = homeFiles.".omp/profiles/personal/agent/WATCHDOG.yml".source;
  workWatchdog = homeFiles.".omp/profiles/work/agent/WATCHDOG.yml".source;
  inlineResourceContents = {
    "extensions/shared.ts" = "export default () => {};\n";
    "APPEND_SYSTEM.md" = "Append system fixture\n";
    "PERSONALITY.md" = "Personality fixture\n";
    "TITLE_SYSTEM.md" = "Title system fixture\n";
    "WATCHDOG.md" = "Watchdog prompt fixture\n";
  };
  inheritedResourcePrefixes = [
    ".omp/agent"
    ".omp/profiles/personal/agent"
    ".omp/profiles/work/agent"
    ".omp/profiles/work-2.0_a/agent"
  ];
  workCommand =
    pkgs.writeText "work-command.md"
      homeFiles.".omp/profiles/work/agent/commands/shared.md".text;
  expectedWorkCommand = pkgs.writeText "expected-work-command.md" "work command";

  configActivation =
    entries: lib.concatMapStringsSep "\n" (entry: entry.data) (builtins.attrValues entries);
  oldConfig = pkgs.writeText "old-omp-config.yml" "old: true\n";
in
assert lib.all (name: !(profileNameSucceeds name)) invalidProfileNames;
assert lib.all profileNameSucceeds validProfileNames;
assert mcpServerSucceeds { command = "local-mcp"; };
assert
  !(mcpServerSucceeds {
    type = "http";
    command = "local-mcp";
  });
assert
  !(mcpServerSucceeds {
    type = "http";
    url = null;
  });
assert
  !(mcpServerSucceeds {
    type = "stdio";
    command = "local-mcp";
    url = "http://local.invalid";
  });
assert lib.all (value: !(settingsSucceed { task.agentCompactionThresholdOverrides.scout = value; }))
  [
    0
    "80"
    "80 %"
    true
  ];
assert lib.all (value: !(settingsSucceed { compaction.modelThresholds."openai-codex/*" = value; }))
  [
    0
    "80"
    "f"
    "f400k"
    "400000f"
  ];
assert lib.all (value: settingsSucceed { compaction.modelThresholds."openai-codex/*" = value; }) [
  400000
  "f400000"
  "80%"
  "12.5%"
];
assert lib.all (name: !(settingsSucceed { contextFiles.extra = [ name ]; })) [
  ""
  " "
  "."
  ".."
  "notes/AGENTS.md"
  "notes\\AGENTS.md"
];
assert settingsSucceed { contextFiles.extra = [ "AGENTS.local.md" ]; };
assert
  !(settingsSucceed {
    auth.accountPolicies = [
      {
        provider = " anthropic";
        account.email = "work@example.invalid";
      }
    ];
  });
assert
  !(settingsSucceed {
    auth.accountPolicies = [
      {
        provider = "anthropic";
        account.email = "work@example.invalid";
        reservePct = 101;
      }
    ];
  });
assert
  !(settingsSucceed {
    toolInterceptor.rules = [
      {
        tools = "eval";
        message = "neither a pattern nor a question";
      }
    ];
  });
assert
  !(settingsSucceed {
    bash.patterns = [
      {
        path = "/tmp/proj";
        patterns = [ { match = "rm *"; } ];
      }
    ];
  });
assert settingsSucceed {
  edit.mode = "magic";
  live.voice = "custom-endpoint-voice";
};
assert disabledFiles == { };
assert emptyFiles == { };
assert builtins.attrNames homeFiles == expectedPaths;
assert builtins.hasAttr ".omp/profiles/personal/agent/skills/shared/SKILL.md" homeFiles;
assert !(builtins.hasAttr ".omp/profiles/work/agent/skills/shared/SKILL.md" homeFiles);
assert !(builtins.hasAttr ".omp/agent/mcp.json" homeFiles);
assert !(builtins.hasAttr ".omp/profiles/personal/agent/mcp.json" homeFiles);
assert homeFiles.".omp/profiles/work/agent/commands/shared.md".text == "work command";
assert lib.all (
  prefix:
  lib.all (relative: homeFiles."${prefix}/${relative}".text == inlineResourceContents.${relative}) (
    builtins.attrNames inlineResourceContents
  )
) inheritedResourcePrefixes;
pkgs.runCommand "oh-my-pi-profile-module-tests"
  {
    nativeBuildInputs = [
      pkgs.yq-go
      pkgs.jq
    ];
  }
  ''
    set -euo pipefail

    export HOME="$TMPDIR/home with spaces"
    shared_home="$TMPDIR/shared home"
    run() { "$@"; }
    for directory in .omp/agent .omp/profiles/work/agent; do
      mkdir -p "$HOME/$directory"
      ln -s ${oldConfig} "$HOME/$directory/config.yml"
    done

    ${configActivation main.config.home.activation}
    for directory in .omp/agent .omp/profiles/{personal,work,work-2.0_a}/agent; do
      test -f "$HOME/$directory/config.yml"
      test ! -L "$HOME/$directory/config.yml"
      test "$(stat -c %a "$HOME/$directory/config.yml")" = 600
    done
    test "$(cat ${oldConfig})" = "old: true"

    printf '\nruntime: true\n' >> ${defaultConfig}
    ${configActivation main.config.home.activation}
    yq -e 'has("runtime") | not' ${defaultConfig} >/dev/null
    (
      export HOME="$shared_home"
      ${configActivation (builtins.removeAttrs sharedFeature.config.home.activation [ "ompPythonEnv" ])}
    )
    test ! -e "$shared_home/.omp/profiles"

    yq -e '.personality == "pragmatic"' ${defaultConfig} >/dev/null
    yq -e '.task.disabledAgents | join(",") == "scout,oracle"' ${defaultConfig} >/dev/null
    yq -e '.todo.remindersMax == 5' ${defaultConfig} >/dev/null
    yq -e 'has("todo") and (.todo | has("reminders") | not)' ${defaultConfig} >/dev/null
    yq -e '.dev.autoqaConsent == "granted"' ${defaultConfig} >/dev/null
    yq -e '.dev | has("autoqa") | not' ${defaultConfig} >/dev/null
    yq -e '.tools.commands == false' ${defaultConfig} >/dev/null
    yq -o=json '.bash.patterns' ${defaultConfig} \
      | jq -e '. == [{ "match": "git status*", "approval": "allow" }, { "path": "/tmp/proj", "patterns": [{ "match": "rm *", "approval": "deny" }] }]' >/dev/null
    yq -o=json '.toolInterceptor.rules' ${defaultConfig} \
      | jq -e '. == [{ "paths": ["/tmp/proj"], "rules": [{ "tools": "eval", "pattern": "fetch\\(", "message": "scoped rule" }] }]' >/dev/null
    yq -e '.task.prewalk == true' ${defaultConfig} >/dev/null
    yq -e '.modelRoleStorage == "project"' ${defaultConfig} >/dev/null
    yq -e '.hindsight.requestTimeoutMs == 31000' ${defaultConfig} >/dev/null
    yq -e '.hindsight.reflectTimeoutMs == 121000' ${defaultConfig} >/dev/null
    yq -e '.hindsight.recallTimeoutMs == 32000' ${defaultConfig} >/dev/null
    yq -e '.hindsight.retainTimeoutMs == 61000' ${defaultConfig} >/dev/null
    yq -e '.providers.fetch == "firecrawl"' ${defaultConfig} >/dev/null
    yq -e '.providers.kimiApiFormat == "auto"' ${defaultConfig} >/dev/null
    yq -e '.computer.enabled == true' ${defaultConfig} >/dev/null
    yq -e '.tui.titleState == false' ${defaultConfig} >/dev/null
    yq -e '.workspace.additionalDirectories | join(",") == "/tmp/x"' ${defaultConfig} >/dev/null
    yq -e '.bash.direnv == "off"' ${defaultConfig} >/dev/null
    yq -e '.retry.usageReservePolicy == "auto"' ${defaultConfig} >/dev/null
    yq -e '.tui.resizeScrollback == "append"' ${defaultConfig} >/dev/null
    yq -e '.edit.mode == "sloppy"' ${defaultConfig} >/dev/null
    yq -e '.edit.autoRepair.enabled == true' ${defaultConfig} >/dev/null
    yq -e '.task.agentAdvisor.scout == "off"' ${defaultConfig} >/dev/null
    yq -e '.compaction.methodOrder | join(",") == "snapcompact,soft"' ${defaultConfig} >/dev/null
    yq -e '.providers["openai-codex"].daybreak == false' ${defaultConfig} >/dev/null
    yq -e '.features.unexpectedStopDetection == "smart"' ${defaultConfig} >/dev/null
    yq -e '.task.agentCompactionThresholdOverrides.scout == 90000' ${defaultConfig} >/dev/null
    yq -e '.task.agentCompactionThresholdOverrides.reviewer == "80%"' ${defaultConfig} >/dev/null
    yq -o=json '.auth.accountPolicies' ${defaultConfig} \
      | jq -e '. == [{ "provider": "anthropic", "account": { "email": "work@example.invalid" }, "priority": 10, "reservePct": 12.5 }]' >/dev/null
    yq -e '.modelPresets.cheap.modelRoles.default == "@smol"' ${defaultConfig} >/dev/null
    yq -e '.modelPresets.cheap.defaultThinkingLevel == "low"' ${defaultConfig} >/dev/null
    yq -e '.task.agentModelOverrides.scout | join(",") == "anthropic/claude-sonnet-5-6,openai/gpt-5.2"' ${defaultConfig} >/dev/null
    yq -o=json '.enabledModels' ${defaultConfig} \
      | jq -e '. == ["openai/*", { "paths": ["/tmp/proj"], "models": ["anthropic/*"] }]' >/dev/null
    yq -e '.display.subagentLivePreview == true' ${sharedDefaultConfig} >/dev/null
    yq -e '.compaction | has("strategy") | not' ${defaultConfig} >/dev/null
    yq -e '.tui | has("scrollbackRebuild") | not' ${defaultConfig} >/dev/null
    yq -e '.tui | has("scrollbackRebuild") | not' ${sharedDefaultConfig} >/dev/null
    yq -e '.tools == null or (.tools | has("discoveryMode") | not)' ${sharedDefaultConfig} >/dev/null
    yq -e 'has("modelRoleStorage") | not' ${sharedDefaultConfig} >/dev/null
    yq -e '.providers.local.baseUrl == "http://default.invalid"' ${defaultModels} >/dev/null
    yq -e '.providerIcons.local == "cpu"' ${defaultModels} >/dev/null
    yq -e '.providers.local.api == "openai-completions"' ${defaultModels} >/dev/null
    yq -e '.providers.local.compat.supportsEagerToolInputStreaming == false' ${defaultModels} >/dev/null
    yq -e '.providers.local.compat.allowAnthropicHeaderOverrides == true' ${defaultModels} >/dev/null
    yq -e '.providers.local.compat.supportsContextManagement == true' ${defaultModels} >/dev/null
    yq -e '.providers.local.guardrailTrace == "enabled"' ${defaultModels} >/dev/null
    yq -e '.providers.local.discovery.injectV1 == false' ${defaultModels} >/dev/null
    yq -e '.providers.local.discovery.type == "openai-models-list"' ${defaultModels} >/dev/null
    yq -e '.providers.local.compat.supportsSteering == true' ${defaultModels} >/dev/null
    yq -o=json '.providers.local.models[0]' ${defaultModels} \
      | jq -e '. == { "id": "local-model", "contextWindow": 200000, "maxContextWindow": 1000000, "promptCache": { "short": 300, "long": 3600 } }' >/dev/null
    yq -o=json '.providers.local.models[1]' ${defaultModels} \
      | jq -e '. == { "id": "no-warm", "promptCache": {} }' >/dev/null
    yq -o=json '.providers.local.modelOverrides' ${defaultModels} \
      | jq -e '. == { "no-warm": { "promptCache": {} } }' >/dev/null

    yq -e '.personality == "pragmatic"' ${personalConfig} >/dev/null
    yq -e '.modelRoleStorage == "project"' ${personalConfig} >/dev/null
    yq -e '.hindsight.requestTimeoutMs == 31000' ${personalConfig} >/dev/null
    yq -e '.hindsight.reflectTimeoutMs == 121000' ${personalConfig} >/dev/null
    yq -e '.hindsight.recallTimeoutMs == 32000' ${personalConfig} >/dev/null
    yq -e '.hindsight.retainTimeoutMs == 61000' ${personalConfig} >/dev/null
    yq -e '.providers.fetch == "firecrawl"' ${personalConfig} >/dev/null
    yq -e '.providers.kimiApiFormat == "auto"' ${personalConfig} >/dev/null
    yq -e 'has("personality") == false' ${workConfig} >/dev/null
    yq -e '.task.disabledAgents | join(",") == "oracle"' ${workConfig} >/dev/null
    yq -e '.providers.local.baseUrl == "http://work.invalid"' ${workModels} >/dev/null
    yq -e '.providers.local.api == "openai-completions"' ${workModels} >/dev/null
    yq -e '.providers.local.compat.supportsEagerToolInputStreaming == false' ${workModels} >/dev/null
    yq -e '.providers.local.compat.allowAnthropicHeaderOverrides == true' ${workModels} >/dev/null

    jq -e '. == {
      "idleTimeoutMs": 12345,
      "servers": {
        "nixd": {
          "disabled": true
        }
      }
    }' ${defaultLsp} >/dev/null
    cmp ${defaultLsp} ${personalLsp}

    jq -e '. == {
      "adapters": {
        "custom-gdb": {
          "command": "gdb",
          "args": ["--interpreter=dap"],
          "languages": ["c", "cpp"],
          "fileTypes": ["c", "cpp"],
          "rootMarkers": ["CMakeLists.txt"],
          "launchDefaults": { "stopAtEntry": false },
          "attachDefaults": { "skipAttachRequest": true },
          "connectMode": "tcp",
          "acceptsDirectoryProgram": true
        },
        "gdb": {
          "connectMode": "tcp"
        }
      }
    }' ${defaultDap} >/dev/null
    cmp ${defaultDap} ${personalDap}

    yq -o=json '.' ${defaultWatchdog} \
      | jq -e '. == {
          "instructions": "Shared reviewer baseline",
          "advisors": [
            {
              "name": "Nix reviewer",
              "model": "openai-codex/gpt-5.6-sol:xhigh",
              "tools": [],
              "instructions": "Review Nix module behavior.",
              "enabled": false,
              "scope": "main",
              "includeReasoning": false
            }
          ]
        }' >/dev/null
    cmp ${defaultWatchdog} ${personalWatchdog}

    cmp ${expectedWorkCommand} ${workCommand}

    jq -e --arg schema '${mcpSchemaUrl}' '."$schema" == $schema and .mcpServers.local == { "type": "stdio", "command": "local-mcp", "env": { "TOKEN": "local" }, "requestIdFormat": "string", "instructions": false }' ${workMcp} >/dev/null
    jq -e '."$schema" == "https://example.invalid/mcp-schema.json" and .mcpServers == {}' ${work2Mcp} >/dev/null

    mkdir -p "$out"
    cp ${defaultConfig} "$out/config.yml"
    cp ${sharedDefaultConfig} "$out/shared-config.yml"
    cp ${defaultModels} "$out/models.yml"
    cp ${defaultLsp} "$out/lsp.json"
    cp ${defaultDap} "$out/dap.json"
    cp ${defaultWatchdog} "$out/WATCHDOG.yml"
  ''
