// Localized student UI strings and helpers.
import { L } from './engine.js';
export { L };

export function esc(s){ return String(s).replace(/[&<>"]/g, function(c){ return {'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]; }); }
export function joinL(list){ return L(list.map(function(x){ return x.ta; }).join(', '), list.map(function(x){ return x.en; }).join(', ')); }
export function catL(a, b){ return L(a.ta + b.ta, a.en + b.en); }

export const STR = {
  speak: L('பேசு', 'Speak'),
  stop: L('நிறுத்து', 'Stop'),
  recording: L('பேசு. முடிந்ததும் நிறுத்து என்பதைத் தொடு.', 'Speak now. Tap Stop when you finish.'),
  understanding: L('புரிந்துகொள்கிறேன்…', 'Understanding…'),
  voiceHint: L('தமிழில் பேசு, அல்லது படத்தைத் தொடு', 'Speak in Tamil, or tap a picture'),
  voiceOffline: L('குரலுக்கு இணையம் தேவை. படத்தைத் தொடு.', 'Voice needs a signal. Tap a picture.'),
  heard: L('நீ சொன்னது:', 'You said:'),
  confirm: L('சரியா? படத்தைத் தொட்டு உறுதி செய்.', 'Is this right? Tap the picture to confirm.'),
  notCaught: L('புரியவில்லை. அருகிலுள்ள படத்தைத் தொடு.', 'I didn’t catch that. Tap the closest picture.'),
  simulated: L('(மாதிரிக் குரல்)', '(simulated voice)'),
  simulate: L('மாதிரிக் குரலில் பதிலளி', 'Simulate voice answer'),
  simulateHint: L('மைக் தேவையில்லை. மாதிரிப் பதில் வரும்.', 'No microphone needed. You get a canned answer.'),
  simulatedVoice: L('மாதிரிக் குரல் (மைக் இல்லாமல்)', 'Simulated voice (no microphone)'),
  tooShort: L('மிகக் குறுகிய பதிவு. மீண்டும் பேசு, அல்லது படத்தைத் தொடு.', 'That was too short. Speak again, or tap a picture.'),
  micBlocked: L('மைக் அனுமதி இல்லை. படத்தைத் தொடு.', 'The microphone is blocked. Tap a picture instead.'),
  needPasscode: L('அமைப்புகளில் டெமோ கடவுக்குறியீட்டை உள்ளிடு', 'Enter the demo passcode in Settings'),
  voiceFailed: L('குரல் வேலை செய்யவில்லை. படத்தைத் தொடு.', 'Voice did not work this time. Tap a picture.'),
  tooMany: L('சில நொடிகள் கழித்து மீண்டும் பேசு, அல்லது படத்தைத் தொடு.', 'Too many tries. Wait a moment, or tap a picture.'),

  settings: L('அமைப்புகள்', 'Settings'),
  language: L('மொழி', 'Language'),
  darkMode: L('இருண்ட தோற்றம்', 'Dark mode'),
  passcode: L('டெமோ கடவுக்குறியீடு (குரலுக்கு)', 'Demo passcode (for voice)'),
  save: L('சேமி', 'Save'),
  saved: L('சேமிக்கப்பட்டது', 'Saved'),
  resetDemo: L('டெமோவை மீட்டமை', 'Reset demo'),
  checks: L('சோதனைகள்', 'Checks'),
  version: L('பதிப்பு', 'App version'),
  notInstalled: L('இன்னும் நிறுவப்படவில்லை', 'not installed yet'),
  close: L('மூடு', 'Close'),
  back: L('பின் செல்', 'Back'),
  noAudio: L('இந்த வரிக்கு இன்னும் ஒலி இல்லை. உரை திரையில் உள்ளது.', 'No recorded voice for this line yet. The text is on screen.')
};
