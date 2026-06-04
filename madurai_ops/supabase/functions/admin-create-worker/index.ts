// Supabase Edge Function: admin-create-worker
// Deploy path: supabase/functions/admin-create-worker/index.ts
//
// Required environment variables (set in Supabase project):
// - SUPABASE_URL
// - SUPABASE_ANON_KEY
// - SUPABASE_SERVICE_ROLE_KEY

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.49.8';

type CreateWorkerPayload = {
  full_name?: string;
  email?: string;
  phone?: string;
  department?: string;
  zone?: string;
};

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

function json(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...corsHeaders,
      'Content-Type': 'application/json',
    },
  });
}

function randomPassword(length = 16): string {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789!@#$%^&*';
  let result = '';
  for (let i = 0; i < length; i += 1) {
    result += chars[Math.floor(Math.random() * chars.length)];
  }
  return result;
}

function workerCode(): string {
  const stamp = Date.now().toString().slice(-6);
  return `WK-${stamp}`;
}

Deno.serve(async (request: Request) => {
  if (request.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    if (request.method !== 'POST') {
      return json(405, { error: 'Method not allowed' });
    }

    const url = Deno.env.get('SUPABASE_URL');
    const anonKey = Deno.env.get('SUPABASE_ANON_KEY');
    const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
    if (!url || !anonKey || !serviceRoleKey) {
      return json(500, { error: 'Missing Supabase environment variables' });
    }

    const authHeader = request.headers.get('Authorization') ?? '';
    if (!authHeader.startsWith('Bearer ')) {
      return json(401, { error: 'Missing bearer token' });
    }
    const accessToken = authHeader.replace('Bearer ', '').trim();

    const userClient = createClient(url, anonKey, {
      global: {
        headers: {
          Authorization: `Bearer ${accessToken}`,
        },
      },
      auth: {
        persistSession: false,
      },
    });

    const {
      data: { user },
      error: userError,
    } = await userClient.auth.getUser();

    if (userError || !user) {
      return json(401, { error: 'Invalid auth session' });
    }

    const { data: callerProfile, error: callerProfileError } = await userClient
      .from('profiles')
      .select('id, role, status')
      .eq('id', user.id)
      .maybeSingle();

    if (callerProfileError) {
      return json(403, { error: callerProfileError.message });
    }
    if (!callerProfile || callerProfile.role !== 'admin' || callerProfile.status !== 'active') {
      return json(403, { error: 'Only active admins can create workers' });
    }

    const payload = (await request.json()) as CreateWorkerPayload;
    const fullName = payload.full_name?.trim() ?? '';
    const email = payload.email?.trim().toLowerCase() ?? '';
    const phone = payload.phone?.trim() ?? '';
    const department = payload.department?.trim() ?? '';
    const zone = payload.zone?.trim() ?? '';

    if (!fullName || !email || !department || !zone) {
      return json(400, {
        error: 'full_name, email, department, and zone are required',
      });
    }

    const serviceClient = createClient(url, serviceRoleKey, {
      auth: {
        persistSession: false,
      },
    });

    const tempPassword = randomPassword(14);
    const { data: createdUser, error: createUserError } =
      await serviceClient.auth.admin.createUser({
        email,
        password: tempPassword,
        email_confirm: true,
        user_metadata: {
          full_name: fullName,
        },
      });

    if (createUserError || !createdUser.user) {
      return json(400, { error: createUserError?.message ?? 'Failed to create auth user' });
    }

    const newUserId = createdUser.user.id;

    const { error: profileInsertError } = await serviceClient.from('profiles').insert({
      id: newUserId,
      full_name: fullName,
      email,
      phone,
      role: 'worker',
      status: 'active',
      created_by: callerProfile.id,
    });

    if (profileInsertError) {
      await serviceClient.auth.admin.deleteUser(newUserId);
      return json(400, { error: profileInsertError.message });
    }

    const { error: workerInsertError } = await serviceClient.from('worker_profiles').insert({
      profile_id: newUserId,
      admin_id: callerProfile.id,
      department,
      zone,
      worker_code: workerCode(),
    });

    if (workerInsertError) {
      await serviceClient.from('profiles').delete().eq('id', newUserId);
      await serviceClient.auth.admin.deleteUser(newUserId);
      return json(400, { error: workerInsertError.message });
    }

    return json(200, {
      worker_id: newUserId,
      email,
      temporary_password: tempPassword,
      message: 'Worker created successfully',
    });
  } catch (error) {
    const message = error instanceof Error ? error.message : 'Unexpected error';
    return json(500, { error: message });
  }
});
