/* Clickable preview of the app. One Phone object is one phone on the page. */

const EASE_OUT = 'cubic-bezier(.23, 1, .32, 1)';
const EASE_IN_OUT = 'cubic-bezier(.77, 0, .175, 1)';
const calm = matchMedia('(prefers-reduced-motion: reduce)');

const W = 390;
const H = 844;
const COUNTER = 56;
const MIDDLE = { x: 195, y: 372 };

const APPS = {
  reels: { name: 'Reels', host: 'Instagram' },
  shorts: { name: 'Shorts', host: 'YouTube' },
};
const BREAKS = [5, 10, 15, 20, 25, 30, 40, 50, 60, 120, 180, 240, 360, 480, 720, 1440];

/* Where the yellow circle ends up for each warning. It always starts at the counter. */
const FLOOD = {
  1: { r: 236, x: 262, y: 280, title: 'First warning' },
  2: { r: 324, x: 250, y: 374, title: 'Second warning' },
  3: { r: 432, x: 230, y: 330, title: 'Last warning' },
};

/* ---------- Small helpers ---------- */

const pad = (n) => String(n).padStart(2, '0');
const time = (m) => `${pad(Math.floor(m / 60) % 24)}:${pad(m % 60)}`;
const num = (n) => Math.round(n).toLocaleString('en-US');
const sum = (list) => list.reduce((a, b) => a + (b || 0), 0);
const circle = (r, x, y) => `circle(${r.toFixed(1)}px at ${x.toFixed(1)}px ${y.toFixed(1)}px)`;
const some = (n, word) => `${n} ${word}${n === 1 ? '' : 's'}`;

function span(min) {
  const h = Math.floor(min / 60);
  const m = Math.round(min % 60);
  if (!h) return `${m} min`;
  if (h > 99 || !m) return `${num(h)} h`;
  return `${h} h ${m} min`;
}

function breakWords(min) {
  return min < 60 ? [min, 'minutes'] : [min / 60, min === 60 ? 'hour' : 'hours'];
}

/* The dot's area grows with the count, so half the limit looks like half. */
const dotRadius = (n, limit, r, max = 1.06) => r * Math.min(max, Math.sqrt(n / limit));

/* Two circles that touch corner to corner. Each one's area follows its limit. */
function pairLayout(a, b, w, total, gap = 8) {
  const share = Math.max(0.36, Math.min(0.64, Math.sqrt(a) / (Math.sqrt(a) + Math.sqrt(b))));
  const d1 = total * share;
  const d2 = total - d1;
  const dx = w - total / 2;
  const dist = total / 2 + gap;
  const dy = Math.sqrt(dist * dist - dx * dx);
  return {
    h: total / 2 + dy,
    reels: { d: d1, x: 0, y: 0 },
    shorts: { d: d2, x: w - d2, y: d1 / 2 + dy - d2 / 2 },
  };
}

/* ---------- Icons: 24 grid, 2px round lines, one solid dot where it fits ---------- */

const ICONS = {
  today: '<circle cx="12" cy="12" r="9"/><circle cx="12" cy="12" r="4" fill="currentColor" stroke="none"/>',
  report: '<path d="M4.5 20v-7M12 20V4M19.5 20V8.5"/>',
  settings: '<path d="M3 7h5.25M19.75 7H21M3 17h1.25M15.75 17H21"/><circle cx="14" cy="7" r="3.25" fill="currentColor" stroke="none"/><circle cx="10" cy="17" r="3.25" fill="currentColor" stroke="none"/>',
  lock: '<path d="M8 10V7.5a4 4 0 0 1 8 0V10"/><rect x="5" y="10" width="14" height="11" rx="4"/><circle cx="12" cy="15.5" r="1.75" fill="currentColor" stroke="none"/>',
  plus: '<path d="M12 5v14M5 12h14"/>',
  minus: '<path d="M5 12h14"/>',
  back: '<path d="M14.5 5.5L8 12l6.5 6.5"/>',
  next: '<path d="M9.5 5.5L16 12l-6.5 6.5"/>',
};
const icon = (name) => `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${ICONS[name]}</svg>`;

const STATUS = '<svg viewBox="0 0 48 14" fill="currentColor" aria-hidden="true"><rect y="9" width="3" height="5" rx="1"/><rect x="5" y="6" width="3" height="8" rx="1"/><rect x="10" y="3" width="3" height="11" rx="1"/><rect x="15" width="3" height="14" rx="1"/><rect x="24.5" y="1.5" width="19" height="11" rx="3" fill="none" stroke="currentColor"/><rect x="26.5" y="3.5" width="12" height="7" rx="1.5"/><rect x="45" y="5" width="2" height="4" rx="1"/></svg>';

const logo = (brand) => `<svg class="logo" viewBox="0 0 256 256" role="img" aria-label="${BRANDS[brand].name}">${BRANDS[brand].shape}${BRANDS[brand].mark}</svg>`;

function appIcon(brand) {
  const b = BRANDS[brand];
  const [x0, y0, x1, y1] = b.box;
  const s = b.scale;
  return `<svg viewBox="0 0 256 256" aria-hidden="true"><rect width="256" height="256" fill="#1B1C1E"/><g color="#F4F4F2" transform="translate(${128 - (s * (x0 + x1)) / 2} ${128 - (s * (y0 + y1)) / 2}) scale(${s})">${b.shape}${b.mark}</g></svg>`;
}

const tile = (fill, inner) => `<svg viewBox="0 0 60 60" aria-hidden="true"><rect width="60" height="60" fill="${fill}"/>${inner}</svg>`;
const letter = (l) => tile('#565C63', `<text x="30" y="40" text-anchor="middle" font-family="Lexend" font-weight="500" font-size="28" fill="#F4F4F2">${l}</text>`);
const TILES = [
  ['Messages', tile('#5E7F6D', '<path d="M15 24a7 7 0 0 1 7-7h16a7 7 0 0 1 7 7v9a7 7 0 0 1-7 7H28l-7 6v-6a6 6 0 0 1-6-6Z" fill="#E4EAE6"/>')],
  ['Camera', tile('#3F454B', '<circle cx="30" cy="30" r="14" fill="none" stroke="#D5DADD" stroke-width="5"/><circle cx="30" cy="30" r="5" fill="#D5DADD"/>')],
  ['Maps', tile('#D8DDD9', '<path d="M0 40L60 16V26L0 50Z" fill="#A9B8AE"/><path d="M34 0H44L26 60H16Z" fill="#BFC9C2"/><path d="M30 42C22 32 20 28 20 24A10 10 0 0 1 40 24C40 28 38 32 30 42Z" fill="#8C564B"/>')],
  ['Notes', tile('#E6E6E2', '<path d="M15 20H45M15 30H45M15 40H34" stroke="#8D9095" stroke-width="4" stroke-linecap="round"/>')],
];

