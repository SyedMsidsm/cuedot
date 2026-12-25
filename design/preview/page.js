/* The controls around the phone, and the page with every screen at once. */

/* `live` is where the phone starts when you press the name, `play` counts one video to set it off.
   `still` is the same moment frozen, for the page with every screen. */
const PLACES = [
  ['Start', [
    { id: 'welcome', name: 'First open', still: { screen: 'welcome', setup: true } },
    { id: 'limits', name: 'Daily limits', still: { screen: 'limits', setup: true } },
    { id: 'breaklen', name: 'Break length', still: { screen: 'breaklen', setup: true } },
    { id: 'permission', name: 'Permission or shortcut', still: { screen: 'permission', setup: true } },
  ]],
  ['Every day', [
    { id: 'home', name: 'Phone home screen', still: { screen: 'home' } },
    { id: 'today', name: 'Today', still: { screen: 'today' } },
    { id: 'watch', name: 'Watching', still: { screen: 'watch' } },
    { id: 'report', name: 'Report', still: { screen: 'report' } },
    { id: 'settings', name: 'Settings', still: { screen: 'settings' } },
  ]],
  ['Over the limit', [
    { id: 'warn1', name: 'First warning', play: true, live: at(50, 0, 0), still: { ...at(51, 1, 0), warnOpen: 1 } },
    { id: 'warn2', name: 'Second warning', play: true, live: { ...at(55, 1, 4), video: 2 }, still: { ...at(56, 2, 0), warnOpen: 2, video: 2 } },
    { id: 'warn3', name: 'Last warning', play: true, live: { ...at(60, 2, 4), video: 4 }, still: { ...at(61, 3, 0), warnOpen: 3, video: 4 } },
    { id: 'break', name: 'Forced break', play: true, live: { ...at(65, 3, 4), video: 5 }, still: { ...inBreak(1140), screen: 'break' } },
    { id: 'breakover', name: 'Break over', still: { ...inBreak(0), screen: 'breakover' } },
  ]],
  ['Other moments', [
    { id: 'first', name: 'First day', still: { screen: 'today', counts: { reels: 0, shorts: 0 }, seen: { reels: 0, shorts: 0 } } },
    { id: 'over', name: 'Today, over the limit', still: { screen: 'today', counts: { reels: 58, shorts: 24 }, seen: { reels: 44, shorts: 20 }, warnings: 2, since: 2 } },
    { id: 'off', name: 'Counting turned off', only: 'android', still: { screen: 'today', on: false } },
    { id: 'locked', name: 'Settings in a break', still: { ...inBreak(1140), screen: 'settings' } },
    { id: 'year', name: 'Report, year', still: { screen: 'report', report: { span: 'year', unit: 'videos', page: 0, pick: null } } },
  ]],
];

function at(reels, warnings, since) {
  return { screen: 'watch', counts: { reels, shorts: 12 }, warnings, since };
}

function inBreak(left) {
  return { counts: { reels: 66, shorts: 12 }, seen: { reels: 66, shorts: 12 }, warnings: 0, hadBreak: true, breakTotal: 1800, breakLeft: left, breakStart: 21 * 60 + 14, clock: 21 * 60 + 14 + (1800 - left) / 60 };
}

const ALL = PLACES.flatMap(([, list]) => list);
const here = (place) => !place.only || place.only === look.platform;
const look = { platform: 'android', theme: 'dark', brand: 'cuedot' };
const $ = (sel) => document.querySelector(sel);
const fresh = (state) => structuredClone({ ...state, ...look });
let phone;

function jump(id) {
  const place = ALL.find((p) => p.id === id);
  document.body.classList.remove('show-all');
  phone.haltBreak();
  phone.s = { ...base(), ...fresh(place.play ? place.live : place.still) };
  phone.show();
  if (phone.s.breakLeft > 0) phone.runBreak();
  if (place.play) phone.after(500, () => phone.countOne());
}

function whereAmI(s) {
  if (s.screen === 'watch') return s.warnOpen ? `warn${s.warnOpen}` : 'watch';
  if (s.screen === 'settings' && s.breakLeft > 0) return 'locked';
  if (s.screen === 'report') return s.report.span === 'year' ? 'year' : 'report';
  if (s.screen !== 'today') return s.screen;
  if (!s.on) return 'off';
  if (!s.counts.reels && !s.counts.shorts) return 'first';
  return s.counts.reels > s.limits.reels || s.counts.shorts > s.limits.shorts ? 'over' : 'today';
}

const replay = (id) => ['Play again', () => jump(id)];

