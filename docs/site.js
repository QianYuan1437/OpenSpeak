const language = document.querySelector('#lang');
const demo = document.querySelector('figure');
const wave = document.querySelector('.wave');
const play = document.querySelector('#play');
const sample = document.querySelector('#text');
const reduced = matchMedia('(prefers-reduced-motion: reduce)');
const copy = document.querySelectorAll('[data-en]');
for (const item of copy) item.dataset.zh = item.textContent;

let locale = navigator.language.startsWith('zh') ? 'zh' : 'en';
const preference = 'openspeak.language';
try {
  const saved = localStorage.getItem(preference) || localStorage.getItem('lang');
  if (saved === 'zh' || saved === 'en') locale = saved;
} catch { /* Embedded pages may have no storage access. */ }

let timer;
function finishDemo() {
  clearInterval(timer);
  sample.textContent = sample.dataset[locale];
  demo.classList.remove('playing');
  play.setAttribute('aria-label', locale === 'zh' ? '播放听写示例' : 'Play typing demo');
}

function translate() {
  document.documentElement.lang = locale === 'zh' ? 'zh-CN' : 'en';
  for (const item of copy) item.textContent = item.dataset[locale];
  language.textContent = locale === 'zh' ? 'English' : '中文';
  language.lang = locale === 'zh' ? 'en' : 'zh-CN';
  finishDemo();
}
translate();
language.hidden = false;
language.addEventListener('click', () => {
  locale = locale === 'zh' ? 'en' : 'zh';
  translate();
  try { localStorage.setItem(preference, locale); } catch { /* Keep the in-memory choice. */ }
});

// A synthetic waveform and a scripted phrase demonstrate the recording overlay.
for (let i = 0; i < 145; i++) {
  const bar = document.createElement('i');
  const x = Math.abs(i - 72);
  const envelope = .5 + .29 * Math.cos(x * .32) + .21 * Math.sin(x * .13);
  const level = .17 + .83 * Math.abs(Math.sin(i * 3.67) * Math.cos(i * .4));
  bar.style.height = (4 + 96 * level * envelope) + '%';
  bar.style.animationDelay = -(i % 13) / 21 + 's';
  wave.append(bar);
}
demo.hidden = false;
play.addEventListener('click', () => {
  if (demo.classList.contains('playing')) return finishDemo();
  demo.classList.add('playing');
  play.setAttribute('aria-label', locale === 'zh' ? '结束演示' : 'End demo');
  const phrase = sample.dataset[locale];
  sample.textContent = locale === 'zh' ? '正在听写…' : 'Listening…';
  if (reduced.matches) {
    timer = setTimeout(finishDemo, 900);
    return;
  }
  let length = 0;
  timer = setInterval(() => {
    sample.textContent = phrase.slice(0, ++length);
    if (length >= phrase.length) finishDemo();
  }, 2400 / phrase.length);
});

// Keep the last verified links if GitHub is unreachable or the release is incomplete.
async function latestRelease() {
  const response = await fetch('https://api.github.com/repos/QianYuan1437/OpenSpeak/releases/latest');
  if (!response.ok) return;
  const release = await response.json();
  const links = Array.from(document.querySelectorAll('.dl'));
  const assets = links.map(link => release.assets.find(file => file.name.endsWith(link.dataset.asset)));
  if (assets.some(file => !file)) return;
  links.forEach((link, i) => { link.href = assets[i].browser_download_url; });
  document.querySelector('#version').textContent = release.tag_name;
}
latestRelease().catch(() => {});