/* ---------- Sample numbers ---------- */

const DAYS = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const MONTHS = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const WEEKS = [
  { title: '14 to 20 December', from: 14, reels: [61, 48, 66, 39, 52, 71, 0], shorts: [22, 31, 26, 12, 19, 38, 0], breaks: [0, 0, 1, 0, 0, 1, 0] },
  { title: '7 to 13 December', from: 7, reels: [72, 65, 80, 58, 66, 88, 75], shorts: [30, 28, 41, 25, 36, 44, 39], breaks: [1, 0, 2, 0, 1, 2, 1] },
  { title: '30 November to 6 December', from: null, reels: [78, 81, 69, 74, 90, 96, 84], shorts: [34, 29, 38, 31, 42, 47, 40], breaks: [1, 1, 1, 1, 2, 3, 2] },
];
const YEAR = {
  title: '2026',
  days: [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 20],
  reels: [96, 92, 101, 88, 84, 79, 90, 82, 71, 66, 63, 62],
  shorts: [48, 51, 44, 40, 46, 38, 35, 41, 33, 30, 29, 28],
  breaks: [31, 27, 30, 24, 22, 19, 23, 18, 12, 9, 6, 4],
};
const MIN_PER_VIDEO = 0.56;

const base = () => ({
  platform: 'android',
  theme: 'dark',
  brand: 'cuedot',
  screen: 'today',
  setup: false,
  on: true,
  app: 'reels',
  video: 0,
  clock: 21 * 60 + 14,
  limits: { reels: 50, shorts: 30 },
  counts: { reels: 34, shorts: 12 },
  seen: { reels: 21, shorts: 8 },
  gap: 5,
  seconds: 3,
  breakMin: 30,
  warnings: 0,
  since: 0,
  hadBreak: false,
  warnOpen: 0,
  breakLeft: 0,
  breakTotal: 0,
  breakStart: 0,
  counter: { x: W - COUNTER - 12, y: 208 },
  report: { span: 'week', unit: 'videos', page: 0, pick: null },
});

/* ---------- Phone ---------- */

class Phone {
  constructor(root, state, live = true) {
    this.s = { ...base(), ...state };
    this.live = live;
    this.timers = new Set();
    root.innerHTML = `<div class="phone${live ? '' : ' still'}"><div class="screen"><div class="views"></div><div class="status"><span></span><i></i>${STATUS}</div><div class="homebar"></div></div></div>`;
    this.phone = root.firstElementChild;
    this.screen = this.phone.firstElementChild;
    this.views = this.screen.firstElementChild;
    if (live) this.listen();
    this.show();
  }

  $(sel) { return this.view.querySelector(sel); }
  $$(sel) { return [...this.view.querySelectorAll(sel)]; }
  get android() { return this.s.platform === 'android'; }
  get moves() { return this.live && !calm.matches; }

  after(ms, fn) {
    const id = setTimeout(() => { this.timers.delete(id); fn(); }, ms);
    this.timers.add(id);
    return id;
  }

  stop() {
    this.timers.forEach(clearTimeout);
    this.timers.clear();
    this.endFlip = null;
  }

  go(screen) {
    if (screen === 'watch' && this.s.breakLeft > 0) screen = 'break';
    this.s.screen = screen;
    this.s.warnOpen = 0;
    this.show();
  }

  /* Puts the current screen on the phone. With `from`, it spreads out of that point. */
  show({ from } = {}) {
    this.stop();
    const { s } = this;
    const old = this.view;
    this.phone.dataset.platform = s.platform;
    this.screen.dataset.theme = s.theme;

    const view = document.createElement('div');
    view.className = 'view';
    view.dataset.screen = s.screen;
    view.innerHTML = SCREENS[s.screen](this);
    [...this.views.children].forEach((v) => { if (v !== old || !from) v.remove(); });
    this.views.append(view);
    this.view = view;
    this.ink();

    if (from && this.moves) {
      view.classList.add('arrive');
      const grow = view.animate(
        [{ clipPath: circle(COUNTER / 2, from.x, from.y) }, { clipPath: circle(980, from.x, from.y) }],
        { duration: 700, easing: EASE_IN_OUT },
      );
      grow.finished.then(() => old && old.remove(), () => {});
    } else if (old) {
      old.remove();
    }

    if (MOUNTED[s.screen]) MOUNTED[s.screen](this);
    this.changed();
  }

  ink(top, bottom) {
    const { s } = this;
    const fixed = s.screen === 'watch' || s.screen === 'breakover' ? 'white' : '';
    this.screen.querySelector('.status span').textContent = time(s.clock);
    this.screen.querySelector('.status').dataset.ink = top || fixed;
    this.screen.querySelector('.homebar').dataset.ink = bottom || fixed;
  }

  changed() { if (this.onchange) this.onchange(); }

  listen() {
    this.phone.addEventListener('click', (e) => {
      const b = e.target.closest('[data-go], [data-do]');
      if (!b || b.disabled) return;
      if (b.dataset.go) this.go(b.dataset.go);
      else ACTIONS[b.dataset.do](this, b.dataset.arg, b);
    });
    this.phone.addEventListener('input', (e) => {
      if (e.target.dataset.set) ACTIONS.set(this, e.target.dataset.set, e.target);
    });
    this.phone.addEventListener('pointerdown', (e) => {
      if (this.dragging || this.s.screen !== 'watch' || this.s.warnOpen) return;
      if (e.target.closest('.counter')) this.dragCounter(e);
      else if (e.target.closest('.track')) this.dragVideo(e);
    });
    let last = 0;
    this.phone.addEventListener('wheel', (e) => {
      if (this.s.screen !== 'watch') return;
      e.preventDefault();
      if (this.s.warnOpen || Math.abs(e.deltaY) < 8 || e.timeStamp - last < 450) return;
      last = e.timeStamp;
      this.flip(Math.sign(e.deltaY));
    }, { passive: false });
  }

