# Providers settings: secret handling, telemetry export, per-provider request
# behaviour, local tiny-model runtime, reader/fetch backend, cache warming,
# append-only context, Exa, SearXNG, saved rate-limit resets, local TTS voice,
# live voice and the commit tool/changelog knobs.
{ lib, helpers }:
let
  inherit (helpers) mkOpt mkSection num;
  t = lib.types;

  # Local Phonon voices (PHONON_VOICE_IDS); successors of the Kokoro voice ids.
  phononVoices = [
    "harper"
    "hadley"
    "delia"
    "everly"
    "easton"
    "preston"
    "miles"
    "trevor"
    "maeve"
    "bryony"
    "edwin"
    "hugh"
  ];

  # Saved-reset auto-redeem policy: unset asks before spending (never spends
  # without a prompt), yes spends without asking, no never spends.
  redeemPolicy = t.enum [
    "unset"
    "yes"
    "no"
  ];
in
{
  secrets = mkSection "Secret handling." {
    enabled = mkOpt t.bool "Obfuscate secrets before sending to AI providers.";
  };

  telemetry = mkSection "Telemetry export." {
    otlpExportEnabled = mkOpt t.bool "Allow omp to export traces, logs and metrics to OTEL_* endpoints (takes effect on the next launch).";
  };

  providers = mkSection "Provider selection for built-in tools." {
    tinyModelDevice = mkOpt (t.enum [
      "default"
      "gpu"
      "cpu"
      "mlx"
      "metal"
      "webgpu"
      "cuda"
      "dml"
      "coreml"
      "auto"
      "wasm"
      "webnn"
      "webnn-gpu"
      "webnn-cpu"
      "webnn-npu"
    ]) "ONNX execution provider for local tiny models.";
    tinyModelDtype = mkOpt (t.enum [
      "default"
      "q4"
      "q4f16"
      "q8"
      "fp16"
      "fp32"
      "int8"
      "uint8"
      "bnb4"
      "q2"
      "q2f16"
      "q1"
      "q1f16"
      "auto"
    ]) "ONNX quantization/precision for local tiny models.";
    kimiApiFormat = mkOpt (t.enum [
      "auto"
      "openai"
      "anthropic"
    ]) "API format for the Kimi Code provider (auto follows live model metadata).";
    openaiWebsockets = mkOpt (t.enum [
      "auto"
      "off"
      "on"
    ]) "WebSocket policy for OpenAI Codex models.";
    openrouterVariant = mkOpt (t.enum [
      "default"
      "nitro"
      "floor"
      "online"
      "exacto"
    ]) "Default routing-variant suffix appended to OpenRouter model ids.";
    fetch =
      mkOpt
        (t.enum [
          "auto"
          "local"
          "parallel"
          "firecrawl"
          "jina"
        ])
        "Reader backend priority for the fetch/read URL tool (auto: local > parallel > firecrawl > jina; local is the in-process reader engine).";
    webKeyless = mkOpt t.bool "Let web search and URL reading use third-party services without your credential (keyless Parallel, Exa, Firecrawl, Keenable and Perplexity, the Jina reader, and scraped engines); upstream default: on.";
    fireworksTier = mkOpt (t.enum [
      "standard"
      "priority"
    ]) "Default Fireworks serving path.";
    maxInFlightRequests = mkOpt (t.attrsOf num) "Max concurrent LLM requests per provider id (e.g. openai, anthropic); omitted providers are unlimited.";
    streamFirstEventTimeoutSeconds = mkOpt num "Seconds to wait for the first model stream event (-1 = provider/env default, 0 = disable watchdog).";
    streamIdleTimeoutSeconds = mkOpt num "Seconds a model stream may stay silent between events (-1 = provider/env default, 0 = disable).";
    autoThinkingMaxEffort =
      mkOpt
        (t.enum [
          "xhigh"
          "max"
        ])
        "Highest effort the `auto` thinking classifier may resolve; xhigh keeps it one tier below the top so only an explicit ultrathink reaches max.";
    cacheRetention =
      mkOpt
        (t.enum [
          "auto"
          "short"
          "long"
          "none"
        ])
        "Prompt-cache retention forwarded to providers that support it (Anthropic, Bedrock, OpenRouter, OpenAI): auto = provider default, short = 5m, long = 1h, none = disable caching and cache-affinity routing.";
    webSearchTimeoutSeconds = mkOpt num "Hard timeout in seconds for each provider's search transport before web_search advances to the next fallback.";
    cacheWarming =
      mkOpt
        (t.enum [
          "off"
          "streaming"
          "idle"
        ])
        "Re-send the last request with a one-token output budget shortly before its prompt-cache entry expires.";
    openaiLiveSteering = mkOpt t.bool "Deliver messages typed while a GPT-6 response streams into that response over the Codex WebSocket instead of waiting for the next tool boundary (upstream default: off).";
    openaiResponsesWebsockets = mkOpt t.bool "Use WebSockets for catalog-supported standard (non-Codex) OpenAI Responses models; a model or request false disables it (upstream default: off).";
    cacheWarmingStrategy =
      mkOpt
        (t.enum [
          "auto"
          "keepalive"
          "compact"
        ])
        "How a long tool call is bridged once cache refreshing stops paying: auto refreshes while cheaper than a buy-out, then compacts large prompts or lets the entry expire; keepalive never compacts; compact compacts at the first decision once the prompt reaches the bridge-compaction threshold.";
    cacheWarmingCompactPercent = mkOpt num "Share of the context window a prompt must reach before a long tool call may be bridged with compaction (upstream default: 60); the lower of this and cacheWarmingCompactTokens applies.";
    cacheWarmingCompactTokens = mkOpt num "Prompt tokens from which a long tool call may be bridged with compaction (upstream default: 150000); the lower of this and cacheWarmingCompactPercent applies.";
    anthropic = mkSection "Anthropic-specific provider behaviour." {
      serverSideFallback = mkOpt t.bool "Retry safety-classifier-blocked Claude Fable 5 / Mythos 5 requests on Claude Opus 4.8 server-side (beta; opt-in).";
      slowMode =
        mkOpt
          (t.enum [
            "off"
            "auto"
          ])
          "Anthropic subscription slow mode: auto switches to the low-priority lane when a Claude subscription hits its 5-hour limit and Anthropic offers it (no settings-panel UI; /slow toggles it).";
    };
    "muse-code" = mkSection "Muse Code provider behaviour." {
      storeResponses = mkOpt t.bool "Store Muse Code results on Meta's servers so a turn whose connection drops is recovered instead of re-run (prompts and outputs stay on Meta's side; PI_MUSE_STORE_RESPONSES overrides).";
    };
    "ollama-cloud" = mkSection "Ollama Cloud provider limits." {
      maxConcurrency = mkOpt num "Max concurrent Ollama Cloud subagent runs per process (0 disables the limit).";
    };
    "openai-codex" = mkSection "OpenAI Codex provider behaviour." {
      daybreak = mkOpt t.bool "Automatically request the Daybreak Blue cyber access program on eligible ChatGPT accounts (upstream default: on). OpenAI may use content from Daybreak Blue sessions to improve its models; dedicated gpt-daybreak-blue-* models are not covered.";
    };
  };

  provider = mkSection "Cross-provider request behaviour." {
    appendOnlyContext = mkOpt (t.enum [
      "auto"
      "on"
      "off"
    ]) "Cache system prompt + tool specs and keep an append-only message log for prefix caching.";
  };

  exa = mkSection "Exa search tools." {
    enabled = mkOpt t.bool "Master toggle for all Exa search tools.";
    searchDelayMs = mkOpt num "Minimum delay between Exa web-search requests in ms (0 disables pacing).";
  };

  searxng = mkSection "Self-hosted SearXNG search." {
    endpoint = mkOpt t.str "Self-hosted search base URL.";
    token = mkOpt t.str "Optional API token.";
    basicUsername = mkOpt t.str "Optional HTTP basic-auth username.";
    basicPassword = mkOpt t.str "Optional HTTP basic-auth password.";
    categories = mkOpt t.str "Default search categories.";
    language = mkOpt t.str "Default search language.";
    engines = mkOpt t.str "Default comma-separated engine list.";
    safesearch = mkOpt num "Default safesearch level (0 = off, 1 = moderate, 2 = strict).";
  };

  commit = mkSection "Selective commit tool and commit changelog generation/caching." {
    enabled = mkOpt t.bool "Enable the commit eval prelude and /commit, which commit only the lines this agent and its subagents wrote (upstream default: on).";
    mapReduceEnabled = mkOpt t.bool "Enable map-reduce changelog generation for large commits.";
    mapReduceThreshold = mkOpt num "Diff token count above which map-reduce changelog generation kicks in.";
    mapBatchTokenBudget = mkOpt num "Token budget per map-phase batch.";
    cacheEnabled = mkOpt t.bool "Cache generated commit changelogs.";
    cacheTtlDays = mkOpt num "Days a cached commit changelog stays valid.";
    changelogMaxDiffChars = mkOpt num "Maximum diff characters fed into changelog generation.";
  };

  codexResets = mkSection "Codex saved rate-limit reset auto-redeem." {
    autoRedeem5h = mkOpt redeemPolicy "Spend saved Codex resets on 5-hour-only blocks and on expiring credits whose fullest chat window is 5h.";
    autoRedeemWeekly = mkOpt redeemPolicy "Spend saved Codex resets on weekly blocks and on expiring credits whose fullest chat window is weekly.";
    expirySalvage = mkOpt t.bool "Spend saved Codex resets that are about to expire even when no chat window is exhausted (upstream default: on); off, auto-redeem only restores an exhausted, blocked account.";
    minBlockedMinutes = mkOpt num "Minimum blocked minutes before redeeming a reset.";
    keepCredits = mkOpt num "Credits to keep in reserve when redeeming.";
    salvageHorizonHours = mkOpt num "Spend a saved Codex reset automatically when it would otherwise expire within this many hours and either chat window has meaningful usage to restore (0 disables expiry salvage).";
  };

  claudeResets = mkSection "Claude saved rate-limit reset auto-redeem." {
    autoRedeem5h = mkOpt redeemPolicy "Spend Claude Cedar or Juniper resets on 5-hour-only blocks and on expiring grants whose fullest covered limit is 5h.";
    autoRedeemWeekly = mkOpt redeemPolicy "Spend Claude Cedar resets on weekly or model-scoped blocks and on expiring grants whose fullest covered limit is weekly.";
    autoRedeemFable = mkOpt redeemPolicy "Spend Claude Fable launch resets, which restore Fable weekly usage plus the 5h window (only this setting governs them).";
    minBlockedMinutes = mkOpt num "Only auto-redeem when the natural unblock is at least this many minutes away.";
    keepCredits = mkOpt num "Keep at least this many Claude resets banked (0 allows the last eligible reset to be spent); also applies to expiry salvage.";
    salvageHorizonHours = mkOpt num "Use a server-selected Cedar reset within this many hours of expiry when its covered windows have meaningful usage to restore (0 disables salvage).";
  };

  tts = mkSection "Local TTS model/voice selection." {
    localVoice = mkOpt (t.enum phononVoices) "Phonon voice used by the local TTS backend (upstream default: harper).";
    localSpeed = mkOpt num "Speaking rate of the local TTS backend (tts tool, omp say); 1 = normal, clamped to 0.5-2.5.";
  };

  live = mkSection "Realtime voice sessions." {
    voice = mkOpt t.str "Voice of realtime voice sessions (upstream default: sol). Built-ins: arbor, aube, breeze, bubbie, cove, ember, haetsal, hanul, himari, juniper, leher, maple, marin, miko, neer, porto, rindo, rio, rivage, selva, sol, sonna, spruce, tinta, vale, viola; a custom live endpoint may take other names.";
    endpoint = mkOpt t.str "Base URL of an OpenAI Realtime WebRTC-compatible server (e.g. http://127.0.0.1:8080/v1) used for live voice instead of Codex; empty uses Codex.";
    apiKey = mkOpt t.str "Bearer key sent only to live.endpoint: a literal, an environment variable name, or !command. A literal lands in the world-readable Nix store.";
  };

  speech = mkSection "Spoken assistant output." {
    enabled = mkOpt t.bool "Speak the assistant's output aloud as it streams.";
    mode =
      mkOpt
        (t.enum [
          "all"
          "assistant"
          "yield"
        ])
        "What to speak: all (messages + thinking), assistant (messages only), or yield (final message only).";
    voice = mkOpt (t.enum phononVoices) "Phonon voice used when speaking output aloud (upstream default: harper).";
    cloud = mkOpt t.bool "Vocalize through the cloud speech models (openai-speech/xai-tts) in modelRoles.speech and its fallbacks, sending each spoken segment there; off keeps vocalization on local Phonon.";
    enhanced = mkOpt t.bool "Rewrite assistant output into natural spoken prose with the tiny/smol model before synthesis (falls back to mechanical cleanup).";
    speed = mkOpt num "Speaking rate when reading the assistant's output aloud; 1 = normal, clamped to 0.5-2.5.";
  };
}
