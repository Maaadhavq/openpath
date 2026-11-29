// Offline sync queue. Holds progress snapshots in localStorage (op.queue) and sends them to /api/sync when online.
// An event carries only the roll number, step, path, plan progress (overall and per week), the kind of next step, one
// blocker and, for a student who joined on the phone, her first name: never the profile or answers.
// Sends: right after a change, at start, when the network comes back, when the app returns to the foreground,
// every 15 s, and after a failure at 2, 4 and 8 s (the radio often needs a few seconds after airplane mode goes off).
const QUEUE = 'op.queue', LAST = 'op.lastQueued', AT = 'op.syncedAt', SEEN = 'op.resetSeen';
const FIELDS = ['step', 'path', 'plan_done', 'blocker', 'weeks', 'next_task', 'name'];
let onRemoteReset = function(){}, onVoiceAvailabilityChanged = function(){};
let familyTokenFor = function(){ return null; }, onFamilyAuthError = function(){};
let publicVoice = false, checking = false, again = false;
let failed = false, sending = false, timer = null, retry = null, fails = 0;

function load(k, d){ try { var v = localStorage.getItem(k); return v == null ? d : JSON.parse(v); } catch (e) { return d; } }
function save(k, v){ try { if (v == null) localStorage.removeItem(k); else localStorage.setItem(k, JSON.stringify(v)); } catch (e) {} }
function uuid(){
  if (window.crypto && crypto.randomUUID) return crypto.randomUUID();
  var b = new Uint8Array(16); crypto.getRandomValues(b);
  return Array.prototype.map.call(b, function(x){ return ('0' + x.toString(16)).slice(-2); }).join('').replace(/^(.{8})(.{4})(.{4})(.{4})/, '$1-$2-$3-$4-');
}

export function initSync(opts){
  onRemoteReset = (opts && opts.onRemoteReset) || onRemoteReset;
  onVoiceAvailabilityChanged = (opts && opts.onVoiceAvailabilityChanged) || onVoiceAvailabilityChanged;
  familyTokenFor = (opts && opts.familyTokenFor) || familyTokenFor;
  onFamilyAuthError = (opts && opts.onFamilyAuthError) || onFamilyAuthError;
  window.addEventListener('online', function(){ failed = false; fails = 0; flush(); checkReset(); });
  document.addEventListener('visibilitychange', function(){ if (document.visibilityState === 'visible') { flush(); checkReset(); } });
  window.addEventListener('pageshow', function(){ flush(); checkReset(); });
  if (timer) clearInterval(timer);
  timer = setInterval(function(){ if (navigator.onLine !== false) { flush(); checkReset(); } }, 15000);
  flush(); checkReset();
}

// Reset demo on the teacher page: the server's reset_at changes, and every phone that sees the new value clears its demo
// data. A phone that has never checked just remembers the value; a server restart (reset_at null) is not a reset.
export function noteReset(at){ if (at) save(SEEN, at); }
export function isPublicVoice(){ return publicVoice; }
export function checkReset(){
  if (navigator.onLine === false) return Promise.resolve();
  if (checking) { again = true; return Promise.resolve(); }   // check once more when this one ends
  checking = true;
  return fetch('/api/health', { cache: 'no-store' }).then(function(r){ return r.ok ? r.json() : null; }).then(function(h){
    if (!h) return;
    if (publicVoice !== (h.public_voice === true)) {
      publicVoice = h.public_voice === true;
      onVoiceAvailabilityChanged();
    }
    var now = h.reset_at || 'none', seen = load(SEEN, null);
    save(SEEN, now);
    if (seen && seen !== now && now !== 'none') onRemoteReset();
  }).catch(function(){}).then(function(){ checking = false; if (again) { again = false; checkReset(); } });
}

// Adds a snapshot unless it is the same as the last one queued.
export function enqueue(student, progress, name, family){
  var p = { step: progress.step, path: progress.path, plan_done: progress.plan_done, blocker: progress.blocker,
    weeks: progress.weeks || null, next_task: progress.next_task || null, name: name || null };
  var last = load(LAST, null);
  if (last && last.student === student && (last.family || null) === (family || null) &&
      FIELDS.every(function(k){ return JSON.stringify(last[k] == null ? null : last[k]) === JSON.stringify(p[k]); })) return false;
  var ev = { event_id: uuid(), student: student, ts: new Date().toISOString(), step: p.step, path: p.path, plan_done: p.plan_done, blocker: p.blocker };
  if (p.weeks) ev.weeks = p.weeks;
  if (p.next_task) ev.next_task = p.next_task;
  if (p.name) ev.name = p.name;
  if (family) ev.family = family;
  var q = load(QUEUE, []); q.push(ev); save(QUEUE, q);
  save(LAST, { student: student, step: p.step, path: p.path, plan_done: p.plan_done, blocker: p.blocker, weeks: p.weeks, next_task: p.next_task, name: p.name, family: family || null });
  if (navigator.onLine !== false && !sending) setTimeout(flush, 0);   // send right away when online, so the teacher view stays live
  return true;
}

function queueCount(){ return load(QUEUE, []).length; }
export function netFailed(){ return failed; }
export function clearQueue(keepRolls){
  var keep = new Set(keepRolls || []);
  var remaining = load(QUEUE, []).filter(function(e){ return keep.has(e.student); });
  save(QUEUE, remaining.length ? remaining : null);
  var last = load(LAST, null);
  save(LAST, last && keep.has(last.student) ? last : null);
  save(AT, null);
}

function retrySoon(){
  if (retry) return;
  var wait = Math.min(15000, 2000 * Math.pow(2, Math.max(0, fails - 1)));
  retry = setTimeout(function(){ retry = null; flush(); }, wait);
}

export function flush(){
  if (sending || navigator.onLine === false) return Promise.resolve();
  var q = load(QUEUE, []);
  if (!q.length) return Promise.resolve();
  var family = q[0].family || null;
  var batch = q.filter(function(e){ return (e.family || null) === family; }).slice(0, 50);
  var token = family ? familyTokenFor(family) : null;
  if (family && !token) { onFamilyAuthError(family); return Promise.resolve(); }
  sending = true;
  var ctl = new AbortController(), stop = setTimeout(function(){ ctl.abort(); }, 30000);
  var headers = { 'Content-Type': 'application/json' };
  if (token) headers['X-Family-Token'] = token;
  return fetch('/api/sync', { method: 'POST', headers: headers, body: JSON.stringify({ events: batch }), signal: ctl.signal })
    .then(function(r){
      if (r.status === 401 && family) { onFamilyAuthError(family); failed = true; fails++; return null; }
      if (r.status === 422) { console.warn('sync: the server rejected a batch; dropping it'); return { accepted: batch.map(function(e){ return e.event_id; }), duplicates: [] }; }
      if (!r.ok) throw new Error('sync ' + r.status);
      return r.json();
    })
    .then(function(j){
      if (!j) return;
      var gone = new Set((j.accepted || []).concat(j.duplicates || []));
      save(QUEUE, load(QUEUE, []).filter(function(e){ return !gone.has(e.event_id); }));
      save(AT, new Date().toISOString());
      failed = false; fails = 0;
      if (retry) { clearTimeout(retry); retry = null; }
    }, function(){ failed = true; fails++; })
    .then(function(){
      clearTimeout(stop);
      sending = false;
      if (failed) { if (navigator.onLine !== false) retrySoon(); return; }
      if (queueCount() && navigator.onLine !== false) return flush();
    });
}