  follow(e, el, move, end) {
    const k = this.screen.getBoundingClientRect().width / W;
    const t0 = e.timeStamp;
    let d = { x: 0, y: 0 };
    this.dragging = true;
    el.setPointerCapture(e.pointerId);
    const onMove = (ev) => { d = { x: (ev.clientX - e.clientX) / k, y: (ev.clientY - e.clientY) / k }; move(d); };
    const onEnd = (ev) => {
      this.dragging = false;
      el.removeEventListener('pointermove', onMove);
      el.removeEventListener('pointerup', onEnd);
      el.removeEventListener('pointercancel', onEnd);
      end(d, Math.max(1, ev.timeStamp - t0));
    };
    el.addEventListener('pointermove', onMove);
    el.addEventListener('pointerup', onEnd);
    el.addEventListener('pointercancel', onEnd);
  }

  /* ---------- Watching ---------- */

  dragVideo(e) {
    if (this.endFlip) this.endFlip();
    const track = this.$('.track');
    track.classList.remove('snap');
    this.follow(e, track, (d) => { track.style.transform = `translateY(${d.y}px)`; }, (d, ms) => {
      const speed = d.y / ms;
      if (d.y < -110 || (speed < -0.4 && d.y < -20)) this.flip(1);
      else if (d.y > 110 || (speed > 0.4 && d.y > 20)) this.flip(-1);
      else this.flip(0);
    });
  }

  dragCounter(e) {
    const c = this.$('.counter');
    const from = { ...this.s.counter };
    c.classList.remove('dock');
    this.follow(e, c, (d) => { c.style.transform = `translate(${from.x + d.x}px, ${from.y + d.y}px)`; }, (d) => {
      const right = from.x + d.x + COUNTER / 2 > W / 2;
      this.s.counter = {
        x: right ? W - COUNTER - 12 : 12,
        y: Math.max(112, Math.min(H - 150, from.y + d.y)),
      };
      c.classList.add('dock');
      this.placeCounter();
    });
  }

  placeCounter() {
    this.$('.counter').style.transform = `translate(${this.s.counter.x}px, ${this.s.counter.y}px)`;
  }

  /* Moves to the next (1) or previous (-1) video. 0 lets go without moving. */
  flip(dir) {
    if (this.endFlip) this.endFlip();
    const track = this.$('.track');
    if (dir) this.resetWatch();
    track.classList.add('snap');
    track.style.transform = `translateY(${-dir * H}px)`;
    if (!dir) return;
    const id = this.after(320, () => this.endFlip && this.endFlip());
    this.endFlip = () => {
      this.endFlip = null;
      clearTimeout(id);
      this.s.video += dir;
      track.classList.remove('snap');
      track.style.transform = '';
      track.innerHTML = pages(this.s.video);
      this.startWatch();
    };
  }

  resetWatch() {
    clearTimeout(this.watching);
    this.$('.counter').classList.remove('sweeping', 'done');
  }

  startWatch() {
    this.resetWatch();
    if (!this.live) return;
    const c = this.$('.counter');
    c.style.setProperty('--secs', `${this.s.seconds}s`);
    this.watching = this.after(180, () => {
      c.classList.add('sweeping');
      this.watching = this.after(this.s.seconds * 1000, () => this.countOne());
    });
  }

  countOne() {
    if (this.s.warnOpen || this.s.screen !== 'watch') return;
    clearTimeout(this.watching);
    const result = Rules.count(this.s, this.s.app);
    this.$('.counter').classList.remove('sweeping');
    this.$('.counter').classList.add('done');
    this.paintCounter(true);
    if (result === 'warning') { this.s.warnOpen = this.s.warnings; this.after(420, () => this.openWarning()); }
    if (result === 'break') this.after(420, () => this.startBreak());
    this.changed();
  }

  paintCounter(roll) {
    const { s } = this;
    const n = s.counts[s.app];
    const limit = s.limits[s.app];
    const c = this.$('.counter');
    c.classList.toggle('full', n >= limit);
    c.toggleAttribute('data-long', n > 99);
    c.setAttribute('aria-label', `${n} of ${limit} ${APPS[s.app].name}`);
    this.$('.counter .lit').style.clipPath = `circle(${n >= limit ? 29 : dotRadius(n, limit, 28).toFixed(1)}px)`;
    this.$$('.counter .roll').forEach((r) => {
      const old = r.lastElementChild;
      const now = document.createElement('b');
      now.textContent = n;
      r.replaceChildren(...(roll && old && this.moves ? [old, now] : [now]));
      if (r.children.length < 2) return;
      const t = { duration: 240, easing: EASE_OUT };
      old.animate([{ transform: 'none' }, { transform: 'translateY(-110%)' }], { ...t, fill: 'forwards' }).finished.then(() => old.remove(), () => {});
      now.animate([{ transform: 'translateY(110%)' }, { transform: 'none' }], t);
    });
  }

  counterMiddle() {
    return { x: this.s.counter.x + COUNTER / 2, y: this.s.counter.y + COUNTER / 2 };
  }

  /* ---------- Warnings ---------- */

