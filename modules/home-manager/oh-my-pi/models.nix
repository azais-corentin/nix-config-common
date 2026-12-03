# oh-my-pi.models → the selected profile's models.yml
#
# Typed mirror of ModelsConfigSchema (config/models-config-schema-bundle.ts):
# custom providers with their models / overrides / compat / discovery, plus the
# per-provider picker icons. Every submodule carries a freeform escape hatch.
{ lib, pkgs }:
let
  helpers = import ./lib.nix { inherit lib pkgs; };
  inherit (helpers)
    mkOpt
    subType
    num
    yamlFormat
    pruneNullsKeeping
    ;
  t = lib.types;

  # Shared enums. ApiSchema: the APIs a provider (or remote compaction) can name.
  apis = [
    "openai-completions"
    "openai-responses"
    "openai-codex-responses"
    "azure-openai-responses"
    "anthropic-messages"
    "bedrock-converse-stream"
    "google-generative-ai"
    "google-vertex"
    "openrouter-decisions"
    "openai-decisions"
    "google-decisions"
    "workers-ai-systemone"
    "liquid-systemone"
    "nace-systemone"
    "typesafe"
  ];
  apiEnum = t.enum apis;
  # ModelApiSchema — models and modelOverrides may also name a runner API,
  # each serving one model kind (web-search is built in and not nameable).
  modelApiEnum = t.enum (
    apis
    ++ [
      "openai-images"
      "openrouter-images"
      "xai-tts"
      "openai-speech"
      "openai-embeddings"
      "openrouter-rerank"
      "openrouter-video"
      "openai-transcriptions"
      "xai-stt"
    ]
  );
  # ModelKindSchema — MODEL_KINDS minus search. omp rejects a kind its api
  # does not serve when it loads models.yml.
  kindEnum = t.enum [
    "chat"
    "tiny"
    "image"
    "tts"
    "stt"
    "judge"
    "embedding"
    "rerank"
    "video"
  ];
  effortEnum = t.enum [
    "minimal"
    "low"
    "medium"
    "high"
    "xhigh"
    "max"
  ];
  inputEnum = t.enum [
    "text"
    "image"
  ];

  # SnapcompactShapeSchema — per-model snapcompact frame shape.
  snapcompactShapeType = subType {
    variant = lib.mkOption {
      type = t.enum [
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
      ];
      description = "Snapcompact grid variant (required).";
    };
    frameSize = mkOpt (t.ints.between 64 2576) "Frame edge in pixels (integer 64-2576); still capped by the host's image-max-edge.";
  };

  # RemoteCompactionSchema — per-scope remote compaction endpoint config.
  remoteCompactionType = subType {
    enabled = mkOpt t.bool "Enable remote compaction for this scope.";
    api = mkOpt apiEnum "API variant for the remote compaction endpoint.";
    endpoint = mkOpt t.str "Remote compaction endpoint URL.";
    model = mkOpt t.str "Remote compaction model id.";
    v2StreamingEnabled = mkOpt t.bool "Use the V2 streaming compaction path.";
    v2Endpoint = mkOpt t.str "V2 streaming compaction endpoint URL.";
    streamingEndpoint = mkOpt t.str "Streaming compaction endpoint URL.";
  };

  routingType = subType {
    only = mkOpt (t.listOf t.str) "Allow-list of upstream providers.";
    order = mkOpt (t.listOf t.str) "Preferred ordering of upstream providers.";
  };

  # ReasoningEffortMapSchema — shared by compat and thinking.
  reasoningEffortMapType = subType {
    minimal = mkOpt t.str "Upstream value for the minimal effort level.";
    low = mkOpt t.str "Upstream value for the low effort level.";
    medium = mkOpt t.str "Upstream value for the medium effort level.";
    high = mkOpt t.str "Upstream value for the high effort level.";
    xhigh = mkOpt t.str "Upstream value for the xhigh effort level.";
    max = mkOpt t.str "Upstream value for the max effort level.";
  };

  # OpenAICompatFieldsSchema — provider/model quirk flags.
  compatFields = {
    supportsStore = mkOpt t.bool "Provider supports the Responses `store` flag.";
    supportsDeveloperRole = mkOpt t.bool "Provider supports the developer role.";
    supportsMultipleSystemMessages = mkOpt t.bool "Provider accepts multiple system messages.";
    supportsReasoningEffort = mkOpt t.bool "Provider honours reasoning_effort.";
    reasoningEffortMap = mkOpt reasoningEffortMapType "Map effort levels to upstream reasoning values.";
    maxTokensField = mkOpt (t.enum [
      "max_completion_tokens"
      "max_tokens"
    ]) "Field name used to cap output tokens.";
    supportsUsageInStreaming = mkOpt t.bool "Provider reports usage during streaming.";
    requiresToolResultName = mkOpt t.bool "Tool results must carry the tool name.";
    requiresMistralToolIds = mkOpt t.bool "Tool ids must follow the Mistral format.";
    requiresAssistantAfterToolResult = mkOpt t.bool "An assistant message must follow each tool result.";
    requiresThinkingAsText = mkOpt t.bool "Thinking must be sent as plain text.";
    reasoningContentField = mkOpt (t.enum [
      "reasoning_content"
      "reasoning"
      "reasoning_text"
    ]) "Field carrying reasoning content.";
    requiresReasoningContentForToolCalls = mkOpt t.bool "Tool calls must include reasoning content.";
    allowsSyntheticReasoningContentForToolCalls = mkOpt t.bool "Synthetic reasoning content is allowed for tool calls.";
    requiresAssistantContentForToolCalls = mkOpt t.bool "Tool calls must include assistant content.";
    supportsToolChoice = mkOpt t.bool "Provider supports tool_choice.";
    supportsForcedToolChoice = mkOpt t.bool "Provider supports forcing a specific tool via tool_choice.";
    disableReasoningOnForcedToolChoice = mkOpt t.bool "Disable reasoning when tool choice is forced.";
    disableReasoningOnToolChoice = mkOpt t.bool "Disable reasoning whenever tool_choice is set.";
    disableReasoningWithTools = mkOpt t.bool "Disable reasoning whenever any tool is present in the request.";
    thinkingFormat = mkOpt (t.enum [
      "openai"
      "openrouter"
      "zai"
      "qwen"
      "qwen-chat-template"
    ]) "Wire format for thinking content.";
    qwenTemplateReasoningEffort = mkOpt t.bool "Send the chat_template_kwargs.reasoning_effort kwarg; set false to suppress it on strict local OpenAI-compat servers that reject unknown kwargs.";
    openRouterRouting = mkOpt routingType "OpenRouter provider routing.";
    vercelGatewayRouting = mkOpt routingType "Vercel AI Gateway provider routing.";
    extraBody = mkOpt yamlFormat.type "Extra fields merged into the request body.";
    supportsStrictMode = mkOpt t.bool "Provider supports strict tool schemas.";
    toolStrictMode = mkOpt (t.enum [
      "all_strict"
      "none"
    ]) "Strict-mode policy for tool schemas.";
    cacheControlFormat = mkOpt (t.enum [ "anthropic" ]) "Cache-control wire format.";
    streamIdleTimeoutMs = mkOpt num "Abort the stream after this many ms of idle (must be positive).";
    promptCacheSessionHeader = mkOpt t.str "Request header carrying the normalized prompt-cache key so the host keeps a conversation on the worker holding its cached prefix (e.g. xAI x-grok-conv-id); not sent when prompt caching is off. Declaring it turns the generic x-session-id off.";
    sessionHeader = mkOpt t.str "Request header carrying the conversation session id independent of prompt caching (e.g. LiteLLM x-litellm-session-id). Declaring it turns the generic x-session-id off.";
    supportsPromptCacheBreakpoints = mkOpt t.bool "Endpoint/model accepts OpenAI's explicit prompt_cache_breakpoint content markers and prompt_cache_options (default: the first-party model allowlist).";
    streamMarkupHealingPattern = mkOpt (t.enum [
      "kimi"
      "dsml"
      "qwen"
      "thinking"
    ]) "Markup-healing pattern applied to malformed streamed tool-call/thinking markup.";
    supportsLongPromptCacheRetention = mkOpt t.bool "Provider supports long prompt cache retention.";
    supportsReasoningParams = mkOpt t.bool "Provider accepts reasoning params.";
    supportsReasoningSummary = mkOpt t.bool "Provider returns reasoning summaries.";
    statefulResponses = mkOpt t.bool "Chain Responses requests via previous_response_id instead of resending the transcript (defaults on for official endpoints; PI_OPENAI_STATEFUL overrides).";
    alwaysSendMaxTokens = mkOpt t.bool "Always include max tokens in the request.";
    strictResponsesPairing = mkOpt t.bool "Enforce strict request/response message pairing (Responses API).";
    supportsImageDetailOriginal = mkOpt t.bool "Provider supports image detail: original.";
    supportsConfigurationUpdate = mkOpt t.bool "Provider supports Responses configuration-update requests.";
    supportsSteering = mkOpt t.bool "Accept mid-response steering input over the Codex WebSocket transport (gates providers.openaiLiveSteering).";
    stripImageInput = mkOpt t.bool "Strip image parts from requests to this provider/model.";
    neutralizeDeepseekSpecialTokens = mkOpt t.bool "Break DeepSeek chat-template special tokens quoted in outgoing message text so the encoder neither rejects nor parses them as token ids.";
    supportsContextManagement = mkOpt t.bool "Provider supports Anthropic context management (anthropic-messages).";
    supportsEagerToolInputStreaming = mkOpt t.bool "Allow Anthropic's per-tool eager_input_streaming flag.";
    allowAnthropicHeaderOverrides = mkOpt t.bool "Allow explicit Anthropic fingerprint headers to replace OAuth defaults on non-official endpoints.";
    requiresToolResultId = mkOpt t.bool "Tool results must carry the tool-use id (anthropic-messages).";
    replayUnsignedThinking = mkOpt t.bool "Replay unsigned thinking blocks (anthropic-messages).";
    bedrockMessagesApi = mkOpt t.bool "Fit anthropic-messages requests to Bedrock's Anthropic Messages API (drops tool strict and non-conforming metadata.user_id). Auto-detected from a Bedrock /anthropic baseUrl; set it for a proxy or reroute.";
    requiresThinkingPresence = mkOpt t.bool "Pad every assistant turn of a thinking-mode history with a thinking block (anthropic-messages), for a gateway model group that may fail over to a strict endpoint such as DeepSeek's Anthropic API (default false).";
    promptCacheMode = mkOpt (t.enum [
      "none"
      "automatic"
      "explicit"
    ]) "Bedrock prompt-cache mode.";
    promptCacheMinimumTokens = mkOpt num "Bedrock minimum tokens before prompt caching engages.";
    promptCacheMaximumCheckpoints = mkOpt num "Bedrock maximum prompt-cache checkpoints.";
    supportsThinkingBindingControls = mkOpt t.bool "Send thinking-binding controls (thinking.block_binding and its beta) on prefix-bound Claude models; false omits them for a Bedrock gateway or region that rejects them while keeping the local safeguards (default true).";
  };

  # OpenAICompatSchema — fields plus thinking-only overrides.
  compatType = subType (
    compatFields
    // {
      whenThinking = mkOpt (subType compatFields) "Compat overrides applied only while thinking is active.";
    }
  );

  thinkingType = subType {
    minLevel = mkOpt effortEnum "Legacy minimum thinking level (use efforts).";
    maxLevel = mkOpt effortEnum "Legacy maximum thinking level (use efforts).";
    mode = lib.mkOption {
      type = t.enum [
        "effort"
        "budget"
        "google-level"
        "anthropic-adaptive"
        "anthropic-budget-effort"
      ];
      description = "Thinking control mode.";
    };
    defaultLevel = mkOpt effortEnum "Default thinking level.";
    levels = mkOpt (t.listOf effortEnum) "Allowed thinking levels.";
    efforts = mkOpt (t.listOf effortEnum) "Ordered allowed thinking efforts (canonical; replaces minLevel/maxLevel/levels).";
    effortMap = mkOpt reasoningEffortMapType "Map effort levels to upstream reasoning values.";
    supportsDisplay = mkOpt t.bool "Model surfaces reasoning display output.";
    requiresEffort = mkOpt t.bool "Model requires an effort value; set false to let a supported local model explicitly disable thinking.";
  };

  # Cost block: required fields on a full model definition.
  modelCostType = t.submodule {
    options = {
      input = lib.mkOption {
        type = num;
        description = "Input token cost.";
      };
      output = lib.mkOption {
        type = num;
        description = "Output token cost.";
      };
      cacheRead = lib.mkOption {
        type = num;
        description = "Cache-read token cost.";
      };
      cacheWrite = lib.mkOption {
        type = num;
        description = "Cache-write token cost.";
      };
    };
  };

  # Cost block on an override: all fields optional.
  overrideCostType = subType {
    input = mkOpt num "Input token cost.";
    output = mkOpt num "Output token cost.";
    cacheRead = mkOpt num "Cache-read token cost.";
    cacheWrite = mkOpt num "Cache-write token cost.";
  };

  # Configured prompt-cache lifetimes (seconds), applied over catalog policy.
  promptCacheType = subType {
    short = mkOpt num "Short prompt-cache lifetime in seconds.";
    long = mkOpt num "Long prompt-cache lifetime in seconds.";
  };

  # Fields shared by model definitions and overrides.
  sharedModelOptions = costType: {
    name = mkOpt t.str "Display name.";
    reasoning = mkOpt t.bool "Whether the model reasons.";
    thinking = mkOpt thinkingType "Thinking control configuration.";
    input = mkOpt (t.listOf inputEnum) "Accepted input modalities.";
    imageInputDecoder = mkOpt (t.enum [ "stb" ]) "Decoder used for image inputs.";
    imageCountBudget = mkOpt t.ints.positive "Most images the host accepts per request (upstream default: 5); past it the oldest images are dropped.";
    tokenizer = mkOpt (t.enum [
      "claude-v3"
      "claude-v47"
      "claude-v5"
      "claude-v5-sonnet"
      "qwen3"
      "deepseek-v3"
      "kimi-k2"
      "glm5"
      "qwen2"
      "minimax"
      "llama4"
      "cl100k"
      "o200k"
      "gemma3"
      "gemma4"
      "gemini4"
    ]) "Tokenizer used for local token counting.";
    api = mkOpt modelApiEnum "API variant for this model; a runner API (e.g. openai-images) implies its kind.";
    kind = mkOpt kindEnum "Model kind; defaults to the api's kind (chat for chat transports) and must be one the api serves.";
    cost = mkOpt costType "Per-token cost.";
    promptCache = mkOpt promptCacheType "Prompt-cache lifetimes in seconds. Replaces the catalog lifetimes rather than merging with them (a short-only value does not inherit long), and an empty attrset disables cache warming for the model.";
    premiumMultiplier = mkOpt num "Premium request multiplier.";
    voice = mkOpt t.str "Speech runners: voice sent when the caller names none (gateways may reject a voiceless request).";
    speechFormats = mkOpt (t.listOf (
      t.enum [
        "mp3"
        "wav"
        "pcm"
        "opus"
        "aac"
        "flac"
      ]
    )) "Speech runners: the only output formats the endpoint returns (unset = any).";
    snapcompactShape = mkOpt snapcompactShapeType "Snapcompact frame shape for this model, replacing the model line's default; an explicit snapcompact.shape setting still wins.";
    contextWindow = mkOpt num "Context window size in tokens.";
    maxContextWindow = mkOpt t.ints.positive "Extended context window used when extended context is enabled (registry-only; must be no smaller than contextWindow).";
    maxTokens = mkOpt num "Maximum output tokens.";
    headers = mkOpt (t.attrsOf t.str) "Extra request headers.";
    compat = mkOpt compatType "OpenAI-compat quirk flags.";
    contextPromotionTarget = mkOpt t.str "Model id to promote to on context overflow.";
    omitMaxOutputTokens = mkOpt t.bool "Omit the max-output-tokens field from requests.";
    preferWebsockets = mkOpt t.bool "Prefer the WebSocket transport for this model where available.";
    supportsTools = mkOpt t.bool "Whether the model supports tool calls.";
    compactionModel = mkOpt t.str "Model id used to compact this model's context.";
    remoteCompaction = mkOpt remoteCompactionType "Remote compaction configuration for this model.";
  };

  modelType = subType (
    sharedModelOptions modelCostType
    // {
      id = lib.mkOption {
        type = t.str;
        description = "Model identifier as sent to the provider (required).";
      };
      baseUrl = mkOpt t.str "Per-model base URL override.";
    }
  );

  overrideType = subType (sharedModelOptions overrideCostType);

  providerType = subType {
    baseUrl = mkOpt t.str "Provider base URL.";
    apiKey = mkOpt t.str "API key, or the name of an env var holding it.";
    api = mkOpt apiEnum "API variant for this provider.";
    headers = mkOpt (t.attrsOf t.str) "Extra request headers.";
    compat = mkOpt compatType "OpenAI-compat quirk flags.";
    remoteCompaction = mkOpt remoteCompactionType "Remote compaction configuration for this provider.";
    authHeader = mkOpt t.bool "Send the key in a custom auth header.";
    auth = mkOpt (t.enum [
      "apiKey"
      "none"
      "oauth"
    ]) "Authentication scheme.";
    discovery = mkOpt (subType {
      type = lib.mkOption {
        type = t.enum [
          "ollama"
          "llama.cpp"
          "lm-studio"
          "openai-models-list"
          "proxy"
          "litellm"
          "openrouter"
          "apple-foundation-models"
        ];
        description = "Model discovery mechanism.";
      };
      timeoutMs = mkOpt num "Discovery request timeout in ms; upstream requires a positive finite number.";
      injectV1 = mkOpt t.bool "Inject /v1 into the discovery model-list URL (default true). Upstream accepts this only when discovery.type = \"openai-models-list\"; set false for gateways rooting their OpenAI-compatible surface at a versioned path.";
      advertisedReasoning = mkOpt t.bool "Build each model's thinking surface from the reasoning ladder its /v1/models row advertises (default true); set false to use the bundled catalog reference alone. Upstream accepts this only for openai-models-list, lm-studio and proxy discovery.";
    }) "Dynamic model discovery.";
    models = mkOpt (t.listOf modelType) "Explicit model definitions.";
    modelOverrides = mkOpt (t.attrsOf overrideType) "Per-model-id overrides.";
    disableStrictTools = mkOpt t.bool "Disable strict tool schemas for this provider.";
    guardrailIdentifier = mkOpt t.str "Amazon Bedrock Guardrail id or ARN attached to every Converse request under this provider.";
    guardrailVersion = mkOpt t.str "Bedrock guardrail version (upstream defaults to DRAFT when a guardrail is set).";
    guardrailTrace = mkOpt (t.enum [
      "enabled"
      "disabled"
      "enabled_full"
    ]) "Bedrock guardrail trace verbosity.";
    requestMetadata = mkOpt (t.attrsOf t.str) "Bedrock invocation-log tags attached to every Converse request under this provider (max 16 entries; keys/values limited to [a-zA-Z0-9\\s:_@$#=/+,-.]).";
    transport = mkOpt (t.enum [
      "pi-native"
    ]) "Streaming transport override (pi-native routes via the auth gateway).";
  };

in
{
  options.models = {
    providers = lib.mkOption {
      type = t.attrsOf providerType;
      default = { };
      description = "Custom model providers written to the selected profile's models.yml.";
    };
    providerIcons = lib.mkOption {
      type = t.attrsOf t.str;
      default = { };
      description = "Provider marks in Tern's pickers keyed by provider id: an icon name (e.g. cpu, provider:openai for another provider's logo) or a path to a picture (.png, .jpg, .ico, …).";
    };
  };

  mkFiles =
    {
      agentDir,
      artifactPrefix,
      config,
    }:
    let
      # `promptCache: {}` is meaningful upstream: it disables cache warming.
      rendered = pruneNullsKeeping [ "promptCache" ] {
        inherit (config.models) providers providerIcons;
      };
    in
    lib.optionalAttrs (rendered != { }) {
      "${agentDir}/models.yml".source = yamlFormat.generate "${artifactPrefix}-models.yml" rendered;
    };
}
