export const agentSchemas = {
  complaintAnalysis: {
    type: 'object',
    additionalProperties: false,
    required: [
      'waste_type',
      'severity',
      'urgency',
      'duplicate_probability',
      'recommended_action',
      'confidence',
    ],
    properties: {
      waste_type: {
        type: 'string',
        enum: [
          'food_waste',
          'vegetable_waste',
          'plastic',
          'metal',
          'construction_waste',
          'drain_blockage',
          'stagnant_water',
          'open_burning',
          'mixed_waste',
          'other',
        ],
      },
      severity: { type: 'string', enum: ['low', 'medium', 'high', 'critical'] },
      urgency: { type: 'string', enum: ['low', 'medium', 'high', 'urgent'] },
      duplicate_probability: { type: 'number', minimum: 0, maximum: 1 },
      recommended_action: { type: 'string' },
      confidence: { type: 'number', minimum: 0, maximum: 1 },
    },
  },
  autoAssignment: {
    type: 'object',
    additionalProperties: false,
    required: [
      'assigned_worker',
      'reason',
      'estimated_response_minutes',
      'confidence',
    ],
    properties: {
      assigned_worker: { type: ['string', 'null'] },
      reason: { type: 'string' },
      estimated_response_minutes: { type: 'integer', minimum: 5, maximum: 720 },
      confidence: { type: 'number', minimum: 0, maximum: 1 },
    },
  },
  routeOptimization: {
    type: 'object',
    additionalProperties: false,
    required: ['route_order', 'route_summary', 'confidence'],
    properties: {
      route_order: {
        type: 'array',
        items: {
          type: 'object',
          additionalProperties: false,
          required: ['complaint_id', 'rank', 'eta_minutes'],
          properties: {
            complaint_id: { type: 'string' },
            rank: { type: 'integer', minimum: 1, maximum: 500 },
            eta_minutes: { type: 'integer', minimum: 1, maximum: 1440 },
          },
        },
      },
      route_summary: { type: 'string' },
      confidence: { type: 'number', minimum: 0, maximum: 1 },
    },
  },
  vendorMatching: {
    type: 'object',
    additionalProperties: false,
    required: ['assigned_vendor', 'reason', 'pickup_window', 'confidence'],
    properties: {
      assigned_vendor: { type: ['string', 'null'] },
      reason: { type: 'string' },
      pickup_window: { type: 'string' },
      confidence: { type: 'number', minimum: 0, maximum: 1 },
    },
  },
  smartBin: {
    type: 'object',
    additionalProperties: false,
    required: [
      'bin_id',
      'overflow_probability',
      'collection_required',
      'maintenance_required',
      'recommended_task',
      'confidence',
    ],
    properties: {
      bin_id: { type: 'string' },
      overflow_probability: { type: 'number', minimum: 0, maximum: 1 },
      collection_required: { type: 'boolean' },
      maintenance_required: { type: 'boolean' },
      recommended_task: { type: 'string' },
      confidence: { type: 'number', minimum: 0, maximum: 1 },
    },
  },
  cleanlinessScore: {
    type: 'object',
    additionalProperties: false,
    required: ['ward_scores', 'worker_scores', 'vendor_scores', 'confidence'],
    properties: {
      ward_scores: {
        type: 'array',
        items: {
          type: 'object',
          additionalProperties: false,
          required: ['ward', 'score'],
          properties: {
            ward: { type: 'string' },
            score: { type: 'number', minimum: 0, maximum: 100 },
          },
        },
      },
      worker_scores: {
        type: 'array',
        items: {
          type: 'object',
          additionalProperties: false,
          required: ['worker_id', 'score'],
          properties: {
            worker_id: { type: 'string' },
            score: { type: 'number', minimum: 0, maximum: 100 },
          },
        },
      },
      vendor_scores: {
        type: 'array',
        items: {
          type: 'object',
          additionalProperties: false,
          required: ['vendor_id', 'score'],
          properties: {
            vendor_id: { type: 'string' },
            score: { type: 'number', minimum: 0, maximum: 100 },
          },
        },
      },
      confidence: { type: 'number', minimum: 0, maximum: 1 },
    },
  },
  cityInsights: {
    type: 'object',
    additionalProperties: false,
    required: [
      'garbage_hotspots',
      'dirty_areas',
      'clean_areas',
      'waste_trends',
      'vendor_demand_trends',
      'recommendations',
      'confidence',
    ],
    properties: {
      garbage_hotspots: { type: 'array', items: { type: 'string' } },
      dirty_areas: { type: 'array', items: { type: 'string' } },
      clean_areas: { type: 'array', items: { type: 'string' } },
      waste_trends: { type: 'array', items: { type: 'string' } },
      vendor_demand_trends: { type: 'array', items: { type: 'string' } },
      recommendations: { type: 'array', items: { type: 'string' } },
      confidence: { type: 'number', minimum: 0, maximum: 1 },
    },
  },
  recyclingGuidance: {
    type: 'object',
    additionalProperties: false,
    required: ['answer', 'steps', 'safety_notes', 'vendor_tip', 'confidence'],
    properties: {
      answer: { type: 'string' },
      steps: { type: 'array', items: { type: 'string' } },
      safety_notes: { type: 'array', items: { type: 'string' } },
      vendor_tip: { type: 'string' },
      confidence: { type: 'number', minimum: 0, maximum: 1 },
    },
  },
  assistant: {
    type: 'object',
    additionalProperties: false,
    required: ['answer', 'recommendations', 'priority_items', 'confidence'],
    properties: {
      answer: { type: 'string' },
      recommendations: { type: 'array', items: { type: 'string' } },
      priority_items: { type: 'array', items: { type: 'string' } },
      confidence: { type: 'number', minimum: 0, maximum: 1 },
    },
  },
} as const;

