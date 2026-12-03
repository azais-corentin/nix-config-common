# Appearance settings: theme, composer, status line, terminal/images, tui,
# display, plus the top-level appearance scalars.
#
# `images` also carries the model-tab `images.urls.*` blob-serving keys: top-level
# config.yml keys must stay disjoint across settings/*.nix, and `images` lives here.
{ lib, helpers }:
let
  inherit (helpers) mkOpt mkSection;
  t = lib.types;

  statusLineSegments = [
    "pi"
    "status"
    "model"
    "mode"
    "path"
    "git"
    "pr"
    "subagents"
    "token_in"
    "token_out"
    "token_total"
    "token_rate"
    "cost"
    "context_pct"
    "context_total"
    "time_spent"
    "time"
    "session"
    "hostname"
    "cache_read"
    "cache_write"
    "cache_hit"
    "cache"
    "session_name"
    "usage"
    "collab"
    "stream"
    "vim"
    "tree"
  ];
in
{
  symbolPreset = mkOpt (t.enum [
    "unicode"
    "nerd"
    "ascii"
  ]) "Icon/symbol style.";
  colorBlindMode = mkOpt t.bool "Use blue instead of green for diff additions.";
  showHardwareCursor = mkOpt t.bool "Show terminal cursor for IME support.";

  theme = mkSection "Theme selection." {
    dark = mkOpt t.str "Theme used when terminal has a dark background.";
    light = mkOpt t.str "Theme used when terminal has a light background.";
  };

  composer = mkSection "Input composer layout." {
    shape = mkOpt t.str "Visual layout of the input editor and status line. Upstream types this as a free string because extensions register shapes at runtime; the built-ins are band (default), box, claude, pi, borderless, rule, field and rail.";
    recallClearedDrafts = mkOpt t.bool "Keep drafts cleared with Ctrl+C in local Up/Down history until exit.";
    tokenRate = mkOpt t.bool "Show a live generation tok/s readout on the working row next to the session title.";
    predictions = mkOpt t.bool "After a completed turn, ask the active model to predict your next message and show it as ghost text in the empty composer (Tab or Right inserts it; upstream default: on). Every completed turn sends one more billed request over the whole conversation.";
    predictionAlternatives = mkOpt t.bool "Ask for up to four distinct predictions instead of one, most likely first; the ghost text shows the first one the draft matches, and Tab again after inserting picks another. The same single request returns a few more output tokens.";
    providerIcon = mkOpt t.bool "In the native composer bar, lead the model name with the provider's icon (models.yml providerIcons, else Tern's logo for it).";
  };

  statusLine = mkSection "Status line configuration." {
    preset = mkOpt (t.enum [
      "default"
      "minimal"
      "compact"
      "full"
      "nerd"
      "ascii"
      "custom"
    ]) "Pre-built status line configuration.";
    separator = mkOpt (t.enum [
      "powerline"
      "powerline-thin"
      "slash"
      "pipe"
      "block"
      "none"
      "ascii"
    ]) "Style of separators between segments.";
    sessionAccent = mkOpt t.bool "Use the session name color for the editor border and status line gap.";
    showHookStatus = mkOpt t.bool "Display hook status messages below status line.";
    leftSegments = mkOpt (t.listOf (t.enum statusLineSegments)) "Custom-preset left segments.";
    rightSegments = mkOpt (t.listOf (t.enum statusLineSegments)) "Custom-preset right segments.";
    segmentOptions = mkOpt (t.attrsOf helpers.yamlFormat.type) "Per-segment options keyed by segment id.";
    transparent = mkOpt t.bool "Use a transparent status line background.";
    compactThinkingLevel = mkOpt t.bool "Show the thinking level as a single icon on the model name instead of a separate suffix.";
    contextLine =
      mkOpt
        (t.enum [
          "off"
          "percentage"
          "annotated"
          "embedded"
        ])
        "How the line between the left and right segments reflects context usage (box composer shape only).";
  };

  terminal = mkSection "Terminal rendering." {
    showImages = mkOpt t.bool "Render images inline in terminal.";
    showProgress = mkOpt t.bool "Emit OSC 9;4 indeterminate terminal progress while the agent or context maintenance runs.";
    programStatus = mkOpt t.bool "Report whether the agent is working, waiting on you, done, or failed over OSC 7501, for terminal tab indicators and agent inboxes.";
  };

  images = mkSection "Image handling." {
    autoResize = mkOpt t.bool "Resize large images to 2000x2000 max for better model compatibility.";
    blockImages = mkOpt t.bool "Prevent images from being sent to LLM providers.";
    describeForTextModels = mkOpt t.bool "For non-vision models, save attached images under local:// and inject a vision-model description instead of dropping them.";
    questionTimeoutMs = mkOpt helpers.num "Per-request timeout in ms for the vision-model call behind read's ?q= image questions (0 disables).";
    questionRouting =
      mkOpt
        (t.enum [
          "auto"
          "active"
        ])
        "Which model answers read's ?q= image questions: auto tries the vision role, the default role and the active model, then any available vision model (possibly on another provider); active only uses the active model and fails if it cannot see images.";
    urls = mkSection "Serve outgoing images as URLs instead of inline base64." {
      enabled = mkOpt t.bool "Publish outgoing images through the backend chain and send URL-fetching providers short URLs instead of inline base64 (falls back to inline when every backend or a provider fetch fails).";
      backends = mkOpt (t.listOf t.str) "Ordered blob-destination ids tried when publishing images (default: provider-files, tailscale, cloudflared, litterbox). Not enumerated here because the valid set is filtered at runtime.";
      bindHost = mkOpt t.str "Host the blob server binds to; loopback for tunnels, 0.0.0.0 for direct serving.";
      command = mkOpt t.str "Argv template for the command backend; {file} is the image path, {mime}/{ext} optional. The last URL printed on stdout is used.";
      publicBaseUrl = mkOpt t.str "Externally reachable base URL fronting the blob server (required for ssh, optional for direct).";
      sshTarget = mkOpt t.str "user@host destination for the ssh reverse forward.";
      sshRemotePort = mkOpt helpers.num "Remote listen port of the ssh reverse forward that your web server proxies to.";
      ttlHours = mkOpt helpers.num "Serving window in hours for locally hosted image URLs, measured from the last send (0 keeps links alive while the broker runs).";
      options = mkOpt (t.attrsOf helpers.yamlFormat.type) "Per-backend options keyed by blob-destination id.";
      credentials = mkOpt (t.attrsOf (t.attrsOf t.str)) "Per-backend credentials keyed by blob-destination id. Upstream flags these as credentials: values set here land in world-readable Nix store output, so keep real secrets in the consumer's sops layer and out of this option.";
    };
  };

  tui = mkSection "Terminal UI rendering, screen mode, motion and Vim editing." {
    screen =
      mkOpt
        (t.enum [
          "inline"
          "fullscreen"
        ])
        "Where the session draws in a plain terminal (Tern draws its own): inline keeps the transcript in terminal scrollback; fullscreen uses the alternate screen with the composer pinned to the bottom and the transcript scrolled in omp.";
    fullscreenMouse = mkOpt t.bool "Fullscreen: use the mouse for transcript selection, scrollbar and wheel; off leaves selection to the terminal.";
    copyOnSelect = mkOpt t.bool "Fullscreen: copy a text selection on release.";
    scrollbar = mkOpt t.bool "Fullscreen: show the scrollbar when there is overflow.";
    wheelLines = mkOpt helpers.num "Fullscreen: wheel rows per report (0 follows gesture velocity).";
    exitTranscript = mkOpt t.bool "Fullscreen: write the transcript to the normal screen on exit; off restores the original screen without appending it.";
    maxFps = mkOpt helpers.num "Ceiling on how often the TUI repaints, streaming text included (upstream default: 30); keystroke echo keeps 30 fps.";
    motion =
      mkOpt
        (t.enum [
          "full"
          "reduced"
          "none"
        ])
        "One switch over spinners, shimmer, decorative blink/fade and the setup/startup splash; streaming text is unaffected, and tui.spinnerInterval still wins.";
    spinnerInterval = mkOpt helpers.num "Milliseconds between frames of every spinner, the terminal title included (0 shows static glyphs); unset follows tui.motion.";
    codeFrame = mkOpt t.bool "Draw code blocks between a dashed hairline carrying the language and a bare one, instead of literal ``` rows.";
    colorfulMarkdown = mkOpt t.bool "Color headings by level, bold/italic text, inline code and table headers from the theme's ANSI palette; off uses one heading color and plain bold/italic.";
    showLinkUrl = mkOpt t.bool "Show the target URL in parentheses after named markdown links; off hides it only where terminal hyperlinks make the label clickable.";
    renderEmbeds = mkOpt t.bool "Invite the agent to show pictures with <img> and web pages with <iframe>, loading them (remote addresses included) to draw inline on terminals that show graphics.";
    maxInlineImageColumns = mkOpt helpers.num "Maximum width in terminal columns for inline images (0 = unlimited).";
    maxInlineImageRows = mkOpt helpers.num "Maximum height in terminal rows for inline images (0 = viewport-based).";
    maxInlineImages = mkOpt helpers.num "Maximum inline images kept as live terminal graphics (0 = unlimited).";
    textSizing = mkOpt t.bool "Render Markdown H1 headings at 2x scale via Kitty's OSC 66 (Kitty terminals only).";
    hyperlinks = mkOpt (t.enum [
      "off"
      "auto"
      "always"
    ]) "Wrap file paths in OSC 8 hyperlinks (auto/off/always).";
    tight = mkOpt t.bool "Remove the 1-column horizontal padding from the left/right of terminal output.";
    renderMermaid = mkOpt t.bool "Render Mermaid fenced code blocks as ASCII diagrams.";
    renderSvg = mkOpt t.bool "Invite the agent to draw diagrams and charts as SVG, rendered inline as images on terminals that show graphics.";
    autoGraph =
      mkOpt
        (t.enum [
          "auto"
          "smart"
          "always"
          "off"
        ])
        "Chart numeric tables in the agent's answers on graphics-capable terminals (auto = smart when the judge role resolves to a native TypeSafe model, else always; smart = the judge model picks chart kind and columns; always = built-in best guess; off = tables stay tables). Upstream default: auto.";
    codexResetFireworks = mkOpt t.bool "Celebrate unscheduled Codex weekly usage resets and newly banked saved resets with a fireworks overlay that remains until Escape.";
    resizeScrollback =
      mkOpt
        (t.enum [
          "append"
          "rebuild"
          "preserve"
        ])
        "How a settled terminal resize refreshes transcript rows retained in terminal scrollback (append replays below history, rebuild erases and replays, preserve repaints only the viewport).";
    imeSafeCursor = mkOpt t.bool "Move the prompt's bottom border to a separate row so macOS IME preedit cannot displace it.";
    titleState = mkOpt t.bool "Show the agent run state in the terminal title separator (spinner/>/!).";
    mouse = mkOpt t.bool "Capture mouse clicks so live subagent cards and HUD rows focus on click; native selection becomes Shift+drag and wheel becomes Shift+wheel.";
    reactions = mkOpt t.bool "Invite the agent to react to your message with an emoji badge on its bubble.";
    titleSpinner = mkOpt (t.enum [
      "braille"
      "centered"
      "pulse"
      "dots"
      "line"
    ]) "Glyph set for the working-state spinner in the terminal title (upstream default: centered).";
    vimMode = mkOpt t.bool "Modal prompt editing: Normal mode motions, operators, text objects and Visual selection.";
    vimModeDisplay = mkOpt (t.enum [
      "text"
      "icon"
      "none"
    ]) "How the current Vim mode appears in the status line.";
    vimShowCommand = mkOpt t.bool "Show the Vim command being typed in the status line, like showcmd (shown even when the mode indicator is hidden).";
    vimStartMode =
      mkOpt
        (t.enum [
          "insert"
          "normal"
        ])
        "Vim mode each new prompt starts in: at startup, after each sent message, and in dialog text boxes.";
    vimYankToClipboard = mkOpt t.bool "Every Vim yank also copies to the system clipboard (clipboard=unnamed); off, only \"+y and \"*y do.";
  };

  display = mkSection "Display rendering." {
    cacheMissMarker = mkOpt t.bool "Show a divider above an assistant turn whose request missed the prompt cache.";
    shimmer = mkOpt (t.enum [
      "classic"
      "kitt"
      "disabled"
    ]) "Animation style for working/loading messages.";
    showTokenUsage = mkOpt t.bool "Show per-turn token usage on assistant messages.";
    smoothStreaming = mkOpt t.bool "Reveal assistant text smoothly while streamed chunks arrive.";
    collapseCompacted = mkOpt t.bool "Collapse pre-compaction history behind the summary divider on the live transcript (disable to keep the full transcript inline).";
    toolActivity =
      mkOpt
        (t.enum [
          "detailed"
          "concise"
          "hidden"
        ])
        "How model-initiated tool calls show in the transcript: concise draws one status row per call (the tool-output toggle opens the full card). Successor to the removed display.hideToolActivity.";
    shellVisualization = mkOpt t.bool "Show bash commands as an interactive execution visualization instead of plain shell commands.";
    showTurnTime = mkOpt t.bool "Show the total prompt-to-yield time (including tool calls) on assistant message usage rows.";
    subagentLivePreview = mkOpt t.bool "Show each pinned subagent's current (or most recent) tool call beneath its row.";
    advisorCollapsedLines = mkOpt helpers.num "Maximum note lines a collapsed advisor card shows below its header (0 keeps the full preview; expand with the tool-output toggle).";
    pinnedAgents =
      mkOpt
        (t.enum [
          "off"
          "collapsed"
          "full"
        ])
        "Pinned live-agent jump list above the editor (off hides it; collapsed shows a few rows with an expander; full lists all).";
  };
}
