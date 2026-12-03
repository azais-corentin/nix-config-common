# Tools settings: tool output/approval, tool commands, the tool interceptor,
# every optional tool toggle, disassembler backends, async jobs, MCP runtime
# behaviour, extension handlers, Spotlight, plus the todo, security and
# dev/autoqa groups. All option names here map 1:1 onto flat schema keys (v17
# flattened the former todo.reminders.max and dev.autoqa.consent collisions into
# todo.remindersMax / dev.autoqaConsent).
{ lib, helpers }:
let
  inherit (helpers)
    mkOpt
    mkSection
    subType
    num
    strOrList
    pathScopedRule
    ;
  t = lib.types;

  # ToolInterceptorRule: a non-blank message plus a pattern and/or a question.
  interceptorRule = t.addCheck (subType {
    tools = mkOpt strOrList "Tool name(s) or * glob pattern(s) the rule applies to (e.g. eval, mcp__*).";
    suggestedTool = mkOpt t.str "Replacement tool that must be active in the session for the rule to fire.";
    whenPolicy = mkOpt (t.enum [
      "prompt"
      "allow"
    ]) "Fire only when the call's resolved approval policy is this.";
    pattern = mkOpt t.nonEmptyStr "JavaScript regex: a standalone match without question, a prefilter with it.";
    flags = mkOpt t.str "Regex flags for pattern (e.g. i, m).";
    question = mkOpt t.str "Natural-language yes/no question evaluated by the session's judge model role.";
    threshold = mkOpt (t.numbers.between 0 1) "Minimum yes-probability for question to block (upstream default: 0.7).";
    message = lib.mkOption {
      type = t.strMatching ".*[^[:space:]].*";
      description = "Guidance returned to the agent when the call is intercepted (non-blank).";
    };
  }) (v: v.pattern or null != null || v.question or null != null);