  openWarning(animate = true) {
    const { s } = this;
    const level = s.warnOpen;
    const goal = FLOOD[level];
    const box = this.$('.flood');
    const n = s.counts[s.app];
    const [len, unit] = breakWords(s.breakMin);
    box.dataset.level = level;
    box.innerHTML = `<div class="fl" role="alertdialog" aria-label="${goal.title}">
      <h2 class="soft">${goal.title}</h2>
      <div class="fl-n">${n}</div>
      <div class="soft">
        <p>${APPS[s.app].name} today. Your limit is ${s.limits[s.app]}.</p>
        <p>${Rules.untilBreak(s)} more and both apps close for ${len} ${unit}.</p>
      </div>
      <div class="fl-go soft" style="--wait: 220ms">
        <button class="btn" data-do="stopNow">Stop now</button>
        <button class="btn" data-do="keepWatching">Keep watching</button>
      </div></div>`;
    this.$('.watch').classList.add('held');
    if (level === 3) this.ink('black');
    this.changed();

    const at = this.counterMiddle();
    if (!animate || !this.moves) {
      box.classList.add('still');
      box.style.clipPath = circle(goal.r, goal.x, goal.y);
      box.classList.add('open');
      if (this.live) box.animate([{ opacity: 0 }, { opacity: 1 }], 200);
      return;
    }
    box.classList.remove('still', 'closing');
    box.style.transition = 'none';
    box.style.clipPath = circle(COUNTER / 2, at.x, at.y);
    box.classList.add('open');
    box.getBoundingClientRect();
    box.style.transition = '';
    box.style.clipPath = circle(goal.r, goal.x, goal.y);
    this.$('.fl-n').animate([{ transform: this.numberAtCounter() }, { transform: 'none' }], { duration: 480, easing: EASE_OUT });
  }

  /* The big number and the counter's number are one object, so it travels between the two. */
  numberAtCounter() {
    const el = this.$('.fl-n');
    const block = el.offsetParent;
    const at = this.counterMiddle();
    const x = block.offsetLeft + el.offsetLeft + el.offsetWidth / 2;
    const y = block.offsetTop + el.offsetTop + el.offsetHeight / 2;
    const scale = 21 / parseFloat(getComputedStyle(el).fontSize);
    return `translate(${at.x - x}px, ${at.y - y}px) scale(${scale})`;
  }

  closeWarning() {
    const box = this.$('.flood');
    this.s.warnOpen = 0;
    this.ink();
    this.changed();
    const done = () => {
      box.classList.remove('open', 'closing', 'still');
      box.replaceChildren();
      this.$('.watch').classList.remove('held');
    };
    if (!this.moves) return done();
    const at = this.counterMiddle();
    const el = this.$('.fl-n');
    const now = getComputedStyle(el).transform;
    el.getAnimations().forEach((a) => a.cancel());
    el.animate([{ transform: now }, { transform: this.numberAtCounter() }], { duration: 320, easing: EASE_OUT, fill: 'forwards' });
    box.classList.remove('still');
    box.classList.add('closing');
    box.style.clipPath = circle(COUNTER / 2, at.x, at.y);
    this.after(330, done);
  }

  /* ---------- The break ---------- */

  startBreak() {
    const { s } = this;
    const from = this.counterMiddle();
    s.breakTotal = s.breakMin * 60;
    s.breakLeft = s.breakTotal;
    s.breakStart = s.clock;
    s.warnOpen = 0;
    s.screen = 'break';
    this.show({ from });
    this.runBreak();
  }

  /* The circle covers the screen at the start and is a small dot when the time is up. */
  paintBreak() {
    const { s } = this;
    const r = 28 + 484 * (s.breakLeft / s.breakTotal);
    const left = Math.max(0, Math.ceil(s.breakLeft));
    const h = Math.floor(left / 3600);
    const text = `${h ? `${h}:${pad(Math.floor(left / 60) % 60)}` : Math.floor(left / 60)}:${pad(left % 60)}`;
    this.$('.bk.lit').style.clipPath = circle(r, MIDDLE.x, MIDDLE.y);
    this.$$('.clock').forEach((c) => {
      if (c.dataset.text === text) return;
      c.dataset.text = text;
      c.classList.toggle('long', h > 0);
      const cut = text.indexOf(':');
      c.innerHTML = `<span>${text.slice(0, cut)}</span>${[...text.slice(cut)].map((d) => `<b${d === ':' ? ' class="sep"' : ''}>${d}</b>`).join('')}`;
    });
    this.ink(r > MIDDLE.y - 20 ? 'black' : 'white', r > H - 14 - MIDDLE.y ? 'black' : 'white');
  }

  /* The break keeps running on every screen, also after you leave the break screen. */
  runBreak(seconds) {
    this.haltBreak();
    if (!seconds) { this.ticker = setInterval(() => this.passTime(1), 1000); return; }
    const rate = this.s.breakTotal / (seconds * 1000);
    let last = performance.now();
    const loop = (t) => {
      const more = this.passTime((t - last) * rate);
      last = t;
      if (more) this.frame = requestAnimationFrame(loop);
    };
    this.frame = requestAnimationFrame(loop);
  }

  haltBreak() {
    clearInterval(this.ticker);
    cancelAnimationFrame(this.frame);
  }

  passTime(seconds) {
    const { s } = this;
    s.breakLeft = Math.max(0, s.breakLeft - seconds);
    s.clock = s.breakStart + Math.floor((s.breakTotal - s.breakLeft) / 60);
    if (s.breakLeft > 0) {
      if (s.screen === 'break') this.paintBreak();
      else this.ink();
      return true;
    }
    this.haltBreak();
    if (s.screen === 'break') s.screen = 'breakover';
    this.show();
    return false;
  }

  /* ---------- Report ---------- */

  reportData() {
    const { s } = this;
    const { span: kind, unit, page } = s.report;
    const week = kind === 'week';
    const src = week ? WEEKS[page] : YEAR;
    const reels = [...src.reels];
    const shorts = [...src.shorts];
    if (week && page === 0) { reels[6] = s.counts.reels; shorts[6] = s.counts.shorts; }
    const days = week ? reels.map(() => 1) : YEAR.days;
    const f = unit === 'minutes' ? MIN_PER_VIDEO : 1;
    const cols = reels.map((r, i) => ({
      short: week ? DAYS[i].slice(0, 3) : MONTHS[i][0],
      long: week ? DAYS[i] : MONTHS[i],
      reels: r * f,
      shorts: shorts[i] * f,
      videos: [r, shorts[i]],
      minutes: (r + shorts[i]) * MIN_PER_VIDEO * days[i],
      breaks: src.breaks[i],
    }));
    const total = (list) => sum(list.map((v, i) => v * days[i]));
    const minutes = Math.round(total(reels) * MIN_PER_VIDEO) + Math.round(total(shorts) * MIN_PER_VIDEO);
    return { week, title: src.title, cols, reels: total(reels), shorts: total(shorts), minutes, breaks: sum(src.breaks) };
  }

