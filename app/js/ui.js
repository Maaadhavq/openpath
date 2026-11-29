// Screens, sheets and render for the student app. Ported from the Round 2 prototype; the rules live in engine.js.
import { CHECKED, L, SKILL, QUESTIONS, PATHS, PATH, loadData, skillsFrom, recommend, SCHEMES, SCHEME, evaluate, evaluateAll,
  DOCS, relevantMissing, makePlan, upcomingDates, nextDecision, blankProfile, KAVYA, clone, progressOf, CLASSMATES } from './engine.js';
import { esc, joinL, catL, STR } from './strings.js';
import { runChecks, lastChecks, measureAppSize } from './checks.js';
import { initAudio, playClips, stopClips, speakText, stopSpeech } from './audio.js';
import { startRecording, stopRecording, cancelRecording, isRecording, sendTalk } from './voice.js';
import { initSync, enqueue, clearQueue, flush, netFailed, noteReset, isPublicVoice, checkReset } from './sync.js';

const KAVYA_ROLL = '10B-07';      // Kavya's roll number in class 10-B
let APP_VERSION = null;           // the service-worker cache name, e.g. op-v3
let EVAL = null;                  // data/eval_results.json, if it exists
let roleChosen = false;            // desktop landing: student chosen in this page load

/* ---------------- icons ---------------- */
var ICON = {
  ledger:'<rect x="5" y="3" width="14" height="18" rx="1.5"/><path d="M8 8h8M8 12h8M8 16h5"/>',
  wrench:'<path d="M14.5 4.5a4 4 0 0 0-5 5L4 15l3 3 5.5-5.5a4 4 0 0 0 5-5l-2.5 2.5-2.5-.5-.5-2.5z"/>',
  care:'<circle cx="8" cy="7" r="2.5"/><circle cx="16" cy="8.5" r="2"/><path d="M3.5 19c.5-4 2.5-6 4.5-6s4 2 4.5 6M12.5 19c.4-3 1.8-4.5 3.5-4.5s3.1 1.5 3.5 4.5"/>',
  sprout:'<path d="M12 21v-9"/><path d="M12 12c0-4 3-6 7-6 0 4-3 6-7 6zM12 14c0-3-2.5-5-6-5 0 3 2.5 5 6 5z"/>',
  needle:'<path d="M5 19 18 6"/><circle cx="18.5" cy="5.5" r="1.5"/><path d="M5 19c3 1 6-1 7-4s4-4 7-3"/>',
  abacus:'<rect x="4" y="4" width="16" height="16" rx="1.5"/><path d="M4 9h16M4 15h16"/><circle cx="8" cy="9" r="1.3"/><circle cx="11" cy="9" r="1.3"/><circle cx="14" cy="15" r="1.3"/><circle cx="17" cy="15" r="1.3"/>',
  flask:'<path d="M9 3h6M10 3v6l-5 9a2 2 0 0 0 1.8 3h10.4A2 2 0 0 0 19 18l-5-9V3"/><path d="M7.5 15h9"/>',
  screen:'<rect x="3" y="4" width="18" height="12" rx="1.5"/><path d="M9 20h6M12 16v4"/>',
  speech:'<path d="M4 5h16v10H9l-4 4v-4H4z"/>',
  brush:'<path d="M14 4l6 6-8 8-3-3z"/><path d="M9 15c-3 0-4 2-4 5 3 0 5-1 5-4"/>',
  hammer:'<path d="M14 6l4 4M5 19l9-9"/><path d="M12 4l3-1 6 6-1 3-3-3-2 2-3-3z"/>',
  sun:'<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M2 12h2M20 12h2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/>',
  mic:'<rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5.5 11a6.5 6.5 0 0 0 13 0M12 17.5V21"/>',
  stop:'<rect x="6" y="6" width="12" height="12" rx="1.5"/>',
  speaker:'<path d="M4 9h4l5-4v14l-5-4H4z"/><path d="M16 9a4 4 0 0 1 0 6M18.5 6.5a7.5 7.5 0 0 1 0 11"/>',
  lock:'<rect x="5" y="11" width="14" height="10" rx="1.5"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>',
  gear:'<path d="M4 7h9M17 7h3M4 17h3M11 17h9"/><circle cx="15" cy="7" r="2"/><circle cx="9" cy="17" r="2"/>',
  compass:'<circle cx="12" cy="12" r="9"/><path d="M15.5 8.5l-2 5-5 2 2-5z"/>',
  route:'<circle cx="6" cy="18" r="2"/><circle cx="18" cy="6" r="2"/><path d="M8 18h6a3 3 0 0 0 0-6h-4a3 3 0 0 1 0-6h6"/>',
  calendar:'<rect x="4" y="5" width="16" height="15" rx="1.5"/><path d="M4 10h16M9 3v4M15 3v4"/>',
  shield:'<path d="M12 3l7 3v6c0 4-3 7-7 9-4-2-7-5-7-9V6z"/><path d="M9 12l2 2 4-4"/>',
  play:'<path d="M8 5l11 7-11 7z"/>',
  wifi:'<path d="M2 9a15 15 0 0 1 20 0M5 12.5a10 10 0 0 1 14 0M8.5 16a5 5 0 0 1 7 0"/><circle cx="12" cy="19" r="1"/>'
};
function ic(name){ return '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + ICON[name] + '</svg>'; }

var PIN_SVG = {
  sun:'<svg viewBox="0 0 48 48" aria-hidden="true"><circle cx="24" cy="24" r="9" fill="currentColor"/><path d="M24 5v6M24 37v6M5 24h6M37 24h6M10.6 10.6l4.2 4.2M33.2 33.2l4.2 4.2M10.6 37.4l4.2-4.2M33.2 14.8l4.2-4.2" stroke="currentColor" stroke-width="3" stroke-linecap="round" fill="none"/></svg>',
  star:'<svg viewBox="0 0 48 48" aria-hidden="true"><path d="M24 6l5.3 11.6 12.7 1.3-9.5 8.6 2.7 12.5L24 33.6 12.8 40l2.7-12.5L6 18.9l12.7-1.3z" fill="currentColor"/></svg>',
  leaf:'<svg viewBox="0 0 48 48" aria-hidden="true"><path d="M10 38C10 20 22 9 40 8c0 18-11 30-30 30z" fill="currentColor"/><path d="M12 36 32 16" stroke="var(--maavu)" stroke-width="2.5" fill="none"/></svg>',
  fish:'<svg viewBox="0 0 48 48" aria-hidden="true"><path d="M6 24c6-9 18-12 28-4l8-6v20l-8-6C24 36 12 33 6 24z" fill="currentColor"/><circle cx="16" cy="22" r="2" fill="var(--maavu)"/></svg>',
  moon:'<svg viewBox="0 0 48 48" aria-hidden="true"><path d="M30 6a18 18 0 1 0 12 30A15 15 0 0 1 30 6z" fill="currentColor"/></svg>',
  flower:'<svg viewBox="0 0 48 48" aria-hidden="true"><g fill="currentColor"><circle cx="24" cy="13" r="7"/><circle cx="35" cy="22" r="7"/><circle cx="31" cy="35" r="7"/><circle cx="17" cy="35" r="7"/><circle cx="13" cy="22" r="7"/></g><circle cx="24" cy="26" r="5" fill="var(--mayil-tint)"/></svg>'
};
var PIN_NAME = { sun:L('சூரியன்','sun'), star:L('நட்சத்திரம்','star'), leaf:L('இலை','leaf'), fish:L('மீன்','fish'), moon:L('நிலா','moon'), flower:L('பூ','flower') };
var PIN_CODE = { kavya:['sun','leaf','star'], anbu:['fish','moon','flower'] };

/* ---------------- state ---------------- */
var S;
function store(k, v){ try { if (v == null) localStorage.removeItem(k); else localStorage.setItem(k, JSON.stringify(v)); } catch (e) {} }
function recall(k){ try { var v = localStorage.getItem(k); return v == null ? null : JSON.parse(v); } catch (e) { return null; } }
function localized(x){ return typeof x === 'string' ? x : x[S.lang]; }
function text(x){ return esc(localized(x)); }
function currentLanguage(){
  var saved = recall('op.lang');
  if (saved === 'en') return 'en';
  if (saved && saved !== 'ta') store('op.lang', 'ta');
  return 'ta';
}
function freshState(){
  return { lang:currentLanguage(), screen:'lock', family:recall('op.family'), fam:null, who:null, user:null, greet:null, pin:[], pinMsg:null, reg:null, answers:{}, profile:blankProfile(), detailsDone:false,
    path:null, plan:null, done:{}, story:null, sheet:null, panel:'rules', prevScreen:null };
}
S = freshState();
// Students who joined on this phone: [{ roll, name, pin }]. The first name goes to the teacher with her progress; the PIN stays here.
function joined(){ return recall('op.students') || []; }
function joinedStudent(roll){ return joined().filter(function(x){ return x.roll === roll; })[0] || null; }
// Families on this phone. The Ranjan family has a server account: the phone is sent only at sign-in and stored there
// as a keyed HMAC, never raw. Other demo families stay local, and the picture PIN still protects each profile.
var DEMO_FAMILY = '9876543210';
var RANJAN_FAMILY = '1234567890';
function families(){ return recall('op.families') || []; }
function familyOf(phone){
  if (!phone) return null;
  if (phone === DEMO_FAMILY) return { phone:DEMO_FAMILY, demo:true };
  var saved = families().filter(function(f){ return f.phone === phone; })[0] || null;
  if (phone === RANJAN_FAMILY) return saved || { phone:RANJAN_FAMILY, name:'Ranjan', protected:true };
  return saved;
}
function cleanPhone(v){ var d = String(v || '').replace(/\D/g, ''); if (d.length === 12 && d.indexOf('91') === 0) d = d.slice(2); if (d.length === 11 && d.charAt(0) === '0') d = d.slice(1); return /^\d{10}$/.test(d) ? d : null; }
function maskPhone(p){ return '•••••• ' + p.slice(6); }
function familyName(f){ return f.demo ? L('காவ்யாவின் குடும்பம்', 'Kavya’s family') : f.name ? L(f.name + ' குடும்பம்', 'The ' + f.name + ' family') : L('குடும்பம் ' + maskPhone(f.phone), 'Family ' + maskPhone(f.phone)); }
// Students who joined before families existed belong to the demo family.
function familyStudents(phone){ return joined().filter(function(x){ return (x.family || DEMO_FAMILY) === phone; }); }
function familyTokenFor(id){
  var fam = families().filter(function(f){ return f.serverId === id; })[0];
  return fam && fam.token ? fam.token : null;
}
function queueFamilySnapshots(familyId){
  familyStudents(RANJAN_FAMILY).forEach(function(student){
    var saved = recall('op.state.' + student.roll);
    if (!student.roll || !saved) return;
    enqueue(student.roll, progressOf(saved.answers || {}, saved.path || null, saved.plan || null, saved.done || {}, saved.profile || blankProfile()), student.name || null, familyId);
  });
}
function serverFamily(phone){
  if (phone !== RANJAN_FAMILY) return Promise.resolve(null);
  return fetch('/api/family/login', { method:'POST', headers:{ 'Content-Type':'application/json' }, body:JSON.stringify({ phone:phone }) })
    .then(function(r){ return r.ok ? r.json() : null; })
    .then(function(d){
      if (!d || !d.id || !d.token) return null;
      var list = families().filter(function(f){ return f.phone !== phone; });
      list.push({ phone:phone, name:d.name || 'Ranjan', serverId:d.id, token:d.token });
      store('op.families', list);
      queueFamilySnapshots(d.id);
      flush();
      render();
      return d;
    }).catch(function(){ return null; });
}
function val(id){ var e = document.getElementById(id); return e ? e.value : ''; }
function rollOf(who){ return who === 'kavya' ? KAVYA_ROLL : /^10B-\d{2}$/.test(who || '') ? who : null; }
function pinOf(who){ if (PIN_CODE[who]) return PIN_CODE[who]; var x = joinedStudent(who); return x ? x.pin : null; }
// Each student's progress stays on this phone under op.state.<roll>, behind her picture PIN.
function saveStudent(){
  var roll = rollOf(S.who);
  if (!roll || !S.user || S.screen === 'profile' || (S.screen === 'checks' && S.prevScreen === 'profile')) return;
  store('op.state.' + roll, { answers:S.answers, profile:S.profile, path:S.path, plan:S.plan, done:S.done, detailsDone:S.detailsDone, screen:S.screen === 'checks' ? S.prevScreen : S.screen });
}
function restoreStudent(roll){
  var saved = roll ? recall('op.state.' + roll) : null;
  if (!saved) return false;
  S.answers = saved.answers || {}; S.profile = saved.profile || blankProfile(); S.path = saved.path && PATH[saved.path] ? saved.path : null;
  S.plan = S.path ? saved.plan : null; S.done = saved.done || {}; S.detailsDone = !!saved.detailsDone;
  return saved.screen && saved.screen !== 'lock' ? saved.screen : 'discover';
}

/* Profile photos are device-only and keyed by a local ID, independent of the sync roll. */
const DEMO_PHOTO_ID = '648fe7b5-9028-46d2-b461-34a140da2db2';
const PHOTO_PREFIX = 'op.photo.';
const PHOTO_TYPES = ['image/jpeg', 'image/png', 'image/webp'];
const PHOTO_LIMIT = 10 * 1024 * 1024;
const PHOTO_ERROR = L('படத்தைத் திறக்க முடியவில்லை. 10 MB-க்குள் உள்ள JPEG, PNG அல்லது WebP படத்தைத் தேர்ந்தெடு.', 'Could not open that photo. Choose a JPEG, PNG or WebP image under 10 MB.');
const PHOTO_STORAGE_ERROR = L('இந்த போனில் படத்தைச் சேமிக்க முடியவில்லை.', 'Could not save the photo on this device.');
function profileName(){
  return S.greet || L('ரோல் ' + rollOf(S.who).slice(4), S.user);
}
function profileAvatar(){
  var photo = S.photoSession ? S.photoSession.photo : null;
  var name = localized(profileName());
  var first = Intl.Segmenter ? new Intl.Segmenter(S.lang).segment(name).containing(0).segment : Array.from(name)[0];
  var initials = S.greet ? first.toLocaleUpperCase(S.lang) : rollOf(S.who).slice(4);
  return '<span class="avatar profile-avatar" aria-hidden="true">' +
    (photo ? '<img src="' + esc(photo) + '" alt="">' : esc(initials)) + '</span>';
}
function scrProfile(){
  return '<section class="student-profile stack">' + profileAvatar() + '<h2 class="h">' + text(profileName()) + '</h2>' +
    '<div class="profile-class"><strong>' + text(L('வகுப்பு 10 · பிரிவு B', 'Class 10 · Section B')) + '</strong>' +
    '<p class="note">' + text(L('வகுப்புக் குறியீடு', 'Class code')) + ' 10-B · ' +
    text(L('வரிசை எண்', 'Roll number')) + ' ' + esc(rollOf(S.who)) + '</p></div>' +
    '<p class="note">' + text(L('இந்தப் படம் இந்த போனில் மட்டுமே இருக்கும்.', 'Your photo stays on this device.')) + '</p>' +
    '<div class="row"><button type="button" class="btn" data-act="pick-photo">' +
    text(S.photoSession.photo ? L('படத்தை மாற்று', 'Change photo') : L('படத்தைத் தேர்ந்தெடு', 'Choose photo')) + '</button>' +
    '<input type="file" id="profilePhoto" accept="' + PHOTO_TYPES.join(',') + '" hidden>' +
    (S.photoSession.photo ? '<button type="button" class="btn ghost" data-act="remove-photo">' + text(L('படத்தை நீக்கு', 'Remove photo')) + '</button>' : '') +
    '</div><p id="profilePhotoStatus" class="note" role="status"></p></section>';
}
function updateProfilePhotoView(message, focusAction){
  if (focusAction) {
    var profileTab = document.querySelector('#phNav .profile-nav');
    profileTab.querySelector('.profile-avatar').outerHTML = profileAvatar();
  }
  if (S.screen !== 'profile') return;
  var body = document.getElementById('phBody');
  if (focusAction) {
    body.innerHTML = scrProfile();
    body.querySelector('[data-act="' + focusAction + '"]').focus();
  }
  document.getElementById('profilePhotoStatus').textContent = message ? localized(message) : '';
}
function setProfilePhoto(session, photo){
  try {
    if (!session.id && photo) {
      var records = joined();
      var student = records.find(function(rec){ return rec.roll === S.who && (rec.family || DEMO_FAMILY) === S.family; });
      if (!student) throw new Error('missing local profile');
      student.photoId = student.photoId || crypto.randomUUID();
      localStorage.setItem('op.students', JSON.stringify(records));
      session.id = student.photoId;
    }
    var key = PHOTO_PREFIX + session.id;
    if (photo) localStorage.setItem(key, JSON.stringify(photo));
    else localStorage.removeItem(key);
    session.photo = photo;
    return true;
  } catch (e) {
    updateProfilePhotoView(PHOTO_STORAGE_ERROR);
    return false;
  }
}
async function chooseProfilePhoto(file){
  var session = S.photoSession;
  var request = ++session.request;
  if (!PHOTO_TYPES.includes(file.type) || !file.size || file.size > PHOTO_LIMIT) {
    updateProfilePhotoView(PHOTO_ERROR);
    return;
  }
  try {
    var bitmap = await createImageBitmap(file);
    try {
      if (S.photoSession !== session || session.request !== request) return;
      var canvas = document.createElement('canvas');
      var size = Math.min(bitmap.width, bitmap.height);
      canvas.width = canvas.height = Math.min(size, 192);
      canvas.getContext('2d', { alpha:false }).drawImage(bitmap, (bitmap.width - size) / 2, (bitmap.height - size) / 2, size, size, 0, 0, canvas.width, canvas.height);
      var photo = canvas.toDataURL('image/jpeg', 0.82);
      if (!photo.startsWith('data:image/jpeg;base64,') || photo.length > 100000) throw new Error('invalid photo');
      if (setProfilePhoto(session, photo)) updateProfilePhotoView(L('படம் சேமிக்கப்பட்டது.', 'Photo saved.'), 'pick-photo');
    } finally {
      bitmap.close();
    }
  } catch (e) {
    if (S.photoSession === session && session.request === request) updateProfilePhotoView(PHOTO_ERROR);
  }
}

/* voice state for the current question; never stored */
var V;
function resetVoice(){ V = { state:'idle', qid:null, transcript:null, suggestion:null, fake:false, note:null }; }
resetVoice();

function currentPath(){ return S.path ? PATH[S.path] : null; }
function qIndex(){ for (var i = 0; i < QUESTIONS.length; i++) if (!S.answers[QUESTIONS[i].id]) return i; return QUESTIONS.length; }
function isOnline(){ return navigator.onLine !== false && !netFailed(); }
function narrow(){ try { return window.matchMedia('(max-width:920px), (display-mode: standalone)').matches; } catch (e) { return false; } }

/* ---------------- actions ---------------- */
function answer(qid, oid){
  S.answers[qid] = oid; resetVoice(); render(); scrollTop();
  var qi = qIndex();
  if (qi < QUESTIONS.length) playClips(['q_' + QUESTIONS[qi].id]); else stopClips();
}
function choosePath(id){
  S.path = id; var path = PATH[id];
  S.plan = makePlan(path, S.profile, evaluateAll(S.profile, path)); S.done = {};
  S.screen = 'plan'; render(); scrollTop(); toast(L('திட்டம் தயார்: ' + path.name.ta, 'Plan ready for ' + path.name.en + '.'));
  playClips(['plan_ready']);
}
function reroute(){
  if (!S.plan) return;
  for (var w = 0; w < 4; w++) {
    var open = S.plan[w].filter(function(t){ return !S.done[t.id]; });
    if (open.length) {
      if (w === 3) { toast(L('இது கடைசி வாரம். 3 நாளில் மீண்டும் நினைவூட்டுவோம்.', 'This is the last week. We will remind you again in 3 days.')); return; }
      S.plan[w] = S.plan[w].filter(function(t){ return S.done[t.id]; });
      S.plan[w + 1] = open.concat(S.plan[w + 1]);
      render(); toast(L(open.length + ' படி வாரம் ' + (w + 2) + '-க்கு மாற்றப்பட்டது.', 'Plan updated: ' + open.length + ' step' + (open.length > 1 ? 's' : '') + ' moved to week ' + (w + 2) + '.')); return;
    }
  }
  toast(L('எல்லாப் படிகளும் முடிந்தன.', 'Every step is done.'));
}

/* ---------------- toast ---------------- */
var toastTimer = null;
function toast(msg){
  var t = document.getElementById('toast');
  t.textContent = localized(msg);
  t.hidden = false; clearTimeout(toastTimer); toastTimer = setTimeout(function(){ t.hidden = true; }, 3800);
}

/* ---------------- phone screens ---------------- */
function showRoleGate(){
  var gate = document.getElementById('roleGate');
  if (!gate) return;
  var desktop = window.matchMedia('(min-width: 921px)').matches && !window.matchMedia('(display-mode: standalone)').matches;
  var remembered = false;
  try { remembered = sessionStorage.getItem('op.role') === 'student'; } catch (e) {}
  var inUse = !!(S && (S.user || S.screen !== 'lock'));
  if (roleChosen || remembered || inUse || !desktop) { gate.hidden = true; return; }
  gate.innerHTML = '<div class="role-card">' +
    '<img class="role-mark" src="/icons/openpath.svg" width="56" height="56" alt="">' +
    '<p class="role-kicker">OpenPath</p>' +
    '<h1>' + text(L('மாணவரா, ஆசிரியரா?','Student or teacher?')) + '</h1>' +
    '<p class="role-lead">' + text(L('மாணவர் செயலி அல்லது ஆசிரியர் பலகை.','The student app or the teacher dashboard.')) + '</p>' +
    '<div class="role-actions">' +
      '<button class="role-choice" data-act="role-student">' + ic('compass') + '<b>' + text(L('நான் ஒரு மாணவர்','I am a student')) + '</b><span>' + text(L('பாதைகள், திட்டம், உதவி','Paths, plan and support')) + '</span></button>' +
      '<button class="role-choice" data-act="role-teacher">' + ic('care') + '<b>' + text(L('நான் ஒரு ஆசிரியர்','I am a teacher')) + '</b><span>' + text(L('10-B வகுப்பு பலகை','Class 10-B dashboard')) + '</span></button>' +
    '</div></div>';
  gate.hidden = false;
}
function phTop(){
  return '<div class="ph-row"><div class="brand">' +
    '<img class="brand-mark" src="/icons/openpath.svg" width="28" height="28" alt="">' +
    'OpenPath</div>' +
    '<div class="ph-tools">' +
    '<button class="iconbtn" data-act="settings" aria-label="' + text(STR.settings) + '">' + ic('gear') + '</button>' +
    (S.user ? '<button class="iconbtn" data-act="lock" aria-label="' + text(L('பூட்டி பயனரை மாற்று','Lock and switch user')) + '">' + ic('lock') + '</button>' : '') + '</div></div>';
}
function scrWelcome(){
  var F = S.fam || { step:'enter', phone:'', name:'', msg:null };
  if (F.step === 'new') {
    return '<div class="stack"><h2 class="h">' + text(L('புதிய குடும்பம்','New family')) + '</h2>' +
      '<p class="note">' + text(L('குடும்ப போன் எண் உள்நுழைவுக்காக சேவையகத்திற்கு அனுப்பப்படும்; சேவையகம் அதை மறைக்கப்பட்ட வடிவில் மட்டுமே சேமிக்கும்.','The family phone number is sent for sign-in; the server stores only a protected hash.')) + '</p>' +
      '<div class="field"><label class="label" for="famPhone">' + text(L('குடும்ப போன் எண்','Family phone number')) + '</label><input class="inp" id="famPhone" type="tel" inputmode="tel" maxlength="16" autocomplete="off" value="' + esc(F.phone || '') + '"></div>' +
      '<div class="field"><label class="label" for="famName">' + text(L('குடும்பப் பெயர் (விருப்பம்)','Family name (optional)')) + '</label><input class="inp" id="famName" maxlength="24" autocomplete="off" value="' + esc(F.name || '') + '"></div>' +
      (F.msg ? '<p class="warn">' + text(F.msg) + '</p>' : '') +
      '<div class="row"><button class="btn" data-act="fam-create">' + text(L('குடும்பத்தை உருவாக்கு','Create family')) + '</button></div>' +
      '<button class="link start" data-act="fam-cancel">' + text(STR.back) + '</button></div>';
  }
  return '<div class="stack welcome"><h2 class="h">' + text(L('உனக்கான பாதை, உன் மொழியில்','Your path, in your language')) + '</h2>' +
    '<p class="note intro">' + text(L('உனக்கான வேலைப் பாதைகள், 4 வாரத் திட்டம், உதவித்தொகைகள். இணையம் தேவையில்லை.','Explore career paths, a 4-week plan, and scholarships. Works offline.')) + '</p>' +
    '<div class="field"><label class="label" for="famPhone">' + text(L('குடும்ப போன் எண்','Family phone number')) + '</label><div class="row"><input class="inp" id="famPhone" type="tel" inputmode="tel" maxlength="16" autocomplete="off" value="' + esc(F.phone || '') + '"><button class="btn" data-act="fam-open">' + text(L('திற','Open')) + '</button></div>' +
    (F.msg ? '<p class="warn" role="alert">' + text(F.msg) + '</p>' : '') +
    '<p class="hint">' + text(L('இந்த எண் உள்நுழைவுக்காக அனுப்பப்படும்; சேவையகம் அதை மறைக்கப்பட்ட வடிவில் மட்டுமே சேமிக்கும்.','This number is sent for sign-in; the server stores only a protected hash.')) + '</p></div>' +
    '<div class="family-links"><button class="link" data-act="fam-new">' + text(F.missing ? L('இந்த எண்ணுடன் புதிய குடும்பம்','New family with this number') : L('புதிய குடும்பம்','New family')) + '</button>' +
    '<button class="link" data-act="fam-demo">' + text(L('மாதிரிக் குடும்பத்தைத் திற','Open the demo family')) + '</button></div></div>';
}
function scrLock(){
  var fam = familyOf(S.family);
  if (!fam) return scrWelcome();
  if (!S.who) {
    var people = fam.demo ? [['kavya',L('கா','K'),L('காவ்யா','Kavya'),L('மாணவி, 10ஆம் வகுப்பு','Student, Class 10')], ['anbu',L('அ','A'),L('அன்பு','Anbu'),L('அண்ணன், ITI மாணவர்','Elder brother, ITI student')]] : [];
    return '<div class="stack"><h2 class="h">' + text(familyName(fam)) + '</h2>' +
      '<p class="family-prompt">' + text(L('யார் பயன்படுத்துகிறார்கள்?', 'Who’s using the phone?')) +
      ' <span class="family-number">· ' + esc(maskPhone(fam.phone)) + '</span></p>' +
      '<div class="who">' + people.map(function(x){ return '<button data-act="who" data-id="' + x[0] + '"><span class="avatar">' + text(x[1]) + '</span><span><b>' + text(x[2]) + '</b>' + text(x[3]) + '</span></button>'; }).join('') +
      familyStudents(fam.phone).map(function(x){ var n = x.roll.slice(4); return '<button data-act="who" data-id="' + esc(x.roll) + '"><span class="avatar">' + esc(n) + '</span><span><b>' + esc(x.name || localized(L('ரோல் ' + n,'Roll ' + n))) + '</b>' + text(L('மாணவர், 10-B · ரோல் ' + n, 'Student, Class 10-B · roll ' + n)) + '</span></button>'; }).join('') +
      '<button data-act="who" data-id="new"><span class="avatar">+</span><span>' + text(L('மாணவரைச் சேர்','Add a student')) + '</span></button></div>' +
      '<button class="btn ghost family-switch" type="button" data-act="fam-switch">' + text(L('வேறு குடும்பம்','Switch family')) + '</button></div>';
  }
  if (S.who === 'new') return scrRegister();
  var initial = S.who === 'anbu' ? text(L('அ','A')) : S.who === 'kavya' ? text(L('கா','K')) : esc(S.who.slice(4));
  return '<div class="stack center"><span class="avatar big">' + initial + '</span>' +
    '<h2 class="h">' + text(L('உன் படக் குறியீட்டைத் தொடு','Tap your picture PIN')) + '</h2>' +
    pinpad() +
    (S.pinMsg ? '<p class="warn">' + text(S.pinMsg) + '</p>' : '') +
    (pinLocked() ? '<p class="warn">' + text(L('பல முறை தவறு. 30 நொடிகள் காத்திரு.', 'Too many wrong tries. Wait 30 seconds.')) + '</p>' : '') +
    (S.who === 'kavya' ? '<p class="hint">' + text(L('காவ்யாவின் மாதிரிப் படக் குறியீடு: சூரியன், இலை, நட்சத்திரம்','Demo PIN for Kavya: sun, leaf, star')) + '</p>' : '') +
    '<button class="link" data-act="who-back">' + text(L('வேறு நபர்','Someone else')) + '</button></div>';
}
function pinLocked(){ return !!(S.pinLockUntil && Date.now() < S.pinLockUntil); }
function pinpad(){
  return '<div class="dots">' + [0, 1, 2].map(function(i){ return '<span class="dot ' + (S.pin.length > i ? 'on' : '') + '"></span>'; }).join('') + '</div>' +
    '<div class="pinpad">' + Object.keys(PIN_SVG).map(function(k){ return '<button class="pin" data-act="pin" data-id="' + k + '">' + PIN_SVG[k] + '<span>' + text(PIN_NAME[k]) + '</span></button>'; }).join('') + '</div>';
}
// A student new to this phone: her roll number (sent with her progress), an optional first name (kept on this phone) and a picture PIN.
function scrRegister(){
  var R = S.reg;
  if (R.step === 'roll') {
    return '<div class="stack"><h2 class="h">' + text(L('புதிய மாணவர்','New student')) + '</h2>' +
      '<div class="field"><label class="label" for="regRoll">' + text(L('வகுப்பு 10-B-யில் உன் ரோல் எண்','Your roll number in Class 10-B')) + '</label><input class="inp" id="regRoll" inputmode="numeric" maxlength="2" autocomplete="off" value="' + esc(R.roll) + '"></div>' +
      '<div class="field"><label class="label" for="regName">' + text(L('உன் பெயர் (விருப்பம்)','Your first name (optional)')) + '</label><input class="inp" id="regName" maxlength="24" autocomplete="off" value="' + esc(R.name) + '"></div>' +
      (R.msg ? '<p class="warn">' + text(R.msg) + '</p>' : '') +
      '<p class="note">' + text(L('ஆசிரியர் உன் பெயர், ரோல் எண், முன்னேற்றத்தை மட்டுமே பார்ப்பார். மற்ற விவரங்கள் இந்த போனில் மட்டுமே இருக்கும்.','Your teacher sees your first name, roll number and progress. Your other details stay on this phone.')) + '</p>' +
      '<div class="row"><button class="btn" data-act="reg-next">' + text(L('தொடர்','Continue')) + '</button></div>' +
      '<button class="link start" data-act="who-back">' + text(L('வேறு நபர்','Someone else')) + '</button></div>';
  }
  if (R.step === 'details') return scrDetails(true);
  return '<div class="stack center"><span class="avatar big">' + esc(R.roll.slice(4)) + '</span>' +
    '<h2 class="h">' + text(L('உன் படக் குறியீட்டுக்கு 3 படங்களைத் தொடு','Tap 3 pictures for your PIN')) + '</h2>' +
    '<p class="note">' + text(L('இவற்றை நினைவில் வை. அடுத்த முறை இவற்றைத் தொட்டுத் திறக்கலாம்.','Remember them. Next time, tap the same 3 to open your profile.')) + '</p>' +
    pinpad() + '<button class="link" data-act="reg-back">' + text(STR.back) + '</button></div>';
}
function voiceBlock(q){
  var mine = V.qid === q.id, on = isOnline(), h = '';
  if (!on && !(mine && V.state === 'recording')) {
    h += '<button class="speak" data-act="speak" data-q="' + q.id + '" aria-disabled="true">' + ic('mic') + text(STR.speak) + '</button>';
    return h + '<p class="vstate">' + text(STR.voiceOffline) + '</p>';
  }
  var rec = mine && V.state === 'recording', busy = mine && V.state === 'busy';
  h += '<button class="speak' + (rec ? ' rec' : '') + '" data-act="speak" data-q="' + q.id + '"' + (busy ? ' aria-disabled="true"' : '') + ' aria-label="' + text(rec ? L('பதிவை நிறுத்து','Stop recording') : L('குரலில் பதிலளி','Answer by voice')) + '">' +
    ic(rec ? 'stop' : 'mic') + text(rec ? STR.stop : STR.speak) + '</button>';
  if (rec) h += '<p class="vstate">' + text(STR.recording) + ' <b id="vTimer">0:00</b></p>';
  else if (busy) h += '<p class="vstate">' + text(STR.understanding) + '</p>';
  else if (mine && V.state === 'result') {
    h += '<p class="heard"><span class="inline">' + text(STR.heard) + '</span> <span class="q">“' + esc(V.transcript || '') + '”</span>' + (V.fake ? ' <span class="sim inline">' + text(STR.simulated) + '</span>' : '') + '</p>';
    h += '<p class="vstate" id="sugNote">' + text(strongSuggestion() ? STR.confirm : STR.notCaught) + '</p>';
  } else if (V.note && mine) h += '<p class="vstate">' + text(V.note) + '</p>';
  return h;
}
function strongSuggestion(){ return V.state === 'result' && V.suggestion && V.suggestion.confidence >= 0.5 ? V.suggestion.option_id : null; }
function scrDiscover(){
  var qi = qIndex(), q = QUESTIONS[qi], h = '';
  if (q) {
    var sug = V.qid === q.id ? strongSuggestion() : null;
    h += '<p class="question-context">' + text(L('கேள்வி ' + (qi + 1) + ' / ' + QUESTIONS.length, 'Question ' + (qi + 1) + ' of ' + QUESTIONS.length)) + '</p>' +
      '<div class="qrow question" id="curQ"><h2 class="h">' + text(q.q) + '</h2><button class="iconbtn" data-act="say" data-q="' + qi + '" aria-label="' + text(L('கேள்வியைக் குரலில் கேள்','Read the question aloud')) + '">' + ic('speaker') + '</button></div>' +
      voiceBlock(q) +
      '<div class="tiles">' + q.opts.map(function(o){ return '<button class="tile' + (sug === o.id ? ' suggested' : '') + '" data-act="ans" data-q="' + q.id + '" data-o="' + o.id + '"' + (sug === o.id ? ' aria-describedby="sugNote"' : '') + '>' + ic(o.icon) + '<span>' + text(o.label) + '</span></button>'; }).join('') + '</div>';
    if (S.who === 'kavya') h += '<button class="link start" data-act="sample-answers">' + text(L('காவ்யாவின் மாதிரிப் பதில்களைப் பயன்படுத்து','Use Kavya’s sample answers')) + '</button>';
  } else if (S.detailsDone) {
    h += '<h2 class="h">' + text(L('உன் திறன்கள்','Your skills')) + '</h2>' +
      '<button class="btn" data-act="go" data-s="skills">' + text(L('தொடர்','Continue')) + '</button>' +
      '<button class="link start" data-act="go" data-s="details">' + text(L('என் பள்ளி, குடும்ப விவரங்களை மாற்று','Change my school and family details')) + '</button>';
  } else {
    h += '<h2 class="h">' + text(L('உன் பள்ளி, குடும்ப விவரங்கள்','Your school and family details')) + '</h2>' +
      '<p class="note">' + text(L('இந்த விவரங்கள் இந்த போனில் மட்டுமே இருக்கும்.','These details stay on this phone.')) + '</p>' +
      '<button class="btn" data-act="go" data-s="details">' + text(L('தொடர்','Continue')) + '</button>';
  }
  if (qi) {
    h += '<details class="group answer-history"><summary>' + text(L('உன் பதில்கள்','Your answers')) + '</summary>' +
      QUESTIONS.slice(0, qi).map(function(previous){
        var choice = previous.opts.find(function(o){ return o.id === S.answers[previous.id]; });
        return choice ? '<div class="msg">' + text(previous.q) + '</div><div class="msg me">' + text(choice.label) + '</div>' : '';
      }).join('') + '</details>';
  }
  return h;
}
var ROWS = [
  { k:'gender', q:L('பாலினம்','Gender'), o:[['girl',L('பெண்','Girl')],['boy',L('ஆண்','Boy')],['third',L('மூன்றாம் பாலினம்','Third gender')]] },
  { k:'cls', q:L('வகுப்பு','Class'), o:[[9,L('9','9')],[10,L('10','10')],[11,L('11','11')],[12,L('12','12')],[13,L('கல்லூரி / ITI முதல் ஆண்டு','College or ITI, year 1')]] },
  { k:'school', q:L('பள்ளி','School'), o:[['govt',L('அரசு','Government')],['aided',L('அரசு உதவி பெறும்','Government-aided')],['private',L('தனியார்','Private')]] },
  { k:'since6', q:L('6ஆம் வகுப்பு முதல் இதே வகைப் பள்ளியா?','Same kind of school since Class 6?'), o:[[true,L('ஆம்','Yes')],[false,L('இல்லை','No')]] },
  { k:'medium', q:L('பயிற்று மொழி','Medium of study'), o:[['tamil',L('தமிழ்','Tamil')],['english',L('ஆங்கிலம்','English')]] },
  { k:'community', q:L('சமூகம்','Community'), o:[['SC',L('SC','SC')],['ST',L('ST','ST')],['BC',L('BC','BC')],['MBC',L('MBC','MBC')],['DNC',L('DNC','DNC')],['OC',L('OC','OC')],['NA',L('சொல்ல விருப்பமில்லை','Prefer not to say')]] },
  { k:'income', q:L('குடும்ப ஆண்டு வருமானம்','Family income a year'), o:[['lt1',L('₹1 லட்சத்துக்குள்','Under ₹1 lakh')],['1to2.5',L('₹1–2.5 லட்சம்','₹1–2.5 lakh')],['2.5to4.5',L('₹2.5–4.5 லட்சம்','₹2.5–4.5 lakh')],['4.5to8',L('₹4.5–8 லட்சம்','₹4.5–8 lakh')],['gt8',L('₹8 லட்சத்துக்கு மேல்','Over ₹8 lakh')],['unknown',L('தெரியாது','Not sure')]] },
  { k:'firstGen', q:L('உன் குடும்பத்தில் முதல் பட்டதாரி நீதானா?','Will you be the first graduate in your family?'), o:[[true,L('ஆம்','Yes')],[false,L('இல்லை','No')],['unknown',L('தெரியாது','Not sure')]] },
  { k:'top20', q:L('+2 மதிப்பெண் உன் வாரியத்தின் முதல் 20%-க்குள்?','Class 12 marks in your board’s top 20%?'), show:function(p){ return p.cls != null && p.cls >= 12; }, o:[[true,L('ஆம்','Yes')],[false,L('இல்லை','No')],['unknown',L('தெரியாது','Not sure')]] }
];
function scrDetails(adding){
  var p = S.profile;
  var h = '<h2 class="h">' + text(adding ? L('பள்ளி, குடும்ப விவரங்கள்','School and family details') : L('உன்னைப் பற்றி சில விவரங்கள்','A few details about you')) + '</h2>' +
    (adding ? '<p class="note">' + text(L('உதவித்தொகைகளைச் சரிபார்க்க இவை தேவை. தெரியாதவற்றை விட்டுவிடலாம்; பிறகு மாற்றலாம்.','These are used to check scholarships. Skip anything you don’t know; you can change them later.')) + '</p>' : '') +
    '<div class="banner">' + ic('lock') + '<div>' + text(L('இவை இந்த போனில் மட்டுமே இருக்கும். ஆசிரியருக்கோ எங்கள் சர்வருக்கோ அனுப்பப்படாது.','These stay on this phone. They are never sent to your teacher or to our server.')) + '</div></div>';
  ROWS.forEach(function(r){
    if (r.show && !r.show(p)) return;
    h += '<div class="field"><span class="label">' + text(r.q) + '</span><div class="seg">' + r.o.map(function(o){
      var on = p[r.k] === o[0];
      return '<button data-act="set" data-k="' + r.k + '" data-v="' + esc(JSON.stringify(o[0])) + '" aria-pressed="' + on + '">' + text(o[1]) + '</button>';
    }).join('') + '</div></div>';
  });
  h += '<div class="field"><span class="label">' + text(L('உன்னிடம் உள்ள ஆவணங்கள்','Documents you have')) + '</span><div class="seg">' + Object.keys(DOCS).map(function(d){
    return '<button data-act="doc" data-d="' + d + '" aria-pressed="' + (p.docs[d] === true) + '">' + text(DOCS[d].name) + '</button>';
  }).join('') + '</div></div>';
  if (adding) return '<div class="stack">' + h + '<div class="row"><button class="btn" data-act="reg-details">' + text(L('தொடர்','Continue')) + '</button></div><button class="link start" data-act="reg-back">' + text(STR.back) + '</button></div>';
  h += '<div class="row">' + (S.who === 'kavya' ? '<button class="btn ghost" data-act="sample-profile">' + text(L('காவ்யாவின் மாதிரி விவரங்களை நிரப்பு','Fill Kavya’s sample details')) + '</button>' : '') +
    '<button class="btn" data-act="go" data-s="skills">' + text(L('தொடர்','Continue')) + '</button></div>';
  return h;
}
function topSkills(){
  var sk = skillsFrom(S.answers);
  return Object.keys(sk).sort(function(a, b){ return sk[b] - sk[a]; }).slice(0, 3);
}
function scrSkills(){
  if (qIndex() < QUESTIONS.length) return emptyState(L('முதலில் மூன்று கேள்விகளுக்குப் பதில் சொல்','Answer the three questions first'), 'discover');
  var from = {};
  QUESTIONS.forEach(function(q){ var o = q.opts.filter(function(x){ return x.id === S.answers[q.id]; })[0]; Object.keys(o.tags).forEach(function(k){ (from[k] = from[k] || []).push(o.label); }); });
  return '<h2 class="h">' + text(L('நீ ஏற்கனவே பயன்படுத்தும் திறன்கள்','Skills you already use')) + '</h2>' +
    topSkills().map(function(k){ return '<div class="card"><span class="h3">' + text(SKILL[k]) + '</span><p class="meta">' + text(catL(L('இதிலிருந்து: ','From: '), joinL(from[k]))) + '</p></div>'; }).join('') +
    '<div class="row"><button class="btn" data-act="go" data-s="paths">' + text(L('ஆம், இது நான்','Yes, that’s me')) + '</button><button class="btn quiet" data-act="redo">' + text(L('மீண்டும் பதில் சொல்','Answer again')) + '</button></div>';
}
// A pulli kolam: eight dots and one unbroken line looping around four of them. Used only for empty states.
var KOLAM = '<svg class="kolam" viewBox="0 0 60 60" aria-hidden="true"><g fill="currentColor"><circle cx="12" cy="12" r="2.2"/><circle cx="30" cy="12" r="2.2"/><circle cx="48" cy="12" r="2.2"/><circle cx="12" cy="30" r="2.2"/><circle cx="48" cy="30" r="2.2"/><circle cx="12" cy="48" r="2.2"/><circle cx="30" cy="48" r="2.2"/><circle cx="48" cy="48" r="2.2"/></g><path d="M30 30C22 22 22 3 30 3C38 3 38 22 30 30C38 22 57 22 57 30C57 38 38 38 30 30C38 38 38 57 30 57C22 57 22 38 30 30C22 38 3 38 3 30C3 22 22 22 30 30Z" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linejoin="round"/></svg>';
function emptyState(msg, target){
  return '<div class="card"><div class="empty-kolam">' + KOLAM + '<p class="why">' + text(msg) + '</p></div><button class="btn" data-act="go" data-s="' + target + '">' + text(L('அங்கே செல்','Go there')) + '</button></div>';
}
function scrPaths(){
  if (qIndex() < QUESTIONS.length) return emptyState(L('முதலில் மூன்று கேள்விகளுக்குப் பதில் சொல்','Answer the three questions first'), 'discover');
  var rec = recommend(S.answers, S.profile), sk = rec.skills;
  var list = rec.picks.map(function(c){ return { c:c, wild:false }; });
  if (rec.wild) list.push({ c:rec.wild, wild:true });
  var h = '<h2 class="h">' + text(L('உனக்கான பாதைகள்','Paths for you')) + '</h2>';
  list.forEach(function(x){
    var p = x.c.path, chosen = S.path === p.id;
    var match = Object.keys(p.tags).filter(function(k){ return sk[k]; }).sort(function(a, b){ return p.tags[b] * sk[b] - p.tags[a] * sk[a]; }).slice(0, 2).map(function(k){ return SKILL[k]; });
    h += '<article class="card' + (chosen ? ' chosen' : '') + '" data-path="' + p.id + '">' +
      '<div class="row"><span class="chip ' + (x.wild ? 'wild' : 'ok') + '">' + text(x.wild ? L('வித்தியாசமான வாய்ப்பு','Wildcard') : L('பொருத்தமானது','Good fit')) + '</span></div>' +
      '<span class="h3">' + text(p.name) + '</span><p class="meta">' + text(p.route) + '</p>' +
      (match.length ? '<p class="why">' + text(catL(L('பொருந்துவது: ','Matches: '), joinL(match))) + '</p>' : '<p class="why">' + text(L('நீ இன்னும் யோசிக்காத ஒரு வழி','A road you may not have thought about')) + '</p>') +
      (S.story === p.id ? '<blockquote class="story">' + text(p.story) + '<small>' + text(L('இது ஒரு மாதிரிக் கதை. மாதிரியில் சாதனக் குரல் பயன்படுத்தப்படுகிறது.','Illustrative story; the demo uses the device voice.')) + '</small></blockquote>' : '') +
      '<div class="row"><button class="btn ghost" data-act="story" data-id="' + p.id + '">' + ic('play') + text(L('கதை கேள்','Play story')) + '</button>' +
      '<button class="btn" data-act="choose" data-id="' + p.id + '">' + text(chosen ? L('தேர்ந்தெடுத்தது','Chosen') : L('இதைத் தேர்ந்தெடு','Choose this')) + '</button></div></article>';
  });
  return h;
}
function scrPlan(){
  var path = currentPath();
  if (!path) return emptyState(L('முதலில் ஒரு பாதையைத் தேர்ந்தெடு','Choose a path first'), 'paths');
  var all = [].concat.apply([], S.plan), done = all.filter(function(t){ return S.done[t.id]; }).length;
  var h = '<h2 class="h">' + text(L('உன் 4 வாரத் திட்டம்','Your 4-week plan')) + '</h2><p class="note">' + text(path.name) + '</p>' +
    '<div class="row"><button class="btn ghost" data-act="plan-story">' + ic('play') + text(L('கதையைக் கேள் (மாதிரிக் குரல்)','Play story (simulated voice)')) + '</button></div>';
  // pulli: one dot per step, grouped by week; a done step is a filled dot
  h += '<div class="pulli" role="img" aria-label="' + text(L(all.length + ' படிகளில் ' + done + ' முடிந்தன', done + ' of ' + all.length + ' steps done')) + '">' + S.plan.map(function(week, w){
    return '<span class="wk"><small>' + esc(S.lang === 'en' ? 'Week ' + (w + 1) : 'வாரம் ' + (w + 1)) + '</small>' + (week.length ? week.map(function(t){ return '<i class="pd' + (S.done[t.id] ? ' on' : '') + '"></i>'; }).join('') : '–') + '</span>';
  }).join('') + '</div>';
  var dates = upcomingDates(path, S.profile);
  h += '<section class="agenda" aria-labelledby="plan-dates"><h3 id="plan-dates">' + text(L('வரவிருக்கும் தேதிகள்','Upcoming dates')) + '</h3><ul class="agenda-list" role="list">' +
    dates.map(function(date){
      return '<li><div class="agenda-date"><strong>' + text(date.month) + '</strong>' +
        (date.year ? '<span>' + date.year + '</span>' : '') +
        (date.certainty ? '<small>' + text(date.certainty) + '</small>' : '') +
        '</div><div class="agenda-event"><strong>' + text(date.title) + '</strong>' +
        (date.note ? '<small>' + text(date.note) + '</small>' : '') + '</div></li>';
    }).join('') + '</ul></section>';
  S.plan.forEach(function(week, w){
    h += '<div class="week"><h4>' + text(L('வாரம் ' + (w + 1), 'Week ' + (w + 1))) + '</h4>' + (week.length ? week.map(function(t){
      var d = !!S.done[t.id];
      return '<label class="task' + (d ? ' done' : '') + '"><input type="checkbox" data-act="task" data-id="' + t.id + '"' + (d ? ' checked' : '') + '><span>' + text(t.text) + '</span></label>';
    }).join('') : '<p class="note">' + text(L('இந்த வாரம் எதுவும் இல்லை','Nothing left this week')) + '</p>') + '</div>';
  });
  h += '<div class="row between" style="align-items:center"><span class="note" id="planDone">' + done + '/' + all.length + ' ' + text(L('முடிந்தது','done')) + '</span>' +
    '<button class="btn quiet" data-act="reroute">' + text(L('ஒரு படி தவறியதா?','Missed a step?')) + '</button></div>';
  return h;
}
var STATUS = {
  yes:{ cls:'ok', label:L('இப்போது தகுதி','Eligible now') }, likely:{ cls:'ok', label:L('தகுதி இருக்கலாம்','Likely eligible') },
  later:{ cls:'', label:L('பின்னர் தகுதி','Eligible later') }, 'if':{ cls:'', label:L('படிப்பைப் பொறுத்து','Depends on course') },
  ask:{ cls:'warn', label:L('ஒரு பதில் தேவை','Needs an answer') }, no:{ cls:'no', label:L('பொருந்தாது','Not for you') }
};
function reasonOf(e){
  var s = e.s;
  if (e.status === 'no') {
    if (e.timing === 'past') return L('9, 10ஆம் வகுப்புகளுக்கு மட்டும்','Only for Class 9 and 10');
    var f = e.trace.filter(function(x){ return x.r === false; })[0];
    return catL(L('தேவை: ','Requires: '), f.c.label);
  }
  if (e.status === 'ask') { var u = e.trace.filter(function(x){ return x.r === null; })[0]; return u ? catL(L('விவரங்கள் பக்கத்தில் பதில் சொல்: ','Answer on the details screen: '), u.c.label) : L('உன் வகுப்பைச் சொல்','Tell us your class'); }
  if (e.status === 'if') { var pc = e.trace.filter(function(x){ return x.r === 'path'; })[0]; return catL(L('தகுதி: ','Eligible '), pc.c.ifText); }
  var parts = [];
  if (e.status === 'later') parts.push(s.when === '11+' ? L('11ஆம் வகுப்பு முதல்','From Class 11') : L('பட்டம், டிப்ளமோ அல்லது ITI-யில் சேரும்போது','When you join a degree, diploma or ITI'));
  e.trace.forEach(function(x){ if (x.r === 'future' && x.c.future) parts.push(x.c.future); });
  if (e.likely) parts.push(L('BC/MBC: உன் சமூகம் மத்திய OBC பட்டியலில் உள்ளதா என உறுதிசெய்','BC/MBC: confirm your community is on the central OBC list'));
  if (!parts.length) parts.push(L('எல்லா நிபந்தனைகளும் பொருந்துகின்றன','All conditions met'));
  return L(parts.map(function(x){ return x.ta; }).join(' · '), parts.map(function(x){ return x.en; }).join(' · '));
}
function schemeCard(e){
  var st = STATUS[e.status], s = e.s, now = e.status === 'yes' || e.status === 'likely';
  var miss = (now || e.status === 'later') && e.missing.length ? '<p class="missing">' + text(catL(L('இல்லாத ஆவணம்: ','Missing: '), joinL(e.missing.map(function(d){ return DOCS[d].name; })))) + '</p>' : '';
  return '<article class="card" data-scheme="' + s.id + '" data-status="' + e.status + '"><div class="row"><span class="chip ' + st.cls + '">' + text(st.label) + '</span></div><span class="h3">' + text(s.name) + '</span>' +
    '<p class="benefit">' + text(s.benefit) + '</p><p class="reason">' + text(reasonOf(e)) + '</p>' + miss +
    '<p class="src">' + (S.lang === 'en' ? esc(s.by) + ' · ' : '') + '<a href="' + s.source.url + '" target="_blank" rel="noopener">' + text(L('விதிகளுக்கான ஆதாரம்', s.source.label)) + '</a> · ' + text(L('சரிபார்த்த தேதி: 22 நவம்பர் 2026', 'checked ' + CHECKED)) + '</p>' +
    (now ? '<button class="btn" data-act="ready" data-id="' + s.id + '">' + text(L('விண்ணப்பத்துக்குத் தயாராகு','Get ready to apply')) + '</button>' : '') + '</article>';
}
function scrSupport(){
  var evals = evaluateAll(S.profile, currentPath());
  var g = { now:[], later:[], ifp:[], ask:[], no:[] };
  evals.forEach(function(e){ ({ yes:g.now, likely:g.now, later:g.later, 'if':g.ifp, ask:g.ask, no:g.no })[e.status].push(e); });
  var h = '<h2 class="h">' + text(L('உனக்குக் கிடைக்கும் உதவி','Support you can get')) + '</h2>';
  function sec(title, arr){ return arr.length ? '<p class="group-h">' + text(title) + '</p>' + arr.map(schemeCard).join('') : ''; }
  h += sec(L('இப்போது','Now'), g.now) + sec(L('பின்னர்','Later, if you stay on track'), g.later) + sec(L('நீ தேர்ந்தெடுக்கும் படிப்பைப் பொறுத்து','Depends on the course you choose'), g.ifp) + sec(L('ஒரு பதில் தேவை','Needs one more answer'), g.ask);
  if (g.no.length) h += '<details class="group"><summary>' + text(L('உனக்குப் பொருந்தாதவை (' + g.no.length + ')', 'Not for you (' + g.no.length + '), with the reason')) + '</summary>' + g.no.map(schemeCard).join('') + '</details>';
  return h;
}
function scrChecks(){
  return '<button class="link start" data-act="checks-back">' + text(STR.back) + '</button><div class="pbody embed">' + panelChecks() + '</div>';
}
function sheetReady(id){
  var s = SCHEME[id], e = evaluate(s, S.profile, currentPath());
  return '<div class="sheet-bg" data-act="close-sheet"><div class="sheet" data-stop="1" role="dialog" aria-modal="true" tabindex="-1" aria-label="' + text(L('விண்ணப்பத்துக்குத் தயாராகு','Get ready to apply')) + '">' +
    '<h2 class="h3">' + text(s.name) + '</h2>' +
    s.docs.map(function(d){ var have = S.profile.docs[d] === true; return '<div class="doc"><div><b>' + text(DOCS[d].name) + '</b>' + (have ? '' : '<span class="meta">' + text(DOCS[d].how) + '</span>') + '</div><span class="' + (have ? 'have' : 'need') + '">' + text(have ? L('உள்ளது','Have it') : L('இல்லை','Missing')) + '</span></div>'; }).join('') +
    '<div class="banner">' + ic('shield') + '<div>' + text(L('இந்தத் திரையை உன் ஆசிரியர் அல்லது இ-சேவை பணியாளரிடம் காட்டு. அவர்கள் அதிகாரப்பூர்வ இணையதளத்தில் விண்ணப்பிப்பார்கள்.','Show this screen to your teacher or the e-Sevai operator. They submit it on the official portal.')) + '</div></div>' +
    (e.likely ? '<p class="missing">' + text(L('BC/MBC: உன் சமூகம் மத்திய OBC பட்டியலில் உள்ளதா என ஆசிரியரிடம் உறுதிசெய்','BC/MBC: check with your teacher that your community is on the central OBC list')) + '</p>' : '') +
    '<button class="btn" data-act="close-sheet">' + text(L('சரி','Done')) + '</button></div></div>';
}
document.addEventListener('appearancechange', function(){
  if (S?.sheet === 'settings') renderSheet();
});

function sheetSettings(){
  var langs = [['ta', 'தமிழ்'], ['en', 'English']];
  return '<div class="sheet-bg" data-act="close-sheet"><div class="sheet" data-stop="1" role="dialog" aria-modal="true" tabindex="-1" aria-label="' + text(STR.settings) + '">' +
    '<h2 class="h3">' + text(STR.settings) + '</h2>' +
    '<div class="field"><span class="label">' + text(STR.language) + '</span><div class="seg">' + langs.map(function(x){ return '<button data-act="setlang" data-v="' + x[0] + '" lang="' + x[0] + '" aria-pressed="' + (S.lang === x[0]) + '">' + esc(x[1]) + '</button>'; }).join('') + '</div></div>' +
    '<button class="theme-toggle" type="button" role="switch" data-act="toggle-theme" aria-checked="' + window.openPathAppearance.isDark() + '">' + text(STR.darkMode) +
      '<span class="theme-track" aria-hidden="true"></span></button>' +
    (isPublicVoice() ? '' : '<div class="field"><label class="label" for="passcode">' + text(STR.passcode) + '</label><div class="row"><input class="inp" id="passcode" inputmode="numeric" autocomplete="off" value="' + esc(recall('op.passcode') || '') + '"><button class="btn" data-act="save-passcode">' + text(STR.save) + '</button></div></div>') +
    '<div class="sheet-actions"><button class="link" data-act="open-checks">' + text(STR.checks) + '</button><button class="link" data-act="reset">' + text(STR.resetDemo) + '</button></div>' +
    '<p class="note"><span class="inline">' + text(STR.version) + '</span>: ' + (APP_VERSION ? esc(APP_VERSION) : text(STR.notInstalled)) + '</p>' +
    '<button class="link" data-act="close-sheet">' + text(STR.close) + '</button></div></div>';
}
function phNav(){
  var tabs = [['discover','compass',L('கண்டறி','Discover')], ['paths','route',L('பாதைகள்','Paths')], ['plan','calendar',L('திட்டம்','Plan')], ['support','shield',L('உதவி','Support')]];
  var group = { discover:'discover', details:'discover', skills:'discover', paths:'paths', plan:'plan', support:'support' }[S.screen];
  var links = tabs.map(function(t){ return '<button data-act="go" data-s="' + t[0] + '"' + (group === t[0] ? ' aria-current="page"' : '') + '>' + ic(t[1]) + '<span>' + text(t[2]) + '</span></button>'; }).join('');
  if (!S.user) return links;
  var name = text(profileName());
  return links + '<button class="profile-nav" data-act="go" data-s="profile" aria-label="' + name + ', ' +
    text(L('சுயவிவரம்', 'profile')) + '"' + (S.screen === 'profile' ? ' aria-current="page"' : '') + '>' +
    profileAvatar() + '<span class="profile-nav-name">' + name + '</span></button>';
}

/* ---------------- side panel (laptop width) ---------------- */
var MARK = { 'true':['yes',L('ஆம்','yes')], 'false':['no',L('இல்லை','no')], 'null':['ask','?'],
  likely:['likely',L('வாய்ப்புள்ளது','likely')], future:['later',L('பின்னர்','later')], path:['if',L('படிப்பைப் பொறுத்து','if course')] };
function panelRules(){
  var path = currentPath(), evals = evaluateAll(S.profile, path);
  return '<h2>' + text(L('விதிகள் எப்படி செயல்படுகின்றன', 'How it decides')) + '</h2><p class="note">' + text(L('ஒவ்வொரு முடிவும் ஆதாரத்துடன் கூடிய விதியைப் பயன்படுத்துகிறது. குரல் மாதிரி நீ சொன்ன பதிலுக்குப் பொருந்தும் படத்தை மட்டும் பரிந்துரைக்கிறது. தகுதியை விதிகள்தான் தீர்மானிக்கின்றன.', 'Every result comes from a rule with a source. The voice model suggests a picture that matches the spoken answer. Eligibility is determined by the rules.')) + '</p>' +
    evals.map(function(e){
      var st = STATUS[e.status];
      return '<details class="scheme"><summary><span>' + text(e.s.name) + '</span><span class="chip ' + st.cls + '">' + text(st.label) + '</span></summary>' +
        '<ul class="trace">' + e.trace.map(function(x){ var m = MARK[String(x.r)]; return '<li><span class="mark ' + m[0] + '">' + text(m[1]) + '</span><span>' + text(x.c.label) + ' <code>' + esc(x.c.code) + '</code></span></li>'; }).join('') +
        '<li><span class="mark ' + (e.timing === 'past' ? 'no' : e.timing === 'now' ? 'yes' : e.timing ? 'later' : 'ask') + '">' + text(L(({past:'கடந்தது',now:'இப்போது',future:'பின்னர்'})[e.timing] || '?', e.timing || '?')) + '</span><span>' + text(L('காலம்','timing')) + ' <code>' + esc(e.s.when) + '</code></span></li></ul>' +
        '<p class="src">' + text(L('சரிபார்த்த தேதி: 22 நவம்பர் 2026', e.s.source.label + ' · checked ' + CHECKED)) + '</p></details>';
    }).join('');
}
function fmtMs(ms){ return ms == null ? '–' : (ms / 1000).toFixed(1) + ' s'; }
function pct(x){ return x == null ? '–' : Math.round(x * 1000) / 10 + '%'; }
function speechChecks(){
  var e = EVAL;
  if (!e) return '<h3 class="h3">' + text(L('உண்மையான தமிழ்ப் பேச்சில் அளவீடு', 'Measured on real Tamil speech')) + '</h3><div class="check"><span class="big">–</span><p>' + text(L('இன்னும் அளவிடப்படவில்லை.', 'Not measured yet.')) + '</p><small>' + text(L('தமிழ்க் குரல் பதிவுகளை ஆய்வு செய்ததும் இந்த அளவீடுகள் தோன்றும்.', 'The eval script writes these numbers after it runs on our Tamil recordings.')) + '</small></div>';
  var lat = e.latency_ms || {}, tot = lat.total || {};
  return '<h3 class="h3">' + text(L('உண்மையான தமிழ்ப் பேச்சில் அளவீடு', 'Measured on real Tamil speech')) + '</h3>' +
    '<p class="note">' + esc(e.date) + ' · ' + text(L(e.recordings + ' பதிவுகள் · ' + e.speakers + ' பெரியவர்கள்', e.recordings + ' recordings · ' + e.speakers + ' speakers. The speakers were adults.')) + (e.fake ? ' <b class="sim">' + text(L('மாதிரிக் குரல் அளவீடு.', 'Simulated voice: not a real measurement.')) + '</b>' : '') + '</p>' +
    '<div class="checks">' +
    '<div class="check"><span class="big">' + pct(e.cer) + '</span><p>' + text(L('பேச்சை எழுத்தாக மாற்றும்போது ஏற்பட்ட எழுத்துப் பிழை விகிதம் (Saaras v4).', 'character error rate of the speech-to-text (Saaras v4) against what each speaker read out.')) + '</p><small>' + text(L('குறைந்த பிழை விகிதம் சிறந்தது.', 'Lower is better.')) + '</small></div>' +
    '<div class="check"><span class="big">' + e.correct + '/' + e.recordings + '</span><p>' + text(L('சரியான படத்துடன் பொருந்திய பதில்கள் (Sarvam-105B).', 'answers matched to the right picture (Sarvam-105B, with the keyword fallback).')) + '</p><small>' + pct(e.no_suggestion_rate) + text(L(' பதில்களுக்கு பரிந்துரை இல்லை. மாணவர் படத்தைத் தேர்ந்தெடுக்கலாம்.', ' got no suggestion, so the student just taps.')) + '</small></div>' +
    '<div class="check"><span class="big">' + fmtMs(tot.p50) + '</span><p>' + text(L('பேச்சுக்குப் பிறகு பரிந்துரை கிடைக்க எடுத்த நடு நேரம்; 90ஆம் சதவீத நேரம் ', 'median time from the end of speaking to the suggestion; 90th percentile ')) + fmtMs(tot.p90) + '.</p><small>' + text(L('இணைய நேரமும் இந்த அளவீட்டில் அடங்கும்.', 'Measured from the client, including the network.')) + '</small></div>' +
    '<div class="check"><span class="big">₹' + (e.cost_per_conversation_inr == null ? '–' : e.cost_per_conversation_inr.toFixed(2)) + '</span><p>' + text(L('மூன்று குரல் பதில்களுக்கான மதிப்பிடப்பட்ட செலவு, வரிக்கு முன்.', 'estimated cost of one Discover conversation (3 spoken answers), before GST.')) + '</p><small>' + (S.lang === 'en' ? esc(e.cost_basis || '') : '') + '</small></div>' +
    '</div>';
}
function panelChecks(){
  var t = lastChecks() || runChecks();
  return '<h2>' + text(STR.checks) + '</h2><p class="note">' + text(L('செயலியைத் திறக்கும்போது இந்தச் சோதனைகள் சாதனத்தில் இயங்கும்.', 'These run on this device each time the app opens. Nothing here is typed in by hand.')) + '</p><div class="checks">' +
    '<div class="check"><span class="big ' + (t.passed === t.total ? '' : 'bad') + '" id="ckRules">' + t.passed + '/' + t.total + '</span><p>' + text(L('விதிச் சோதனைகள் வெற்றி. ஒவ்வொரு சோதனையும் திட்டத்தின் அதிகாரப்பூர்வ விதிகளைப் பின்பற்றுகிறது.', 'rule tests pass. Each case was written from the scheme criteria in the linked sources.')) + '</p><small>' + t.schemes + ' schemes, ' + t.rules + ' rule checks, each with a source and check date.</small></div>' +
    '<div class="check"><span class="big ' + (t.changed ? 'bad' : '') + '">' + t.changed + '</span><p>' + text(L(t.N.toLocaleString('en-IN') + ' மாதிரி மாணவர்களில் பாலினத்தை மட்டும் மாற்றியபோது பாதைகள் மாறியவர்கள்.', 'of ' + t.N.toLocaleString('en-IN') + ' random students got different paths when only their gender was flipped.')) + '</p><small>' + text(L('பாதையைப் பரிந்துரைக்க பாலினம் பயன்படுத்தப்படாது.', 'Path matching never reads gender. This test fails if anyone adds it.')) + '</small></div>' +
    '<div class="check"><span class="big">' + (t.ms < 1000 ? Math.round(t.ms) + ' ms' : (t.ms / 1000).toFixed(1) + ' s') + '</span><p>' + text(L(t.M.toLocaleString('en-IN') + ' மாதிரி மாணவர்களுக்கு ' + t.schemes + ' திட்டங்களைச் சாதனத்தில் சரிபார்க்க எடுத்த நேரம்.', 'to check all ' + t.schemes + ' schemes for ' + t.M.toLocaleString('en-IN') + ' random students on this device.')) + '</p><small>' + text(L('மாணவர் ஒருவருக்கு சுமார் ' + (t.perMs * 1000).toFixed(0) + ' மைக்ரோவிநாடிகள்.', 'About ' + (t.perMs * 1000).toFixed(0) + ' microseconds per student, with no server.')) + '</small></div>' +
    '<div class="check"><span class="big">' + t.calls + '</span><p>' + text(L('மாணவர் செயலியின் பகுதிகளுக்குத் தேவையான இணையக் கோரிக்கைகள்.', 'network calls during a full student flow: discover, paths, plan and eligibility.')) + '</p><small>' + text(L('விமானப் பயன்முறையிலும் செயலி இயங்கும்.', 'Turn on airplane mode, or go offline in DevTools: it keeps working.')) + '</small></div>' +
    '<div class="check"><span class="big">' + (t.kb == null ? '–' : t.kb + ' KB') + '</span><p>' + text(L('செயலியை இணையமின்றிப் பயன்படுத்த சாதனத்தில் சேமித்தவை: விதிகள், ', 'for the whole app kept on the phone for offline use: rules, ')) + t.paths + text(L(' பாதைகள், இரு மொழிகள், தமிழ்க் குரல்கள் மற்றும் சோதனைகள்.', ' paths, both languages, the Tamil voice clips and these tests.')) + '</p><small>' + (localized(t.kb == null ? L('இணையமின்றிப் பயன்படுத்த நிறுவிய பின் அளவிடப்படும்.', 'Measured once the app is installed for offline use.') : L('சாதனத்தில் சேமித்த மொத்த அளவு.', 'The total the service worker stores.'))) + '</small></div>' +
    '</div>' + speechChecks() + '<button class="btn quiet" data-act="rerun">' + text(L('மீண்டும் சோதி', 'Run the checks again')) + '</button>' +
    '<details class="group"><summary>' + text(L(t.total + ' விதிச் சோதனைகளைப் பார்', 'See all ' + t.total + ' rule tests')) + '</summary><div class="tbl-wrap cases"><table><thead><tr><th>' + text(L('திட்டம்', 'Scheme')) + '</th><th>' + text(L('சோதனை', 'Case')) + '</th><th>' + text(L('எதிர்பார்த்தது', 'Expected')) + '</th><th>' + text(L('கிடைத்தது', 'Got')) + '</th><th></th></tr></thead><tbody>' +
    t.results.map(function(x, i){
      var scheme = SCHEMES.find(function(s){ return s.name.en === x.scheme; });
      return '<tr><td>' + (scheme ? text(scheme.name) : esc(x.scheme)) + '</td><td>' + (S.lang === 'ta' ? i + 1 : esc(x.name)) +
        '</td><td>' + (S.lang === 'ta' ? text(STATUS[x.expect].label) : esc(x.expect)) +
        '</td><td>' + (S.lang === 'ta' ? text(STATUS[x.got].label) : esc(x.got)) +
        '</td><td class="' + (x.pass ? 'pass' : 'fail') + '">' + text(x.pass ? L('வெற்றி','pass') : L('தோல்வி','FAIL')) + '</td></tr>';
    }).join('') +
    '</tbody></table></div></details>';
}

/* ---------------- render ---------------- */
function render(){
  // keep what a student is typing on the register screen if the screen redraws (for example when the network comes back)
  if (S.reg && S.reg.step === 'roll') { var tr = document.getElementById('regRoll'), tn = document.getElementById('regName'); if (tr) S.reg.roll = tr.value; if (tn) S.reg.name = tn.value; }
  document.documentElement.lang = S.lang;
  document.getElementById('studentApp').setAttribute('aria-label', localized(L('மாணவர் செயலி','Student app')));
  document.getElementById('desktopPanel').setAttribute('aria-label', localized(L('விதிகளும் சோதனைகளும்','How it decides and checks')));
  document.getElementById('desktopReset').textContent = localized(STR.resetDemo);
  document.getElementById('phTop').innerHTML = phTop();
  var body = { lock:scrLock, discover:scrDiscover, details:scrDetails, skills:scrSkills, paths:scrPaths, plan:scrPlan, support:scrSupport, profile:scrProfile, checks:scrChecks }[S.screen]();
  var b = document.getElementById('phBody'); b.innerHTML = body;
  var nav = document.getElementById('phNav'); nav.setAttribute('aria-label', localized(L('செயலியின் பகுதிகள்','App sections'))); nav.hidden = S.screen === 'lock'; nav.innerHTML = S.screen === 'lock' ? '' : phNav();
  var tabs = [['rules',L('விதிகள் எப்படி செயல்படுகின்றன','How it decides')], ['checks',STR.checks]];
  document.getElementById('tabs').innerHTML = tabs.map(function(t){ return '<button role="tab" data-act="panel" data-id="' + t[0] + '" aria-selected="' + (S.panel === t[0]) + '">' + text(t[1]) + '</button>'; }).join('') +
    '<a class="tlink" href="/teacher/" target="_blank" rel="noopener">' + text(L('ஆசிரியர் பலகையைத் திற','Open the live teacher dashboard')) + '</a>';
  document.getElementById('pbody').innerHTML = { rules:panelRules, checks:panelChecks }[S.panel]();
  renderSheet();
  saveStudent();
  queueProgress();
}
var shownSheet = null, shownSheetMarkup = '', sheetOpener = null;
function actionSelector(el){
  if (el.id) return '#' + CSS.escape(el.id);
  if (!el.dataset.act) return null;
  return ['act', 'id', 'v'].filter(function(key){ return el.dataset[key]; }).map(function(key){
    return '[data-' + key + '=' + CSS.escape(el.dataset[key]) + ']';
  }).join('');
}
function renderSheet(){
  var host = document.getElementById('sheet');
  var markup = S.sheet === 'settings' ? sheetSettings() : S.sheet ? sheetReady(S.sheet) : '';
  if (shownSheet === S.sheet && shownSheetMarkup === markup) return;
  var opening = S.sheet !== shownSheet, active = document.activeElement;
  var focus = !opening && host.contains(active) ? actionSelector(active) : null;
  var typed = document.getElementById('passcode'), value = typed && typed.value;
  host.innerHTML = markup;
  document.querySelectorAll('.topbar,.panel,#phTop,#phBody,#phNav').forEach(function(el){ el.inert = !!S.sheet; });
  if (S.sheet) {
    var dialog = host.querySelector('.sheet');
    if (opening) host.firstElementChild.classList.add('sheet-enter');
    if (value != null && document.getElementById('passcode')) document.getElementById('passcode').value = value;
    ((focus && dialog.querySelector(focus)) || dialog).focus({ preventScroll:true });
  } else if (sheetOpener) {
    var opener = document.querySelector(sheetOpener);
    if (opener) opener.focus({ preventScroll:true });
    sheetOpener = null;
  }
  shownSheet = S.sheet;
  shownSheetMarkup = markup;
}
document.addEventListener('keydown', function(ev){
  if (!S.sheet) return;
  if (ev.key === 'Escape') {
    ev.preventDefault();
    S.sheet = null; render();
  } else if (ev.key === 'Tab') {
    var dialog = document.querySelector('.sheet');
    var controls = dialog.querySelectorAll('button:not([disabled]),input:not([disabled]),a[href]');
    var first = controls[0], last = controls[controls.length - 1], active = document.activeElement;
    if ((ev.shiftKey && (active === first || active === dialog)) || (!ev.shiftKey && active === last)) {
      ev.preventDefault();
      (ev.shiftKey ? last : first).focus();
    }
  }
});
function scrollTop(){ var b = document.getElementById('phBody'); b.scrollTop = 0; if (narrow()) window.scrollTo(0, 0); }
function go(screen){ stopSpeech(); S.screen = screen; render(); scrollTop(); }
// After every change, queue what the teacher may see (progress and one blocker) if it changed. Only Kavya's roll syncs in this demo.
function queueProgress(){
  var roll = rollOf(S.who);
  if (!roll || !S.user) return;
  var rec = S.who === 'kavya' ? null : joinedStudent(S.who);
  var fam = familyOf(S.family);
  enqueue(roll, progressOf(S.answers, S.path, S.plan, S.done, S.profile), rec && rec.name ? rec.name : null, fam && fam.serverId);
}

/* ---------------- voice ---------------- */
function onSpeak(qid){
  if (!isOnline()) { V = { state:'idle', qid:qid, note:STR.voiceOffline }; render(); playClips(['voice_offline']); toast(STR.voiceOffline); return; }
  if (V.state === 'busy') return;
  if (isRecording()) { finishRecording(); return; }
  stopClips();
  V = { state:'recording', qid:qid };
  render();
  startRecording({ maxSeconds:20, onTick:function(sec){ var t = document.getElementById('vTimer'); if (t) t.textContent = '0:' + String(Math.floor(sec)).padStart(2, '0'); }, onLimit:finishRecording })
    .catch(function(err){
      V = { state:'idle', qid:qid, note:STR.micBlocked }; render();
      toast(err && (err.name === 'NotAllowedError' || err.name === 'SecurityError') ? STR.micBlocked : STR.voiceFailed);
    });
}
function showTalkResult(qid, res){
  if (S.answers[qid] || V.qid !== qid) return;       // she already tapped an answer
  V = { state:'result', qid:qid, transcript:res.transcript, suggestion:res.suggestion, fake:!!res.fake };
  render();
  var oid = strongSuggestion();
  if (oid) playClips(['heard_prefix', 'opt_' + qid + '_' + oid, 'confirm']); else playClips(['not_caught']);
}
function showTalkError(qid, err, publicVoice){
  V = { state:'idle', qid:qid }; render();
  var st = err && err.status;
  if (st === 401) checkReset();
  toast(st === 401 && !publicVoice ? STR.needPasscode : st === 429 ? STR.tooMany : STR.voiceFailed);
}
function finishRecording(){
  var qid = V.qid, publicVoice = isPublicVoice();
  stopRecording().then(function(rec){
    if (!rec || rec.seconds < 0.8) { V = { state:'idle', qid:qid, note:STR.tooShort }; render(); return; }
    V = { state:'busy', qid:qid }; render();
    return sendTalk(rec.wav, qid, publicVoice ? null : recall('op.passcode'))
      .then(function(res){ showTalkResult(qid, res); });
  }).catch(function(err){ showTalkError(qid, err, publicVoice); });
}

/* ---------------- profiles on this phone ---------------- */
function openProfile(who){
  var rec = who === 'kavya' ? null : familyStudents(S.family).find(function(student){ return student.roll === who; });
  var photoId = who === 'kavya' ? DEMO_PHOTO_ID : rec && rec.photoId;
  S.photoSession = { id:photoId, photo:photoId ? recall(PHOTO_PREFIX + photoId) : null, request:0 };
  S.user = who === 'kavya' ? 'Kavya' : (rec && rec.name) || 'Roll ' + who.slice(4);
  S.greet = who === 'kavya' ? L('காவ்யா', 'Kavya') : rec && rec.name ? L(rec.name, rec.name) : null;
  S.answers = {}; S.profile = blankProfile(); S.path = null; S.plan = null; S.done = {}; S.detailsDone = false; S.pin = []; S.reg = null; resetVoice();
  go(restoreStudent(rollOf(who)) || 'discover');
  if (S.screen === 'discover' && qIndex() < QUESTIONS.length) playClips(qIndex() === 0 ? ['greeting', 'q_' + QUESTIONS[0].id] : ['q_' + QUESTIONS[qIndex()].id]);
}
function registerRoll(){
  var R = S.reg, r = document.getElementById('regRoll'), nm = document.getElementById('regName');
  R.roll = r ? r.value.trim() : R.roll; R.name = nm ? nm.value.trim().slice(0, 24) : R.name;
  var num = /^\d{1,2}$/.test(R.roll) ? +R.roll : 0;
  if (num < 1 || num > 99) { R.msg = L('1 முதல் 99 வரை உள்ள உன் ரோல் எண்ணை உள்ளிடு.', 'Enter your roll number, from 1 to 99.'); render(); return; }
  var roll = '10B-' + String(num).padStart(2, '0');
  // Rolls 01 to 25 are the sample class already on the teacher's list; a new student would overwrite that student's row.
  if (CLASSMATES.some(function(c){ return c[0] === roll; })) { R.msg = L('ரோல் ' + roll.slice(4) + ' ஏற்கனவே வகுப்புப் பட்டியலில் உள்ளது. புதிய மாணவர்கள் 26 அல்லது அதற்கு மேல் உள்ள எண்ணைப் பயன்படுத்தவும்.', 'Roll ' + roll.slice(4) + ' is already on the class list. New students use 26 or above.'); render(); return; }
  if (roll === KAVYA_ROLL || joinedStudent(roll)) { R.msg = L('ரோல் ' + roll.slice(4) + '-க்கு இந்த போனில் ஏற்கனவே சுயவிவரம் உள்ளது.', 'Roll ' + roll.slice(4) + ' already has a profile on this phone.'); render(); return; }
  R.roll = roll; R.step = 'details'; R.msg = null; S.pin = []; render(); scrollTop();
}
function finishRegister(){
  var R = S.reg, pin = S.pin.slice();
  store('op.students', joined().concat([{ roll:R.roll, name:R.name || null, pin:pin, family:S.family }]));
  // her school and family details, filled in while adding her, stay on this phone with her progress
  store('op.state.' + R.roll, { answers:{}, profile:S.profile, path:null, plan:null, done:{}, detailsDone:true, screen:'discover' });
  var names = pin.map(function(k){ return PIN_NAME[k]; });
  S.who = R.roll;
  openProfile(R.roll);
  toast(L('உன் படக் குறியீடு: ' + names.map(function(x){ return x.ta; }).join(', ') + '. நினைவில் வை.', 'Your picture PIN is ' + names.map(function(x){ return x.en; }).join(', ') + '. Remember it.'));
}

/* ---------------- events ---------------- */
document.addEventListener('click', function(ev){
  var el = ev.target.closest('[data-act]'); if (!el) return;
  if (el.dataset.act === 'close-sheet' && ev.target.closest('[data-stop]') && !ev.target.closest('button')) return;
  var a = el.dataset.act;
  if (a === 'role-student') { roleChosen = true; try { sessionStorage.setItem('op.role', 'student'); } catch (e) {} showRoleGate(); return; }
  if (a === 'role-teacher') { location.href = '/teacher/'; return; }
  if (a === 'who') {
    if (el.dataset.id === 'new') { S.who = 'new'; S.reg = { step:'roll', roll:'', name:'', msg:null }; S.profile = blankProfile(); S.pin = []; S.pinMsg = null; render(); return; }
    S.who = el.dataset.id; S.pin = []; S.pinMsg = null; render(); return;
  }
  if (a === 'who-back') { S.who = null; S.reg = null; S.pin = []; S.pinMsg = null; render(); return; }
  if (a === 'reg-next') { registerRoll(); return; }
  if (a === 'reg-back') { S.reg.step = S.reg.step === 'pin' ? 'details' : 'roll'; S.reg.msg = null; S.pin = []; render(); return; }
  if (a === 'reg-details') { S.reg.step = 'pin'; S.pin = []; render(); scrollTop(); return; }
  if (a === 'fam-demo') { openFamily(DEMO_FAMILY); return; }
  if (a === 'fam-open') {
    var typed = val('famPhone'), ph = cleanPhone(typed);
    S.fam = { step:'enter', phone:typed, name:'', msg:null, missing:null };
    if (!ph) { S.fam.msg = L('10 இலக்க போன் எண்ணை உள்ளிடு.', 'Enter a 10-digit phone number.'); render(); return; }
    if (!familyOf(ph)) { S.fam.msg = L('இந்த எண்ணுடன் இந்த போனில் இன்னும் குடும்பம் இல்லை.', 'No family with this number on this phone yet.'); S.fam.missing = ph; render(); return; }
    openFamily(ph); return;
  }
  if (a === 'fam-new') { S.fam = { step:'new', phone:(S.fam && S.fam.missing) || '', name:'', msg:null }; render(); return; }
  if (a === 'fam-cancel') { S.fam = null; render(); return; }
  if (a === 'fam-create') {
    var t2 = val('famPhone'), ph2 = cleanPhone(t2), nm2 = val('famName').trim().slice(0, 24);
    S.fam = { step:'new', phone:t2, name:nm2, msg:null };
    if (!ph2) { S.fam.msg = L('10 இலக்க போன் எண்ணை உள்ளிடு.', 'Enter a 10-digit phone number.'); render(); return; }
    if (familyOf(ph2)) { openFamily(ph2); toast(L('இந்தக் குடும்பம் ஏற்கனவே இந்த போனில் உள்ளது.', 'This family is already on this phone.')); return; }
    store('op.families', families().concat([{ phone:ph2, name:nm2 || null }])); openFamily(ph2); return;
  }
  if (a === 'fam-switch') { S.family = null; store('op.family', null); S.who = null; S.fam = null; S.reg = null; S.pin = []; render(); return; }
  if (a === 'pin') {
    if (pinLocked()) { render(); return; }
    S.pin.push(el.dataset.id); S.pinMsg = null;
    if (S.pin.length === 3) {
      if (S.who === 'new') { finishRegister(); return; }
      var want = pinOf(S.who), ok = want && want.join() === S.pin.join();
      if (!ok) {
        S.pin = []; S.pinFails = (S.pinFails || 0) + 1;
        if (S.pinFails >= 5) { S.pinFails = 0; S.pinLockUntil = Date.now() + 30000; setTimeout(render, 30500); }
        S.pinMsg = pinLocked() ? null : L('சரியில்லை. மீண்டும் முயற்சி செய்.','Not quite. Try again.'); render(); return;
      }
      S.pinFails = 0;
      if (S.who === 'anbu') { S.who = null; S.pin = []; render(); toast(L('அன்புவின் சுயவிவரம் திறந்தது. காவ்யாவின் பதில்கள் அவருக்குத் தெரியாது. இந்த டெமோவுக்கு காவ்யாவைப் பயன்படுத்து.', 'Anbu’s profile opened. Kavya’s answers stay hidden from him. For this demo, use Kavya.')); return; }
      openProfile(S.who);
      return;
    }
    render(); return;
  }
  if (a === 'lock') { cancelRecording(); stopClips(); resetVoice(); S.screen = 'lock'; S.who = null; S.user = null; S.greet = null; S.photoSession = null; S.reg = null; S.pin = []; S.sheet = null; render(); return; }
  if (a === 'pick-photo') { document.getElementById('profilePhoto').click(); return; }
  if (a === 'remove-photo') {
    S.photoSession.request++;
    if (setProfilePhoto(S.photoSession, null)) updateProfilePhotoView(L('படம் நீக்கப்பட்டது.', 'Photo removed.'), 'pick-photo');
    return;
  }
  if (a === 'lang') { S.lang = S.lang === 'en' ? 'ta' : 'en'; store('op.lang', S.lang); render(); return; }
  if (a === 'setlang') { S.lang = el.dataset.v === 'en' ? 'en' : 'ta'; store('op.lang', S.lang); render(); return; }
  if (a === 'ans') { answer(el.dataset.q, el.dataset.o); return; }
  if (a === 'say') { if (!playClips(['q_' + QUESTIONS[+el.dataset.q].id])) toast(STR.noAudio); return; }
  if (a === 'speak') { onSpeak(el.dataset.q); return; }
  if (a === 'sample-answers') { S.answers = clone(KAVYA.answers); resetVoice(); stopClips(); render(); scrollTop(); return; }
  if (a === 'sample-profile') { S.profile = clone(KAVYA.profile); if (S.path) S.plan = makePlan(currentPath(), S.profile, evaluateAll(S.profile, currentPath())); render(); return; }
  if (a === 'set') {
    var v = JSON.parse(el.dataset.v), k = el.dataset.k;
    S.profile[k] = S.profile[k] === v ? null : v;
    if (S.path) S.plan = makePlan(currentPath(), S.profile, evaluateAll(S.profile, currentPath()));
    render(); return;
  }
  if (a === 'doc') { var d = el.dataset.d; S.profile.docs[d] = S.profile.docs[d] === true ? false : true; render(); return; }
  if (a === 'go') { go(el.dataset.s); if (el.dataset.s === 'support') playClips(['support_intro']); return; }
  if (a === 'redo') { S.answers = {}; resetVoice(); go('discover'); return; }
  if (a === 'plan-story') {
    var p = currentPath();
    if (p && !speakText(localized(p.story), S.lang)) toast(STR.noAudio);
    return;
  }
  if (a === 'story') {
    var id = el.dataset.id;
    S.story = S.story === id ? null : id;
    render();
    if (S.story) {
      var storyPath = PATH[id];
      if (!playClips(['path_' + id, 'story_' + id]) && storyPath && !speakText(localized(storyPath.story), S.lang)) toast(STR.noAudio);
    } else stopClips();
    return;
  }
  if (a === 'choose') { choosePath(el.dataset.id); return; }
  if (a === 'reroute') { reroute(); return; }
  if (a === 'ready') { sheetOpener = actionSelector(el); S.sheet = el.dataset.id; render(); return; }
  if (a === 'settings') { sheetOpener = actionSelector(el); S.sheet = 'settings'; render(); return; }
  if (a === 'toggle-theme') { window.openPathAppearance.toggle(); return; }
  if (a === 'save-passcode') { var inp = document.getElementById('passcode'); store('op.passcode', inp && inp.value.trim() ? inp.value.trim() : null); toast(STR.saved); return; }
  if (a === 'open-checks') { sheetOpener = null; S.sheet = null; if (narrow()) { S.prevScreen = S.screen === 'checks' ? S.prevScreen : S.screen; go('checks'); } else { S.panel = 'checks'; render(); } return; }
  if (a === 'checks-back') { go(S.prevScreen || 'lock'); return; }
  if (a === 'close-sheet') { S.sheet = null; render(); return; }
  if (a === 'panel') { S.panel = el.dataset.id; render(); return; }
  if (a === 'rerun') { runChecks(); render(); toast(L('சோதனைகள் மீண்டும் ஓடின.', 'Checks ran again.')); return; }
  if (a === 'reset') {
    resetLocal();
    // A saved demo passcode still authorizes a class reset.
    var code = recall('op.passcode');
    if (!code) {
      toast(isPublicVoice()
        ? L('இந்த போனில் மீட்டமைக்கப்பட்டது. வகுப்பை மீட்டமைக்க ஆசிரியர் பலகையைப் பயன்படுத்து.', 'Reset on this phone. Use the teacher dashboard to reset the class.')
        : L('இந்த போனில் மீட்டமைக்கப்பட்டது. ஆசிரியர் பக்கத்தையும் மீட்டமைக்க, அமைப்புகளில் டெமோ கடவுக்குறியீட்டை உள்ளிடு.', 'Reset on this phone. To reset the teacher page too, enter the demo passcode in Settings.'));
      return;
    }
    fetch('/api/reset', { method: 'POST', headers: { 'X-Demo-Passcode': code } }).then(function(r){
      if (r.ok) r.clone().json().then(function(j){ noteReset(j.reset_at); }).catch(function(){});   // this phone is already clear
      toast(r.ok ? L('டெமோ மீட்டமைக்கப்பட்டது: இந்த போனும் ஆசிரியர் பக்கமும்.', 'Demo reset on this phone and the teacher page.')
        : r.status === 401 ? L('இந்த போனில் மீட்டமைக்கப்பட்டது. கடவுக்குறியீடு தவறு, ஆசிரியர் பக்கம் மாறவில்லை.', 'Reset on this phone. The passcode is wrong, so the teacher page was not reset.')
        : L('இந்த போனில் மீட்டமைக்கப்பட்டது. ஆசிரியர் பக்கம் மீட்டமைக்கப்படவில்லை.', 'Reset on this phone. The teacher page was not reset.'));
    }).catch(function(){
      toast(L('இந்த போனில் மீட்டமைக்கப்பட்டது. இணையம் இல்லை, ஆசிரியர் பக்கம் மீட்டமைக்கப்படவில்லை.', 'Reset on this phone. No signal, so the teacher page was not reset.'));
    });
    return;
  }
});
// Clears this phone's demo data, but keeps the protected Ranjan family, its students, photos and queued updates.
function resetLocal(){
  cancelRecording(); stopClips(); resetVoice();
  var keepStudents = joined().filter(function(x){ return (x.family || DEMO_FAMILY) === RANJAN_FAMILY; });
  var keepRolls = keepStudents.map(function(x){ return x.roll; }).filter(Boolean);
  var keepPhotos = {};
  keepStudents.forEach(function(x){ if (x.photoId) keepPhotos[PHOTO_PREFIX + x.photoId] = true; });
  try {
    Object.keys(localStorage).forEach(function(k){
      if (k.startsWith('op.state.')) {
        if (keepRolls.indexOf(k.slice('op.state.'.length)) < 0) localStorage.removeItem(k);
      } else if (k.startsWith(PHOTO_PREFIX) && !keepPhotos[k]) {
        localStorage.removeItem(k);
      }
    });
  } catch (e) {}
  var keepFamilies = families().filter(function(f){ return f.phone === RANJAN_FAMILY; });
  store('op.students', keepStudents.length ? keepStudents : null);
  store('op.families', keepFamilies.length ? keepFamilies : null);
  store('op.family', S.family === RANJAN_FAMILY ? RANJAN_FAMILY : null);
  clearQueue(keepRolls);
  S = freshState(); render();
  if (S.family === RANJAN_FAMILY) serverFamily(RANJAN_FAMILY);
}
function openFamily(ph){
  S.family = ph; store('op.family', ph); S.fam = null; S.who = null; S.reg = null; S.pin = []; render();
  if (ph === RANJAN_FAMILY) serverFamily(ph);
}
document.addEventListener('change', function(ev){
  var el = ev.target; if (el.dataset && el.dataset.act === 'task') { S.done[el.dataset.id] = el.checked; render(); }
  if (el.id === 'profilePhoto' && el === document.getElementById('profilePhoto') && S.photoSession) {
    if (el.files[0]) chooseProfilePhoto(el.files[0]);
    el.value = '';
  }
});
window.addEventListener('online', render);
window.addEventListener('offline', function(){ if (isRecording()) { cancelRecording(); resetVoice(); } render(); });
window.addEventListener('resize', showRoleGate);

/* ---------------- start ---------------- */
function boot(){
  return loadData().then(function(){
    runChecks();
    render();
    initSync({
      familyTokenFor:familyTokenFor,
      onFamilyAuthError:function(){ serverFamily(RANJAN_FAMILY); },
      onRemoteReset:function(){
        resetLocal(); toast(L('ஆசிரியர் டெமோவை மீட்டமைத்தார். ரஞ்சன் குடும்பம் அப்படியே வைக்கப்பட்டது.', 'The teacher reset the demo. The Ranjan family was kept.'));
      },
      onVoiceAvailabilityChanged:function(){ if (S.sheet === 'settings') renderSheet(); }
    });
    if (S.family === RANJAN_FAMILY) serverFamily(RANJAN_FAMILY);
    initAudio();
    fetch('/data/eval_results.json', { cache:'no-store' }).then(function(r){ return r.ok ? r.json() : null; }).then(function(j){ EVAL = j; if (S.panel === 'checks' || S.screen === 'checks') render(); }).catch(function(){});
    registerSW();
  }).catch(function(err){
    document.getElementById('phBody').innerHTML = '<p class="warn">' + text(L('செயலியைத் திறக்க முடியவில்லை: ','Could not start: ')) + esc(err && err.message || err) + '</p>';
  });
}
function registerSW(){
  if (!('serviceWorker' in navigator)) return;
  navigator.serviceWorker.register('/sw.js').then(function(){ return navigator.serviceWorker.ready; }).then(function(){
    return caches.keys();
  }).then(function(keys){
    var ours = keys.filter(function(k){ return /^op-v\d+$/.test(k); }).sort(function(a, b){ return +b.slice(4) - +a.slice(4); });
    APP_VERSION = ours[0] || null;
    return measureAppSize();
  }).then(function(){ if (S.panel === 'checks' || S.screen === 'checks' || S.sheet === 'settings') render(); }).catch(function(){});
}

showRoleGate();
window.OPENPATH = { S:function(){ return S; }, evaluate:evaluate, evaluateAll:evaluateAll, recommend:recommend, SCHEMES:SCHEMES, PATHS:PATHS,
  QUESTIONS:QUESTIONS, makePlan:makePlan, relevantMissing:relevantMissing, nextDecision:nextDecision, progressOf:progressOf, ready:boot() };