in
{
  tools = mkSection "Tool output, approval, discovery and execution limits." {
    artifactSpillThreshold = mkOpt num "Tool output above this size (KB) is saved as an artifact.";
    artifactTailBytes = mkOpt num "Tail content (KB) kept inline when output spills to an artifact.";
    artifactHeadBytes = mkOpt num "Head content (KB) kept inline alongside the tail (0 = tail-only).";
    outputMaxColumns = mkOpt num "Per-line byte cap for streaming tool outputs and read (0 disables).";
    artifactTailLines = mkOpt num "Maximum lines of tail content kept inline when output spills.";
    artifactMaxBytes = mkOpt num "Maximum size in MB of the artifact file saved for streaming tool output (bash, python, js eval); larger output keeps its first 3 MB and the latest remainder (0 = unlimited).";
    approval = mkOpt (t.attrsOf (
      t.enum [
        "allow"
        "prompt"
        "deny"
      ]
    )) "Per-tool approval policies (allow/prompt/deny).";
    approvalMode =
      mkOpt
        (t.enum [
          "always-ask"
          "always-ask-cached"
          "write"
          "yolo"
        ])
        "Default approval behaviour for tool calls: always-ask auto-approves read-only tools; always-ask-cached also asks before file reads and can remember a file or folder; write auto-approves read and workspace-write tools; yolo (upstream default) auto-approves every tier.";
    restrictedFolders = mkOpt (t.listOf t.str) "Folders (supports ~) where every read, write, edit, search or command needs an explicit approval, whatever the approval mode or a remembered grant; commands match by the directory they run in.";
    intentTracing = mkOpt t.bool "Ask the agent to describe the intent of each tool call before executing it.";
    maxTimeout = mkOpt num "Maximum timeout in seconds the agent can set for any tool (0 = no limit).";
    commands = mkOpt t.bool "Mount rarely-used (discoverable) tools as bash commands with schema-derived --help instead of shipping their schemas on every request (upstream default: on). Needs the bash tool; sessions without it keep every enabled tool top-level. Successor to the removed tools.xdev.";
    commandNotices = mkOpt t.bool "Show a notice when MCP or extension tools are mounted or unmounted as commands; the model still learns of the change with its next prompt.";
    abortOnFabricatedResult = mkOpt t.bool "Abort the turn when a fabricated tool result is detected.";
    format = mkOpt (t.enum [
      "auto"
      "native"
      "glm"
      "hermes"
      "kimi"
      "xml"
      "anthropic"
      "deepseek"
      "harmony"
      "qwen3"
      "gemini"
      "gemma"
      "minimax"
    ]) "Tool-calling dialect exposed to the model.";
    commandDocs =
      mkOpt
        (t.enum [
          "inline"
          "builtins"
          "catalog"
        ])
        "Which mounted commands get their --help text inlined in the system prompt: inline = all, builtins = core tools only (MCP and extension help on demand), catalog = list commands only (upstream default).";
    commandInline = mkOpt (t.listOf t.str) "When commandDocs = builtins, glob patterns of dynamic commands to inline anyway (e.g. mcp__context_mode_*).";
  };

  toolInterceptor =
    mkSection "Tool interceptor: block tool calls matching patterns or judge questions before approval."
      {
        enabled = mkOpt t.bool "Block tool calls that match interceptor patterns or judge questions before prompting for approval (upstream default: off).";
        rules = mkOpt (t.listOf (pathScopedRule "rules" interceptorRule)) "Interceptor rules (each needs a pattern and/or a question); entries may be scoped to working-directory prefixes. Any unscoped entry makes the list replace the built-in rules; a list of only path-scoped entries adds to them. Project layers prepend their rules to global ones.";
      };

  todo = mkSection "Todo tool." {
    enabled = mkOpt t.bool "Enable the todo_write tool for task tracking.";
    reminders = mkOpt t.bool "Remind the agent to complete todos before stopping.";
    remindersMax = mkOpt num "Maximum reminders to complete todos before giving up.";
    eager = mkOpt (t.enum [
      "default"
      "preferred"
      "always"
    ]) "How eagerly to auto-create a comprehensive todo list.";
    backend = mkOpt t.str "Extension the todo list is mirrored to (runtime-registered; upstream default: native, which keeps it in the session only).";
    midRunNudges =
      mkOpt
        (t.enum [
          "off"
          "capped"
          "backoff"
        ])
        "How often a long turn is reminded to update its todo list while it keeps changing things: capped nudges after 12 edits or commands, at most twice until the list changes; backoff keeps nudging at a doubling gap.";
  };

  glob = mkSection "Glob tool." {
    enabled = mkOpt t.bool "Enable the glob tool for glob-based file lookup.";
  };

  grep = mkSection "Grep tool." {
    enabled = mkOpt t.bool "Enable the grep tool for regex content search.";
    contextBefore = mkOpt num "Lines of context before each grep match (upstream default: 0).";
    contextAfter = mkOpt num "Lines of context after each grep match (upstream default: 0).";
  };

  find = mkSection "Find tool (semantic grep)." {
    enabled =
      mkOpt
        (t.enum [
          "auto"
          "on"
          "off"
        ])
        "Enable the find tool: natural-language search for files and line ranges, judged by the judge model role. auto (upstream default) enables it when the first usable judge is native.";
    timeoutMs = mkOpt num "Wall-clock budget for one find call in ms (1000-600000, upstream default: 20000); on expiry find returns the hits verified so far.";
    verifyModel = mkOpt t.str "Model selector tried first for find's passage verification, before the judge role; filename and sketch ranking stay on the judge role.";
    hitThreshold = mkOpt (t.numbers.between 0 1) "Verified-passage probability at or above which find reports a hit (hidden upstream setting); unset keeps the built-in 0.2, tuned for TypeSafe Jev.";
  };

  astGrep = mkSection "AST grep tool." {
    enabled = mkOpt t.bool "Enable the ast_grep tool for structural AST search.";
  };

  astEdit = mkSection "AST edit tool." {
    enabled = mkOpt t.bool "Enable the ast_edit tool for structural AST rewrites.";
  };

  debug = mkSection "Debug tool." {
    enabled = mkOpt t.bool "Enable the debug tool for DAP-based debugging.";
  };

  launch = mkSection "Launch tool." {
    enabled = mkOpt t.bool "Enable the launch tool for supervising shared long-running project processes.";
    persist = mkOpt t.bool "Keep non-persistent launch services running after the last omp process in the project exits (hidden upstream setting; print, RPC and ACP hosts force it on).";
  };

  generate_image = mkSection "Image generation tool." {
    enabled = mkOpt t.bool "Enable the generate_image tool for text-to-image generation and editing (mounted as a tool command when tools.commands is on; upstream default: disabled).";
  };

  speechgen = mkSection "Speech generation tool." {
    enabled = mkOpt t.bool "Enable the tts tool for on-device (Phonon) or xAI Grok Voice speech-file synthesis.";
  };

  checkpoint = mkSection "Checkpoint/rewind tools." {
    enabled = mkOpt t.bool "Enable the checkpoint and rewind tools for context checkpointing.";
  };

  disassembler = mkSection "Binary analysis backends for read selectors and eval's dsm namespace." {
    backend =
      mkOpt
        (t.enum [
          "auto"
          "ghidra"
          "ida"
          "binja"
          "none"
        ])
        "Analysis backend: auto uses IDA Pro when installed, else Ghidra (downloaded on first analysis); Binary Ninja only when selected; none keeps executable metadata only. Successor to the removed ida.enabled.";
    maxOpen = mkOpt num "Most databases open at once per project; opening another evicts an unreferenced idle one (upstream default: 4).";
    idleCloseSec = mkOpt num "Save and close unreferenced databases idle longer than this many seconds (0 = never; upstream default: 900); the exec namespace resets on reopen.";
  };

  ida = mkSection "IDA Pro (idalib) install." {
    installDir = mkOpt t.str "Directory containing libidalib, exported as IDADIR; empty auto-detects ($IDADIR, ida-config.json, standard install paths).";
    python = mkOpt t.str "Python interpreter that can import ida_domain and idapro; empty auto-detects.";
  };

  ghidra = mkSection "Ghidra install." {
    installDir = mkOpt t.str "Ghidra 12+ install directory (contains Ghidra/application.properties); empty uses $GHIDRA_INSTALL_DIR, Homebrew, else a managed download under ~/.omp/ghidra.";
    python = mkOpt t.str "Python interpreter that can import pyghidra; empty uses a managed venv built from the install's bundled wheels.";
  };

  binja = mkSection "Binary Ninja install." {
    installDir = mkOpt t.str "Directory containing the Binary Ninja core library (or the macOS .app bundle); empty uses $BN_INSTALL_DIR, the lastrun file, then the default install locations.";
    python = mkOpt t.str "Python 3 interpreter that can load the Binary Ninja API from the install's python directory; empty auto-detects.";
  };

  ratchet = mkSection "Ratchet eval/hillclimb prelude." {
    enabled = mkOpt t.bool "Enable the ratchet eval/hillclimb prelude (/ratchet turns it on for the current session).";
  };

  fetch = mkSection "URL fetching." {
    enabled = mkOpt t.bool "Allow the read tool to fetch and process URLs.";
  };

  vault = mkSection "Obsidian vault access." {
    enabled = mkOpt t.bool "Enable the vault:// internal URL for reading/editing Obsidian vault content.";
  };

  github = mkSection "GitHub tool." {
    enabled = mkOpt t.bool "Enable the github tool (op-based repository/issue/PR dispatch).";
    cache = mkSection "GitHub view cache." {
      enabled = mkOpt t.bool "Cache rendered issue/PR view output so repeated reads are free.";
      softTtlSec = mkOpt num "Within this window, cached rows are returned directly.";
      hardTtlSec = mkOpt num "Past soft TTL but within hard TTL, refresh in background; past hard TTL, drop.";
    };
  };

  gitlab = mkSection "GitLab tool." {
    enabled = mkOpt t.bool "Enable the gitlab tool (op-based project, file, issue, merge request, discussion, search, checkout, push and CI pipeline dispatch; upstream default: off).";
  };

  web_search = mkSection "Web search tool." {
    enabled = mkOpt t.bool "Enable the web_search tool for web searching.";
  };

  browser = mkSection "Browser tool." {
    enabled = mkOpt t.bool "Enable the browser tool.";
    headless = mkOpt t.bool "Launch the browser in headless mode.";
    screenshotDir = mkOpt t.str "Directory to save screenshots (supports ~).";
    cmux = mkOpt t.bool "Use cmux for browser sessions.";
    cdpUrl = mkOpt t.str "Default HTTP CDP discovery endpoint (e.g. http://127.0.0.1:9222) to attach to instead of launching a browser; explicit app.cdp_url or app.path on the tool call take precedence.";
    relay = mkOpt t.bool "Drive your own Chrome tabs through the omp browser relay (install the extension once with `omp browser-relay install`). Takes precedence over browser.cdpUrl.";
    relayUrl = mkOpt t.str "omp browser relay endpoint (default http://127.0.0.1:9224).";
    freezeOnTurnEnd = mkOpt t.bool "Freeze OMP-owned headless browser tabs when a turn settles so animated pages stop burning CPU/GPU; tabs unfreeze on next use.";
    idleCloseSec = mkOpt num "Close OMP-owned headless browser tabs idle longer than this many seconds (0 = never); never applies to relay/CDP/spawned browsers.";
    tern = mkOpt t.bool "Inside a Tern pane, open browser tabs as picture-in-pictures over omp's pane instead of headless Chromium (falls back to Chromium when no Tern window can host them; PI_BROWSER_TERN overrides).";
    webkit = mkOpt t.bool "Open browser tabs in omp's own headless WebKit engine instead of managed Chromium when the engine is installed (upstream default: on).";
    webkitPath = mkOpt t.str "omp's WebKit engine: its host executable or an ABKit engine directory; unset runs ~/.o2/lib/abkit/ABHost. Supports ~; PI_BROWSER_WEBKIT_PATH overrides it.";
  };

  computer = mkSection "Computer-use tool (native desktop screenshots + input)." {
    enabled = mkOpt t.bool "Enable native host-desktop screenshots and input for OpenAI computer use.";
    display = mkOpt t.str "Capture the active window's display (\"active\"), all displays (\"all\"), or a native display id.";
    maxWidth = mkOpt num "Maximum composite screenshot width in pixels.";
    maxHeight = mkOpt num "Maximum composite screenshot height in pixels.";
    takeover =
      mkOpt
        (t.enum [
          "fallback"
          "foreground"
          "always"
          "refuse"
        ])
        "When window input takes over the real pointer and keyboard instead of running in the background: fallback (upstream default) only when the background route is unavailable or the agent asks; foreground for windows already in front; always for every input call; refuse never (such calls fail). Successor to the removed computer.backgroundFallback.";
  };

  act = mkSection "Judge-picked browser/computer actions." {
    enabled =
      mkOpt
        (t.enum [
          "auto"
          "on"
          "off"
        ])
        "Enable tab.act/tab.expect in browser use and win.act/win.expect in computer use, where the judge model role picks the element an intent names or checks the screen (auto, upstream default: when the first usable judge is native).";
  };

  archive = mkSection "Read-only archive eval prelude." {
    enabled = mkOpt t.bool "Expose prompt history, recent projects, past sessions and recaps through the read-only archive eval prelude.";
  };

  async = mkSection "Async background jobs." {
    enabled = mkOpt t.bool "Enable async bash commands and background task execution.";
    maxJobs = mkOpt num "Maximum concurrent background jobs.";
    printWake = mkOpt t.bool "In print mode (-p, --mode json), keep running while this run's background jobs are active and start another turn with each job's result (upstream default: on); off exits after the last prompt, cancels running jobs and does not auto-background slow bash/eval calls.";
    widgets = mkOpt t.bool "Draw a live widget per running background job (charts, bars, status grids) in the wait card, jobs pill and jobs sheet, and caption long shell commands; the widget model role (default: smol) writes one spec and at most one caption per job.";
  };

  wait = mkSection "wait tool." {
    idleTimeout = mkOpt t.str "How long wait blocks on the agent's own jobs and services with nothing new before returning a snapshot: ladder (upstream default: 5s, then 4m back-to-back), a duration such as 1m/5m/1h, or none.";
  };

  out = mkSection "Interim replies through out://." {
    enabled = mkOpt t.bool "Let the agent reply mid-task by writing to out://, shown like a response without ending its turn (unset: on in the interactive TUI, off in print, RPC and ACP).";
  };

  mcp = mkSection "MCP runtime behaviour (server definitions live in mcp.json, not here)." {
    enableProjectConfig = mkOpt t.bool "Load .mcp.json/mcp.json from the project root.";
    startupTimeoutMs = mkOpt num "Wait this many milliseconds for initial MCP tool discovery (0 waits until connections settle).";
    notifications = mkOpt t.bool "Inject MCP resource updates into the agent conversation.";
    notificationDebounceMs = mkOpt num "Debounce window for MCP resource update notifications.";
    renderMarkdownResults = mkOpt t.bool "Render non-JSON MCP text results as Markdown in the transcript.";
    shared = mkOpt t.bool "Run MCP servers through the daemon so every omp instance shares one process per server and a cached tool catalog (upstream default: on).";
    idleStopMinutes = mkOpt num "Stop a shared MCP server after this many minutes without use (upstream default: 5); it restarts on the next request.";
    builtinTransforms = mkOpt t.bool "Skip recognized MCP servers that omp's own tools replace, such as Codex's node_repl while eval runs JavaScript (upstream default: on); mcp.json enabledServers keeps one anyway.";
    evalNamespaces = mkOpt t.bool "Expose each MCP server as an eval global (github.create_issue(...)) instead of top-level tools or tool commands.";
  };

  extensionHandlers = mkSection "Extension event handlers." {
    toolCallTimeoutMs = mkOpt num "Positive finite active-work timeout in ms for extension tool_call handlers (invalid values fall back to 30000); time awaiting OMP-owned dialogs does not count.";
    modeControl = mkOpt t.bool "Let extensions enter and exit plan, vibe, goal and loop modes via ctx.sessionModes.set(); reading mode state stays available.";
  };

  extensionRenderers = mkSection "Extension renderers." {
    assistantText = mkOpt t.bool "Let extensions change how assistant replies are drawn, redraw a reply in place and receive clicks on their own links; the session, exports and model context keep the reply as written.";
    transcriptPresenters = mkOpt t.bool "Let extensions draw transcript blocks such as tool calls in full, as one compact row, or hidden; the session, exports and model context are unchanged.";
  };

  security = mkSection "Security scanning." {
    enabled = mkOpt t.bool "Enable OMP-native security scan planning, execution, and the read-only security:// resource namespace.";
  };

  dev = mkSection "Developer / auto-QA options." {
    autoqa = mkOpt t.bool "Enable automated tool issue reporting (report_tool_issue) for all agents.";
    autoqaConsent = mkOpt (t.enum [
      "unset"
      "granted"
      "denied"
    ]) "Consent for sharing automatic grievances.";
    autoqaPush = mkSection "Auto-QA grievance push target." {
      endpoint = mkOpt t.str "Full URL that receives the JSON payload.";
      token = mkOpt t.str "Bearer token for the push endpoint.";
    };
  };

  ssh = mkSection "ssh:// transport." {
    multiplexing = mkOpt t.bool "Share one OpenSSH ControlMaster connection per host for ssh:// reads, writes and probes (upstream default: on); off passes no ControlMaster options so ssh_config applies unmodified.";
  };

  spotlight = mkSection "Stencil Spotlight tool-output shaping (mostly hidden upstream settings)." {
    url = mkOpt t.str "Spotlight ranking endpoint.";
    model = mkOpt t.str "Spotlight ranking model.";
    thinking = mkOpt (t.enum [
      "low"
      "med"
      "high"
      "max"
    ]) "Spotlight ranking effort.";
    timeoutMs = mkOpt num "Budget of one Spotlight ranking inside a tool call; past it the call falls back to unranked rules.";
    experiment = mkSection "Spotlight experiment." {
      enabled = mkOpt t.bool "Shape tool output and rank find results with Stencil Spotlight, logging each shaped result to the session.";
      holdout = mkOpt (t.numbers.between 0 1) "Share of would-be cuts held out at random as the counterfactual.";
      scoreFree = mkOpt (t.numbers.between 0 1) "Share of non-held-out results shaped by the no-score fallback rules instead of Spotlight.";
      tools = mkOpt (t.listOf t.str) "Tools whose results the experiment shapes and journals (* = every tool).";
    };
  };
}