  paintReport() {
    const { s } = this;
    const { unit, pick, page } = s.report;
    const d = this.reportData();
    const inMinutes = unit === 'minutes';
    const say = (v) => (inMinutes ? span(v) : num(v));

    const chosen = pick === null ? null : d.cols[pick];
    const f = inMinutes ? MIN_PER_VIDEO : 1;
    const r = Math.round(chosen ? chosen.reels : d.reels * f);
    const sh = Math.round(chosen ? chosen.shorts : d.shorts * f);
    const tail = chosen && !d.week ? ' a day' : '';
    this.$('.chart-top span').textContent = chosen ? chosen.long : d.title;
    this.$('.chart h2').innerHTML = `${say(r + sh)} <small>${inMinutes ? tail : `videos${tail}`}</small>`;
    this.$('.chart > p').textContent = `${say(r)}${inMinutes ? ' of' : ''} Reels, ${say(sh)}${inMinutes ? ' of' : ''} Shorts`;
    this.$$('.chart-top button')[0].disabled = !d.week || page === WEEKS.length - 1;
    this.$$('.chart-top button')[1].disabled = page === 0;

    const { UP, DOWN, AXIS } = PLOT;
    const top = (key) => Math.max(...d.cols.map((c) => c[key]), inMinutes ? 0 : s.limits[key]);
    const k = Math.min(UP / top('reels'), DOWN / top('shorts'));
    const plot = this.$('.plot');
    plot.classList.toggle('picked', pick !== null);
    this.$$('.col').forEach((el, i) => {
      const c = d.cols[i];
      el.setAttribute('aria-pressed', String(i === pick));
      el.setAttribute('aria-label', `${c.long}: ${say(c.reels)} Reels, ${say(c.shorts)} Shorts`);
      [['reels', '.up', UP, 1], ['shorts', '.down', DOWN, -1]].forEach(([key, cls, room, sign]) => {
        const half = el.querySelector(cls);
        const over = !inMinutes && c[key] > s.limits[key];
        const edge = s.limits[key] * k;
        const h = over ? Math.max(c[key] * k, edge + 5) : c[key] * k;
        half.classList.toggle('cut', over);
        half.querySelector('.top').style.transform = `translateY(${sign * (room - (over ? h : 0))}px)`;
        half.querySelector('.base').style.transform = `translateY(${sign * (room - (over ? edge : h))}px)`;
      });
    });
    [['up', UP - s.limits.reels * k], ['down', UP + AXIS + s.limits.shorts * k]].forEach(([cls, y]) => {
      const line = this.$(`.limit.${cls}`);
      line.style.transform = `translateY(${y}px)`;
      line.style.visibility = inMinutes ? 'hidden' : '';
    });

    const before = d.week ? WEEKS[page + 1] : null;
    const full = Math.floor(d.minutes / 1440);
    const beforeMin = before && (sum(before.reels) + sum(before.shorts)) * MIN_PER_VIDEO;
    this.$('.facts').innerHTML = `
      <div><dt>Time watched</dt><dd>${span(d.minutes)}<small>${before ? `${span(beforeMin)} the week before` : d.week ? '' : `${full} full days`}</small></dd></div>
      <div><dt>Forced breaks</dt><dd>${d.breaks}<small>${before ? `${sum(before.breaks)} the week before` : ''}</small></dd></div>`;

    const rows = d.cols.map((c) => `<tr><td>${c.long}</td><td>${num(c.videos[0])}</td><td>${num(c.videos[1])}</td><td>${span(c.minutes)}</td></tr>`);
    this.$('.table').innerHTML = `<thead><tr><th>${d.week ? 'Day' : 'Average a day'}</th><th>Reels</th><th>Shorts</th><th>${d.week ? 'Time' : 'Time, total'}</th></tr></thead><tbody>${rows.reverse().join('')}</tbody>`;
  }

  /* ---------- Limits and break length ---------- */

  paintLimits() {
    const { s } = this;
    const L = pairLayout(s.limits.reels, s.limits.shorts, 350, 372);
    for (const app of Object.keys(APPS)) {
      const el = this.$(`.disc[data-app='${app}']`);
      const n = s.limits[app];
      const { d, x, y } = L[app];
      Object.assign(el.style, { left: `${x}px`, top: `${y}px`, width: `${d}px`, height: `${d}px`, fontSize: `${d * (n > 99 ? 0.32 : 0.42)}px` });
      el.querySelector('span').textContent = n;
      const input = this.$(`[data-set='${app}']`);
      input.value = n;
      input.style.setProperty('--at', `${((n - 1) / 199) * 100}%`);
      this.$(`[data-say='${app}']`).textContent = `${n} a day`;
    }
  }

  paintBreakLength() {
    const { s } = this;
    const i = BREAKS.indexOf(s.breakMin);
    const [n, unit] = breakWords(s.breakMin);
    const d = 132 + (168 * i) / (BREAKS.length - 1);
    const dot = this.$('.big-dot');
    dot.style.width = dot.style.height = `${d}px`;
    dot.innerHTML = `<div><b>${n}</b><span>${unit}</span></div>`;
    const input = this.$('[data-set="break"]');
    input.value = i;
    input.style.setProperty('--at', `${(i / (BREAKS.length - 1)) * 100}%`);
  }

  playHello() {
    if (!this.moves) return;
    const b = BRANDS[this.s.brand];
    const k = 232 / 256;
    const at = { x: 20 + b.dot[0] * k, y: 108 + b.dot[1] * k };
    const r = b.dot[2] * k;
    const burst = this.$('.burst');
    burst.getAnimations().forEach((a) => a.cancel());
    const f = (size, offset, easing = EASE_OUT) => ({ clipPath: circle(size, at.x, at.y), offset, easing });
    burst.style.opacity = 1;
    burst.animate([
      f(r, 0), f(r * 1.45, 0.11), f(r * 1.45, 0.17), f(r * 2.05, 0.28), f(r * 2.05, 0.34),
      f(r * 2.9, 0.45), f(r * 2.9, 0.51, EASE_IN_OUT), f(900, 0.7), f(900, 0.76, EASE_IN_OUT), f(r, 1),
    ], { duration: 2800 }).finished.then(() => { burst.style.opacity = 0; }, () => {});
  }
}