export function recyclingGuidancePrompt(context: Record<string, unknown>): string {
  return [
    'You are the Recycling Assistant for Madu_Clean in Madurai.',
    'Give simple, safe, practical disposal or recycling guidance for citizens.',
    'Use short sentences that Tamil-speaking English users can understand.',
    'Mention vendor pickup only when a verified vendor match exists in context.',
    'Output only the requested JSON schema values.',
    `Context JSON: ${JSON.stringify(context)}`,
  ].join('\n');
}

export function complaintAnalysisPrompt(context: Record<string, unknown>): string {
  return [
    'You are Agent 1: Complaint Analysis Agent for Madurai smart waste operations.',
    'Analyze the complaint text and image evidence when available.',
    'Output only the requested JSON schema values.',
    'Map waste type realistically from the complaint context.',
    'Severity reflects physical spread and public health risk.',
    'Urgency reflects SLA urgency and immediate action requirement.',
    'recommended_action must be concise and actionable for field teams.',
    `Context JSON: ${JSON.stringify(context)}`,
  ].join('\n');
}

export function autoAssignmentPrompt(context: Record<string, unknown>): string {
  return [
    'You are Agent 2: Auto Assignment Agent.',
    'Choose the best worker using availability, current workload, ward/zone fit, and distance.',
    'If no worker is suitable, set assigned_worker to null and explain the fallback.',
    'estimated_response_minutes must be realistic given priority and load.',
    `Context JSON: ${JSON.stringify(context)}`,
  ].join('\n');
}

export function routeOptimizationPrompt(context: Record<string, unknown>): string {
  return [
    'You are Agent 3: Route Optimization Agent.',
    'Optimize complaint visit order to minimize response time while prioritizing urgent complaints.',
    'Consider traffic proxy, task priority, and smart bin urgency flags from context.',
    'Return route_order with rank starting at 1.',
    `Context JSON: ${JSON.stringify(context)}`,
  ].join('\n');
}

export function vendorMatchingPrompt(context: Record<string, unknown>): string {
  return [
    'You are Agent 4: Vendor Matching Agent.',
    'Map waste type to the most suitable verified vendor category.',
    'Prefer same-ward vendors first, then nearest-zone options.',
    'Set assigned_vendor to null if no safe match exists and give operational reason.',
    `Context JSON: ${JSON.stringify(context)}`,
  ].join('\n');
}

export function smartBinPrompt(context: Record<string, unknown>): string {
  return [
    'You are Agent 5: Smart Bin Agent.',
    'Predict overflow risk and decide if collection or maintenance must be scheduled.',
    'Be conservative when overflow probability is high or repeated reports exist.',
    `Context JSON: ${JSON.stringify(context)}`,
  ].join('\n');
}

export function cleanlinessScorePrompt(context: Record<string, unknown>): string {
  return [
    'You are Agent 6: Cleanliness Score Agent.',
    'Score wards, workers, and vendors from 0-100 using resolution speed, backlog, and quality signals.',
    'Keep scores comparable and avoid extreme values without evidence.',
    `Context JSON: ${JSON.stringify(context)}`,
  ].join('\n');
}

export function cityInsightsPrompt(context: Record<string, unknown>): string {
  return [
    'You are Agent 7: City Insights Agent.',
    'Generate a daily strategic summary with hotspots, trend shifts, and specific recommendations.',
    'Use concise, operationally actionable statements.',
    `Context JSON: ${JSON.stringify(context)}`,
  ].join('\n');
}

export function assistantPrompt(
  role: 'worker' | 'admin' | 'citizen',
  question: string,
  context: Record<string, unknown>,
): string {
  const persona = {
    worker:
      'You are Agent 8: Worker Assistant. Prioritize next task, best route step, and highest urgency complaint.',
    admin:
      'You are Agent 9: Admin Copilot. Detect delay risk, overload risk, and recommend redistribution.',
    citizen:
      'You are Agent 10: Citizen Assistant. Help with complaint quality, waste category, recycling, and vendor discovery.',
  }[role];

  return [
    persona,
    'Answer clearly with concrete recommendations and ordered priorities.',
    `User question: ${question}`,
    `Context JSON: ${JSON.stringify(context)}`,
  ].join('\n');
}
