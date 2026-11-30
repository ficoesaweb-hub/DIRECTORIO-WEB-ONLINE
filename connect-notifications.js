/* FICOESA Connect: avisos de mensajes no leidos para Creative Hub y Caja de Herramientas.
   Cliente separado de Supabase; no comparte permisos ni credenciales entre proyectos.
   Utiliza la misma marca de lectura local que Connect (sin SQL adicional). */
(function () {
  'use strict';
  var client = null, timer = null, started = false, checking = false, emailProvider = null;
  var key = null, latestCount = 0, pendingPoll = null, lastPoll = 0;
  function dot() {
    document.querySelectorAll('[data-connect-notification]').forEach(function (el) {
      el.hidden = latestCount < 1;
      el.title = latestCount ? 'Hay mensajes nuevos en FICOESA Connect' : '';
    });
  }
  function update(n) { latestCount = n; dot(); }
  async function poll() {
    if (checking || document.hidden || !client || Date.now() - lastPoll < 12000) return;
    checking = true; lastPoll = Date.now();
    try {
      var identity = emailProvider ? await emailProvider() : null;
      if (!identity) { update(0); return; }
      var result = await client.auth.getUser();
      var person = result.data && result.data.user;
      if (result.error || !person || !person.email || person.email.toLowerCase() !== String(identity).toLowerCase()) {
        key = null; update(0); return;
      }
      key = 'ficoesa-connect-seen-' + person.id;
      var seen = {};
      try { seen = JSON.parse(localStorage.getItem(key) || '{}') || {}; } catch (_) {}
      const summary = await client.rpc('ficoesa_room_activity_v1', { others_only: true });
      if (summary.error) throw summary.error;
      const activity = Object.entries(summary.data || {});
      update(activity.filter(([id, last]) => !seen[id] || new Date(last) > new Date(seen[id])).length);
    } catch (err) {
      // Sin sesion iniciada en Connect o error de red: nunca inventar avisos.
      update(0);
      console.warn('FICOESA Connect - notificaciones:', err.message || err);
    } finally { checking = false; }
  }
  function start(getEmail) {
    emailProvider = getEmail;
    if (started) { dot(); return; }
    var cfg = window.FICOESA_CONNECT_CONFIG;
    if (!window.supabase || !cfg || !cfg.url || !cfg.publishableKey) return;
    client = window.supabase.createClient(cfg.url, cfg.publishableKey, {
      auth: { persistSession: true, autoRefreshToken: true, detectSessionInUrl: false }
    });
    started = true;
    // No competir con el acceso ni con la carga inicial del directorio.
    pendingPoll = setTimeout(function () { pendingPoll = null; poll(); }, 2500);
    timer = setInterval(poll, 60000);
    document.addEventListener('visibilitychange', function () { if (!document.hidden) poll(); });
    window.addEventListener('focus', poll);
    window.addEventListener('storage', function (e) { if (e.key && e.key === key) poll(); });
  }
  window.FICOESA_CONNECT_NOTIFICATIONS = { start: start, refresh: poll, decorate: dot };
})();