/* ---------- Pieces of screens ---------- */

const PLOT = { UP: 140, DOWN: 80, AXIS: 26, W: 262 };

function pages(i) {
  return [-1, 0, 1].map((o) => {
    const v = SCENES[(((i + o) % SCENES.length) + SCENES.length) % SCENES.length];
    return `<div class="vid${o === 0 ? ' now' : ''}" style="top: ${o * 100}%"><svg viewBox="0 0 390 844" preserveAspectRatio="xMidYMid slice" aria-hidden="true">${v.art}</svg>
      <div class="vid-side"><i></i><i></i><i></i></div>
      <div class="vid-text"><b>${v.who}</b>${v.says}</div></div>`;
  }).join('');
}

function tabs(p) {
  const tab = (id, label, name = id) => `<button data-go="${id}"${p.s.screen === id ? ' aria-current="true"' : ''}>${icon(name)}${label}</button>`;
  return `<nav class="tabs">${tab('today', 'Today')}${tab('report', 'Report')}${tab('settings', 'Settings')}</nav>`;
}

function todayDiscs(p) {
  const { s } = p;
  const L = pairLayout(s.limits.reels, s.limits.shorts, 350, 452);
  const edge = (r) => Math.sqrt(r * r - (r - 54) ** 2);
  const one = (app) => {
    const { d, x, y } = L[app];
    const n = s.counts[app];
    const limit = s.limits[app];
    const from = p.moves ? s.seen[app] : n;
    const label = app === 'reels'
      ? `left: ${(d / 2 + edge(d / 2) + 14).toFixed(0)}px; top: 2px`
      : `right: ${(d / 2 + edge(d / 2) + 14).toFixed(0)}px; bottom: 2px; text-align: right`;
    return `<div class="disc${n > limit ? ' over' : ''}" data-app="${app}" style="left: ${x}px; top: ${y}px; width: ${d}px; height: ${d}px; font-size: ${d * (n > 99 ? 0.33 : 0.43)}px">
        <div class="face well"><span>${n}</span></div>
        <div class="face lit" aria-hidden="true" data-r="${dotRadius(n, limit, d / 2)}" style="clip-path: circle(${dotRadius(from, limit, d / 2)}px)"><span>${n}</span></div>
        <div class="edge"></div>
      </div>
      <div class="disc-label" style="${label}">${APPS[app].name}<small>${n > limit ? `${n - limit} over` : `${limit - n} left`}</small></div>`;
  };
  return `<div class="pairing${s.on ? '' : ' asleep'}" style="height: ${L.h}px; margin-top: 20px">${one('reels')}${one('shorts')}</div>`;
}

function dial(set, max, label) {
  const min = set === 'break' ? 0 : 1;
  return `<div class="dial">
    <button class="icon-btn" data-do="nudge" data-arg="${set}:-1" aria-label="Less">${icon('minus')}</button>
    <input type="range" min="${min}" max="${max}" data-set="${set}" aria-label="${label}">
    <button class="icon-btn" data-do="nudge" data-arg="${set}:1" aria-label="More">${icon('plus')}</button></div>`;
}

const goBack = (to) => `<button class="back" data-go="${to}" aria-label="Back">${icon('back')}</button>`;

/* ---------- Screens ---------- */

