(function(){
  const root = document.documentElement;
  const system = matchMedia('(prefers-color-scheme: dark)');

  function apply(theme){
    const override = document.getElementById('themeOverride');
    if (theme === 'dark' || theme === 'light') {
      root.dataset.theme = theme;
      override.content = document.querySelector('meta[name="theme-color"][media="(prefers-color-scheme: ' + theme + ')"]').content;
      override.removeAttribute('media');
    } else {
      delete root.dataset.theme;
      override.media = 'not all';
    }
  }

  function isDark(){
    const selected = root.dataset.theme;
    return selected ? selected === 'dark' : system.matches;
  }

  function notify(){
    document.dispatchEvent(new Event('appearancechange'));
  }

  let saved;
  try { saved = JSON.parse(localStorage.getItem('op.theme')); } catch {}
  apply(saved);
  window.openPathAppearance = {
    isDark,
    toggle(){
      const selected = isDark() ? 'light' : 'dark';
      try { localStorage.setItem('op.theme', JSON.stringify(selected)); } catch {}
      apply(selected);
      notify();
    }
  };
  system.addEventListener('change', notify);
  window.addEventListener('storage', function(event){
    if (event.key !== 'op.theme' && event.key !== null) return;
    let theme;
    try { theme = JSON.parse(localStorage.getItem('op.theme')); } catch {}
    apply(theme);
    notify();
  });
})();
