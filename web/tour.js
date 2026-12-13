// A local, keyboard-operable tour composed from the app's actual test fixtures.
const featureList = document.querySelector('#features');
const preview = document.querySelector('#screen');
const dialog = document.querySelector('#tour');
const reduceMotion = matchMedia('(prefers-reduced-motion: reduce)');
const features = [...featureList.querySelectorAll('button')];
const accents = ['#ca7885', '#e8a87c', '#9b8ec4', '#7bc9a6', '#c97b84'];
const scenes = features.map((button, index) => ({
  image: 'assets/screens/' + button.dataset.screen + '.png',
  title: button.querySelector('span').firstChild.textContent,
  text: button.querySelector('small').textContent,
  accent: accents[index],
}));

function enter(element) {
  if (reduceMotion.matches || !element.animate) return;
  element.animate([{ opacity: 0, transform: 'translateY(9px)' }, { opacity: 1, transform: 'translateY(0)' }],
    { duration: 360, easing: 'ease-out' });
}
function select(index) {
  features.forEach((el, i) => el.setAttribute('aria-pressed', i === index));
  const scene = scenes[index];
  preview.src = scene.image;
  preview.alt = scene.title + '. ' + scene.text;
  preview.closest('.stage').style.setProperty('--tone',scene.accent);
  enter(preview);
}
features.forEach((button, i) => {
  button.addEventListener('click', () => select(i));
  button.addEventListener('keydown', e => {
    if (!['ArrowUp', 'ArrowDown'].includes(e.key)) return;
    e.preventDefault();
    const index = (i + (e.key === 'ArrowDown' ? 1 : -1) + features.length) % features.length;
    features[index].focus();
    select(index);
  });
});

const film = [
  { image: 'assets/screens/welcome.png', title: 'Your cycle, understood.', text: 'Track, explore or support someone.' },
  ...scenes,
  { image: 'assets/screens/calendar.png', title: 'Calendar', text: 'Tap a date to revisit a check-in.' },
];
const pause = dialog.querySelector('[data-pause]');
const bar = dialog.querySelector('.track div');
const duration = 5200;
let current = 0;
let elapsed = 0;
let lastTick = 0;
let frame = 0;
let playing = false;

function showScene(index) {
  current = (index + film.length) % film.length;
  elapsed = 0;
  lastTick = performance.now();
  const scene = film[current];
  dialog.querySelector('#counter').textContent = 'Sample data  /  ' + (current + 1) + ' of ' + film.length;
  dialog.querySelector('#scene-title').textContent = scene.title;
  dialog.querySelector('#scene-text').textContent = scene.text;
  dialog.querySelector('#tour-image').src = scene.image;
  enter(dialog.querySelector('.tour-copy'));
  enter(dialog.querySelector('.device'));
  bar.style.transform = 'scaleX(' + (current + 1) / film.length + ')';
}
function setPlaying(on) {
  cancelAnimationFrame(frame);
  playing = on;
  pause.textContent = on ? 'Pause' : elapsed >= duration ? 'Replay' : 'Play';
  lastTick = performance.now();
  if (on) frame = requestAnimationFrame(tick);
}
function tick(now) {
  if (!playing || !dialog.open) return;
  elapsed += Math.max(0, now - lastTick);
  lastTick = now;
  if (elapsed >= duration) {
    if (current === film.length - 1) return setPlaying(false);
    showScene(current + 1);
  }
  bar.style.transform = 'scaleX(' + (current + elapsed / duration) / film.length + ')';
  frame = requestAnimationFrame(tick);
}
function jump(by) {
  showScene(current + by);
  setPlaying(false);
}
document.querySelector('[data-play]').addEventListener('click', () => {
  dialog.showModal();
  showScene(0);
  setPlaying(!reduceMotion.matches);
});
pause.addEventListener('click', () => {
  if (elapsed >= duration) showScene(0);
  setPlaying(!playing);
});
dialog.querySelector('[data-prev]').addEventListener('click', () => jump(-1));
dialog.querySelector('[data-next]').addEventListener('click', () => jump(1));
dialog.querySelector('[data-close]').addEventListener('click', () => dialog.close());
dialog.addEventListener('close', () => setPlaying(false));
dialog.addEventListener('keydown', e => {
  if (e.key === 'ArrowLeft') jump(-1);
  if (e.key === 'ArrowRight') jump(1);
});
document.addEventListener('visibilitychange', () => {
  if (document.hidden && dialog.open) setPlaying(false);
});

// A direct link to privacy also reveals the answer, including on reload.
function revealPrivacy() {
  if (location.hash === '#privacy') document.querySelector('#privacy').open = true;
}
window.addEventListener('hashchange', revealPrivacy);
document.querySelector('.nav-list a[href="#privacy"]').addEventListener('click', () => {
  document.querySelector('#privacy').open = true;
});
revealPrivacy();
