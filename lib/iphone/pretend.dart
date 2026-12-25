/// A page that works like the Reels on Instagram's website, for tests: Instagram shows its own only after a login.
/// One full screen for each video, and the address follows the swipes. "A real Reel" is one from NASA. Instagram shows
/// it to everybody, but without a next one.
const pretendAddress = 'https://www.instagram.com/reels/';

const pretendReels = '''
<!doctype html>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>
  body { margin: 0; background: #000; color: #fff; font: 600 28px system-ui; }
  main { height: 100vh; overflow-y: scroll; scroll-snap-type: y mandatory; }
  section { height: 100vh; position: relative; scroll-snap-align: start; scroll-snap-stop: always; }
  video { width: 100%; height: 100%; display: block; background: hsl(calc(var(--n) * 67) 35% 32%); }
  p, a { position: absolute; left: 24px; margin: 0; color: #fff; }
  p { bottom: 140px; }
  a { bottom: 64px; padding: 12px 0; font-size: 17px; }
  a + a { left: 200px; }
  a + a + a { left: 24px; top: 16px; bottom: auto; }
</style>
<main></main>
<script>
  const main = document.querySelector('main');
  for (let n = 1; n <= 40; n++) {
    main.insertAdjacentHTML('beforeend', `<section style="--n: \${n}"><video playsinline muted loop></video>
      <p>Pretend Reel \${n}</p><a href="instagram://reels">Open the app</a>
      <a href="https://m.youtube.com/">Another site</a>
      <a href="https://www.instagram.com/reel/DNETgEtKHdk/?l=1">A real Reel</a></section>`);
  }
  const follow = () => {
    const path = '/reels/Pretend' + (Math.round(main.scrollTop / innerHeight) + 1) + '/';
    if (location.pathname !== path) history.replaceState(null, '', path);
  };
  main.addEventListener('scroll', follow);
  follow();
</script>
''';
