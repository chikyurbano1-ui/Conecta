// Ingreso con nombre de usuario sin revelar el correo de nadie.
import { createClient } from 'npm:@supabase/supabase-js@2';

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};
const reply = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, 'Content-Type': 'application/json' },
  });

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  if (req.method !== 'POST') return reply(405, { error: 'metodo' });
  const { username, password } = await req.json().catch(() => ({}));
  const user = String(username ?? '').trim().toLowerCase();
  if (!/^[a-z0-9._]{3,20}$/.test(user) || typeof password !== 'string' || !password) {
    return reply(401, { error: 'credenciales' });
  }

  const url = Deno.env.get('SUPABASE_URL')!;
  const options = { auth: { persistSession: false, autoRefreshToken: false } };
  const admin = createClient(url, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!, options);

  const since = new Date(Date.now() - 15 * 60 * 1000).toISOString();
  const { count, error: countError } = await admin.from('login_attempts')
    .select('*', { count: 'exact', head: true })
    .eq('username', user).gte('created_at', since);
  if (countError) return reply(500, { error: 'servidor' });
  if ((count ?? 0) >= 10) return reply(429, { error: 'demasiados' });
  await admin.from('login_attempts').insert({ username: user });

  const { data: profile } = await admin.from('profiles')
    .select('id').eq('username', user).maybeSingle();
  if (!profile) return reply(401, { error: 'credenciales' });
  const { data: found } = await admin.auth.admin.getUserById(profile.id);
  if (!found?.user?.email) return reply(401, { error: 'credenciales' });

  const anon = createClient(url, Deno.env.get('SUPABASE_ANON_KEY')!, options);
  const { data, error } = await anon.auth.signInWithPassword({
    email: found.user.email,
    password,
  });
  if (error || !data.session) return reply(401, { error: 'credenciales' });

  await admin.from('login_attempts').delete().eq('username', user);
  return reply(200, { refresh_token: data.session.refresh_token });
});