const SCREENS = {
  welcome: ({ s }) => `<div class="hello">${logo(s.brand)}
      <div class="hello-text"><h1>Count every Reel and Short you watch</h1>
      <p>You set a limit. Go past it and you get 3&nbsp;warnings. Then Instagram and YouTube close for a break.</p></div>
      <div class="burst" style="opacity: 0"></div></div>
    <div class="foot"><button class="btn" data-go="limits">Set my limits</button></div>`,

  limits: ({ s }) => `${s.setup ? '' : goBack('settings')}
    <div class="page setup${s.setup ? '' : ' has-back'}">
      <h1>${s.setup ? 'How many a day?' : 'Daily limits'}</h1>
      <p>The circle is your limit. It fills up as you watch.</p>
      <div class="pairing" style="height: ${pairLayout(1, 1, 350, 372).h}px; margin-top: 16px">
        ${Object.keys(APPS).map((app) => `<div class="disc" data-app="${app}"><div class="face well"><span></span></div><div class="edge"></div></div>`).join('')}
      </div>
      ${Object.keys(APPS).map((app) => `<div class="stick"><b>${APPS[app].name}</b><span data-say="${app}"></span></div>${dial(app, 200, `${APPS[app].name} a day`)}`).join('')}
    </div>
    ${s.setup ? '<div class="foot"><button class="btn" data-go="breaklen">Next</button></div>' : ''}`,

  breaklen: ({ s }) => `${goBack(s.setup ? 'limits' : 'settings')}
    <div class="page setup has-back">
      <h1>${s.setup ? 'How long is a break?' : 'Break length'}</h1>
      <p>After 3 warnings, Instagram and YouTube close for this long.</p>
    </div>
    <div class="big-dot"></div>
    <div style="position: absolute; left: 20px; right: 20px; top: 580px">${dial('break', BREAKS.length - 1, 'Break length')}</div>
    ${s.setup ? '<div class="foot"><button class="btn" data-go="permission">Next</button></div>' : ''}`,

  permission: (p) => {
    const { s } = p;
    const name = BRANDS[s.brand].name;
    return `${goBack(s.setup ? 'breaklen' : 'settings')}
    <div class="page setup has-back">${p.android ? `
      <h1>Turn on counting</h1>
      <p>${name} needs one Android permission. It is called Accessibility.</p>
      <ol class="steps"><li>Tap Open settings</li><li>Choose ${name} in the list</li><li>Turn on the switch</li></ol>
      <p class="plain">Android will warn you that this can read your screen. ${name} only uses it inside Instagram and YouTube, to spot Reels and Shorts. Nothing leaves your phone.</p>` : `
      <h1>Send the real apps here</h1>
      <p>On iPhone, Reels and Shorts play inside ${name}. A shortcut brings you here when you tap Instagram or YouTube.</p>
      <ol class="steps"><li>Open Shortcuts, then Automation</li><li>Add one for App, and choose Instagram</li><li>Pick Is Opened and Run Immediately</li><li>Add the action from ${name}</li><li>Do the same for YouTube</li></ol>`}
    </div>
    <div class="foot"><button class="btn" data-do="allow">${p.android ? 'Open settings' : 'Open Shortcuts'}</button></div>`;
  },

  today: (p) => {
    const { s } = p;
    const empty = !s.counts.reels && !s.counts.shorts;
    const dots = [10, 14, 18].map((d, i) => `<i class="${i < s.warnings ? 'on' : ''}" style="width: ${d}px; height: ${d}px"></i>`).join('');
    const state = s.breakLeft > 0
      ? `<div class="row"><span>Break</span><span class="val">Apps open at ${time(s.breakStart + s.breakMin)}</span></div>`
      : `<div class="row"><span>Warnings</span><span class="val"><span class="tally">${dots}</span>${s.warnings} of 3</span></div>`;
    let last;
    if (!p.android) last = '<div style="display: grid; grid-template-columns: 1fr 1fr; gap: 8px; margin-top: 16px"><button class="btn" data-do="open" data-arg="reels">Open Instagram</button><button class="btn" data-do="open" data-arg="shorts">Open YouTube</button></div>';
    else if (!s.on) last = '<div class="row note"><span>Counting is off</span><button class="btn" data-go="permission">Turn on</button></div>';
    else if (empty) last = `<div class="row"><span>Counts after ${s.seconds} seconds</span><span class="val">Ready</span></div>`;
    else last = '<div class="row"><span>Counting</span><span class="val">On</span></div>';
    return `<div class="page">
      <header class="head"><h1>Today</h1><span>Sunday 20 December</span></header>
      ${todayDiscs(p)}
    </div>
    <div style="position: absolute; left: 20px; right: 20px; bottom: 102px"><div class="rows">${state}${p.android ? last : ''}</div>${p.android ? '' : last}</div>
    ${tabs(p)}`;
  },

  home: ({ s }) => `<div class="home"><time>${time(s.clock)}<small>Sunday 20 December</small></time>
    <div class="apps">
      ${TILES.map(([name, art]) => `<div>${art}${name}</div>`).join('')}
      <button data-do="open" data-arg="reels">${letter('I')}Instagram</button>
      <button data-do="open" data-arg="shorts">${letter('Y')}YouTube</button>
      <button data-go="today">${appIcon(s.brand)}${BRANDS[s.brand].name}</button>
    </div></div>`,

  watch: (p) => {
    const face = (cls) => `<span class="face ${cls}"><span class="roll"></span></span>`;
    return `<div class="watch">
      <div class="track">${pages(p.s.video)}</div>
      <div class="feed-bar">${p.android ? '' : `<button data-go="today">${icon('back')}Today</button>`}<span>${APPS[p.s.app].name}</span></div>
      <div class="counter" role="status">${face('well')}${face('lit')}<svg viewBox="0 0 56 56" aria-hidden="true"><circle class="edge" cx="28" cy="28" r="27"/><circle class="sweep" cx="28" cy="28" r="26.5" pathLength="100"/></svg></div>
      <div class="flood"></div></div>`;
  },

  break: (p) => {
    const { s } = p;
    const why = Object.keys(APPS).filter((a) => s.counts[a] > s.limits[a]).map((a) => `${s.counts[a]} ${APPS[a].name} today. Your limit is ${s.limits[a]}.`).join('<br>');
    const layer = (cls, hide) => `<div class="bk ${cls}"${hide ? ' aria-hidden="true"' : ''}><h1>Break</h1><div class="clock"></div>
      <p>Instagram and YouTube<br>open at ${time(s.breakStart + s.breakTotal / 60)}<small>${why}</small></p>
      <div class="foot"><button class="btn" data-go="${p.android ? 'home' : 'today'}"${hide ? ' tabindex="-1"' : ''}>${p.android ? 'Go to home screen' : 'Back to Today'}</button></div></div>`;
    return layer('night') + layer('lit', true);
  },

  breakover: (p) => {
    const { s } = p;
    const over = s.counts[s.app] - s.limits[s.app];
    return `<div class="bk night" style="--text-2: #BCBEC1"><div class="over-dot"></div>
      <div class="over-text"><h1 style="position: static">Break over</h1><p style="position: static; margin-top: 12px">Warnings are back to 0.${over > 0 ? ` You are still ${over} over today, so the next warning comes in ${some(s.gap, 'video')}.` : ''}</p></div>
      <div class="foot"><button class="btn" data-do="open" data-arg="${s.app}">Open ${APPS[s.app].host}</button><button class="btn" style="background: #2F3235; color: #F4F4F2" data-go="${p.android ? 'home' : 'today'}">Not now</button></div></div>`;
  },

  report: (p) => {
    const { s } = p;
    const { UP, DOWN, AXIS, W: PW } = PLOT;
    const count = s.report.span === 'week' ? 7 : 12;
    const slot = PW / count;
    const bar = count === 7 ? 20 : 12;
    const labels = s.report.span === 'week' ? DAYS.map((d) => d.slice(0, 3)) : MONTHS.map((m) => m[0]);
    const half = (cls, css) => `<span class="half ${cls}" style="width: ${bar}px; margin-left: ${-bar / 2}px; ${css}"><i class="top"></i><i class="base"></i></span>`;
    const seg = (key, options) => `<div class="seg">${options.map(([v, l]) => `<button data-do="report" data-arg="${key}:${v}" aria-pressed="${s.report[key] === v}">${l}</button>`).join('')}</div>`;
    return `<div class="page scrolls">
      <header class="head"><h1>Report</h1></header>
      <div class="pick">${seg('span', [['week', 'Week'], ['year', 'Year']])}${seg('unit', [['videos', 'Videos'], ['minutes', 'Minutes']])}</div>
      <section class="chart">
        <div class="chart-top"><span></span><div><button data-do="turn" data-arg="1" aria-label="Earlier">${icon('back')}</button><button data-do="turn" data-arg="-1" aria-label="Later">${icon('next')}</button></div></div>
        <h2></h2><p></p>
        <div class="plot" style="height: ${UP + AXIS + DOWN}px">
          ${labels.map((l, i) => `<button class="col" data-do="pick" data-arg="${i}" style="left: ${slot * i}px; width: ${slot}px">${half('up', `bottom: ${DOWN + AXIS}px; height: ${UP}px`)}<span class="day" style="top: ${UP + 5}px">${l}</span>${half('down', `top: ${UP + AXIS}px; height: ${DOWN}px`)}</button>`).join('')}
          <div class="limit up" style="top: 0; width: ${PW}px"><span>Limit ${s.limits.reels}</span></div>
          <div class="limit down" style="top: 0; width: ${PW}px"><span>Limit ${s.limits.shorts}</span></div>
          <span class="side-name" style="left: ${PW + 6}px; top: ${UP - 15}px">Reels</span>
          <span class="side-name" style="left: ${PW + 6}px; top: ${UP + AXIS - 1}px">Shorts</span>
        </div>
      </section>
      <dl class="facts"></dl>
      <table class="table"></table>
    </div>${tabs(p)}`;
  },

  settings: (p) => {
    const { s } = p;
    const locked = s.breakLeft > 0;
    const off = locked ? ' disabled' : '';
    const [len, unit] = breakWords(s.breakMin);
    const link = (label, val, go) => `<button class="row" data-go="${go}"${off}><span>${label}</span><span class="val">${val}${locked ? '' : icon('next')}</span></button>`;
    const step = (label, val, key) => `<div class="row"><span>${label}</span><span class="step val"><button class="icon-btn" data-do="tune" data-arg="${key}:-1" aria-label="Less"${off}>${icon('minus')}</button><b data-tune="${key}">${val}</b><button class="icon-btn" data-do="tune" data-arg="${key}:1" aria-label="More"${off}>${icon('plus')}</button></span></div>`;
    return `<div class="page scrolls${locked ? ' locked' : ''}">
      <header class="head"><h1>Settings</h1></header>
      ${locked ? `<div class="lock">${icon('lock')}<div><b>Locked until ${time(s.breakStart + s.breakMin)}</b><span>You can change these after the break</span></div></div>` : ''}
      <h2 class="group">Limits</h2>
      <div class="rows">${link('Reels', `${s.limits.reels} a day`, 'limits')}${link('Shorts', `${s.limits.shorts} a day`, 'limits')}${link('Break length', `${len} ${unit}`, 'breaklen')}</div>
      <h2 class="group">Counting</h2>
      <div class="rows">${step('Counts after', `${s.seconds} sec`, 'seconds')}${step('Warnings every', `${s.gap} videos`, 'gap')}
        <button class="row" data-go="permission"><span>${p.android ? 'Android permission' : 'iPhone shortcut'}</span><span class="val">${p.android ? (s.on ? 'On' : 'Off') : 'Set up'}${icon('next')}</span></button></div>
      <h2 class="group">About</h2>
      <div class="rows"><div class="row"><span>Your data</span><span class="val">Stays on this phone</span></div><div class="row"><span>Open source</span><span class="val">MIT licence</span></div></div>
    </div>${tabs(p)}`;
  },
};

