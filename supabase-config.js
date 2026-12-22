// Chave publishable: pode ficar no navegador. Nunca coloque uma Secret/service_role key aqui.
const SUPABASE_URL = 'https://oimonrgsvzrpdayuxhnf.supabase.co';
const SUPABASE_PUBLISHABLE_KEY = 'sb_publishable_t2u5z8V7nKb441QsbQianA_HT1SXuHS';
window.jlSupabase = window.supabase.createClient(SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY);
