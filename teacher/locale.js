/* Teacher workspace language preference and small bilingual rendering helpers. */
(function () {
  'use strict';
  var KEY = 'openpath.teacher.language';
  var ASK_KEY = 'openpath.teacher.ask-language';
  var language = 'en';
  var translations = {
    'OpenPath for teachers': 'ஆசிரியர்களுக்கான OpenPath', 'Sign in': 'உள்நுழைக', 'Close': 'மூடு',
    'Class code': 'வகுப்புக் குறியீடு', 'Open the class': 'வகுப்பைத் திற', 'Government Higher Secondary School (sample)': 'அரசு மேல்நிலைப் பள்ளி (மாதிரி)',
    'Reset demo': 'மாதிரியை மீட்டமை', 'Sign out': 'வெளியேறு', 'Overview': 'சுருக்கம்', 'Students': 'மாணவர்கள்',
    'Actions': 'செயல்கள்', 'Ask OpenPath': 'OpenPath-இடம் கேள்', 'Sections': 'பிரிவுகள்', 'Search a name or roll number': 'பெயர் அல்லது வரிசை எண்ணைத் தேடு',
    'Search students': 'மாணவர்களைத் தேடு', 'Show': 'காட்டு', 'Sort': 'வரிசைப்படுத்து', 'Roll number': 'வரிசை எண்', 'Name': 'பெயர்',
    'Progress': 'முன்னேற்றம்', 'Last update': 'கடைசிப் புதுப்பிப்பு', 'Answer language': 'பதில் மொழி', 'Ask a question': 'கேள்வி கேள்',
    'Your question': 'உங்கள் கேள்வி', 'Ask': 'கேள்', 'Student': 'மாணவர்', 'This week': 'இந்த வாரம்', 'All actions': 'அனைத்து செயல்களும்',
    'Recent activity': 'அண்மைச் செயல்பாடு', 'Paths chosen': 'தேர்ந்தெடுத்த பாதைகள்', 'Nobody is blocked this week.': 'இந்த வாரம் யாருக்கும் தடையில்லை.',
    'No updates yet.': 'இன்னும் புதுப்பிப்புகள் இல்லை.', 'No students match.': 'பொருந்தும் மாணவர்கள் இல்லை.', 'Student': 'மாணவர்',
    'Path': 'பாதை', 'Status': 'நிலை', 'Blocker': 'தடை', 'Thinking…': 'சிந்திக்கிறது…', 'No updates yet.': 'இன்னும் புதுப்பிப்புகள் இல்லை.',
    'Not chosen': 'தேர்வு செய்யப்படவில்லை', 'Not chosen yet.': 'இன்னும் தேர்வு செய்யப்படவில்லை.', 'Choosing a path': 'பாதையைத் தேர்வு செய்கிறார்',
    'Discover': 'கண்டறிதல்', 'Next step': 'அடுத்த படி', 'How you can help': 'நீங்கள் எப்படி உதவலாம்', 'Coming up': 'அடுத்து',
    'Where:': 'எங்கே:', 'Message for her parents': 'அவரது பெற்றோருக்கான செய்தி', 'Copy message': 'செய்தியை நகலெடு',
    'Visit idea:': 'சந்திப்பு யோசனை:', 'Copied. Paste it into WhatsApp or SMS.': 'நகலெடுக்கப்பட்டது. WhatsApp அல்லது SMS-இல் ஒட்டவும்.',
    'Select the message and copy it.': 'செய்தியைத் தேர்ந்தெடுத்து நகலெடுக்கவும்.', 'No update for': 'புதுப்பிப்பு இல்லை',
    'Plan': 'திட்டம்', 'of': 'இல்', 'steps done': 'படிகள் முடிந்தன', 'Dark mode': 'இருண்ட பயன்முறை',
    'All updates': 'அனைத்து புதுப்பிப்புகளும்',
    'OpenPath is offline.': 'OpenPath இணையமின்றி உள்ளது.', 'Please check the class code.': 'வகுப்புக் குறியீட்டைச் சரிபார்க்கவும்.',
    'Could not open the class. Try again.': 'வகுப்பைத் திறக்க முடியவில்லை. மீண்டும் முயற்சிக்கவும்.',
    'No students match.': 'பொருந்தும் மாணவர்கள் இல்லை.', 'Path': 'பாதை', 'Overview': 'சுருக்கம்'
    ,'All': 'அனைத்தும்', 'Needs help': 'உதவி தேவை', 'Not started': 'தொடங்கவில்லை', 'No update 7+ days': '7+ நாட்களாகப் புதுப்பிப்பு இல்லை',
    'Plan done': 'திட்டம் முடிந்தது', 'New': 'புதியது', 'Chose a path': 'பாதையைத் தேர்ந்தெடுத்தனர்', 'On track or done': 'சரியான பாதையில் அல்லது முடித்தனர்',
    'Showing': 'காண்பிக்கப்படுவது', 'Clear filter': 'வடிகட்டியை நீக்கு', 'All actions': 'அனைத்து செயல்களும்', 'Name': 'பெயர்',
    'Path': 'பாதை', 'Progress': 'முன்னேற்றம்', 'Status': 'நிலை', 'Blocker': 'தடை', 'Last update': 'கடைசிப் புதுப்பிப்பு'
  };
  function esc(value) { return String(value == null ? '' : value).replace(/[&<>"']/g, function (c) { return { '&':'&amp;', '<':'&lt;', '>':'&gt;', '"':'&quot;', "'":'&#39;' }[c]; }); }
  function read(key) { try { return localStorage.getItem(key); } catch (_) { return null; } }
  function write(key, value) { try { localStorage.setItem(key, value); } catch (_) {} }
  function hasAskOverride() { return read(ASK_KEY) === 'en' || read(ASK_KEY) === 'ta'; }
  function localize(root) {
    var walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
    var nodes = [], node;
    while ((node = walker.nextNode())) nodes.push(node);
    nodes.forEach(function (textNode) {
      var parent = textNode.parentElement;
      if (!parent || parent.closest('.ta,.en,[data-no-localize],option,script,style')) return;
      var value = textNode.nodeValue;
      var trimmed = value.trim();
      if (!trimmed) return;
      if (parent.querySelector('.ta')) {
        var span = document.createElement('span'); span.className = 'en';
        span.textContent = value; textNode.parentNode.replaceChild(span, textNode); return;
      }
      var translated = translations[trimmed];
      if (translated) {
        var start = value.indexOf(trimmed), before = value.slice(0, start), after = value.slice(start + trimmed.length);
        var frag = document.createDocumentFragment();
        if (before) frag.appendChild(document.createTextNode(before));
        var en = document.createElement('span'); en.className = 'en'; en.textContent = trimmed; frag.appendChild(en);
        var ta = document.createElement('span'); ta.className = 'ta'; ta.setAttribute('lang', 'ta'); ta.textContent = translated; frag.appendChild(ta);
        if (after) frag.appendChild(document.createTextNode(after));
        textNode.parentNode.replaceChild(frag, textNode);
      }
    });
  }
  function apply() {
    document.documentElement.lang = language;
    document.documentElement.dataset.teacherLanguage = language;
    var button = document.getElementById('teacherLanguage');
    if (button) {
      button.textContent = language === 'ta' ? 'English' : 'தமிழ்';
      button.setAttribute('aria-label', language === 'ta' ? 'ஆங்கிலத்துக்கு மாறு' : 'Switch to Tamil');
    }
    var ask = document.getElementById('askLang');
    if (ask && !hasAskOverride()) ask.value = language;
    var sortOptions = document.querySelectorAll('#sort option');
    sortOptions.forEach(function (option) { var en = option.dataset.en || option.textContent; if (!option.dataset.en) option.dataset.en = en; option.textContent = language === 'ta' ? (translations[en] || en) : en; });
    var search = document.getElementById('search');
    if (search) { search.placeholder = language === 'ta' ? 'பெயர் அல்லது வரிசை எண்ணைத் தேடு' : 'Search a name or roll number'; search.setAttribute('aria-label', language === 'ta' ? 'மாணவர்களைத் தேடு' : 'Search students'); }
    document.querySelectorAll('[aria-label]').forEach(function (element) {
      var en = element.dataset.labelEn || element.getAttribute('aria-label');
      if (!element.dataset.labelEn) element.dataset.labelEn = en;
      if (element.id === 'teacherLanguage') return;
      element.setAttribute('aria-label', language === 'ta' ? (translations[en] || en) : en);
    });
    document.dispatchEvent(new CustomEvent('teacher:languagechange', { detail: { language: language } }));
  }
  window.teacherLocale = {
    get: function () { return language; },
    pick: function (en, ta) { return language === 'ta' && ta ? ta : en; },
    text: function (en, ta) { return esc(language === 'ta' && ta ? ta : en); },
    localize: function (root) { if (root) localize(root); },
    apply: apply
  };
  document.addEventListener('DOMContentLoaded', function () {
    language = read(KEY) === 'ta' ? 'ta' : 'en';
    var button = document.getElementById('teacherLanguage');
    if (button) button.addEventListener('click', function () { language = language === 'en' ? 'ta' : 'en'; write(KEY, language); apply(); });
    var ask = document.getElementById('askLang');
    if (ask) {
      if (hasAskOverride()) ask.value = read(ASK_KEY);
      else ask.value = language;
      ask.addEventListener('change', function () { write(ASK_KEY, ask.value); });
    }
    localize(document.body);
    apply();
  });
})();
