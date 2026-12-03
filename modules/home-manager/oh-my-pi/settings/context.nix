# Context settings: extended context, context promotion, compaction, branch
# summaries, TTSR.
{ lib, helpers }:
let
  inherit (helpers) mkOpt mkSection num;
  t = lib.types;

  compactionMethods = [
    "remote"
    "snapcompact"
    "handoff"
    "soft"
    "shake"
  ];
in
{
  extendedContext = mkOpt t.bool "Use premium long-context windows on models that bill extra past a threshold (e.g. GPT-5.6 1M charges 2x input above 272K); off caps them at the standard-pricing window.";

  contextFiles = mkSection "Extra context files." {
    extra = mkOpt (t.listOf (t.strMatching "[^/\\\\]*[^./\\\\[:space:]][^/\\\\]*")) "Extra instruction file names (not paths) loaded beside AGENTS.md, e.g. AGENTS.local.md; built-in names (AGENTS.md, CLAUDE.md, GEMINI.md, copilot-instructions.md) are rejected upstream. User-level lists also read each name from the agent directory.";
  };

  contextPromotion = mkSection "Context promotion on overflow." {
    enabled = mkOpt t.bool "Promote to a larger-context model on overflow instead of compacting.";
  };

  compaction = mkSection "Context compaction." {
    enabled = mkOpt t.bool "Automatically compact context when it gets too large.";
    methodOrder = mkOpt (t.listOf (t.enum compactionMethods)) "Preferred fallback order for automatic context maintenance; unavailable or failed methods advance to the next choice (default: remote, snapcompact, handoff, shake, soft). Successor to the removed compaction.strategy and compaction.remoteEnabled.";
    asyncEnabled = mkOpt t.bool "Speculatively summarize in the background as context nears the compaction threshold, then splice the ready result in when the threshold is crossed.";
    thresholdPercent = mkOpt num "Percent threshold for context maintenance (-1 = legacy reserve-based).";
    thresholdTokens = mkOpt num "Fixed token limit for context maintenance (-1 = use percentage).";
    modelThresholds = mkOpt (t.attrsOf (t.either t.ints.positive (t.strMatching "[fF][0-9]+|[0-9]+(\\.[0-9]+)?%"))) "Per-model compaction limits keyed by exact provider/model-id or a provider/…* prefix (longest match wins): a token count (90000) is the base the threshold policy scales in place of the window, \"f<tokens>\" (\"f90000\") an exact trigger, and a percentage (\"80%\") replaces both compaction.threshold* fields. A task.agentCompactionThresholdOverrides entry still wins.";
    modelThresholdsEnabled = mkOpt t.bool "Whether compaction.modelThresholds applies (hidden upstream setting; subagent spawn turns it off when an agent override applies).";
    handoffSaveToDisk = mkOpt t.bool "Save generated handoff documents to markdown files.";
    handoffTimeoutSeconds = mkOpt num "Seconds a handoff document may take to generate before it fails and automatic compaction tries the next method (0, upstream default, disables the limit).";
    summaryMaxTokens = mkOpt num "Compaction summary token budget (hidden upstream setting); unset keeps min(0.8 × reserveTokens, 16384).";
    reserveTokens = mkOpt num "Tokens reserved below the limit before compaction.";
    keepRecentTokens = mkOpt num "Recent tokens always kept during compaction.";
    autoContinue = mkOpt t.bool "Automatically continue after compaction.";
    remoteEndpoint = mkOpt t.str "Remote compaction endpoint URL.";
    idleEnabled = mkOpt t.bool "Compact context while idle when token count exceeds threshold.";
    idleThresholdTokens = mkOpt num "Token count above which idle compaction triggers.";
    idleTimeoutSeconds = mkOpt num "Seconds to wait while idle before compacting.";
    supersedeReads = mkOpt t.bool "Prune older read results when the same file is read again (cache-aware, runs every turn).";
    dropUseless = mkOpt t.bool "Prune tool results flagged contextually useless (no matches, timed-out waits) once consumed.";
    midTurnEnabled = mkOpt t.bool "Check compaction thresholds at safe mid-turn tool-loop boundaries before the next request.";
    remoteStreamingV2Enabled = mkOpt t.bool "Use Responses streaming compaction for compatible remote compaction models.";
    v2RetainedMessageBudget = mkOpt num "Message-token budget retained by remote compaction V2.";
    experimentalContextManagement = mkOpt t.bool "Keep persistent notes and searchable raw history across context windows (experimental; restart to update available tools).";
  };

  branchSummary = mkSection "Branch summaries." {
    enabled = mkOpt t.bool "Prompt to summarize when leaving a branch.";
    reserveTokens = mkOpt num "Tokens reserved for branch summaries.";
  };

  ttsr = mkSection "Time Traveling Stream Rules." {
    enabled = mkOpt t.bool "Interrupt the agent when output matches patterns.";
    contextMode = mkOpt (t.enum [
      "discard"
      "keep"
    ]) "What to do with partial output when TTSR triggers.";
    interruptMode = mkOpt (t.enum [
      "never"
      "prose-only"
      "tool-only"
      "always"
    ]) "When to interrupt mid-stream vs inject a warning after completion.";
    repeatMode = mkOpt (t.enum [
      "once"
      "after-gap"
    ]) "How rules can repeat: once per session or after a message gap.";
    repeatGap = mkOpt num "Messages before a rule can trigger again.";
    builtinRules = mkOpt t.bool "Load the default rules shipped with the agent.";
    disabledRules = mkOpt (t.listOf t.str) "Rule names to ignore entirely.";
    judge =
      mkOpt
        (t.enum [
          "auto"
          "on"
          "off"
        ])
        "Ask the judge model role each question rule about completed replies, reasoning and tool calls; a yes injects the rule as a warning.";
  };

  snapcompact = mkSection "Experimental snapcompact inline imaging." {
    systemPrompt = mkOpt (t.enum [
      "none"
      "agents-md"
      "all"
    ]) "Render selected system prompt text as dense PNG image(s) for vision models.";
    toolResults = mkOpt t.bool "Render large historical tool results as dense PNG image(s) instead of text.";
    shape =
      mkOpt
        (t.enum [
          "auto"
          "8x8r-bw"
          "8x8r-sent"
          "8x8u-bw"
          "8x8u-sent"
          "6x6u-bw"
          "6x6u-sent"
          "5x8-bw"
          "5x8-sent"
          "6x12-dim"
          "8x13-bw"
          "8on16-bw"
          "8on22-bw"
          "11on16-bw"
          "cjk16-bw"
          "doc-8on16-bw"
          "doc-8on16-sent"
          "doc-8on16-sent-dim"
        ])
        "Grid layout for compaction archives and inline images (auto picks a layout tuned for the current model; imaging requires one installed font that covers the text).";
  };
}
