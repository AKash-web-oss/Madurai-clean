import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.49.8';

import {
  agentSchemas,
  assistantPrompt,
  autoAssignmentPrompt,
  cityInsightsPrompt,
  cleanlinessScorePrompt,
  complaintAnalysisPrompt,
  recyclingGuidancePrompt,
  routeOptimizationPrompt,
  smartBinPrompt,
  vendorMatchingPrompt,
} from './prompts.ts';

type JsonObject = Record<string, unknown>;

type CallerContext = {
  kind: 'user' | 'cron';
  userId?: string;
  role?: string;
};

const corsHeaders = {
  'Access-Control-Allow-Origin': Deno.env.get('AGENT_ALLOWED_ORIGIN')?.trim() || '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type, x-agent-cron-secret',
};

const openAiBaseUrl = Deno.env.get('OPENAI_BASE_URL')?.trim() || 'https://api.openai.com/v1/responses';
const openAiKey = Deno.env.get('OPENAI_API_KEY')?.trim() || '';
const openAiModel = Deno.env.get('OPENAI_MODEL')?.trim() || 'gpt-5.2';

const geminiKey = Deno.env.get('GEMINI_API_KEY')?.trim() || '';
const geminiModel = Deno.env.get('GEMINI_MODEL')?.trim() || 'gemini-3.5-flash';
const geminiBase = Deno.env.get('GEMINI_BASE_URL')?.trim() || 'https://generativelanguage.googleapis.com/v1beta/models';

const cronSecret = Deno.env.get('AGENT_CRON_SECRET')?.trim() || '';
const requestTimeoutMs = Number(Deno.env.get('AGENT_REQUEST_TIMEOUT_MS') ?? '25000');
const requestRetryCount = Number(Deno.env.get('AGENT_REQUEST_RETRIES') ?? '2');
const maxEventRetryCount = Number(Deno.env.get('AGENT_MAX_EVENT_RETRIES') ?? '3');

function json(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...corsHeaders,
      'Content-Type': 'application/json',
    },
  });
}

function objectOf(value: unknown): JsonObject {
  if (value && typeof value === 'object' && !Array.isArray(value)) {
    return value as JsonObject;
  }
  return {};
}

function asString(value: unknown, fallback = ''): string {
  if (typeof value === 'string') {
    return value;
  }
  if (value === null || value === undefined) {
    return fallback;
  }
  return String(value);
}

function asNumber(value: unknown, fallback = 0): number {
  if (typeof value === 'number' && Number.isFinite(value)) {
    return value;
  }
  const parsed = Number(value);
  return Number.isFinite(parsed) ? parsed : fallback;
}

function asInt(value: unknown, fallback = 0): number {
  return Math.round(asNumber(value, fallback));
}

function clamp(value: number, min: number, max: number): number {
  return Math.max(min, Math.min(max, value));
}

function sleep(ms: number): Promise<void> {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

function normalizePhone(value: unknown): string {
  return asString(value).replace(/[^0-9+]/g, '');
}

function requestSubject(request: Request, fallback: string): string {
  const forwardedFor = request.headers.get('x-forwarded-for')?.split(',')[0]?.trim();
  const realIp = request.headers.get('x-real-ip')?.trim();
  return forwardedFor || realIp || fallback;
}

async function fetchWithTimeout(
  input: string | URL,
  init: RequestInit,
  timeoutMs = requestTimeoutMs,
): Promise<Response> {
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), timeoutMs);
  try {
    return await fetch(input, {
      ...init,
      signal: controller.signal,
    });
  } finally {
    clearTimeout(timeout);
  }
}

async function fetchWithRetry(
  input: string | URL,
  init: RequestInit,
  timeoutMs = requestTimeoutMs,
): Promise<Response> {
  let lastResponse: Response | null = null;
  let lastError: unknown;
  for (let attempt = 0; attempt <= requestRetryCount; attempt += 1) {
    try {
      const response = await fetchWithTimeout(input, init, timeoutMs);
      if (response.ok || (response.status >= 400 && response.status < 500 && response.status !== 429)) {
        return response;
      }
      lastResponse = response;
    } catch (error) {
      lastError = error;
    }
    if (attempt < requestRetryCount) {
      await sleep(250 * (2 ** attempt));
    }
  }
  if (lastResponse) {
    return lastResponse;
  }
  throw lastError instanceof Error ? lastError : new Error('request failed');
}

function tryParseJsonObject(text: string): JsonObject | null {
  try {
    const parsed = JSON.parse(text);
    if (parsed && typeof parsed === 'object' && !Array.isArray(parsed)) {
      return parsed as JsonObject;
    }
    return null;
  } catch {
    return null;
  }
}

function extractFirstJsonObject(text: string): JsonObject | null {
  const direct = tryParseJsonObject(text);
  if (direct) {
    return direct;
  }
  const start = text.indexOf('{');
  const end = text.lastIndexOf('}');
  if (start < 0 || end <= start) {
    return null;
  }
  return tryParseJsonObject(text.slice(start, end + 1));
}