const NOTES = {
  welcome: ['First open', 'The dot grows, fills the screen and shrinks back. That is the whole app in 3 seconds.', [replay('welcome')]],
  limits: ['Daily limits', 'A bigger limit is a bigger circle. Drag a slider to see it.', []],
  breaklen: ['Break length', 'From 5 minutes to 24 hours. You choose.', []],
  permission: (s) => (s.platform === 'android'
    ? ['Turn on counting', 'You do this once. The app says plainly what Android will warn you about.', []]
    : ['The iPhone shortcut', 'You do this once, for each of the two apps.', []]),
  home: ['Phone home screen', 'Tap Instagram, YouTube or the app icon.', []],
  today: ['Today', 'The dark circle is your limit. The yellow dot is what you watched.', [['Watch 10 more Reels', () => { phone.s.counts.reels += 10; phone.show(); }]]],
  first: ['First day', 'Empty circles, ready to fill.', []],
  over: ['Over the limit', 'The dot spills past the circle.', []],
  off: ['Counting turned off', 'Android can switch the permission off. The app tells you and gives you one button.', []],
  watch: ['Watching', 'Stay 3 seconds and it counts. Swipe sooner and it does not. You can drag the counter out of the way.', [
    ['Next video', () => phone.flip(1)],
    ['Jump to 49 of 50', () => { Object.assign(phone.s, { warnings: 0, since: 0, hadBreak: false, app: 'reels' }); phone.s.counts.reels = 49; phone.show(); }],
  ]],
  warn1: ['First warning', 'The dot grows out of the counter. The video stays in view.', [replay('warn1')]],
  warn2: ['Second warning', '5 videos later. The dot covers more.', [replay('warn2')]],
  warn3: ['Last warning', 'Almost nothing is left of the video.', [replay('warn3')]],
  break: ['Forced break', 'The dot shrinks as the time passes. There is no skip button.', [
    ['Watch it in 8 seconds', () => phone.runBreak(8)],
    replay('break'),
  ]],
  breakover: ['Break over', 'The dot is small again, and warnings start from 0.', []],
  report: ['Report, week', 'Reels go up, Shorts go down. Yellow is only the part over your limit. Tap a day.', []],
  year: ['Report, year', 'Each bar is an average day in that month. These are sample numbers.', []],
  settings: ['Settings', 'Everything you can change is on this one screen.', []],
  locked: ['Settings in a break', 'Limits are locked, so a break cannot be shortened.', []],
};

function paintSides() {
  const id = whereAmI(phone.s);
  const note = NOTES[id];
  const [title, text, actions] = typeof note === 'function' ? note(phone.s) : note;
  document.querySelectorAll('.jump button').forEach((b) => {
    b.setAttribute('aria-current', String(b.dataset.id === id));
    b.hidden = !here(ALL.find((p) => p.id === b.dataset.id));
  });
  document.querySelectorAll('[data-look]').forEach((b) => b.setAttribute('aria-pressed', String(look[b.dataset.look] === b.dataset.value)));
  const box = $('.notes');
  if (box.dataset.id === id + look.platform) return;
  box.dataset.id = id + look.platform;
  box.innerHTML = `<h1>${title}</h1><p>${text}</p><div class="do"></div>`;
  actions.forEach(([label, run]) => {
    const b = document.createElement('button');
    b.textContent = label;
    b.addEventListener('click', run);
    box.lastElementChild.append(b);
  });
}

function setLook(key, value) {
  look[key] = value;
  phone.s[key] = value;
  phone.show();
  if (document.body.classList.contains('show-all')) paintAll();
}

function paintAll() {
  const grid = $('.grid');
  grid.replaceChildren(...ALL.filter(here).map((place) => {
    const fig = document.createElement('figure');
    fig.innerHTML = `<figcaption>${place.name}</figcaption><button class="device" aria-label="Open ${place.name}"></button>`;
    new Phone(fig.lastElementChild, fresh(place.still), false);
    fig.lastElementChild.addEventListener('click', () => jump(place.id));
    return fig;
  }));
}

function showAll() {
  document.body.classList.add('show-all');
  paintAll();
  scrollTo(0, 0);
}

function fit() {
  const narrow = innerWidth <= 640;
  const k = Math.min(1, (innerHeight - (narrow ? 32 : 48)) / 868, (innerWidth - 32) / 414);
  $('#phone').style.setProperty('--k', Math.max(0.5, k).toFixed(3));
}

function start() {
  const pair = (key, options) => `<div class="pair">${options.map(([v, l]) => `<button data-look="${key}" data-value="${v}">${l}</button>`).join('')}</div>`;
  $('.controls').innerHTML = `
    <section><h2>Name and logo</h2><div class="brands">${Object.entries(BRANDS).map(([id, b]) => `<button data-look="brand" data-value="${id}">${appIcon(id)}${b.name}</button>`).join('')}</div></section>
    <section>${pair('platform', [['android', 'Android'], ['ios', 'iPhone']])}${pair('theme', [['dark', 'Dark'], ['light', 'Light']])}</section>
    ${PLACES.map(([group, list]) => `<section><h2>${group}</h2><div class="jump">${list.map((p) => `<button data-id="${p.id}">${p.name}</button>`).join('')}</div></section>`).join('')}
    <section><button class="to-all">See every screen</button></section>`;

  document.addEventListener('click', (e) => {
    const b = e.target.closest('button');
    if (!b) return;
    if (b.dataset.look) setLook(b.dataset.look, b.dataset.value);
    else if (b.dataset.id) jump(b.dataset.id);
    else if (b.classList.contains('to-all')) showAll();
    else if (b.classList.contains('to-one')) document.body.classList.remove('show-all');
  });
  document.addEventListener('keydown', (e) => {
    const dir = { ArrowDown: 1, ArrowUp: -1 }[e.key];
    if (!dir || phone.s.screen !== 'watch' || phone.s.warnOpen || e.target.matches('input')) return;
    e.preventDefault();
    phone.flip(dir);
  });
  addEventListener('resize', fit);
  addEventListener('hashchange', () => {
    const to = location.hash.slice(1);
    if (to === 'all') showAll();
    else if (ALL.some((p) => p.id === to)) jump(to);
  });
  fit();

  /* The address can open a moment directly, for example index.html?platform=ios&theme=light#report */
  const q = new URLSearchParams(location.search);
  for (const key of Object.keys(look)) if (q.has(key)) look[key] = q.get(key);
  const id = location.hash.slice(1);
  const first = ALL.find((p) => p.id === id) || ALL.find((p) => p.id === 'watch');
  phone = new Phone($('#phone'), fresh(q.has('still') || !first.play ? first.still : first.live), !q.has('still'));
  phone.onchange = paintSides;
  paintSides();
  if (first.play && !q.has('still')) phone.after(500, () => phone.countOne());
  if (id === 'all') showAll();
}

start();
