# Memory settings: legacy memories pipeline, the backend selector, the Mnemopi
# local SQLite backend, the Sharpshooter decision-file backend and the Hindsight
# remote memory service.
{ lib, helpers }:
let
  inherit (helpers) mkOpt mkSection num;
  t = lib.types;

  scoping = t.enum [
    "global"
    "per-project"
    "per-project-tagged"
  ];
in
{
  memories = mkSection "Legacy local-memory rollout pipeline tuning." {
    enabled = mkOpt t.bool "Legacy local-memory enable flag (kept for back-compat migration).";
    maxRolloutsPerStartup = mkOpt num "Max rollouts scanned per startup.";
    maxRolloutAgeDays = mkOpt num "Maximum rollout age in days.";
    minRolloutIdleHours = mkOpt num "Minimum idle hours before a rollout is processed.";
    threadScanLimit = mkOpt num "Maximum threads scanned.";
    maxRawMemoriesForGlobal = mkOpt num "Maximum raw memories considered for the global summary.";
    stage1Concurrency = mkOpt num "Stage-1 worker concurrency.";
    stage1LeaseSeconds = mkOpt num "Stage-1 lease duration in seconds.";
    stage1RetryDelaySeconds = mkOpt num "Stage-1 retry delay in seconds.";
    phase2LeaseSeconds = mkOpt num "Phase-2 lease duration in seconds.";
    phase2RetryDelaySeconds = mkOpt num "Phase-2 retry delay in seconds.";
    phase2HeartbeatSeconds = mkOpt num "Phase-2 heartbeat interval in seconds.";
    rolloutPayloadPercent = mkOpt num "Fraction of the rollout payload retained.";
    phase1InputTokenLimit = mkOpt num "Phase-1 input token limit.";
    fallbackTokenLimit = mkOpt num "Fallback token limit.";
    summaryInjectionTokenLimit = mkOpt num "Summary injection token limit.";
  };

  memory = mkSection "Memory backend selector." {
    backend =
      mkOpt
        (t.enum [
          "off"
          "local"
          "hindsight"
          "mnemopi"
          "sharpshooter"
        ])
        "Off, local summary pipeline, Mnemopi SQLite, Hindsight remote memory, or Sharpshooter decision files.";
  };

  mnemopi = mkSection "Mnemopi local SQLite memory backend." {
    dbPath = mkOpt t.str "Optional SQLite DB path (defaults to the agent memories directory).";
    bank = mkOpt t.str "Optional shared bank base name.";
    scoping = mkOpt scoping "Bank scoping: global, per-project, or per-project-tagged.";
    autoRecall = mkOpt t.bool "Recall local memories into the first turn of each session.";
    autoRetain = mkOpt t.bool "Retain completed conversation turns into local Mnemopi memory.";
    noEmbeddings = mkOpt t.bool "Force deterministic FTS-only recall instead of vector embeddings.";
    embeddingVariant = mkOpt (t.enum [
      "en"
      "multilingual"
    ]) "Embedding model language variant.";
    polyphonicRecall = mkOpt t.bool "Issue multiple recall queries per turn.";
    enhancedRecall = mkOpt t.bool "Use enhanced recall ranking.";
    embeddingModel = mkOpt t.str "Optional embedding model override.";
    embeddingApiUrl = mkOpt t.str "Optional OpenAI-compatible embedding endpoint.";
    embeddingApiKey = mkOpt t.str "Optional embedding API key.";
    embeddingInputType = mkOpt t.bool "Send input_type (query for recall, passage for stored memories) with embedding API requests; NVIDIA NIM asymmetric embedders require it.";
    embeddingQueryPrefix = mkOpt t.str "Text prepended to recall queries before embedding, for instruction-tuned embedders (Qwen3-Embedding, E5); stored memories are embedded unchanged.";
    llmMode = mkOpt (t.enum [
      "none"
      "smol"
      "remote"
    ]) "Use no LLM, the configured smol model, or a remote OpenAI-compatible endpoint.";
    llmBaseUrl = mkOpt t.str "Optional OpenAI-compatible LLM endpoint for remote mode.";
    llmApiKey = mkOpt t.str "Optional LLM API key for remote mode.";
    llmModel = mkOpt t.str "Optional LLM model name for remote mode.";
    retainEveryNTurns = mkOpt num "Retain every N turns.";
    recallLimit = mkOpt num "Maximum memories recalled per query.";
    recallContextTurns = mkOpt num "Conversation turns used as recall context.";
    recallMaxQueryChars = mkOpt num "Maximum recall query length in characters.";
    injectionTokenLimit = mkOpt num "Recall injection token limit.";
    recallRelevance =
      mkOpt
        (t.enum [
          "auto"
          "on"
          "off"
        ])
        "Ask the judge model role whether each automatically recalled memory is relevant to the task before injecting it (upstream default: off).";
    debug = mkOpt t.bool "Enable Mnemopi debug logging.";
    proactiveLinking = mkOpt t.bool "Ingest new memories into the episodic graph as stored, linking to related entities/memories.";
  };

  hindsight = mkSection "Hindsight remote memory service." {
    apiUrl = mkOpt t.str "Hindsight server URL (Cloud or self-hosted).";
    apiToken = mkOpt t.str "Hindsight API token.";
    bankId = mkOpt t.str "Memory bank identifier (default: project name).";
    bankIdPrefix = mkOpt t.str "Prefix applied to derived bank ids.";
    scoping = mkOpt scoping "Bank scoping: global, per-project, or per-project-tagged.";
    bankMission = mkOpt t.str "Optional bank mission string.";
    retainMission = mkOpt t.str "Optional retain mission string.";
    autoRecall = mkOpt t.bool "Recall memories on the first turn of each session.";
    autoRetain = mkOpt t.bool "Retain transcript every N turns and at session boundaries.";
    retainMode = mkOpt (t.enum [
      "full-session"
      "last-turn"
    ]) "full-session = one document per session, last-turn = chunked.";
    retainEveryNTurns = mkOpt num "Retain every N turns.";
    retainOverlapTurns = mkOpt num "Overlap turns between chunked retains.";
    retainContext = mkOpt t.str "Retain context label (default: omp).";
    recallBudget = mkOpt (t.enum [
      "low"
      "mid"
      "high"
    ]) "Recall budget tier.";
    recallMaxTokens = mkOpt num "Maximum recall tokens injected.";
    recallContextTurns = mkOpt num "Conversation turns used as recall context.";
    recallMaxQueryChars = mkOpt num "Maximum recall query length in characters.";
    recallTypes = mkOpt (t.listOf t.str) "Memory types to recall (default: world, experience).";
    debug = mkOpt t.bool "Enable Hindsight debug logging.";
    requestTimeoutMs = mkOpt num "Base request timeout in milliseconds (upstream default: 30000; HINDSIGHT_REQUEST_TIMEOUT_MS takes precedence).";
    reflectTimeoutMs = mkOpt num "Reflect request timeout in milliseconds (upstream default: 120000; HINDSIGHT_REFLECT_TIMEOUT_MS takes precedence).";
    recallTimeoutMs = mkOpt num "Recall request timeout in milliseconds (upstream default: 30000; HINDSIGHT_RECALL_TIMEOUT_MS takes precedence).";
    retainTimeoutMs = mkOpt num "Retain request timeout in milliseconds (upstream default: 60000; HINDSIGHT_RETAIN_TIMEOUT_MS takes precedence).";
    mentalModelsEnabled = mkOpt t.bool "Read curated reflect summaries into developer instructions at boot.";
    mentalModelAutoSeed = mkOpt t.bool "Auto-create built-in mental models that do not yet exist on the bank.";
    mentalModelMaxRenderChars = mkOpt num "Maximum characters rendered for mental models.";
    mentalModelMaxTokens = mkOpt num "Server-side completion budget for reflect/refresh of auto-seeded mental models, overriding each built-in seed's max_tokens; applied only when a model is created.";
    globalScope = mkOpt t.bool "Let retain and learn take scope: global, storing a memory without the project tag so every project recalls it (needs global or per-project-tagged scoping).";
  };

  sharpshooter = mkSection "Sharpshooter friction-gated project decision files." {
    injectionTokenLimit = mkOpt num "Token limit for injecting decision files into the conversation (upstream default: 15000).";
    intervalMinutes = mkOpt num "Minutes between background consolidation passes (upstream default: 5).";
    model = mkOpt t.str "Model selector for extraction/consolidation; empty uses the smol role.";
    minPromptLength = mkOpt num "Minimum prompt length in characters before sharpshooter considers it (upstream default: 16).";
  };

  autolearn = mkSection "Autolearn lesson extraction from completed turns." {
    enabled = mkOpt t.bool "Extract reusable lessons from completed turns.";
    autoContinue = mkOpt t.bool "Auto-run one private capture turn when the agent stops; when disabled, only standing auto-learn guidance remains.";
    minToolCalls = mkOpt num "Minimum tool calls in a turn before autolearn considers it.";
  };
}
