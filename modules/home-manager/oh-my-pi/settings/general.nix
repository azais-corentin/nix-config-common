# General settings: top-level scalars/arrays/records plus the auth, power,
# marketplace, gc, workspace and auxiliary-model groups. (SETTINGS_SCHEMA general
# section + scattered top-level keys.)
{ lib, helpers }:
let
  inherit (helpers)
    mkOpt
    mkSection
    subType
    num
    strOrList
    ;
  t = lib.types;

  # Element of a path-scoped array setting: a plain value, or an object whose
  # values apply only when the working directory is under one of its path
  # prefixes. Each field accepts a string or a list of strings.
  pathScopedEntry =
    valuesKey:
    t.either t.str (
      subType (
        helpers.pathScopeOptions
        // {
          values = mkOpt strOrList "Values applied under the matching prefixes.";
          items = mkOpt strOrList "Alias of values.";
          ${valuesKey} = mkOpt strOrList "Alias of values.";
        }
      )
    );
in
{
  autoResume = mkOpt t.bool "Automatically resume the most recent session in the current directory.";
  shellPath = mkOpt t.str "Override the shell binary used for bash tool execution.";
  shellCommandPrefix = mkOpt t.str "Pi shell command prefix forwarded to legacy pi extensions; omp's native shell does not apply it.";

  extensions = mkOpt (t.listOf t.str) "Explicit extension module file or directory paths to load.";
  enabledModels = mkOpt (t.listOf (pathScopedEntry "models")) "Explicit allow-list of model ids to expose; entries may be scoped to working-directory prefixes.";
  disabledProviders = mkOpt (t.listOf (pathScopedEntry "providers")) "Provider ids to hide; entries may be scoped to working-directory prefixes.";
  disabledExtensions = mkOpt (t.listOf t.str) "Extension ids to disable.";
  modelProviderOrder = mkOpt (t.listOf t.str) "Preferred ordering of model providers.";
  cycleOrder = mkOpt (t.listOf t.str) "Model-role cycle order (default: smol, default, slow).";

  modelRoleStorage = mkOpt (t.enum [
    "global"
    "project"
  ]) "Where model-role assignments are persisted (upstream default: global).";

  modelRoles =
    mkSection
      ''
        Role → model-selector map. A value is a model selector — `provider/id` or a
        canonical id — with an optional `:level` thinking suffix
        (`:minimal`/`:low`/`:medium`/`:high`/`:xhigh`/`:max`). A role may alias
        another via `@<role>` (`pi/<role>` still accepted as legacy), and a
        comma-separated list forms a fallback chain. Chat roles (`default`, `smol`,
        `slow`, `vision`, `plan`, `commit`, `tiny`, `memory`, `task`, `advisor`,
        `widget`) resolve against chat models; kind roles (`image`, `web`, `speech`,
        `dictation`, `judge`) resolve against models of the matching kind. Ordered
        fallbacks live in `retry.fallbackChains.<role>`. Custom roles are accepted
        via the freeform escape hatch.
      ''
      {
        default = mkOpt t.str "Primary model for the main agent (DEFAULT role).";
        smol = mkOpt t.str "Fast/cheap model (Fast role); also the fallback chain for the tiny and advisor roles.";
        slow = mkOpt t.str "Strong reasoning model (Thinking role).";
        vision = mkOpt t.str "Vision-capable model used for automatic image description and read's ?q= image questions.";
        plan = mkOpt t.str "Architect model used in plan mode.";
        commit = mkOpt t.str "Model for commit-message and session-title generation.";
        tiny = mkOpt t.str "Lightweight background-task model; accepts tiny on-device models as well as chat models.";
        memory = mkOpt t.str "Memory extraction/consolidation model; accepts tiny on-device models as well as chat models.";
        task = mkOpt t.str "Model for spawned task/subtask subagents.";
        advisor = mkOpt t.str "Passive per-turn reviewer model (only active when advisor.enabled is set).";
        widget = mkOpt t.str "Model that writes the live-widget spec for background jobs (falls back to the smol role).";
        image = mkOpt t.str "Image-generation model backing the generate_image tool.";
        web = mkOpt t.str "Web-search model or web/<provider> backend used by the web_search tool.";
        speech = mkOpt t.str "Text-to-speech model used by the tts tool and spoken output.";
        dictation = mkOpt t.str "Speech-to-text model used for microphone dictation.";
        judge = mkOpt t.str "Judge model used by eval's judge()/judge_batch(), the jevify keyword and the find tool.";
      };

  modelTags = mkOpt (t.attrsOf (subType {
    name = lib.mkOption {
      type = t.str;
      description = "Display name for the tag.";
    };
    color = mkOpt t.str "Optional tag color.";
  })) "Custom model tags keyed by model id.";

  auth =
    mkSection
      "Credential routing: remote auth broker, credential encryption, paused providers and per-account selection policies."
      {
        broker = mkSection "Remote auth-broker connection." {
          url = mkOpt t.str "Auth-broker URL (env OMP_AUTH_BROKER_URL takes precedence).";
          token = mkOpt t.str "Auth-broker bearer token (env OMP_AUTH_BROKER_TOKEN takes precedence).";
        };
        encrypt = mkOpt t.bool "Force sealing new credentials in agent.db under a master key kept in the OS credential vault on (true) or off (false). Unset keeps each store's mode, and a fresh store encrypts when the vault answers without prompting (never on headless hosts). Read from the global config.yml only; OMP_AUTH_ENCRYPT takes precedence.";
        unpausedProviders = mkOpt (t.listOf t.str) "Provider ids upstream paused that you turn back on: login, token refresh and stored credentials work again, accepting the account risk each pause names. Project settings cannot set this.";
        accountPolicies = mkOpt (t.listOf (subType {
          provider = lib.mkOption {
            type = t.strMatching "[^[:space:]](.*[^[:space:]])?";
            description = "Provider id the policy applies to (non-empty, no surrounding whitespace).";
          };
          account = lib.mkOption {
            type = subType {
              email = mkOpt t.nonEmptyStr "Account email.";
              accountId = mkOpt t.nonEmptyStr "Provider account id.";
              projectId = mkOpt t.nonEmptyStr "Provider project id.";
              orgId = mkOpt t.nonEmptyStr "Organization/workspace qualifier; not a base identity by itself.";
            };
            description = "Selector identifying the stored account; needs at least one of email, accountId or projectId.";
          };
          priority = mkOpt num "Higher values win after hard, plan, reserve, hot-window and measured-usage safety checks.";
          reservePct = mkOpt (t.numbers.between 0 100) "Protected remaining quota percentage for this account (0-100).";
        })) "Per-account priority and quota-reserve policies for multi-account providers.";
      };

  power = mkSection "macOS sleep prevention (caffeinate); no-op on other platforms." {
    sleepPrevention =
      mkOpt
        (t.enum [
          "off"
          "idle"
          "display"
          "system"
        ])
        "Prevent macOS sleep during active sessions; levels are cumulative (off < idle < display < system).";
  };

  marketplace = mkSection "Plugin marketplace behaviour." {
    autoUpdate = mkOpt (t.enum [
      "off"
      "notify"
      "auto"
    ]) "Check for plugin updates on startup (off/notify/auto).";
  };

  gc = mkSection "Session-store garbage collection (omp gc defaults)." {
    blobs = mkOpt t.bool "Sweep unreferenced blobs during gc.";
    archive = mkOpt t.bool "Archive cold sessions during gc.";
    wal = mkOpt t.bool "Checkpoint history/model database WAL files during gc.";
    coldArchiveAfterDays = mkOpt num "Minimum session age in days before archiving.";
    retainNewestGlobal = mkOpt num "Always keep this many newest sessions active.";
    retainNewestPerCwd = mkOpt num "Always keep this many newest sessions per cwd active.";
    stale = mkOpt t.bool "Also prune stale state during gc: orphaned session markers and breadcrumbs, plus debug report bundles and collab guest replicas past both stale retention limits (deletes user-visible files; upstream default off).";
    staleRetainNewest = mkOpt num "Stale pruning always keeps this many newest debug reports and collab replicas.";
    staleRetainDays = mkOpt num "Stale pruning only removes debug reports and collab replicas older than this many days.";
    compress = mkOpt t.bool "Also rewrite cold session files in place through the filesystem's transparent compression (APFS, NTFS) during gc (upstream default off).";
    compressAfterDays = mkOpt num "Minimum session age in days before gc compresses it (upstream default: 7).";
    autoCompress = mkOpt t.bool "Have interactive launches start a detached, low-priority `omp gc --compress --apply` at most once a day; skipped on volumes where compression does not shrink a probe file.";
    strip = mkOpt t.bool "Also rewrite idle transcripts during gc without the provider replay data a resumed turn would replay natively (signatures, encrypted reasoning, cached responses); upstream default off.";
    stripAfterDays = mkOpt num "Minimum session idle age in days before gc strips its replay data (upstream default: 30).";
  };

  workspace = mkSection "Multi-root workspace." {
    additionalDirectories = mkOpt (t.listOf t.str) "Extra workspace directories added to every session as additional roots.";
  };

  models = mkSection "Auxiliary-model provider restrictions (hidden upstream settings)." {
    noJudge = mkOpt t.bool "Restrict judge-role calls to the active session's provider.";
    noSpotlight = mkOpt t.bool "Restrict Spotlight calls to the active session's provider.";
    offline = mkOpt t.bool "Apply both auxiliary-model provider restrictions (noJudge and noSpotlight).";
  };
}