function cleanText(value: string): string {
  return value
    .toLowerCase()
    .replace(/[^a-z0-9\s]/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();
}

function jaccardSimilarity(a: string, b: string): number {
  const aTokens = new Set(cleanText(a).split(' ').filter((token) => token.length > 2));
  const bTokens = new Set(cleanText(b).split(' ').filter((token) => token.length > 2));
  if (aTokens.size === 0 || bTokens.size === 0) {
    return 0;
  }
  let intersection = 0;
  for (const token of aTokens) {
    if (bTokens.has(token)) {
      intersection += 1;
    }
  }
  const union = aTokens.size + bTokens.size - intersection;
  return union > 0 ? intersection / union : 0;
}

async function fetchImageInlineData(imageUrl: string): Promise<{ mimeType: string; data: string } | null> {
  try {
    const response = await fetchWithRetry(imageUrl, { method: 'GET' }, 10000);
    if (!response.ok) {
      return null;
    }
    const contentType = response.headers.get('content-type') || 'image/jpeg';
    const bytes = new Uint8Array(await response.arrayBuffer());
    let binary = '';
    for (let i = 0; i < bytes.length; i += 1) {
      binary += String.fromCharCode(bytes[i]);
    }
    return {
      mimeType: contentType,
      data: btoa(binary),
    };
  } catch {
    return null;
  }
}

async function callOpenAiStructured(opts: {
  prompt: string;
  schemaName: string;
  schema: JsonObject;
  imageUrl?: string | null;
}): Promise<JsonObject> {
  if (!openAiKey) {
    throw new Error('OPENAI_API_KEY is not configured');
  }

  const contentParts: JsonObject[] = [{ type: 'input_text', text: opts.prompt }];
  if (opts.imageUrl && opts.imageUrl.trim().length > 0) {
    contentParts.push({
      type: 'input_image',
      image_url: opts.imageUrl.trim(),
      detail: 'high',
    });
  }

  const response = await fetchWithRetry(openAiBaseUrl, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${openAiKey}`,
    },
    body: JSON.stringify({
      model: openAiModel,
      input: [
        {
          role: 'user',
          content: contentParts,
        },
      ],
      text: {
        format: {
          type: 'json_schema',
          name: opts.schemaName,
          schema: opts.schema,
          strict: true,
        },
      },
    }),
  });

  if (!response.ok) {
    const body = await response.text();
    throw new Error(`OpenAI request failed: ${response.status} ${body}`);
  }

  const parsed = objectOf(await response.json());
  const directText = asString(parsed.output_text, '').trim();
  if (directText) {
    const directObject = extractFirstJsonObject(directText);
    if (directObject) {
      return directObject;
    }
  }

  const outputs = Array.isArray(parsed.output) ? parsed.output : [];
  for (const output of outputs) {
    const message = objectOf(output);
    if (asString(message.type) !== 'message') {
      continue;
    }
    const content = Array.isArray(message.content) ? message.content : [];
    for (const item of content) {
      const block = objectOf(item);
      const text = asString(block.text, '');
      if (!text) {
        continue;
      }
      const maybeJson = extractFirstJsonObject(text);
      if (maybeJson) {
        return maybeJson;
      }
    }
  }

  throw new Error('OpenAI response did not contain a JSON object');
}

async function callGeminiStructured(opts: {
  prompt: string;
  schema: JsonObject;
  imageUrl?: string | null;
}): Promise<JsonObject> {
  if (!geminiKey) {
    throw new Error('GEMINI_API_KEY is not configured');
  }

  const parts: JsonObject[] = [{ text: opts.prompt }];
  if (opts.imageUrl && opts.imageUrl.trim().length > 0) {
    const imageInline = await fetchImageInlineData(opts.imageUrl.trim());
    if (imageInline) {
      parts.push({
        inline_data: {
          mime_type: imageInline.mimeType,
          data: imageInline.data,
        },
      });
    }
  }

  const url = `${geminiBase}/${encodeURIComponent(geminiModel)}:generateContent`;
  const response = await fetchWithRetry(url, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'x-goog-api-key': geminiKey,
    },
    body: JSON.stringify({
      contents: [{ parts }],
      generationConfig: {
        responseMimeType: 'application/json',
        responseJsonSchema: opts.schema,
      },
    }),
  });

  if (!response.ok) {
    const body = await response.text();
    throw new Error(`Gemini request failed: ${response.status} ${body}`);
  }

  const payload = objectOf(await response.json());
  const candidates = Array.isArray(payload.candidates) ? payload.candidates : [];
  const content = candidates.length > 0 ? objectOf(candidates[0]).content : undefined;
  const partsOut = Array.isArray(objectOf(content).parts) ? (objectOf(content).parts as unknown[]) : [];
  for (const part of partsOut) {
    const text = asString(objectOf(part).text, '').trim();
    if (!text) {
      continue;
    }
    const parsed = extractFirstJsonObject(text);
    if (parsed) {
      return parsed;
    }
  }
  throw new Error('Gemini response did not contain a JSON object');
}

async function runWithFallback(opts: {
  preferred: 'openai' | 'gemini';
  schemaName: string;
  schema: JsonObject;
  prompt: string;
  imageUrl?: string | null;
}): Promise<{ provider: string; output: JsonObject }> {
  if (opts.preferred === 'gemini') {
    try {
      return {
        provider: 'gemini',
        output: await callGeminiStructured({
          prompt: opts.prompt,
          schema: opts.schema,
          imageUrl: opts.imageUrl,
        }),
      };
    } catch {
      return {
        provider: 'openai',
        output: await callOpenAiStructured({
          prompt: opts.prompt,
          schemaName: opts.schemaName,
          schema: opts.schema,
          imageUrl: opts.imageUrl,
        }),
      };
    }
  }

  try {
    return {
      provider: 'openai',
      output: await callOpenAiStructured({
        prompt: opts.prompt,
        schemaName: opts.schemaName,
        schema: opts.schema,
        imageUrl: opts.imageUrl,
      }),
    };
  } catch {
    return {
      provider: 'gemini',
      output: await callGeminiStructured({
        prompt: opts.prompt,
        schema: opts.schema,
        imageUrl: opts.imageUrl,
      }),
    };
  }
}

async function logEvent(
  serviceClient: ReturnType<typeof createClient>,
  eventId: string | null,
  level: 'info' | 'warn' | 'error',
  message: string,
  metadata: JsonObject = {},
) {
  await serviceClient.from('agent_logs').insert({
    event_id: eventId,
    level,
    message,
    metadata,
  });
}

async function createRunRow(
  serviceClient: ReturnType<typeof createClient>,
  data: {
    eventId: string;
    agentName: string;
    provider: string;
    model: string;
    status: 'success' | 'failed' | 'skipped';
    confidence?: number;
    inputPayload?: JsonObject;
    outputPayload?: JsonObject;
    errorMessage?: string | null;
  },
) {
  await serviceClient.from('agent_runs').insert({
    event_id: data.eventId,
    agent_name: data.agentName,
    provider: data.provider,
    model: data.model,
    status: data.status,
    confidence: data.confidence ?? null,
    input_payload: data.inputPayload ?? {},
    output_payload: data.outputPayload ?? {},
    error_message: data.errorMessage ?? null,
    finished_at: new Date().toISOString(),
  });
}

async function enforceRateLimit(
  serviceClient: ReturnType<typeof createClient>,
  opts: {
    subject: string;
    action: string;
    limit: number;
    windowSeconds: number;
  },
) {
  const windowMs = opts.windowSeconds * 1000;
  const bucketStart = new Date(Math.floor(Date.now() / windowMs) * windowMs).toISOString();
  try {
    const { data, error } = await serviceClient.rpc('increment_agent_rate_limit', {
      p_subject: opts.subject,
      p_action: opts.action,
      p_bucket_start: bucketStart,
      p_limit: opts.limit,
    });
    if (error) {
      console.warn(`rate limit check skipped: ${error.message}`);
      return;
    }
    const result = objectOf(data);
    if (result.allowed === false) {
      throw new Error(`Rate limit exceeded for ${opts.action}. Try again later.`);
    }
  } catch (error) {
    if (error instanceof Error && error.message.startsWith('Rate limit exceeded')) {
      throw error;
    }
    console.warn(`rate limit check failed open: ${error instanceof Error ? error.message : 'unknown error'}`);
  }
}

async function readAgentCache(
  serviceClient: ReturnType<typeof createClient>,
  cacheKey: string,
): Promise<JsonObject | null> {
  try {
    const { data, error } = await serviceClient
      .from('agent_cache')
      .select('payload, expires_at')
      .eq('cache_key', cacheKey)
      .maybeSingle();
    if (error || !data) {
      return null;
    }
    const row = objectOf(data);
    const expiresAt = Date.parse(asString(row.expires_at));
    if (!Number.isFinite(expiresAt) || expiresAt <= Date.now()) {
      return null;
    }
    return objectOf(row.payload);
  } catch (error) {
    console.warn(`agent cache read skipped: ${error instanceof Error ? error.message : 'unknown error'}`);
    return null;
  }
}

async function writeAgentCache(
  serviceClient: ReturnType<typeof createClient>,
  opts: {
    cacheKey: string;
    cacheScope: string;
    payload: JsonObject;
    ttlSeconds: number;
  },
) {
  try {
    await serviceClient.from('agent_cache').upsert({
      cache_key: opts.cacheKey,
      cache_scope: opts.cacheScope,
      payload: opts.payload,
      expires_at: new Date(Date.now() + opts.ttlSeconds * 1000).toISOString(),
      updated_at: new Date().toISOString(),
    });
  } catch (error) {
    console.warn(`agent cache write skipped: ${error instanceof Error ? error.message : 'unknown error'}`);
  }
}

async function createSyntheticEvent(
  serviceClient: ReturnType<typeof createClient>,
  data: {
    eventType: string;
    sourceApp: string;
    sourceRef: string;
    actorProfileId?: string | null;
    complaintId?: string | null;
    payload?: JsonObject;
  },
): Promise<string> {
  const { data: inserted, error } = await serviceClient
    .from('agent_events')
    .insert({
      event_type: data.eventType,
      source_app: data.sourceApp,
      source_ref: data.sourceRef,
      actor_profile_id: data.actorProfileId ?? null,
      complaint_id: data.complaintId ?? null,
      payload: data.payload ?? {},
      status: 'completed',
      processed_at: new Date().toISOString(),
    })
    .select('id')
    .single();
  if (error || !inserted) {
    throw new Error(error?.message ?? 'Failed to create agent event');
  }
  return asString(objectOf(inserted).id);
}

async function loadAssistantMemory(
  serviceClient: ReturnType<typeof createClient>,
  scopeKey: string,
): Promise<JsonObject> {
  const { data, error } = await serviceClient
    .from('agent_memory')
    .select('memory_value')
    .eq('memory_scope', 'assistant')
    .eq('scope_key', scopeKey)
    .eq('memory_key', 'conversation')
    .maybeSingle();
  if (error || !data) {
    return {};
  }
  return objectOf(objectOf(data).memory_value);
}

async function rememberAssistantTurn(
  serviceClient: ReturnType<typeof createClient>,
  data: {
    scopeKey: string;
    question: string;
    answer: JsonObject;
    agentName: string;
  },
) {
  const current = await loadAssistantMemory(serviceClient, data.scopeKey);
  const turns = Array.isArray(current.turns) ? current.turns : [];
  const nextTurns = [
    ...turns.slice(-7),
    {
      question: data.question,
      answer: asString(data.answer.answer),
      at: new Date().toISOString(),
    },
  ];
  await serviceClient.from('agent_memory').upsert(
    {
      memory_scope: 'assistant',
      scope_key: data.scopeKey,
      memory_key: 'conversation',
      memory_value: { turns: nextTurns },
      importance: 0.62,
      updated_by_agent: data.agentName,
      updated_at: new Date().toISOString(),
    },
    { onConflict: 'memory_scope,scope_key,memory_key' },
  );
}

async function resolveCaller(
  request: Request,
  supabaseUrl: string,
  anonKey: string,
): Promise<CallerContext | null> {
  const cronHeader = request.headers.get('x-agent-cron-secret')?.trim() ?? '';
  if (cronSecret && cronHeader && cronHeader === cronSecret) {
    return { kind: 'cron' };
  }

  const authHeader = request.headers.get('Authorization')?.trim() ?? '';
  if (!authHeader.startsWith('Bearer ')) {
    return null;
  }
  const accessToken = authHeader.slice('Bearer '.length).trim();
  if (!accessToken) {
    return null;
  }

  const client = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: `Bearer ${accessToken}` } },
    auth: { persistSession: false },
  });
  const { data: userData, error: userError } = await client.auth.getUser();
  if (userError || !userData.user) {
    return null;
  }

  const { data: profile, error: profileError } = await client
    .from('profiles')
    .select('id, role, status')
    .eq('id', userData.user.id)
    .maybeSingle();
  if (profileError || !profile) {
    return null;
  }

  if (asString(profile.status) !== 'active') {
    return null;
  }

  return {
    kind: 'user',
    userId: asString(profile.id),
    role: asString(profile.role),
  };
}

async function resolveGuestComplaintAccess(
  serviceClient: ReturnType<typeof createClient>,
  complaintId: string,
  phone: string,
): Promise<{ detailsVisible: boolean; phoneVerified: boolean }> {
  if (!complaintId) {
    throw new Error('complaint_id is required');
  }

  const { data: access, error } = await serviceClient
    .from('guest_complaint_access')
    .select('phone, requires_phone_verification, phone_verified_at')
    .eq('complaint_id', complaintId)
    .maybeSingle();
  if (error || !access) {
    throw new Error('Guest complaint access not found');
  }

  const accessObj = objectOf(access);
  const expectedPhone = normalizePhone(accessObj.phone);
  const suppliedPhone = normalizePhone(phone);
  if (expectedPhone && expectedPhone !== suppliedPhone) {
    throw new Error('Phone number does not match complaint record');
  }

  const requiresPhone = accessObj.requires_phone_verification === true;
  const phoneVerified = Boolean(accessObj.phone_verified_at);
  return {
    detailsVisible: !requiresPhone || phoneVerified,
    phoneVerified,
  };
}

async function handleGuestComplaintReports(
  serviceClient: ReturnType<typeof createClient>,
  body: JsonObject,
): Promise<JsonObject> {
  const complaintId = asString(body.complaint_id).trim();
  const access = await resolveGuestComplaintAccess(
    serviceClient,
    complaintId,
    asString(body.phone),
  );
  if (!access.detailsVisible) {
    return {
      complaint_id: complaintId,
      details_visible: false,
      phone_verified: access.phoneVerified,
      reports: [],
    };
  }

  const { data: reports, error } = await serviceClient
    .from('agent_reports')
    .select('id, complaint_id, target_profile_id, report_type, source_agent, confidence, payload, created_at')
    .eq('complaint_id', complaintId)
    .order('created_at', { ascending: false })
    .limit(30);
  if (error) {
    throw new Error(error.message);
  }

  return {
    complaint_id: complaintId,
    details_visible: true,
    phone_verified: access.phoneVerified,
    reports: reports ?? [],
  };
}

async function handleGuestComplaintProcessing(
  serviceClient: ReturnType<typeof createClient>,
  body: JsonObject,
): Promise<JsonObject> {
  const complaintId = asString(body.complaint_id).trim();
  const access = await resolveGuestComplaintAccess(
    serviceClient,
    complaintId,
    asString(body.phone),
  );

  const { data: existingEvents } = await serviceClient
    .from('agent_events')
    .select('*')
    .eq('complaint_id', complaintId)
    .eq('event_type', 'complaint_created')
    .in('status', ['queued', 'failed'])
    .order('created_at', { ascending: true })
    .limit(1);

  let event = ((existingEvents as JsonObject[] | null) ?? [])[0];
  if (!event) {
    const { data: inserted, error } = await serviceClient
      .from('agent_events')
      .insert({
        event_type: 'complaint_created',
        source_app: 'madu_clean',
        source_ref: 'guest.agent-runtime.process_complaint',
        complaint_id: complaintId,
        payload: { complaint_id: complaintId, guest: true },
        status: 'queued',
      })
      .select('*')
      .single();
    if (error || !inserted) {
      throw new Error(error?.message ?? 'Failed to enqueue guest complaint');
    }
    event = objectOf(inserted);
  }

  const synchronous = body.synchronous !== false;
  if (!synchronous) {
    return {
      event_id: asString(event.id),
      status: 'queued',
      details_visible: access.detailsVisible,
    };
  }

  const outcome = await processEvent(serviceClient, event);
  return {
    event_id: asString(event.id),
    status: 'completed',
    details_visible: access.detailsVisible,
    outcome: access.detailsVisible ? outcome : {},
  };
}

async function handleGuestAssistant(
  serviceClient: ReturnType<typeof createClient>,
  body: JsonObject,
): Promise<JsonObject> {
  const question = asString(body.question).trim();
  const sessionId = asString(body.session_id).trim().slice(0, 120);
  if (!question) {
    throw new Error('question is required');
  }
  if (!sessionId) {
    throw new Error('session_id is required');
  }

  const context: JsonObject = {
    role: 'guest_citizen',
    question,
    ...objectOf(body.context),
  };
  const complaintId = asString(body.complaint_id).trim();
  if (complaintId) {
    const access = await resolveGuestComplaintAccess(
      serviceClient,
      complaintId,
      asString(body.phone),
    );
    context.complaint_id = complaintId;
    context.complaint_details_visible = access.detailsVisible;
    if (access.detailsVisible) {
      const reports = await handleGuestComplaintReports(serviceClient, body);
      context.agent_reports = reports.reports;
    }
  }

  const scopeKey = `guest:${sessionId}`;
  context.assistant_memory = await loadAssistantMemory(serviceClient, scopeKey);

  const eventId = await createSyntheticEvent(serviceClient, {
    eventType: 'guest_citizen_assistant',
    sourceApp: 'madu_clean',
    sourceRef: 'agent-runtime.guest_assistant',
    payload: { session_id: sessionId, question },
  });

  const llm = await runWithFallback({
    preferred: 'openai',
    schemaName: 'assistant_response',
    schema: agentSchemas.assistant as unknown as JsonObject,
    prompt: assistantPrompt('citizen', question, context),
  });
  const confidence = clamp(asNumber(llm.output.confidence, 0.7), 0, 1);

  await createRunRow(serviceClient, {
    eventId,
    agentName: 'guest_citizen_assistant_agent',
    provider: llm.provider,
    model: llm.provider === 'gemini' ? geminiModel : openAiModel,
    status: 'success',
    confidence,
    inputPayload: context,
    outputPayload: llm.output,
  });
  await rememberAssistantTurn(serviceClient, {
    scopeKey,
    question,
    answer: llm.output,
    agentName: 'guest_citizen_assistant_agent',
  });

  return {
    assistant: 'citizen',
    provider: llm.provider,
    confidence,
    response: llm.output,
  };
}

async function processComplaintCreatedEvent(
  serviceClient: ReturnType<typeof createClient>,
  event: JsonObject,
): Promise<JsonObject> {
  const eventId = asString(event.id);
  const complaintId = asString(event.complaint_id);
  if (!complaintId) {
    throw new Error('complaint_created event missing complaint_id');
  }

  const { data: complaint, error: complaintError } = await serviceClient
    .from('complaints')
    .select('id, civilian_id, category, title, description, address, ward, latitude, longitude, photo_url, priority, status')
    .eq('id', complaintId)
    .maybeSingle();
  if (complaintError || !complaint) {
    throw new Error(`Complaint not found: ${complaintError?.message ?? complaintId}`);
  }

  const complaintObj = objectOf(complaint);
  const { data: previousRows } = await serviceClient
    .from('complaints')
    .select('id, title, description, ward, latitude, longitude, created_at')
    .neq('id', complaintId)
    .eq('ward', asString(complaintObj.ward))
    .order('created_at', { ascending: false })
    .limit(40);

  let heuristicDuplicate = 0;
  let heuristicDuplicateId: string | null = null;
  const currentText = `${asString(complaintObj.title)} ${asString(complaintObj.description)}`.trim();
  const currentLat = asNumber(complaintObj.latitude, 0);
  const currentLng = asNumber(complaintObj.longitude, 0);

  for (const row of (previousRows as JsonObject[] | null) ?? []) {
    const rowText = `${asString(row.title)} ${asString(row.description)}`.trim();
    const textSimilarity = jaccardSimilarity(currentText, rowText);
    const latDelta = Math.abs(currentLat - asNumber(row.latitude, currentLat));
    const lngDelta = Math.abs(currentLng - asNumber(row.longitude, currentLng));
    const locationFactor = clamp(1 - (latDelta + lngDelta) * 110, 0, 1);
    const score = clamp((textSimilarity * 0.75) + (locationFactor * 0.25), 0, 1);
    if (score > heuristicDuplicate) {
      heuristicDuplicate = score;
      heuristicDuplicateId = asString(row.id);
    }
  }

  const analysisContext = {
    complaint: complaintObj,
    heuristic_duplicate_probability: heuristicDuplicate,
    heuristic_duplicate_match_id: heuristicDuplicateId,
  };
  const analysisPrompt = complaintAnalysisPrompt(analysisContext);
  const analysisResult = await runWithFallback({
    preferred: 'gemini',
    schemaName: 'complaint_analysis',
    schema: agentSchemas.complaintAnalysis as unknown as JsonObject,
    prompt: analysisPrompt,
    imageUrl: asString(complaintObj.photo_url, ''),
  });

  const analysisOutput = analysisResult.output;
  const duplicateProbability = clamp(
    Math.max(asNumber(analysisOutput.duplicate_probability, 0), heuristicDuplicate),
    0,
    1,
  );
  const analysisConfidence = clamp(asNumber(analysisOutput.confidence, 0.65), 0, 1);

  await createRunRow(serviceClient, {
    eventId,
    agentName: 'complaint_analysis_agent',
    provider: analysisResult.provider,
    model: analysisResult.provider === 'gemini' ? geminiModel : openAiModel,
    status: 'success',
    confidence: analysisConfidence,
    inputPayload: analysisContext,
    outputPayload: analysisOutput,
  });

  await serviceClient
    .from('complaints')
    .update({
      ai_waste_type: asString(analysisOutput.waste_type, asString(complaintObj.category)),
      ai_severity: asString(analysisOutput.severity, 'medium'),
      ai_urgency: asString(analysisOutput.urgency, asString(complaintObj.priority, 'medium')),
      ai_duplicate_probability: duplicateProbability,
      ai_confidence: analysisConfidence,
      ai_recommended_action: asString(analysisOutput.recommended_action, 'Dispatch nearest worker'),
      ai_last_processed_at: new Date().toISOString(),
      ai_metadata: {
        complaint_analysis: analysisOutput,
        heuristic_duplicate_probability: heuristicDuplicate,
      },
    })
    .eq('id', complaintId);

  await serviceClient.from('agent_reports').insert({
    complaint_id: complaintId,
    target_profile_id: complaintObj.civilian_id,
    report_type: 'complaint_analysis',
    source_agent: 'complaint_analysis_agent',
    confidence: analysisConfidence,
    payload: analysisOutput,
  });

  const { data: workerRows } = await serviceClient
    .from('worker_profiles')
    .select('profile_id, department, zone, worker_code');
  let workers = ((workerRows as JsonObject[] | null) ?? []).map((row) => ({
    worker_id: asString(row.profile_id),
    department: asString(row.department),
    zone: asString(row.zone),
    worker_code: asString(row.worker_code),
    open_workload: 0,
  }));

  if (workers.length > 0) {
    const workerIds = workers.map((worker) => worker.worker_id);
    const { data: activeWorkerProfiles } = await serviceClient
      .from('profiles')
      .select('id')
      .in('id', workerIds)
      .eq('role', 'worker')
      .eq('status', 'active');
    const activeWorkerIds = new Set(
      ((activeWorkerProfiles as JsonObject[] | null) ?? []).map((row) => asString(row.id)),
    );
    workers = workers.filter((worker) => activeWorkerIds.has(worker.worker_id));
  }

  if (workers.length > 0) {
    const workerIds = workers.map((worker) => worker.worker_id);
    const { data: activeComplaints } = await serviceClient
      .from('complaints')
      .select('assigned_worker_id, status')
      .in('assigned_worker_id', workerIds)
      .in('status', ['submitted', 'reviewed', 'assigned', 'in_progress']);
    for (const row of (activeComplaints as JsonObject[] | null) ?? []) {
      const workerId = asString(row.assigned_worker_id);
      const target = workers.find((worker) => worker.worker_id === workerId);
      if (target) {
        target.open_workload += 1;
      }
    }
  }

  let selectedWorker = workers
    .slice()
    .sort((a, b) => a.open_workload - b.open_workload)[0]?.worker_id ?? null;
  let assignmentReason = selectedWorker ? 'Lowest open workload (heuristic)' : 'No eligible worker';
  let responseMinutes = selectedWorker ? 90 : 240;
  let assignmentConfidence = selectedWorker ? 0.62 : 0.35;
  let assignmentProvider = 'heuristic';

  if (workers.length > 0) {
    const assignmentContext = {
      complaint_id: complaintId,
      ward: asString(complaintObj.ward),
      priority: asString(analysisOutput.urgency, asString(complaintObj.priority)),
      workers,
    };
    try {
      const assignmentResult = await runWithFallback({
        preferred: 'openai',
        schemaName: 'auto_assignment',
        schema: agentSchemas.autoAssignment as unknown as JsonObject,
        prompt: autoAssignmentPrompt(assignmentContext),
      });
      const candidateWorker = asString(assignmentResult.output.assigned_worker, '');
      if (candidateWorker && workers.some((worker) => worker.worker_id === candidateWorker)) {
        selectedWorker = candidateWorker;
      }
      assignmentReason = asString(assignmentResult.output.reason, assignmentReason);
      responseMinutes = clamp(asInt(assignmentResult.output.estimated_response_minutes, responseMinutes), 5, 720);
      assignmentConfidence = clamp(asNumber(assignmentResult.output.confidence, assignmentConfidence), 0, 1);
      assignmentProvider = assignmentResult.provider;

      await createRunRow(serviceClient, {
        eventId,
        agentName: 'auto_assignment_agent',
        provider: assignmentProvider,
        model: assignmentProvider === 'gemini' ? geminiModel : openAiModel,
        status: 'success',
        confidence: assignmentConfidence,
        inputPayload: assignmentContext,
        outputPayload: assignmentResult.output,
      });
    } catch (error) {
      await createRunRow(serviceClient, {
        eventId,
        agentName: 'auto_assignment_agent',
        provider: 'fallback',
        model: 'heuristic',
        status: 'failed',
        confidence: assignmentConfidence,
        inputPayload: { workers: workers.length },
        outputPayload: {},
        errorMessage: error instanceof Error ? error.message : 'assignment model failed',
      });
      await logEvent(serviceClient, eventId, 'warn', 'auto_assignment_agent failed, heuristic used');
    }
  }

  if (selectedWorker) {
    await serviceClient
      .from('complaints')
      .update({
        assigned_worker_id: selectedWorker,
        status: asString(complaintObj.status) === 'submitted' ? 'assigned' : asString(complaintObj.status),
        ai_assigned_reason: assignmentReason,
        ai_estimated_response_minutes: responseMinutes,
        ai_last_processed_at: new Date().toISOString(),
      })
      .eq('id', complaintId);
  }

  await serviceClient.from('agent_reports').insert({
    complaint_id: complaintId,
    report_type: 'auto_assignment',
    source_agent: 'auto_assignment_agent',
    confidence: assignmentConfidence,
    payload: {
      assigned_worker: selectedWorker,
      reason: assignmentReason,
      estimated_response_minutes: responseMinutes,
      provider: assignmentProvider,
    },
  });

  const wasteType = asString(analysisOutput.waste_type);
  const vendorMatchByWaste: Record<string, string[]> = {
    food_waste: ['pig', 'fodder', 'food'],
    vegetable_waste: ['compost', 'bio', 'organic'],
    plastic: ['plastic', 'recycle'],
    metal: ['scrap', 'metal', 'recycle'],
    mixed_waste: ['recycle', 'waste'],
  };
  const vendorKeywords = vendorMatchByWaste[wasteType] ?? ['recycle', 'waste'];

  const { data: vendorRows } = await serviceClient
    .from('vendor_profiles')
    .select('profile_id, business_name, business_type, ward, verification_status')
    .eq('verification_status', 'verified');
  const vendors = (vendorRows as JsonObject[] | null) ?? [];

  let selectedVendor: string | null = null;
  let vendorReason = 'No verified vendor matched';
  let vendorConfidence = 0.4;
  if (vendors.length > 0) {
    const ranked = vendors
      .map((vendor) => {
        const name = cleanText(asString(vendor.business_name));
        const type = cleanText(asString(vendor.business_type));
        const wardScore = asString(vendor.ward) === asString(complaintObj.ward) ? 0.2 : 0;
        const keywordScore = vendorKeywords.some((keyword) => name.includes(keyword) || type.includes(keyword)) ? 0.7 : 0.2;
        return {
          id: asString(vendor.profile_id),
          score: keywordScore + wardScore,
          ward: asString(vendor.ward),
          business_name: asString(vendor.business_name),
          business_type: asString(vendor.business_type),
        };
      })
      .sort((a, b) => b.score - a.score);

    selectedVendor = ranked[0]?.id ?? null;
    vendorReason = selectedVendor
      ? `Matched by waste category (${wasteType || 'other'}) and ward preference`
      : vendorReason;
    vendorConfidence = selectedVendor ? clamp(ranked[0].score / 1.2, 0.45, 0.92) : vendorConfidence;

    const vendorContext = {
      complaint_id: complaintId,
      waste_type: wasteType,
      candidate_vendors: ranked.slice(0, 10),
    };
    try {
      const vendorResult = await runWithFallback({
        preferred: 'openai',
        schemaName: 'vendor_matching',
        schema: agentSchemas.vendorMatching as unknown as JsonObject,
        prompt: vendorMatchingPrompt(vendorContext),
      });
      const candidateVendor = asString(vendorResult.output.assigned_vendor);
      if (candidateVendor && ranked.some((item) => item.id === candidateVendor)) {
        selectedVendor = candidateVendor;
      }
      vendorReason = asString(vendorResult.output.reason, vendorReason);
      vendorConfidence = clamp(asNumber(vendorResult.output.confidence, vendorConfidence), 0, 1);

      await createRunRow(serviceClient, {
        eventId,
        agentName: 'vendor_matching_agent',
        provider: vendorResult.provider,
        model: vendorResult.provider === 'gemini' ? geminiModel : openAiModel,
        status: 'success',
        confidence: vendorConfidence,
        inputPayload: vendorContext,
        outputPayload: vendorResult.output,
      });
    } catch (error) {
      await createRunRow(serviceClient, {
        eventId,
        agentName: 'vendor_matching_agent',
        provider: 'fallback',
        model: 'heuristic',
        status: 'failed',
        confidence: vendorConfidence,
        inputPayload: { waste_type: wasteType },
        outputPayload: {},
        errorMessage: error instanceof Error ? error.message : 'vendor model failed',
      });
    }
  }

  if (selectedVendor) {
    await serviceClient
      .from('complaints')
      .update({
        assigned_vendor_id: selectedVendor,
        ai_last_processed_at: new Date().toISOString(),
      })
      .eq('id', complaintId);
  }

  await serviceClient.from('agent_reports').insert({
    complaint_id: complaintId,
    report_type: 'vendor_matching',
    source_agent: 'vendor_matching_agent',
    confidence: vendorConfidence,
    payload: {
      assigned_vendor: selectedVendor,
      reason: vendorReason,
      recommended_pickup_window: 'within 6 hours',
    },
  });

  const recyclingFallback = {
    answer: selectedVendor
      ? 'Segregate this waste safely and keep it ready for verified vendor pickup.'
      : 'Segregate this waste safely and use the recommended municipal disposal path.',
    steps: [
      'Keep wet, dry, and hazardous waste separate.',
      'Use a clean bag or container before handover.',
      'Do not burn or dump the waste in open areas.',
    ],
    safety_notes: asString(analysisOutput.severity) === 'critical'
      ? ['Avoid direct contact and wait for field staff if the waste is hazardous.']
      : ['Wash hands after handling waste.'],
    vendor_tip: selectedVendor
      ? `A verified vendor was matched. Pickup recommendation: ${vendorReason}`
      : 'No verified vendor is currently matched for this complaint.',
    confidence: 0.66,
  };
  let recyclingOutput: JsonObject = recyclingFallback;
  let recyclingConfidence = 0.66;
  try {
    const recycling = await runWithFallback({
      preferred: 'gemini',
      schemaName: 'recycling_guidance',
      schema: agentSchemas.recyclingGuidance as unknown as JsonObject,
      prompt: recyclingGuidancePrompt({
        complaint: complaintObj,
        waste_type: wasteType,
        severity: asString(analysisOutput.severity),
        recommended_action: asString(analysisOutput.recommended_action),
        assigned_vendor: selectedVendor,
        vendor_reason: vendorReason,
      }),
    });
    recyclingOutput = recycling.output;
    recyclingConfidence = clamp(asNumber(recycling.output.confidence, recyclingConfidence), 0, 1);
    await createRunRow(serviceClient, {
      eventId,
      agentName: 'recycling_assistant_agent',
      provider: recycling.provider,
      model: recycling.provider === 'gemini' ? geminiModel : openAiModel,
      status: 'success',
      confidence: recyclingConfidence,
      inputPayload: { complaint_id: complaintId, waste_type: wasteType },
      outputPayload: recycling.output,
    });
  } catch (error) {
    await createRunRow(serviceClient, {
      eventId,
      agentName: 'recycling_assistant_agent',
      provider: 'fallback',
      model: 'heuristic',
      status: 'failed',
      confidence: recyclingConfidence,
      inputPayload: { complaint_id: complaintId, waste_type: wasteType },
      outputPayload: recyclingFallback,
      errorMessage: error instanceof Error ? error.message : 'recycling guidance model failed',
    });
  }

  await serviceClient.from('agent_reports').insert({
    complaint_id: complaintId,
    target_profile_id: complaintObj.civilian_id,
    report_type: 'recycling_guidance',
    source_agent: 'recycling_assistant_agent',
    confidence: recyclingConfidence,
    payload: recyclingOutput,
  });

  const recyclableWaste = ['food_waste', 'vegetable_waste', 'plastic', 'metal'].includes(wasteType);
  const impactScore = clamp(
    35 +
      (recyclableWaste ? 25 : 0) +
      (selectedVendor ? 20 : 0) +
      (asString(analysisOutput.urgency) === 'urgent' ? 15 : 0),
    0,
    100,
  );
  const communityInsights = {
    impact_score: impactScore,
    badge_earned: impactScore >= 75 ? 'Eco Warrior' : impactScore >= 55 ? 'Green Citizen' : 'Clean City Helper',
    co2_saved_kg: Number((impactScore * 0.08).toFixed(2)),
    community_rank_boost: Math.floor(impactScore / 10),
    ops_triggered: asString(analysisOutput.urgency) === 'urgent' || asString(analysisOutput.severity) === 'critical',
    recommendations: [
      selectedVendor ? 'Coordinate pickup with the matched vendor.' : 'Wait for municipal assignment updates.',
      'Share the complaint ID with neighbours only when follow-up is needed.',
    ],
  };

  await createRunRow(serviceClient, {
    eventId,
    agentName: 'community_insights_agent',
    provider: 'heuristic',
    model: 'impact-score-v1',
    status: 'success',
    confidence: 0.7,
    inputPayload: { complaint_id: complaintId, waste_type: wasteType },
    outputPayload: communityInsights,
  });
  await serviceClient.from('agent_reports').insert({
    complaint_id: complaintId,
    target_profile_id: complaintObj.civilian_id,
    report_type: 'community_insights',
    source_agent: 'community_insights_agent',
    confidence: 0.7,
    payload: communityInsights,
  });

  if (asString(analysisOutput.urgency) === 'urgent') {
    await serviceClient.from('agent_tasks').insert({
      task_type: 'urgent_response',
      source_agent: 'admin_copilot_agent',
      complaint_id: complaintId,
      assigned_worker_id: selectedWorker,
      assigned_vendor_id: selectedVendor,
      ward: asString(complaintObj.ward),
      priority: 'high',
      title: `Urgent complaint response ${complaintId}`,
      detail: asString(analysisOutput.recommended_action, 'Immediate field response required'),
      due_at: new Date(Date.now() + responseMinutes * 60 * 1000).toISOString(),
      metadata: {
        ai_severity: asString(analysisOutput.severity),
        ai_urgency: asString(analysisOutput.urgency),
      },
    });
  }

  return {
    complaint_id: complaintId,
    waste_type: asString(analysisOutput.waste_type),
    severity: asString(analysisOutput.severity),
    urgency: asString(analysisOutput.urgency),
    duplicate_probability: duplicateProbability,
    recommended_action: asString(analysisOutput.recommended_action),
    assigned_worker: selectedWorker,
    assignment_reason: assignmentReason,
    estimated_response_minutes: responseMinutes,
    assigned_vendor: selectedVendor,
    vendor_reason: vendorReason,
  };
}

async function processRouteOptimization(
  serviceClient: ReturnType<typeof createClient>,
  event: JsonObject,
): Promise<JsonObject> {
  const eventId = asString(event.id);
  const payload = objectOf(event.payload);
  let targetWorkerId = asString(payload.worker_id).trim();
  if (!targetWorkerId) {
    const actorId = asString(event.actor_profile_id).trim();
    if (actorId) {
      const { data: actorProfile } = await serviceClient
        .from('profiles')
        .select('id, role')
        .eq('id', actorId)
        .maybeSingle();
      if (asString(objectOf(actorProfile).role) === 'worker') {
        targetWorkerId = actorId;
      }
    }
  }

  let openComplaintQuery = serviceClient
    .from('complaints')
    .select('id, assigned_worker_id, priority, ai_urgency, ward, latitude, longitude')
    .not('assigned_worker_id', 'is', null)
    .in('status', ['assigned', 'in_progress', 'reviewed', 'submitted']);
  if (targetWorkerId) {
    openComplaintQuery = openComplaintQuery.eq('assigned_worker_id', targetWorkerId);
  }
  const { data: openComplaints } = await openComplaintQuery;

  const rows = (openComplaints as JsonObject[] | null) ?? [];
  const grouped = new Map<string, JsonObject[]>();
  for (const row of rows) {
    const workerId = asString(row.assigned_worker_id);
    if (!workerId) {
      continue;
    }
    const items = grouped.get(workerId) ?? [];
    items.push(row);
    grouped.set(workerId, items);
  }

  const outputs: JsonObject[] = [];
  for (const [workerId, complaints] of grouped.entries()) {
    const sorted = complaints
      .slice()
      .sort((a, b) => {
        const urgencyOrder = { urgent: 4, high: 3, medium: 2, low: 1 };
        const aUrgency = urgencyOrder[asString(a.ai_urgency, asString(a.priority, 'medium')) as keyof typeof urgencyOrder] ?? 2;
        const bUrgency = urgencyOrder[asString(b.ai_urgency, asString(b.priority, 'medium')) as keyof typeof urgencyOrder] ?? 2;
        return bUrgency - aUrgency;
      });

    const routeOrder = sorted.map((item, index) => ({
      complaint_id: asString(item.id),
      rank: index + 1,
      eta_minutes: 20 + (index * 25),
    }));

    const routeContext = {
      worker_id: workerId,
      complaints: routeOrder,
      traffic_proxy: 'moderate',
    };

    let routeSummary = 'Prioritized urgent and high complaints first.';
    let confidence = 0.66;
    try {
      const llm = await runWithFallback({
        preferred: 'openai',
        schemaName: 'route_optimization',
        schema: agentSchemas.routeOptimization as unknown as JsonObject,
        prompt: routeOptimizationPrompt(routeContext),
      });
      const resultRoute = Array.isArray(llm.output.route_order) ? (llm.output.route_order as JsonObject[]) : [];
      if (resultRoute.length > 0) {
        for (const row of resultRoute) {
          const complaintId = asString(row.complaint_id);
          const rank = clamp(asInt(row.rank, 1), 1, 500);
          await serviceClient
            .from('complaints')
            .update({ ai_route_rank: rank, ai_last_processed_at: new Date().toISOString() })
            .eq('id', complaintId)
            .eq('assigned_worker_id', workerId);
        }
      } else {
        for (const row of routeOrder) {
          await serviceClient
            .from('complaints')
            .update({ ai_route_rank: row.rank, ai_last_processed_at: new Date().toISOString() })
            .eq('id', row.complaint_id)
            .eq('assigned_worker_id', workerId);
        }
      }
      routeSummary = asString(llm.output.route_summary, routeSummary);
      confidence = clamp(asNumber(llm.output.confidence, confidence), 0, 1);

      await createRunRow(serviceClient, {
        eventId,
        agentName: 'route_optimization_agent',
        provider: llm.provider,
        model: llm.provider === 'gemini' ? geminiModel : openAiModel,
        status: 'success',
        confidence,
        inputPayload: routeContext,
        outputPayload: llm.output,
      });
    } catch (error) {
      for (const row of routeOrder) {
        await serviceClient
          .from('complaints')
          .update({ ai_route_rank: row.rank, ai_last_processed_at: new Date().toISOString() })
          .eq('id', row.complaint_id)
          .eq('assigned_worker_id', workerId);
      }
      await createRunRow(serviceClient, {
        eventId,
        agentName: 'route_optimization_agent',
        provider: 'fallback',
        model: 'heuristic',
        status: 'failed',
        confidence,
        inputPayload: routeContext,
        outputPayload: { route_order: routeOrder, route_summary: routeSummary, confidence },
        errorMessage: error instanceof Error ? error.message : 'route model failed',
      });
    }

    await serviceClient.from('agent_reports').insert({
      target_profile_id: workerId,
      report_type: 'route_plan',
      source_agent: 'route_optimization_agent',
      confidence,
      payload: {
        worker_id: workerId,
        route_order: routeOrder,
        route_summary: routeSummary,
      },
    });

    outputs.push({
      worker_id: workerId,
      stops: routeOrder.length,
      summary: routeSummary,
    });
  }

  return { routes: outputs };
}

async function processWasteListedEvent(
  serviceClient: ReturnType<typeof createClient>,
  event: JsonObject,
): Promise<JsonObject> {
  const eventId = asString(event.id);
  const payload = objectOf(event.payload);
  const wasteType = asString(payload.waste_type, asString(payload.type, 'other'));
  const ward = asString(payload.ward);
  const quantityKg = asNumber(payload.quantity_kg, 0);

  const { data: vendorRows } = await serviceClient
    .from('vendor_profiles')
    .select('profile_id, business_name, business_type, ward, verification_status')
    .eq('verification_status', 'verified');

  const candidates = (vendorRows as JsonObject[] | null) ?? [];
  const keywordByWaste: Record<string, string[]> = {
    food_waste: ['pig', 'fodder', 'food'],
    vegetable_waste: ['compost', 'organic', 'bio'],
    plastic: ['plastic', 'recycle'],
    metal: ['metal', 'scrap', 'recycle'],
    mixed_waste: ['recycle', 'waste'],
  };
  const keywords = keywordByWaste[wasteType] ?? ['recycle', 'waste'];

  const ranked = candidates
    .map((vendor) => {
      const businessName = cleanText(asString(vendor.business_name));
      const businessType = cleanText(asString(vendor.business_type));
      const wardBonus = asString(vendor.ward) === ward ? 0.2 : 0;
      const keywordScore = keywords.some(
        (keyword) => businessName.includes(keyword) || businessType.includes(keyword),
      )
        ? 0.7
        : 0.2;
      return {
        vendor_id: asString(vendor.profile_id),
        business_name: asString(vendor.business_name),
        business_type: asString(vendor.business_type),
        ward: asString(vendor.ward),
        score: keywordScore + wardBonus,
      };
    })
    .sort((a, b) => asNumber(b.score) - asNumber(a.score));

  let selectedVendor: string | null =
    ranked.length === 0 ? null : asString(ranked[0].vendor_id);
  let reason = selectedVendor == null
    ? 'No verified vendor available for this waste stream'
    : 'Matched by waste category and ward proximity';
  let pickupWindow = 'within 8 hours';
  let confidence = selectedVendor == null ? 0.35 : 0.65;

  try {
    const llm = await runWithFallback({
      preferred: 'openai',
      schemaName: 'vendor_matching',
      schema: agentSchemas.vendorMatching as unknown as JsonObject,
      prompt: vendorMatchingPrompt({
        waste_type: wasteType,
        ward,
        quantity_kg: quantityKg,
        candidate_vendors: ranked.slice(0, 12),
      }),
    });
    const suggested = asString(llm.output.assigned_vendor);
    if (suggested.length > 0 &&
        ranked.some((vendor) => asString(vendor.vendor_id) === suggested)) {
      selectedVendor = suggested;
    }
    reason = asString(llm.output.reason, reason);
    pickupWindow = asString(llm.output.pickup_window, pickupWindow);
    confidence = clamp(asNumber(llm.output.confidence, confidence), 0, 1);

    await createRunRow(serviceClient, {
      eventId,
      agentName: 'vendor_matching_agent',
      provider: llm.provider,
      model: llm.provider === 'gemini' ? geminiModel : openAiModel,
      status: 'success',
      confidence: confidence,
      inputPayload: {
        'waste_type': wasteType,
        'ward': ward,
      },
      outputPayload: llm.output,
    });
  } catch (error) {
    await createRunRow(serviceClient, {
      eventId,
      agentName: 'vendor_matching_agent',
      provider: 'fallback',
      model: 'heuristic',
      status: 'failed',
      confidence: confidence,
      inputPayload: {
        'waste_type': wasteType,
        'ward': ward,
      },
      outputPayload: {
        'assigned_vendor': selectedVendor,
        'reason': reason,
        'pickup_window': pickupWindow,
      },
      errorMessage: error instanceof Error ? error.message : 'vendor model failed',
    });
  }

  if (selectedVendor != null && selectedVendor.length > 0) {
    await serviceClient.from('agent_tasks').insert({
      task_type: 'vendor_pickup',
      source_agent: 'vendor_matching_agent',
      assigned_vendor_id: selectedVendor,
      ward: ward,
      priority: 'medium',
      title: 'Waste pickup request',
      detail: `Pickup ${quantityKg.toFixed(1)} kg of ${wasteType} in ${ward}`,
      metadata: {
        waste_type: wasteType,
        pickup_window: pickupWindow,
      },
    });
  }

  await serviceClient.from('agent_reports').insert({
    report_type: 'vendor_matching_listing',
    source_agent: 'vendor_matching_agent',
    confidence: confidence,
    payload: {
      assigned_vendor: selectedVendor,
      reason: reason,
      pickup_window: pickupWindow,
      waste_type: wasteType,
      ward: ward,
      quantity_kg: quantityKg,
    },
  });

  return {
    assigned_vendor: selectedVendor,
    reason: reason,
    pickup_window: pickupWindow,
    confidence: confidence,
  };
}

async function processDailyInsights(
  serviceClient: ReturnType<typeof createClient>,
  eventId: string,
): Promise<JsonObject> {
  const cacheKey = `daily_insights:v1:${new Date().toISOString().slice(0, 10)}`;
  const cached = await readAgentCache(serviceClient, cacheKey);
  if (cached) {
    await createRunRow(serviceClient, {
      eventId,
      agentName: 'city_insights_agent',
      provider: 'cache',
      model: 'agent_cache',
      status: 'success',
      confidence: clamp(asNumber(cached.confidence, 0.64), 0, 1),
      inputPayload: { cache_key: cacheKey },
      outputPayload: cached,
    });
    await serviceClient.from('agent_reports').insert({
      report_type: 'city_insights_daily',
      source_agent: 'city_insights_agent',
      confidence: clamp(asNumber(cached.confidence, 0.64), 0, 1),
      payload: cached,
    });
    return cached;
  }

  await processCleanlinessScores(serviceClient, eventId);

  const { data: complaints } = await serviceClient
    .from('complaints')
    .select('id, ward, status, priority, ai_urgency, ai_severity, created_at')
    .order('created_at', { ascending: false })
    .limit(400);

  const rows = (complaints as JsonObject[] | null) ?? [];
  const wardCounts = new Map<string, number>();
  for (const row of rows) {
    const ward = asString(row.ward, 'Unknown Ward');
    wardCounts.set(ward, (wardCounts.get(ward) ?? 0) + 1);
  }

  const rankedWards = [...wardCounts.entries()].sort((a, b) => b[1] - a[1]);
  const fallbackInsights = {
    garbage_hotspots: rankedWards.slice(0, 5).map(([ward]) => ward),
    dirty_areas: rankedWards.slice(0, 5).map(([ward]) => ward),
    clean_areas: rankedWards.slice(-5).map(([ward]) => ward).reverse(),
    waste_trends: ['Complaint volume tracked from recent event stream'],
    vendor_demand_trends: ['Organic and mixed waste demand is highest in high-volume wards'],
    recommendations: [
      'Deploy additional workers in top hotspot wards during peak hours',
      'Increase vendor pickups for high-volume wards',
      'Run targeted awareness campaigns in recurrent hotspot zones',
    ],
    confidence: 0.64,
  };

  let output = fallbackInsights as JsonObject;
  try {
    const llm = await runWithFallback({
      preferred: 'openai',
      schemaName: 'city_insights',
      schema: agentSchemas.cityInsights as unknown as JsonObject,
      prompt: cityInsightsPrompt({
        recent_complaints: rows.slice(0, 120),
        ward_counts: rankedWards,
      }),
    });
    output = llm.output;
    await createRunRow(serviceClient, {
      eventId,
      agentName: 'city_insights_agent',
      provider: llm.provider,
      model: llm.provider === 'gemini' ? geminiModel : openAiModel,
      status: 'success',
      confidence: clamp(asNumber(llm.output.confidence, 0.7), 0, 1),
      inputPayload: { sample_size: rows.length },
      outputPayload: llm.output,
    });
  } catch (error) {
    await createRunRow(serviceClient, {
      eventId,
      agentName: 'city_insights_agent',
      provider: 'fallback',
      model: 'heuristic',
      status: 'failed',
      confidence: 0.64,
      inputPayload: { sample_size: rows.length },
      outputPayload: fallbackInsights,
      errorMessage: error instanceof Error ? error.message : 'city insights model failed',
    });
  }

  await serviceClient.from('agent_reports').insert({
    report_type: 'city_insights_daily',
    source_agent: 'city_insights_agent',
    confidence: clamp(asNumber(output.confidence, 0.64), 0, 1),
    payload: output,
  });
  await writeAgentCache(serviceClient, {
    cacheKey,
    cacheScope: 'daily_insights',
    payload: output,
    ttlSeconds: 30 * 60,
  });

  return output;
}

async function processCleanlinessScores(
  serviceClient: ReturnType<typeof createClient>,
  eventId: string,
): Promise<JsonObject> {
  const { data: complaints } = await serviceClient
    .from('complaints')
    .select('id, ward, status, assigned_worker_id, assigned_vendor_id, created_at')
    .order('created_at', { ascending: false })
    .limit(600);

  const rows = (complaints as JsonObject[] | null) ?? [];
  const wardStats: Record<string, { total: number; resolved: number }> = {};
  const workerStats: Record<string, { total: number; resolved: number }> = {};
  const vendorStats: Record<string, { total: number; resolved: number }> = {};

  const increment = (
    bucket: Record<string, { total: number; resolved: number }>,
    key: string,
    resolved: boolean,
  ) => {
    if (!bucket[key]) {
      bucket[key] = { total: 0, resolved: 0 };
    }
    bucket[key].total += 1;
    if (resolved) {
      bucket[key].resolved += 1;
    }
  };

  for (const row of rows) {
    const ward = asString(row.ward, 'Unknown Ward');
    const workerId = asString(row.assigned_worker_id, '');
    const vendorId = asString(row.assigned_vendor_id, '');
    const status = asString(row.status, 'submitted');
    const resolved = status === 'resolved';

    increment(wardStats, ward, resolved);
    if (workerId) {
      increment(workerStats, workerId, resolved);
    }
    if (vendorId) {
      increment(vendorStats, vendorId, resolved);
    }
  }

  const buildScores = (
    source: Record<string, { total: number; resolved: number }>,
    keyName: string,
  ): JsonObject[] => {
    return Object.entries(source).map(([key, value]) => {
      const ratio = value.total <= 0 ? 0.5 : value.resolved / value.total;
      const score = clamp(40 + ratio * 60, 0, 100);
      return {
        [keyName]: key,
        score: Number(score.toFixed(2)),
      };
    });
  };

  const fallbackScores = {
    ward_scores: buildScores(wardStats, 'ward'),
    worker_scores: buildScores(workerStats, 'worker_id'),
    vendor_scores: buildScores(vendorStats, 'vendor_id'),
    confidence: 0.66,
  };

  let output: JsonObject = fallbackScores;
  let confidence = 0.66;
  let provider = 'heuristic';
  try {
    const llm = await runWithFallback({
      preferred: 'openai',
      schemaName: 'cleanliness_scores',
      schema: agentSchemas.cleanlinessScore as unknown as JsonObject,
      prompt: cleanlinessScorePrompt({
        ward_stats: wardStats,
        worker_stats: workerStats,
        vendor_stats: vendorStats,
        sample_size: rows.length,
      }),
    });
    output = llm.output;
    confidence = clamp(asNumber(output.confidence, 0.72), 0, 1);
    provider = llm.provider;
    await createRunRow(serviceClient, {
      eventId,
      agentName: 'cleanliness_score_agent',
      provider: provider,
      model: provider === 'gemini' ? geminiModel : openAiModel,
      status: 'success',
      confidence: confidence,
      inputPayload: {
        sample_size: rows.length,
      },
      outputPayload: output,
    });
  } catch (error) {
    await createRunRow(serviceClient, {
      eventId,
      agentName: 'cleanliness_score_agent',
      provider: provider,
      model: 'heuristic',
      status: 'failed',
      confidence: confidence,
      inputPayload: {
        sample_size: rows.length,
      },
      outputPayload: fallbackScores as JsonObject,
      errorMessage:
          error instanceof Error ? error.message : 'cleanliness score model failed',
    });
  }

  await serviceClient.from('agent_reports').insert({
    report_type: 'cleanliness_scores',
    source_agent: 'cleanliness_score_agent',
    confidence: confidence,
    payload: output,
  });

  return output;
}

async function processEvent(
  serviceClient: ReturnType<typeof createClient>,
  event: JsonObject,
): Promise<JsonObject> {
  const eventId = asString(event.id);
  const eventType = asString(event.event_type);

  await serviceClient
    .from('agent_events')
    .update({ status: 'processing' })
    .eq('id', eventId);

  try {
    let result: JsonObject = {};
    if (eventType === 'complaint_created') {
      result = await processComplaintCreatedEvent(serviceClient, event);
    } else if (eventType === 'route_tick' || eventType === 'complaint_status_changed') {
      result = await processRouteOptimization(serviceClient, event);
    } else if (eventType === 'waste_listed') {
      result = await processWasteListedEvent(serviceClient, event);
    } else if (eventType === 'daily_insights_tick') {
      result = await processDailyInsights(serviceClient, eventId);
    } else if (eventType === 'smart_bin_alert') {
      const payload = objectOf(event.payload);
      const smartBinContext = {
        bin_id: asString(payload.bin_id),
        fill_level: asNumber(payload.fill_level, 0),
        overflow_reports_today: asInt(payload.overflow_reports_today, 0),
      };
      const llm = await runWithFallback({
        preferred: 'gemini',
        schemaName: 'smart_bin',
        schema: agentSchemas.smartBin as unknown as JsonObject,
        prompt: smartBinPrompt(smartBinContext),
      });
      const out = llm.output;
      const overflowProbability = clamp(asNumber(out.overflow_probability, asNumber(payload.fill_level, 0)), 0, 1);
      const collectionRequired = overflowProbability >= 0.75 || Boolean(out.collection_required);
      const maintenanceRequired = Boolean(out.maintenance_required) || asInt(payload.overflow_reports_today, 0) >= 3;

      await createRunRow(serviceClient, {
        eventId,
        agentName: 'smart_bin_agent',
        provider: llm.provider,
        model: llm.provider === 'gemini' ? geminiModel : openAiModel,
        status: 'success',
        confidence: clamp(asNumber(out.confidence, 0.7), 0, 1),
        inputPayload: smartBinContext,
        outputPayload: out,
      });
      await serviceClient.from('agent_reports').insert({
        report_type: 'smart_bin_alert',
        source_agent: 'smart_bin_agent',
        confidence: clamp(asNumber(out.confidence, 0.7), 0, 1),
        payload: {
          ...out,
          ward: asString(payload.ward, ''),
          collection_required: collectionRequired,
          maintenance_required: maintenanceRequired,
          overflow_probability: overflowProbability,
        },
      });

      if (collectionRequired || maintenanceRequired) {
        await serviceClient.from('agent_tasks').insert({
          task_type: 'smart_bin_action',
          source_agent: 'smart_bin_agent',
          ward: asString(payload.ward, ''),
          priority: collectionRequired ? 'high' : 'medium',
          title: `Smart bin ${asString(payload.bin_id)} requires action`,
          detail: asString(out.recommended_task, 'Schedule inspection and collection'),
          metadata: {
            overflow_probability: overflowProbability,
            collection_required: collectionRequired,
            maintenance_required: maintenanceRequired,
          },
        });
      }

      result = {
        bin_id: asString(payload.bin_id),
        overflow_probability: overflowProbability,
        collection_required: collectionRequired,
        maintenance_required: maintenanceRequired,
      };
    } else {
      result = { message: `No processor for event type: ${eventType}` };
      await createRunRow(serviceClient, {
        eventId,
        agentName: 'agent_coordinator',
        provider: 'none',
        model: 'none',
        status: 'skipped',
        inputPayload: { event_type: eventType },
        outputPayload: result,
      });
    }

    await serviceClient
      .from('agent_events')
      .update({
        status: 'completed',
        processed_at: new Date().toISOString(),
        error_message: null,
      })
      .eq('id', eventId);

    return result;
  } catch (error) {
    const message = error instanceof Error ? error.message : 'event processing failed';
    await serviceClient
      .from('agent_events')
      .update({
        status: 'failed',
        processed_at: new Date().toISOString(),
        retry_count: asInt(event.retry_count, 0) + 1,
        next_retry_at: new Date(Date.now() + 5 * 60 * 1000).toISOString(),
        error_message: message,
      })
      .eq('id', eventId);
    await logEvent(serviceClient, eventId, 'error', message);
    throw error;
  }
}

async function handleMonitoring(
  serviceClient: ReturnType<typeof createClient>,
): Promise<JsonObject> {
  const [
    queuedEvents,
    failedEvents,
    openTasks,
    recentRuns,
    recentFailures,
  ] = await Promise.all([
    serviceClient
      .from('agent_events')
      .select('id')
      .eq('status', 'queued')
      .limit(1000),
    serviceClient
      .from('agent_events')
      .select('id, event_type, retry_count, next_retry_at, error_message, processed_at')
      .eq('status', 'failed')
      .order('processed_at', { ascending: false })
      .limit(25),
    serviceClient
      .from('agent_tasks')
      .select('id')
      .in('status', ['open', 'in_progress'])
      .limit(1000),
    serviceClient
      .from('agent_runs')
      .select('id, agent_name, provider, status, confidence, finished_at')
      .order('finished_at', { ascending: false, nullsFirst: false })
      .limit(25),
    serviceClient
      .from('agent_logs')
      .select('id, event_id, level, message, metadata, created_at')
      .eq('level', 'error')
      .order('created_at', { ascending: false })
      .limit(25),
  ]);

  return {
    status: 'ok',
    generated_at: new Date().toISOString(),
    providers: {
      openai_configured: openAiKey.length > 0,
      gemini_configured: geminiKey.length > 0,
      openai_model: openAiModel,
      gemini_model: geminiModel,
    },
    queue: {
      queued_count: ((queuedEvents.data as unknown[]) ?? []).length,
      failed_count: ((failedEvents.data as unknown[]) ?? []).length,
      max_event_retries: maxEventRetryCount,
      recent_failed_events: failedEvents.data ?? [],
    },
    tasks: {
      open_count: ((openTasks.data as unknown[]) ?? []).length,
    },
    recent_runs: recentRuns.data ?? [],
    recent_errors: recentFailures.data ?? [],
  };
}

async function handleAssistant(
  serviceClient: ReturnType<typeof createClient>,
  caller: CallerContext,
  body: JsonObject,
): Promise<JsonObject> {
  if (!caller.userId || !caller.role) {
    throw new Error('assistant mode requires authenticated user');
  }
  const assistant = asString(body.assistant).toLowerCase();
  const question = asString(body.question).trim();
  const userContext = objectOf(body.context);
  if (!question) {
    throw new Error('question is required');
  }

  const roleMap: Record<string, 'worker' | 'admin' | 'citizen'> = {
    worker: 'worker',
    admin: 'admin',
    citizen: 'citizen',
  };
  const targetRole = roleMap[assistant];
  if (!targetRole) {
    throw new Error('assistant must be one of: worker, admin, citizen');
  }

  const isAllowed =
    (targetRole === 'worker' && caller.role === 'worker') ||
    (targetRole === 'admin' && caller.role === 'admin') ||
    (targetRole === 'citizen' && caller.role === 'civilian');
  if (!isAllowed) {
    throw new Error('caller role does not match requested assistant');
  }

  const context: JsonObject = {
    role: caller.role,
    user_id: caller.userId,
    question,
    ...userContext,
  };
  const memoryScopeKey = `${targetRole}:${caller.userId}`;
  context.assistant_memory = await loadAssistantMemory(serviceClient, memoryScopeKey);

  if (targetRole === 'worker') {
    const { data: workerComplaints } = await serviceClient
      .from('complaints')
      .select('id, ward, status, priority, ai_urgency, ai_route_rank, ai_recommended_action')
      .eq('assigned_worker_id', caller.userId)
      .in('status', ['assigned', 'in_progress', 'reviewed', 'submitted'])
      .order('ai_route_rank', { ascending: true, nullsFirst: false })
      .limit(20);
    context.active_tasks = workerComplaints ?? [];
  } else if (targetRole === 'admin') {
    const { data: delayedComplaints } = await serviceClient
      .from('complaints')
      .select('id, ward, status, priority, ai_urgency, created_at')
      .in('status', ['submitted', 'reviewed', 'assigned', 'in_progress'])
      .order('created_at', { ascending: true })
      .limit(50);
    context.open_complaints = delayedComplaints ?? [];
  } else {
    const { data: myComplaints } = await serviceClient
      .from('complaints')
      .select('id, status, priority, ai_waste_type, ai_recommended_action, created_at')
      .eq('civilian_id', caller.userId)
      .order('created_at', { ascending: false })
      .limit(20);
    context.my_recent_complaints = myComplaints ?? [];
  }

  const llm = await runWithFallback({
    preferred: 'openai',
    schemaName: 'assistant_response',
    schema: agentSchemas.assistant as unknown as JsonObject,
    prompt: assistantPrompt(targetRole, question, context),
  });

  const confidence = clamp(asNumber(llm.output.confidence, 0.7), 0, 1);
  const eventId = await createSyntheticEvent(serviceClient, {
    eventType: `${targetRole}_assistant`,
    sourceApp: caller.role === 'civilian' ? 'madu_clean' : 'madurai_ops',
    sourceRef: 'agent-runtime.assistant',
    actorProfileId: caller.userId,
    payload: { question, assistant: targetRole },
  });
  await createRunRow(serviceClient, {
    eventId,
    agentName: `${targetRole}_assistant_agent`,
    provider: llm.provider,
    model: llm.provider === 'gemini' ? geminiModel : openAiModel,
    status: 'success',
    confidence,
    inputPayload: context,
    outputPayload: llm.output,
  });
  await rememberAssistantTurn(serviceClient, {
    scopeKey: memoryScopeKey,
    question,
    answer: llm.output,
    agentName: `${targetRole}_assistant_agent`,
  });
  await serviceClient.from('agent_reports').insert({
    target_profile_id: caller.userId,
    report_type: `${targetRole}_assistant`,
    source_agent: `${targetRole}_assistant_agent`,
    confidence,
    payload: llm.output,
  });

  return {
    assistant: targetRole,
    provider: llm.provider,
    confidence,
    response: llm.output,
  };
}

Deno.serve(async (request: Request) => {
  if (request.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  if (request.method !== 'POST') {
    return json(405, { error: 'Method not allowed' });
  }

  const supabaseUrl = Deno.env.get('SUPABASE_URL');
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY');
  const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if (!supabaseUrl || !anonKey || !serviceRoleKey) {
    return json(500, { error: 'Missing Supabase environment configuration' });
  }

  const serviceClient = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false },
  });

  try {
    const body = objectOf(await request.json().catch(() => ({})));
    const mode = asString(body.mode, 'ingest_event');

    if (mode === 'health') {
      return json(200, {
        status: 'ok',
        runtime: 'agent-runtime',
        providers: {
          openai_configured: openAiKey.length > 0,
          gemini_configured: geminiKey.length > 0,
        },
      });
    }

    if (mode === 'guest_assistant') {
      await enforceRateLimit(serviceClient, {
        subject: requestSubject(request, asString(body.session_id, 'guest')),
        action: 'guest_assistant',
        limit: 30,
        windowSeconds: 3600,
      });
      return json(200, await handleGuestAssistant(serviceClient, body));
    }

    if (mode === 'process_guest_complaint') {
      await enforceRateLimit(serviceClient, {
        subject: requestSubject(request, asString(body.complaint_id, 'guest')),
        action: 'process_guest_complaint',
        limit: 12,
        windowSeconds: 3600,
      });
      return json(200, await handleGuestComplaintProcessing(serviceClient, body));
    }

    if (mode === 'guest_complaint_reports') {
      await enforceRateLimit(serviceClient, {
        subject: requestSubject(request, asString(body.complaint_id, 'guest')),
        action: 'guest_complaint_reports',
        limit: 60,
        windowSeconds: 3600,
      });
      return json(200, await handleGuestComplaintReports(serviceClient, body));
    }

    const caller = await resolveCaller(request, supabaseUrl, anonKey);
    if (!caller) {
      return json(401, { error: 'Unauthorized caller' });
    }

    if (mode === 'monitoring') {
      const callerIsAdmin = caller.kind === 'user' && caller.role === 'admin';
      if (!(caller.kind === 'cron' || callerIsAdmin)) {
        return json(403, { error: 'Only cron/admin can read agent monitoring' });
      }
      return json(200, await handleMonitoring(serviceClient));
    }

    if (mode === 'assistant') {
      if (caller.kind !== 'user') {
        return json(403, { error: 'assistant mode requires user token' });
      }
      await enforceRateLimit(serviceClient, {
        subject: caller.userId ?? 'assistant',
        action: `${asString(body.assistant, 'assistant')}_assistant`,
        limit: 80,
        windowSeconds: 3600,
      });
      const assistant = await handleAssistant(serviceClient, caller, body);
      return json(200, assistant);
    }

    if (mode === 'process_queue') {
      const callerIsAdmin = caller.kind === 'user' && caller.role === 'admin';
      const callerCanProcessOwn =
        caller.kind === 'user' &&
        ['civilian', 'vendor', 'worker'].includes(asString(caller.role));
      if (!(caller.kind === 'cron' || callerIsAdmin || callerCanProcessOwn)) {
        return json(403, { error: 'Only cron/admin or event owners can process queue' });
      }
      const limit = clamp(asInt(body.limit, 8), 1, 50);
      const retryCutoff = new Date().toISOString();
      let queueQuery = serviceClient
        .from('agent_events')
        .select('*')
        .in('status', ['queued', 'failed'])
        .lt('retry_count', maxEventRetryCount)
        .or(`next_retry_at.is.null,next_retry_at.lte.${retryCutoff}`);
      if (callerCanProcessOwn && !callerIsAdmin) {
        queueQuery = queueQuery.eq('actor_profile_id', caller.userId ?? '');
      }
      const { data: queuedEvents, error: queueError } = await queueQuery
        .order('created_at', { ascending: true })
        .limit(limit);
      if (queueError) {
        return json(500, { error: queueError.message });
      }

      const processed: JsonObject[] = [];
      for (const event of (queuedEvents as JsonObject[] | null) ?? []) {
        try {
          const outcome = await processEvent(serviceClient, event);
          processed.push({
            event_id: asString(event.id),
            event_type: asString(event.event_type),
            status: 'completed',
            outcome,
          });
        } catch (error) {
          processed.push({
            event_id: asString(event.id),
            event_type: asString(event.event_type),
            status: 'failed',
            error: error instanceof Error ? error.message : 'unknown error',
          });
        }
      }
      return json(200, {
        processed_count: processed.length,
        processed,
      });
    }

    if (mode === 'daily_insights') {
      const callerIsAdmin = caller.kind === 'user' && caller.role === 'admin';
      if (!(caller.kind === 'cron' || callerIsAdmin)) {
        return json(403, { error: 'Only cron/admin can run daily insights' });
      }
      const { data: inserted, error } = await serviceClient
        .from('agent_events')
        .insert({
          event_type: 'daily_insights_tick',
          source_app: caller.kind === 'cron' ? 'system' : 'madurai_ops',
          source_ref: 'agent-runtime.daily_insights',
          actor_profile_id: caller.userId ?? null,
          payload: objectOf(body.payload),
          status: 'queued',
        })
        .select('id')
        .single();
      if (error) {
        return json(500, { error: error.message });
      }
      const eventId = asString(objectOf(inserted).id);
      const eventRow = { id: eventId, event_type: 'daily_insights_tick', retry_count: 0 };
      const outcome = await processEvent(serviceClient, eventRow);
      return json(200, {
        event_id: eventId,
        status: 'completed',
        outcome,
      });
    }

    if (caller.kind !== 'user') {
      return json(403, { error: 'ingest_event requires authenticated user token' });
    }
    await enforceRateLimit(serviceClient, {
      subject: caller.userId ?? 'ingest_event',
      action: 'ingest_event',
      limit: 160,
      windowSeconds: 3600,
    });

    const eventType = asString(body.event_type, 'manual_event').trim();
    if (!eventType) {
      return json(400, { error: 'event_type is required' });
    }

    const sourceApp = asString(body.source_app, caller.role === 'civilian' ? 'madu_clean' : 'madurai_ops');
    const sourceRef = asString(body.source_ref, 'client.invoke');
    const complaintId = asString(body.complaint_id).trim() || null;

    const { data: insertedEvent, error: insertError } = await serviceClient
      .from('agent_events')
      .insert({
        event_type: eventType,
        source_app: sourceApp,
        source_ref: sourceRef,
        complaint_id: complaintId,
        actor_profile_id: caller.userId,
        payload: objectOf(body.payload),
        status: 'queued',
      })
      .select('*')
      .single();
    if (insertError || !insertedEvent) {
      return json(500, { error: insertError?.message ?? 'Failed to enqueue event' });
    }

    const eventObject = objectOf(insertedEvent);
    const synchronous = body.synchronous !== false;
    if (!synchronous) {
      return json(202, {
        event_id: asString(eventObject.id),
        status: 'queued',
      });
    }

    const outcome = await processEvent(serviceClient, eventObject);
    return json(200, {
      event_id: asString(eventObject.id),
      status: 'completed',
      outcome,
    });
  } catch (error) {
    const message = error instanceof Error ? error.message : 'Unexpected error';
    return json(message.startsWith('Rate limit exceeded') ? 429 : 500, {
      error: message,
    });
  }
});