/* ---------- What runs after a screen appears ---------- */

const MOUNTED = {
  welcome: (p) => p.playHello(),
  limits: (p) => p.paintLimits(),
  breaklen: (p) => p.paintBreakLength(),
  report: (p) => p.paintReport(),
  today(p) {
    if (!p.moves) return;
    p.view.getBoundingClientRect();
    p.$$('.lit').forEach((el) => { el.style.clipPath = `circle(${el.dataset.r}px)`; });
    p.s.seen = { ...p.s.counts };
  },
  watch(p) {
    p.placeCounter();
    p.paintCounter(false);
    if (p.s.warnOpen) p.openWarning(false);
    else p.startWatch();
  },
  break: (p) => p.paintBreak(),
};

/* ---------- What the buttons do ---------- */

const ACTIONS = {
  allow(p) { p.s.on = true; p.go(p.s.setup ? 'today' : 'settings'); p.s.setup = false; },
  open(p, app) { p.s.app = app; p.go('watch'); },
  stopNow(p) { p.go(p.android ? 'home' : 'today'); },
  keepWatching(p) { p.closeWarning(); },
  set(p, key, input) {
    const v = Number(input.value);
    if (key === 'break') { p.s.breakMin = BREAKS[v]; p.paintBreakLength(); } else { p.s.limits[key] = v; p.paintLimits(); }
  },
  nudge(p, arg) {
    const [key, by] = arg.split(':');
    if (key === 'break') {
      const i = Math.max(0, Math.min(BREAKS.length - 1, BREAKS.indexOf(p.s.breakMin) + Number(by)));
      p.s.breakMin = BREAKS[i];
      p.paintBreakLength();
    } else {
      p.s.limits[key] = Math.max(1, Math.min(200, p.s.limits[key] + Number(by)));
      p.paintLimits();
    }
  },
  tune(p, arg) {
    const [key, by] = arg.split(':');
    const [lo, hi] = key === 'gap' ? [1, 20] : [1, 15];
    p.s[key] = Math.max(lo, Math.min(hi, p.s[key] + Number(by)));
    p.$(`[data-tune='${key}']`).textContent = key === 'gap' ? some(p.s.gap, 'video') : `${p.s.seconds} sec`;
  },
  report(p, arg) {
    const [key, v] = arg.split(':');
    if (p.s.report[key] === v) return;
    p.s.report[key] = v;
    p.s.report.pick = null;
    if (key === 'span') { p.s.report.page = 0; p.show(); return; }
    p.$$('.seg button').forEach((b) => { const [k2, v2] = b.dataset.arg.split(':'); b.setAttribute('aria-pressed', String(p.s.report[k2] === v2)); });
    p.paintReport();
  },
  turn(p, by) { p.s.report.page += Number(by); p.s.report.pick = null; p.paintReport(); },
  pick(p, i) { const n = Number(i); p.s.report.pick = p.s.report.pick === n ? null : n; p.paintReport(); },
};
