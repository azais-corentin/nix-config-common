# Tasks settings: plan/goal modes, task delegation + isolation, ovnfs checkouts,
# todo auto-clear, skill/command discovery toggles.
#
# Note: settings.skills here are the config.yml skill-discovery toggles, distinct
# from the oh-my-pi.skills option that installs skill files.
{ lib, helpers }:
let
  inherit (helpers) mkOpt mkSection num;
  t = lib.types;
in
{
  plan = mkSection "Plan mode." {
    enabled = mkOpt t.bool "Enable plan mode for read-only exploration before execution.";
    defaultOnStartup = mkOpt t.bool "Enter plan mode by default on startup.";
    autosave = mkOpt t.bool "Automatically save approved plans to disk when plan mode completes.";
    autosaveDir = mkOpt t.str "Directory for autosaved plans (supports ~, absolute and cwd-relative paths); unset uses <project>/.omp/plans/.";
  };

  goal = mkSection "Goal mode." {
    enabled = mkOpt t.bool "Enable per-session goal mode and the hidden goal tool.";
    statusInFooter = mkOpt t.bool "Show token budget alongside the goal indicator in the status line.";
    continuationModes = mkOpt (t.listOf t.str) "Run modes where active goals may auto-continue between turns.";
  };

  task = mkSection "Subagent delegation and isolation." {
    isolation = mkSection "Subagent filesystem isolation." {
      enabled = mkOpt t.bool "Run subagents in an isolated copy of the checkout and integrate their changes afterwards.";
      merge = mkOpt (t.enum [
        "patch"
        "branch"
      ]) "How isolated task changes are integrated.";
      commits = mkOpt (t.enum [
        "generic"
        "ai"
      ]) "Commit message style for nested repo changes.";
      apply = mkOpt t.bool "Automatically apply successful isolated task changes to the parent checkout (disable to retain patch/branch artifacts).";
    };
    eager = mkOpt (t.enum [
      "default"
      "preferred"
      "always"
    ]) "How eagerly to delegate work to subagents.";
    batch = mkOpt t.bool "Allow the task tool to spawn multiple subagents in one batched call.";
    maxConcurrency = mkOpt num "Concurrent limit for subagents (0 = unlimited).";
    enableLsp = mkOpt t.bool "Allow subagents spawned via the task tool to use the lsp tool.";
    maxRecursionDepth = mkOpt num "Subagent generations allowed, counting from this session: 0 disables subagents, 1 (upstream default) lets this session spawn but not its subagents (-1 = unlimited).";
    maxRuntimeMs = mkOpt num "Hard wall-clock limit per subagent in ms (0 disables).";
    agentIdleTtlMs = mkOpt num "How long an idle subagent stays live before parking to disk, in ms (0 = until exit).";
    softRequestBudget = mkOpt num "Soft per-subagent request budget; crossing it injects a wrap-up notice, 1.5x aborts gracefully (0 disables).";
    agentSoftRequestBudget = mkOpt (t.attrsOf t.ints.unsigned) "Per-agent soft request budget keyed by agent id, overriding task.softRequestBudget (0 disables the guard for that agent).";
    softRequestBudgetNotice = mkOpt t.bool "Inject one steering notice when a subagent crosses its soft request budget (off by default).";
    disabledAgents = mkOpt (t.listOf t.str) "Agent ids that cannot be spawned.";
    agentModelOverrides = mkOpt (t.attrsOf (t.either t.str (t.listOf t.str))) "Per-agent model overrides keyed by agent id: a model pattern or an ordered fallback list.";
    showResolvedModelBadge = mkOpt t.bool "Display the actual model id used by each subagent in the task widget.";
    prewalk = mkOpt t.bool "Arm prewalk for the bundled generic task subagent (per-agent overrides via task.agentPrewalk and agent prewalk frontmatter apply regardless).";
    agentPrewalk = mkOpt (t.attrsOf t.str) "Per-agent prewalk overrides keyed by agent id (toggled with P in /agents).";
    agentPrewalkAuto = mkOpt (t.attrsOf t.str) "Per-agent auto-prewalk overrides keyed by agent id, with the task.agentPrewalk grammar (\"on\", \"off\" or a model pattern; hidden upstream setting).";
    agentAdvisor = mkOpt (t.attrsOf t.str) "Per-agent advisor overrides keyed by agent id; each value is \"on\", \"off\", or a model pattern. Successor to the removed advisor.subagents, which was a single global boolean.";
    enableEffort = mkOpt t.bool "Expose the optional effort parameter on task spawns, letting callers override each subagent's thinking level.";
    maxEffort =
      mkOpt
        (t.enum [
          "minimal"
          "low"
          "medium"
          "high"
          "xhigh"
          "max"
        ])
        "Ceiling for the task tool's per-spawn effort hint (upstream default: max, preserving the model's full range).";
    agentServiceTierOverrides = mkOpt (t.attrsOf t.str) "Per-agent service-tier overrides keyed by agent id (hidden upstream setting, no settings-panel UI).";
    agentCompactionThresholdOverrides = mkOpt (t.attrsOf (t.either t.ints.positive (t.strMatching "[0-9]+(\\.[0-9]+)?%"))) "Per-agent compaction threshold keyed by exact agent name: a positive token count (90000) or a percentage in (0, 100] (\"80%\").";
    speculativeLaunch = mkOpt t.bool "Start each batch subagent as soon as its tasks[] item finishes streaming instead of waiting for the whole task call (requires auto-allowed task approval and no extension tool lifecycle handlers).";
    completionProbe = mkOpt t.bool "Periodically ask working subagents of interactive main sessions for a completion estimate (after 2, 5, 10 and 30 more minutes, then hourly), shown in wait and task views.";
    agentAccountPools = mkOpt (t.attrsOf (t.attrsOf (t.listOf (t.strMatching "[^[:space:]](.*[^[:space:]])?")))) "Exact-name task/eval agent -> provider id -> OAuth identity keys (e.g. \"email:you@example.com|org:<org-id>\"; `omp usage accounts` lists them). The agent authenticates for each listed provider only with those accounts, never another account or an API key; an empty list allows no account.";
    steps = mkOpt t.bool "Spawns take ordered steps instead of one task: the subagent gets each next step once it finishes the previous, and the last step's result is the task's result. Successor to the removed task.file.";
    autoParallel =
      mkOpt
        (t.enum [
          "off"
          "suggest"
          "on"
        ])
        "Ask the native judge (judge role) which parts of each new top-level prompt can run concurrently (upstream default: off). Needs a native judge and the task tool.";
    workerThreads = mkOpt num "Maximum worker threads for subagents (upstream default: 4); up to 8 concurrent subagents run on the main thread, then one worker joins each time the count doubles.";
    crossInstance = mkOpt t.bool "Let other omp instances on this machine read agent outputs and send messages that can wake agents (upstream default: on).";
    structured = mkOpt t.bool "Expose outputSchema/schemaMode on the task tool and return subagent results through the yield tool, validated against caller or agent output schemas. Off: subagents return their final message as plain text, except agents whose definition sets structured: true; eval agent()/workpool spawns always keep structured results.";
    perCallModel =
      mkOpt
        (t.enum [
          "off"
          "eval"
          "on"
        ])
        "Whether a subagent call may pick its model with one exact provider/model-id[@upstream][:level] selector (eval = only eval agent()/workpool spawns). Only models the configuration already routes to are accepted; project settings can turn it off but not on.";
    perCallModelAllow = mkOpt (t.listOf t.str) "Exact provider/model-id selectors (with @upstream only for a pinned OpenRouter/Vercel route) a per-call model must also match; empty allows every model the configuration grants. A project list can only narrow this one.";
  };

  isolation = mkSection "Subagent/worktree isolation backend." {
    backend =
      mkOpt
        (t.enum [
          "auto"
          "apfs"
          "btrfs"
          "zfs"
          "reflink"
          "overlayfs"
          "projfs"
          "block-clone"
          "rcopy"
        ])
        "Backend used for subagent isolation and worktree cloning (auto lets the PAL pick the best available).";
  };

  ovnfs = mkSection "ovnfs copy-on-write checkouts." {
    path = mkOpt t.str "ovnfs executable; unset looks for ovnfs on PATH. When found, ovnfs checkouts serve every separate copy of a folder.";
  };

  title = mkSection "Session title behaviour." {
    refreshOnReplan = mkOpt t.bool "Refresh generated session titles after a todo-init replan unless the title was user-set.";
    generator =
      mkOpt
        (t.enum [
          "fork"
          "tiny"
        ])
        "What names an untitled session: fork = side turn on the session's model (reuses its prompt cache, adds the icon card), tiny = the title model role only (plain titles).";
    refreshAfterPrompts = mkOpt t.ints.unsigned "Every this many operator prompts, ask the judge model whether a generated session title still fits the conversation and regenerate it if not (0, upstream default, disables).";
    icons =
      mkOpt
        (t.enum [
          "nf+emoji"
          "emoji"
          "boring"
        ])
        "Icon and short code heading new generated or /rename session titles: nf+emoji = Nerd Font glyph when the nerd symbol preset renders it, else emoji; emoji = always emoji; boring = plain title.";
  };

  worktree = mkSection "Agent-managed worktrees." {
    base = mkOpt t.str "Base directory for agent-managed worktrees (task isolation, PR checkouts, omp worktree). Unset uses ~/.omp/wt; must be absolute or ~-relative; OMP_WORKTREE_DIR overrides.";
    clone = mkOpt t.bool "New worktrees from github pr_checkout and bash git worktree add start as a copy-on-write clone of the current checkout so ignored build artifacts carry over; falls back to a plain checkout when the filesystem cannot clone.";
    cleanSource = mkOpt t.bool "When creating a worktree with /wt, reset tracked changes and remove untracked files from the original checkout after carrying them over.";
    onStart = mkOpt (t.enum [
      "off"
      "ask"
      "create"
    ]) "Whether fresh interactive sessions start in a new linked worktree.";
    onExit =
      mkOpt
        (t.enum [
          "keep"
          "ask"
          "remove"
          "force"
        ])
        "What to do on exit with worktrees created since omp started (on start or with /wt): remove deletes clean ones and asks otherwise; force removes every one without asking, losing uncommitted work and gitignored files.";
  };

  tasks = mkSection "Todo list lifecycle." {
    todoClearDelay = mkOpt num "Seconds before removing completed/abandoned tasks from the list (-1 = never).";
  };

  skills = mkSection "Skill discovery toggles (config.yml)." {
    enabled = mkOpt t.bool "Enable the skills subsystem.";
    enableSkillCommands = mkOpt t.bool "Register skills as /skill:name commands.";
    enableClaudeProject = mkOpt t.bool "Load Claude project skills.";
    enablePiUser = mkOpt t.bool "Load pi user skills.";
    enablePiProject = mkOpt t.bool "Load pi project skills.";
    enableAgentsUser = mkOpt t.bool "Load skills from ~/.agents/.";
    enableAgentsProject = mkOpt t.bool "Load skills from .agents/.";
    customDirectories = mkOpt (t.listOf t.str) "Additional skill directories to scan.";
    ignoredSkills = mkOpt (t.listOf t.str) "Skill names to ignore.";
    includeSkills = mkOpt (t.listOf t.str) "Skill names to force-include.";
    manualSkills = mkOpt (t.listOf t.str) "Glob patterns of skill names made manual-only: hidden from the model like disableModelInvocation, still usable explicitly (hidden upstream setting).";
    registryUrl = mkOpt t.str "Skillshare registry used by omp skill to install, search and publish skills (https://host[:port]).";
  };

  commands = mkSection "External command discovery toggles." {
    enableClaudeProject = mkOpt t.bool "Load commands from .claude/commands/.";
    enableOpencodeProject = mkOpt t.bool "Load commands from .opencode/commands/.";
  };
}
