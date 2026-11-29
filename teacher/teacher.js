// OpenPath for teachers. Polls /api/class every 3 seconds. Shows only what students' phones share:
// roll number, first name (students who joined on the phone), path, plan progress, next step, one blocker and last use.
// Never community, income, gender, documents held, answers or scheme eligibility.
(function(){
  'use strict';
  var CODE_KEY = 'op.teacher.code';
  var S = { tab: 'overview', data: null, filter: 'all', sort: 'roll', q: '', open: null, detail: null, flash: {}, keys: {}, chat: [], failures: 0, timer: null };

  /* ---------------- helpers ---------------- */
  function $(id){ return document.getElementById(id); }
  function esc(s){ return String(s == null ? '' : s).replace(/[&<>"]/g, function(c){ return { '&':'&amp;', '<':'&lt;', '>':'&gt;', '"':'&quot;' }[c]; }); }
  function bi(x, inline){
    if (!x) return '–';
    if (window.teacherLocale) return window.teacherLocale.text(x.en, x.ta);
    return esc(x.en) + (x.ta ? (inline ? ' <span class="ta" lang="ta">' : '<span class="ta tb" lang="ta">') + esc(x.ta) + '</span>' : '');
  }
  function code(){ try { return localStorage.getItem(CODE_KEY) || ''; } catch (e) { return ''; } }
  function setCode(v){ try { if (v) localStorage.setItem(CODE_KEY, v); else localStorage.removeItem(CODE_KEY); } catch (e) {} }
  function two(n){ return ('0' + n).slice(-2); }
  function hm(iso){ var d = new Date(iso); return two(d.getHours()) + ':' + two(d.getMinutes()); }
  function ago(iso){
    if (!iso) return window.teacherLocale && window.teacherLocale.get() === 'ta' ? 'இல்லை' : 'never';
    var s = (Date.now() - new Date(iso).getTime()) / 1000;
    var ta = window.teacherLocale && window.teacherLocale.get() === 'ta';
    if (s < 60) return ta ? 'இப்போது' : 'just now';
    if (s < 3600) return ta ? Math.round(s / 60) + ' நிமிடங்களுக்கு முன்' : Math.round(s / 60) + ' min ago';
    if (s < 86400) return ta ? Math.round(s / 3600) + ' மணி நேரத்திற்கு முன்' : Math.round(s / 3600) + ' h ago';
    var d = Math.floor(s / 86400); return ta ? (d === 1 ? 'நேற்று' : d + ' நாட்களுக்கு முன்') : (d === 1 ? 'yesterday' : d + ' days ago');
  }
  function toast(msg){ var t = $('toast'); t.textContent = msg; t.hidden = false; clearTimeout(toast.t); toast.t = setTimeout(function(){ t.hidden = true; }, 2600); }
  function api(path, opts){
    opts = opts || {};
    opts.cache = 'no-store';
    opts.headers = Object.assign({ 'X-Teacher-Code': code() }, opts.headers || {});
    return fetch(path, opts).then(function(r){
      if (r.ok) return r.json();
      var e = new Error('HTTP ' + r.status); e.status = r.status; throw e;
    });
  }
  var KOLAM = '<svg class="kolam" viewBox="0 0 60 60" aria-hidden="true"><g fill="currentColor"><circle cx="12" cy="12" r="2.2"/><circle cx="30" cy="12" r="2.2"/><circle cx="48" cy="12" r="2.2"/><circle cx="12" cy="30" r="2.2"/><circle cx="48" cy="30" r="2.2"/><circle cx="12" cy="48" r="2.2"/><circle cx="30" cy="48" r="2.2"/><circle cx="48" cy="48" r="2.2"/></g><path d="M30 30C22 22 22 3 30 3C38 3 38 22 30 30C38 22 57 22 57 30C57 38 38 38 30 30C38 38 38 57 30 57C22 57 22 38 30 30C22 38 3 38 3 30C3 22 22 22 30 30Z" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linejoin="round"/></svg>';
  // pulli: one dot per plan step, grouped by week; filled when done
  function pulli(weeks, done, total){
    var groups = weeks && weeks.length ? weeks.map(function(w){ var p = w.split('/'); return [+p[0], +p[1]]; }) : [[done || 0, total || 0]];
    return '<span class="pulli" role="img" aria-label="' + (done || 0) + ' of ' + (total || 0) + ' steps done">' + groups.map(function(g){
      var h = ''; for (var i = 0; i < g[1]; i++) h += '<i class="pd' + (i < g[0] ? ' on' : '') + '"></i>';
      return '<span class="wk">' + h + '</span>';
    }).join('') + '</span>';
  }
  function needWords(g){ return g.count + ' ' + (g.count === 1 ? g.need.en[0] : g.need.en[1]); }
  function needTa(g){ return g.count + ' பேருக்கு ' + g.need.ta; }
  function label(status){ var L = S.data && S.data.status_labels; return L && L[status] ? L[status] : { en: status, ta: '' }; }
  function blockerLabel(key){
    var g = S.data && S.data.summary.groups.filter(function(x){ return x.blocker === key; })[0];
    return g ? g.label : null;
  }
  function who(list, max){
    var names = list.map(function(s){ return '<button class="btn link" data-no-localize data-open="' + esc(s.roll) + '">' + esc(s.name) + '</button>'; });
    if (max && names.length > max) {
      var count = names.length - max;
      return names.slice(0, max).join(', ') + ' ' + window.teacherLocale.text('and ' + count + ' more', 'மேலும் ' + count + ' பேர்');
    }
    return names.join(', ');
  }
  function studentCards(students, limit){
    const visible = limit ? students.slice(0, limit) : students;
    const cards = visible.map(function(student){
      return '<li><button type="button" class="student-card" data-open="' + esc(student.roll) + '">' +
        '<strong data-no-localize>' + esc(student.name) + '</strong><span class="small">' + esc(student.roll) + '</span></button></li>';
    });
    if (students.length > visible.length) {
      const more = students.length - visible.length;
      cards.push('<li class="small">' + more + (document.documentElement.lang === 'ta' ? ' பேர் மேலும்' : ' more') + '</li>');
    }
    return '<ul class="student-cards">' + cards.join('') + '</ul>';
  }

  const themeSwitch = $('teacherTheme');
  function updateThemeSwitch(){ themeSwitch.setAttribute('aria-checked', String(window.openPathAppearance.isDark())); }
  themeSwitch.addEventListener('click', window.openPathAppearance.toggle);
  document.addEventListener('appearancechange', updateThemeSwitch);
  updateThemeSwitch();

  /* ---------------- home page and sign-in ---------------- */
  var signinTrigger = null, signinRequest = 0;
  var drawerTrigger = null, drawerRequest = 0, detailLoading = false;
  function showHome(){
    stopPolling();
    closeSignin(false);
    closeDrawer(false);
    $('app').hidden = true;
    $('home').hidden = false;
  }
  function openSignin(msg, trigger){
    if ($('signin').hidden) {
      signinTrigger = trigger || $('home').querySelector('[data-signin]');
      $('signin').hidden = false;
      $('signinBg').hidden = false;
      $('home').inert = true;
      document.body.classList.add('dialog-open');
      $('code').focus();
    }
    $('signinMsg').hidden = !msg;
    $('signinMsg').textContent = msg || '';
  }
  function closeSignin(restoreFocus){
    if ($('signin').hidden) return;
    signinRequest++;
    $('signinForm').querySelector('[type=submit]').disabled = false;
    $('signin').hidden = true;
    $('signinBg').hidden = true;
    $('home').inert = false;
    document.body.classList.remove('dialog-open');
    if (restoreFocus !== false && signinTrigger) signinTrigger.focus();
    signinTrigger = null;
  }
  function showSignin(msg){ showHome(); openSignin(msg); }
  document.addEventListener('click', function(ev){
    var trigger = ev.target.closest('[data-signin]');
    if (trigger) openSignin('', trigger);
  });
  $('signinClose').addEventListener('click', closeSignin);
  $('signinBg').addEventListener('click', closeSignin);
  document.addEventListener('keydown', function(ev){
    var signinOpen = !$('signin').hidden;
    if (!signinOpen && !S.open) return;
    if (ev.key === 'Escape') {
      ev.preventDefault();
      if (signinOpen) closeSignin(); else closeDrawer();
    }
    if (ev.key !== 'Tab') return;
    var dialog = $(signinOpen ? 'signin' : 'drawer');
    var controls = Array.from(dialog.querySelectorAll('button, input, a[href], summary'))
      .filter(function(el){ return !el.disabled && el.getClientRects().length; });
    var first = controls[0], last = controls[controls.length - 1];
    if (ev.shiftKey && document.activeElement === first) {
      ev.preventDefault();
      last.focus();
    } else if (!ev.shiftKey && document.activeElement === last) {
      ev.preventDefault();
      first.focus();
    }
  });
  function explain(e){
    if (e && e.status === 401) return 'That class code is not right.';
    if (e && e.status === 429) return 'Too many tries. Wait a minute and try again.';
    if (e && e.status === 503) return 'The server has no class code yet. Add TEACHER_CODE (or DEMO_PASSCODE) in the Render dashboard.';
    return 'Could not reach the server. The free server may be waking up; try again in a minute.';
  }
  function signIn(classCode){
    var request = ++signinRequest;
    var submit = $('signinForm').querySelector('[type=submit]');
    submit.disabled = true;
    return api('/api/class', { headers:{ 'X-Teacher-Code':classCode } }).then(function(j){
      if (request !== signinRequest) return;
      setCode(classCode);
      var fromDialog = !$('signin').hidden;
      closeSignin(false);
      $('code').value = '';
      $('home').hidden = true;
      $('app').hidden = false;
      window.scrollTo(0, 0);
      S.data = j; S.failures = 0;
      renderAll(); startPolling();
      if (fromDialog) $('t-' + S.tab).focus();
    }).catch(function(e){
      if (request !== signinRequest) return;
      setCode(null);
      openSignin(explain(e));
      $('code').focus();
    }).finally(function(){
      if (request === signinRequest) submit.disabled = false;
    });
  }
  $('signinForm').addEventListener('submit', function(ev){
    ev.preventDefault();
    openSignin('');
    signIn($('code').value.trim());
  });
  $('signout').addEventListener('click', function(){
    setCode(null);
    S.chat = [];
    showHome();
    window.scrollTo(0, 0);
    $('home').querySelector('[data-signin]').focus();
  });

  /* ---------------- polling ---------------- */
  function startPolling(){ stopPolling(); S.timer = setInterval(poll, 3000); }
  function stopPolling(){ if (S.timer) clearInterval(S.timer); S.timer = null; }
  function poll(){
    var session = signinRequest;
    api('/api/class').then(function(j){
      if (session !== signinRequest || $('app').hidden) return;
      S.failures = 0; $('notice').hidden = true;
      S.data = j; markFlashes(); renderAll(true);
      if (S.open && S.detail && !$('drawerBody').contains(document.activeElement) && !$('drawerBody').querySelector('details[open]')) loadDetail(S.open, true);
    }).catch(function(e){
      if (session !== signinRequest || $('app').hidden) return;
      if (e.status === 401 || e.status === 503) { showSignin(explain(e)); return; }
      S.failures++;
      $('notice').hidden = false;
      $('notice').textContent = 'Could not reach the server' + (S.failures > 1 ? ' (' + S.failures + ' tries)' : '') + '. The free server may be waking up; this keeps trying every 3 seconds.';
    });
  }
  // A live student's row turns mango for a moment when her phone sends something new.
  function markFlashes(){
    var now = {};
    S.data.students.forEach(function(s){ if (s.live) now[s.roll] = [s.path, s.plan_done, s.blocker, s.step, s.last_event_at].join('|'); });
    S.flash = {};
    Object.keys(now).forEach(function(r){ if (S.keys[r] !== undefined && S.keys[r] !== now[r]) S.flash[r] = true; });
    S.keys = now;
    if (Object.keys(S.flash).length) setTimeout(function(){ document.querySelectorAll('tr.flash').forEach(function(t){ t.classList.remove('flash'); }); }, 900);
  }

  /* ---------------- tabs ---------------- */
  document.querySelector('.tabs').addEventListener('click', function(ev){
    var b = ev.target.closest('[data-tab]'); if (!b) return; go(b.dataset.tab);
  });
  document.querySelector('.tabs').addEventListener('keydown', function(ev){
    var tabs = Array.from(this.querySelectorAll('[data-tab]'));
    var index = tabs.indexOf(ev.target);
    if (index === -1) return;
    if (ev.key === 'ArrowLeft') index = (index + tabs.length - 1) % tabs.length;
    else if (ev.key === 'ArrowRight') index = (index + 1) % tabs.length;
    else if (ev.key === 'Home') index = 0;
    else if (ev.key === 'End') index = tabs.length - 1;
    else return;
    ev.preventDefault();
    go(tabs[index].dataset.tab);
    tabs[index].focus();
  });
  function go(tab){
    S.tab = tab;
    document.querySelectorAll('.tabs [data-tab]').forEach(function(b){ var selected = b.dataset.tab === tab; b.setAttribute('aria-selected', String(selected)); b.tabIndex = selected ? 0 : -1; });
    ['overview', 'students', 'actions', 'ask'].forEach(function(t){ $('v-' + t).hidden = t !== tab; });
    renderAll();
  }
  function renderAll(fromPoll){
    if (!S.data) return;
    const school = S.data.school;
    $('school').textContent = school === 'Government Higher Secondary School (sample)'
      ? window.teacherLocale.pick(school, 'அரசு மேல்நிலைப் பள்ளி (மாதிரி)')
      : school;
    var activePanel = $('v-' + S.tab);
    if (fromPoll && activePanel.contains(document.activeElement) && document.activeElement !== $('search') && document.activeElement !== $('sort')) return;
    if (S.tab === 'overview') renderOverview();
    if (S.tab === 'students') renderStudents();
    if (S.tab === 'actions') renderActions();
    if (S.tab === 'ask' && !fromPoll) renderAskIntro();
    if (S.tab !== 'ask' && window.teacherLocale) window.teacherLocale.localize(activePanel);
  }
  document.addEventListener('teacher:languagechange', function(){ if (S.data) renderAll(false); });

  /* ---------------- overview ---------------- */
  // tone: 'fig-help' (crimson, as "Needs help" in the table) or 'fig-stale' (mango ink, as "No update"); none when the count is 0
  function fig(value, en, ta, tone, filter){
    var label = window.teacherLocale ? window.teacherLocale.pick(en + ', ' + value + '. Show matching students', ta + ', ' + value + '. பொருந்தும் மாணவர்களைக் காட்டு') : en + ', ' + value + '. Show matching students';
    return '<button type="button" class="fig' + (tone ? ' ' + tone : '') + '" data-metric-filter="' + filter + '" aria-label="' + esc(label) + '"><b>' + value + '</b><span>' + esc(en) + ' <span class="ta" lang="ta">' + esc(ta) + '</span></span></button>';
  }
  function renderOverview(){
    var d = S.data, m = d.summary;
    var max = Math.max.apply(null, m.path_mix.map(function(p){ return p.count; }).concat([1]));
    var h = '<div class="figs">' +
      fig(window.teacherLocale.pick(m.chose_path + ' of ' + m.total, m.total + ' இல் ' + m.chose_path), 'chose a path', 'பாதை தேர்ந்தெடுத்தனர்', '', 'path') +
      fig(m.on_track, 'on track or done', 'சரியாகப் போகின்றனர்', '', 'on_track') +
      fig(m.need_help, 'need help with a document', 'ஆவண உதவி தேவை', m.need_help > 0 && 'fig-help', 'needs_help') +
      fig(m.inactive, 'no update for 7+ days', '7 நாளுக்கு மேல் புதுப்பிப்பு இல்லை', m.inactive > 0 && 'fig-stale', 'inactive') + '</div>';
    h += '<div class="grid2"><section class="box"><div class="box-head"><h2>This week <span class="ta" lang="ta">இந்த வாரம்</span></h2><button class="btn link" data-goto="actions">All actions</button></div>' +
      (m.groups.length ? m.groups.map(function(g){
        return '<div class="group"><b>' + esc(needWords(g)) + ' <span class="ta" lang="ta">' + esc(needTa(g)) + '</span></b>' +
          studentCards(g.students, 4) + '</div>';
      }).join('') : '<p class="note">Nobody is blocked this week.</p>') + '</section>';
    h += '<section class="box" id="feed"><h2>Recent activity <span class="ta" lang="ta">அண்மைச் செயல்பாடு</span></h2>' +
      (d.feed.length ? '<ul class="feed">' + d.feed.slice(0, 8).map(function(f){
        return '<li><time datetime="' + esc(f.ts) + '">' + hm(f.ts) + '</time><span><button class="btn link" data-open="' + esc(f.roll) + '">' + esc(f.name) + '</button> ' + bi(f.text, true) + '</span></li>';
      }).join('') + '</ul>' : '<div class="empty-kolam">' + KOLAM + '<p class="note">No updates yet.</p></div>') + '</section>';
    h += '<section class="box"><h2>Paths chosen <span class="ta" lang="ta">தேர்ந்தெடுத்த பாதைகள்</span></h2><ul class="bars">' + m.path_mix.map(function(p){
        return '<li><span>' + bi(p.name, true) + '</span><span class="barline"><i style="width:' + Math.round(100 * p.count / max) + '%"></i></span><span>' + p.count + '</span></li>';
      }).join('') + '</ul><p class="note">' + window.teacherLocale.text(m.not_started + ' have not chosen yet. Paths are never filtered by gender.', m.not_started + ' பேர் இன்னும் பாதையைத் தேர்ந்தெடுக்கவில்லை. பாலினத்தின் அடிப்படையில் பாதைகள் வடிகட்டப்படுவதில்லை.') + '</p></section>';
    h += '<section class="box"><h2>Coming up <span class="ta" lang="ta">அடுத்து வருபவை</span></h2><ul class="dl">' + m.deadlines.map(function(x){
        return '<li><span>' + bi(x.text) + '</span><span>' + window.teacherLocale.text(x.count + ' students', x.count + ' மாணவர்கள்') + '</span></li>';
      }).join('') + '</ul></section></div>';
    $('v-overview').innerHTML = h;
  }

  /* ---------------- students ---------------- */
  var FILTERS = [['all', 'All'], ['path', 'Chose a path'], ['on_track', 'On track or done'], ['needs_help', 'Needs help'], ['not_started', 'Not started'], ['inactive', 'No update 7+ days'], ['done', 'Plan done'], ['new', 'New']];
  var FILTER_TA = { all:'அனைத்தும்', path:'பாதையைத் தேர்ந்தெடுத்தனர்', on_track:'சரியான பாதையில் அல்லது முடித்தனர்', needs_help:'உதவி தேவை', not_started:'தொடங்கவில்லை', inactive:'7+ நாட்களாகப் புதுப்பிப்பு இல்லை', done:'திட்டம் முடிந்தது', new:'புதியது' };
  function filterName(f){ var item = (FILTERS.find(function(row){ return row[0] === f; }) || FILTERS[0]); return window.teacherLocale.pick(item[1], FILTER_TA[f] || FILTER_TA.all); }
  function matches(s){
    var f = S.filter;
    if (f === 'path' && !s.path) return false;
    if (f === 'on_track' && !(s.status === 'on_track' || s.status === 'done')) return false;
    if (f === 'needs_help' && !['bank_account_aadhaar', 'income_certificate', 'community_certificate', 'aadhaar'].includes(s.blocker)) return false;
    if (f === 'not_started' && s.status !== 'not_started') return false;
    if (f === 'inactive' && !(s.days_since_active != null && s.days_since_active >= 7)) return false;
    if (f === 'done' && s.status !== 'done') return false;
    if (f === 'new' && !s.new) return false;
    var q = S.q.trim().toLowerCase();
    return !q || s.name.toLowerCase().indexOf(q) >= 0 || s.roll.toLowerCase().indexOf(q) >= 0;
  }
  function count(f){ var keep = S.filter, k = S.q; S.filter = f; S.q = ''; var n = S.data.students.filter(matches).length; S.filter = keep; S.q = k; return n; }
  function renderStudents(){
    $('filters').innerHTML = FILTERS.map(function(f){ return '<button data-filter="' + f[0] + '" aria-pressed="' + (S.filter === f[0]) + '">' + esc(filterName(f[0])) + ' (' + count(f[0]) + ')</button>'; }).join('');
    $('filterState').innerHTML = S.filter === 'all' ? '' : '<span>' + window.teacherLocale.text('Showing:', 'காண்பிக்கப்படுவது:') + ' ' + esc(filterName(S.filter)) + '</span><button type="button" class="btn link" data-clear-filter>' + window.teacherLocale.text('Clear filter', 'வடிகட்டியை நீக்கு') + '</button>';
    var list = S.data.students.filter(matches).slice();
    var by = { roll: function(a, b){ return a.roll < b.roll ? -1 : 1; }, name: function(a, b){ return a.name.localeCompare(b.name); },
      progress: function(a, b){ return b.progress_pct - a.progress_pct; },
      active: function(a, b){ return (a.days_since_active == null ? 1e9 : a.days_since_active) - (b.days_since_active == null ? 1e9 : b.days_since_active); } }[S.sort];
    list.sort(by);
    if (!list.length) { $('studentList').innerHTML = '<div class="tbl"><p class="empty">No students match.</p></div>'; return; }
    $('studentList').innerHTML = '<div class="tbl"><table><thead><tr><th>Student</th><th>Path</th><th>Progress</th><th>Status</th><th>Blocker</th><th>Last update</th></tr></thead><tbody>' +
      list.map(function(s){
        var st = label(s.status), blk = s.blocker ? blockerLabel(s.blocker) : null;
        return '<tr data-roll="' + esc(s.roll) + '"' + (s.live ? ' class="live' + (S.flash[s.roll] ? ' flash' : '') + '"' : '') + '>' +
          '<td><button class="student-name" type="button" data-no-localize data-open="' + esc(s.roll) + '">' + esc(s.name) + '</button>' +
          (s.new ? '<span class="tag-new">' + window.teacherLocale.text('(new)', '(புதியவர்)') + '</span>' : '') +
          (s.live ? '<span class="tag-live"><i class="pd on"></i>' + window.teacherLocale.text('live', 'நேரலை') + '</span>' : '') +
          '<span class="small">' + esc(s.roll) + '</span></td>' +
          '<td class="c-path">' + (s.path_name ? bi(s.path_name) : '<span class="muted">Not chosen</span>') + '</td>' +
          '<td class="c-prog">' + (s.total ? '<div class="prog">' + pulli(s.weeks, s.done, s.total) + '<span class="small">' + window.teacherLocale.text('Plan ' + s.done + '/' + s.total, 'திட்டம் ' + s.done + '/' + s.total) + '</span></div>' : '<span class="muted">' + window.teacherLocale.text(s.step === 'paths' ? 'Choosing a path' : 'Discover', s.step === 'paths' ? 'பாதையைத் தேர்வு செய்கிறார்' : 'கண்டறிதல்') + '</span>') + '</td>' +
          '<td class="st st-' + s.status + '">' + (s.status === 'inactive' ? window.teacherLocale.text('No update for ' + s.days_since_active + ' days', s.days_since_active + ' நாட்களாகப் புதுப்பிப்பு இல்லை') : bi(st, true)) + '</td>' +
          '<td' + (blk && s.blocker !== 'no_path_yet' ? ' class="blk"' : '') + '>' + (blk ? bi(blk, true) : '–') + '</td>' +
          '<td class="time">' + ago(s.last_event_at) + '</td></tr>';
      }).join('') + '</tbody></table></div>';
  }
  $('filters').addEventListener('click', function(ev){ var b = ev.target.closest('[data-filter]'); if (!b) return; S.filter = b.dataset.filter; renderStudents(); $('filters').querySelector('[data-filter="' + S.filter + '"]').focus(); });
  $('filterState').addEventListener('click', function(ev){ if (!ev.target.closest('[data-clear-filter]')) return; S.filter = 'all'; renderStudents(); $('filters').querySelector('[data-filter="all"]').focus(); });
  $('search').addEventListener('input', function(){ S.q = this.value; renderStudents(); });
  $('sort').addEventListener('change', function(){ S.sort = this.value; renderStudents(); });
  /* ---------------- student drawer ---------------- */
  function openDrawer(roll, trigger){
    drawerTrigger = trigger;
    S.open = roll;
    S.detail = null;
    $('workspace').inert = true;
    $('drawer').hidden = false;
    $('drawerBg').hidden = false;
    $('drawer').scrollTop = 0;
    document.body.classList.add('dialog-open');
    loadDetail(roll);
    $('closeDrawer').focus();
  }
  function closeDrawer(restoreFocus){
    if (!S.open) return;
    var roll = S.open;
    S.open = null;
    S.detail = null;
    drawerRequest++;
    detailLoading = false;
    $('drawer').hidden = true;
    $('drawerBg').hidden = true;
    $('workspace').inert = false;
    document.body.classList.remove('dialog-open');
    var trigger = drawerTrigger;
    if (trigger && !trigger.isConnected) {
      trigger = Array.from($('v-' + S.tab).querySelectorAll('[data-open]')).find(function(el){ return el.dataset.open === roll; });
    }
    if (restoreFocus !== false) (trigger || $('t-' + S.tab)).focus({ preventScroll:true });
    drawerTrigger = null;
  }
  function loadDetail(roll, refresh){
    if (detailLoading) return;
    detailLoading = true;
    var request = ++drawerRequest;
    if (!refresh) {
      $('drawerHeading').innerHTML = '<p id="drawerTitle">Student</p>';
      $('drawerBody').innerHTML = '<p class="note" role="status">Loading…</p>';
    }
    api('/api/student/' + encodeURIComponent(roll)).then(function(d){
      if (request !== drawerRequest) return;
      if (refresh && ($('drawerBody').contains(document.activeElement) || $('drawerBody').querySelector('details[open]') || JSON.stringify(S.detail) === JSON.stringify(d))) return;
      S.detail = d;
      renderDrawer(d);
    }).catch(function(e){
      if (request !== drawerRequest || refresh) return;
      var message = e.status === 404 ? 'This student is no longer on the class list.' : 'Could not load this student.';
      $('drawerBody').innerHTML = '<p class="warn" role="alert">' + message + '</p>' +
        (e.status === 404 ? '' : '<button class="btn quiet" id="retryDrawer" type="button">Try again</button>');
    }).finally(function(){
      if (request === drawerRequest) detailLoading = false;
    });
  }
  function renderDrawer(d){
    var st = label(d.status);
    $('drawerHeading').innerHTML = '<h2 id="drawerTitle">' + esc(d.name) + '</h2><p class="muted">' + esc(d.roll) + '</p>' +
      '<p class="st st-' + d.status + '">' + bi(st, true) + '</p>';
    var h = '';
    h += '<section><h3>Path <span class="ta" lang="ta">பாதை</span></h3>' + (d.path_name ? '<p><b>' + bi(d.path_name, true) + '</b></p><p class="note">' + bi(d.route) + '</p>' : '<p class="muted">Not chosen yet.</p>') + '</section>';
    h += '<section><h3>Plan <span class="ta" lang="ta">திட்டம்</span></h3>';
    if (d.total) {
      h += '<p class="small">' + window.teacherLocale.text(d.done + ' of ' + d.total + ' steps done', d.total + ' படிகளில் ' + d.done + ' முடிந்தன') + '</p>';
      if (d.weeks) h += '<ul class="weeks">' + d.weeks.map(function(w, i){ var p = w.split('/'); return '<li><span>' + window.teacherLocale.text('Week ' + (i + 1), 'வாரம் ' + (i + 1)) + '</span>' + pulli([w], +p[0], +p[1]) + '<span class="small">' + esc(w) + '</span></li>'; }).join('') + '</ul>';
    }
    h += '<div class="next"><span class="small">Next step</span><br><b>' + bi(d.next_step, true) + '</b></div></section>';
    if (d.help) {
      h += '<section><h3>How you can help <span class="ta" lang="ta">நீங்கள் உதவலாம்</span></h3><div class="help"><b>' + bi(d.help.label, true) + '</b><span>' + bi(d.help.action, true) + '</span>' +
        (d.help.where ? '<span class="small">' + window.teacherLocale.text('Where: ' + d.help.where.en, 'எங்கே: ' + d.help.where.ta) + '</span>' : '') + '</div>' +
        '<details><summary>' + window.teacherLocale.text('Message for parents', 'பெற்றோருக்கான செய்தி') + '</summary><pre>' + esc(d.help.parent.ta + '\n\n' + d.help.parent.en) + '</pre><button class="btn quiet" type="button" data-copy="' + esc(d.help.parent.ta + '\n\n' + d.help.parent.en) + '">' + window.teacherLocale.text('Copy message', 'செய்தியை நகலெடு') + '</button></details></section>';
    }
    h += '<section><h3>Coming up <span class="ta" lang="ta">அடுத்து</span></h3><ul class="dl">' + d.deadlines.map(function(x){ return '<li><span>' + bi(x) + '</span></li>'; }).join('') + '</ul>' +
      (d.visit ? '<p class="note">Visit idea: ' + esc(d.visit.en) + '</p>' : '') + '</section>';
    $('drawerBody').innerHTML = h;
    if (window.teacherLocale) window.teacherLocale.localize($('drawer'));
  }
  $('drawerBg').addEventListener('click', closeDrawer);
  $('closeDrawer').addEventListener('click', closeDrawer);

  /* ---------------- actions ---------------- */
  function renderActions(){
    var g = S.data.summary.groups;
    $('v-actions').innerHTML = g.length ? g.map(function(x){
      var msg = x.parent.ta + '\n\n' + x.parent.en;
      return '<article class="box action" id="act-' + esc(x.blocker) + '"><h2>' + window.teacherLocale.text(needWords(x), needTa(x)) + '</h2>' +
        '<p>' + bi(x.action, true) + '</p>' +
        (x.where ? '<p class="note">' + window.teacherLocale.text('Where: ' + x.where.en, 'எங்கே: ' + x.where.ta) + '</p>' : '') +
        studentCards(x.students) +
        '<details><summary>' + window.teacherLocale.text('Message for parents (Tamil and English)', 'பெற்றோருக்கான செய்தி (தமிழும் ஆங்கிலமும்)') + '</summary><pre data-no-localize>' + esc(msg) + '</pre></details>' +
        '<div class="row"><button class="btn quiet" type="button" data-copy="' + esc(msg) + '">' + window.teacherLocale.text('Copy parent message', 'பெற்றோர் செய்தியை நகலெடு') + '</button><button class="btn quiet" type="button" data-print="act-' + esc(x.blocker) + '">' + window.teacherLocale.text('Print this list', 'இந்தப் பட்டியலை அச்சிடு') + '</button></div></article>';
    }).join('') : '<div class="box"><p>' + window.teacherLocale.text('Nobody is blocked this week.', 'இந்த வாரம் யாருக்கும் தடையில்லை.') + '</p></div>';
  }

  /* ---------------- ask ---------------- */
  function renderAskIntro(){
    var lang = $('askLang').value, sug = S.data.suggestions || [];
    $('suggest').innerHTML = sug.map(function(x){ return '<button type="button" data-ask="' + esc(x[lang]) + '">' + esc(x[lang]) + '</button>'; }).join('');
    renderChat();
  }
  function renderChat(){
    var lang = $('askLang').value, ui = window.teacherLocale.text;
    $('chat').innerHTML = S.chat.map(function(m){
      var h = '<div class="q" data-no-localize>' + esc(m.q) + '</div>';
      if (m.pending) return h + '<div class="a"><span class="muted">' + ui('Thinking…', 'பதிலைத் தேடுகிறது…') + '</span></div>';
      if (m.error) return h + '<div class="a"><span class="warn">' + bi(m.error) + '</span></div>';
      var a = m.a;
      var meta = {
        rules: ui('Answered from your class data.', 'உங்கள் வகுப்புத் தரவிலிருந்து கிடைத்த பதில்.'),
        llm: ui('Answered by Sarvam-105B from your class data and the scheme notes. Check before acting.', 'உங்கள் வகுப்புத் தரவையும் திட்டக் குறிப்புகளையும் கொண்டு Sarvam-105B கொடுத்த பதில். செயல்படும் முன் சரிபாருங்கள்.')
      }[a.source];
      return h + '<div class="a"><div class="text" lang="' + m.lang + '" data-no-localize>' + esc(a.answer) + '</div>' +
        (a.suggestions ? '<div class="suggest">' + a.suggestions.map(function(x){ return '<button type="button" data-ask="' + esc(x[lang]) + '">' + esc(x[lang]) + '</button>'; }).join('') + '</div>' : '') +
        (a.used && a.used.length ? '<div class="meta">' + ui('Based on', 'இதன் அடிப்படையில்') + ' · ' + who(a.used, 8) + '</div>' : '') +
        (a.sources && a.sources.length ? '<div class="meta">' + ui('Sources', 'ஆதாரங்கள்') + ' · ' + a.sources.map(function(s){ return '<a href="' + esc(s.url) + '" target="_blank" rel="noopener">' + esc(s.label) + '</a>'; }).join(' · ') + '</div>' : '') +
        (meta ? '<div class="meta">' + meta + '</div>' : '') + '</div>';
    }).join('');
    var c = $('chat'); if (c.lastElementChild) c.lastElementChild.scrollIntoView({ block: 'nearest' });
  }
  function askQ(q){
    q = (q || '').trim(); if (!q) return;
    var m = { q: q, pending: true, lang: $('askLang').value }; S.chat.push(m); renderChat();
    api('/api/ask', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ question: q, lang: m.lang }) })
      .then(function(a){ m.pending = false; m.a = a; renderChat(); })
      .catch(function(e){
        m.pending = false;
        m.error = e.status === 429
          ? { en:'Too many questions in a minute. Wait a little.', ta:'ஒரு நிமிடத்தில் பல கேள்விகள் கேட்கப்பட்டன. சிறிது நேரம் காத்திருங்கள்.' }
          : { en:'Could not get an answer. Try again.', ta:'பதில் கிடைக்கவில்லை. மீண்டும் முயலுங்கள்.' };
        renderChat();
      });
  }
  $('askForm').addEventListener('submit', function(ev){ ev.preventDefault(); var i = $('askInput'); askQ(i.value); i.value = ''; });
  $('askLang').addEventListener('change', renderAskIntro);

  /* ---------------- shared clicks ---------------- */
  document.addEventListener('click', function(ev){
    var t = ev.target;
    var metric = t.closest('.fig[data-metric-filter]');
    if (metric) { S.filter = metric.dataset.metricFilter; S.q = ''; $('search').value = ''; go('students'); $('filters').querySelector('[data-filter="' + S.filter + '"]').focus(); return; }
    var open = t.closest('[data-open]'); if (open) { openDrawer(open.dataset.open, open); return; }
    var row = t.closest('tr[data-roll]'); if (row) { openDrawer(row.dataset.roll, row.querySelector('[data-open]')); return; }
    if (t.closest('#retryDrawer')) { $('closeDrawer').focus(); loadDetail(S.open); return; }
    var g = t.closest('[data-goto]'); if (g) { go(g.dataset.goto); $('t-' + S.tab).focus(); return; }
    var a = t.closest('[data-ask]'); if (a) { askQ(a.dataset.ask); return; }
    var c = t.closest('[data-copy]');
    if (c) {
      var text = c.dataset.copy;
      (navigator.clipboard && navigator.clipboard.writeText ? navigator.clipboard.writeText(text) : Promise.reject()).then(function(){ toast('Copied. Paste it into WhatsApp or SMS.'); }, function(){ toast('Select the message and copy it.'); });
      return;
    }
    var p = t.closest('[data-print]');
    if (p) {
      var card = $(p.dataset.print); card.classList.add('print-me'); document.body.classList.add('printing');
      window.print();
      setTimeout(function(){ card.classList.remove('print-me'); document.body.classList.remove('printing'); }, 500);
    }
  });
  $('reset').addEventListener('click', function(){
    if (!window.confirm('Put the class back to the 25 sample students? Live rows from phones will be cleared.')) return;
    api('/api/reset', { method: 'POST' }).then(function(){ S.keys = {}; closeDrawer(); poll(); toast('Demo reset. The Ranjan family was kept.'); })
      .catch(function(e){ toast(e.status === 401 ? 'Reset needs the class code.' : 'Could not reset: the server did not answer.'); });
  });

  /* ---------------- start ---------------- */
  if (code()) signIn(code()); else showHome();
})();
