(() => {
  'use strict';
  const body = document.body;
  const preference = window.matchMedia('(prefers-reduced-motion: reduce)');
  let reduced = preference.matches;
  let explicit = false;
  const trailer = document.querySelector('.trailer-video');
  let trailerResume = !reduced;
  const toggle = document.querySelector('.motion-toggle');
  const hero = document.querySelector('.hero');
  const story = document.querySelector('.record-story');
  const stage = document.querySelector('.record-stage');
  const beats = [...document.querySelectorAll('.record-beat')];
  const progress = [...document.querySelectorAll('.record-progress span')];
  const clamp = (v, a, b) => Math.min(b, Math.max(a, v));
  let queued = false;
  let active = -1;
  function paint() {
    queued = false;
    if (reduced) return;
    const h = hero.getBoundingClientRect();
    if (h.bottom > 0) {
      const p = clamp(-h.top / h.height, 0, 1);
      hero.style.setProperty('--hero-scale', (1 + p * .09).toFixed(4));
      hero.style.setProperty('--hero-y', `${-p * 42}px`);
      hero.style.setProperty('--hero-opacity', (1 - p * .6).toFixed(3));
    }
    const bounds = story.getBoundingClientRect();
    const header = document.querySelector('.site-header').offsetHeight;
    const p = clamp((header - bounds.top) / Math.max(1, bounds.height - stage.offsetHeight), 0, 1);
    const index = Math.min(2, Math.floor(p * 3));
    stage.style.setProperty('--record-turn', `${(p * 250 - 18).toFixed(2)}deg`);
    stage.style.setProperty('--record-scale', (1 + Math.sin(p * Math.PI) * .055).toFixed(4));
    if (index !== active) {
      beats.forEach((beat, i) => { beat.classList.toggle('active', i === index); beat.setAttribute('aria-hidden', String(i !== index)); });
      progress.forEach((item, i) => item.classList.toggle('current', i === index));
      active = index;
    }
  }
  function schedule() { if (!queued && !reduced) { queued = true; requestAnimationFrame(paint); } }
  function motion(value) {
    reduced = value;
    body.classList.toggle('reduced-motion', reduced);
    toggle.setAttribute('aria-pressed', String(reduced));
    toggle.textContent = reduced ? '恢复动态' : '减少动态';
    if (trailer) {
      if (reduced) {
        trailerResume = !trailer.paused || trailer.autoplay;
        trailer.autoplay = false;
        trailer.pause();
      } else if (trailerResume) {
        trailer.autoplay = true;
        trailer.play().catch(() => {});
      }
    }
    if (reduced) beats.forEach(beat => beat.removeAttribute('aria-hidden'));
    else { active = -1; paint(); }
  }
  toggle.addEventListener('click', () => { explicit = true; motion(!reduced); });
  preference.addEventListener('change', e => { if (!explicit) motion(e.matches); });
  if ('IntersectionObserver' in window) {
    const observer = new IntersectionObserver(entries => entries.forEach(entry => {
      if (entry.isIntersecting) { entry.target.classList.add('visible'); observer.unobserve(entry.target); }
    }), {threshold: .08});
    document.querySelectorAll('.reveal').forEach(el => observer.observe(el));
    body.classList.add('js');
  }
  const gallery = document.querySelector('.gallery');
  const prev = document.querySelector('.gallery-prev');
  const next = document.querySelector('.gallery-next');
  function galleryState() { prev.disabled = gallery.scrollLeft < 8; next.disabled = gallery.scrollLeft + gallery.clientWidth >= gallery.scrollWidth - 8; }
  function step(direction) { gallery.scrollBy({left: direction * (gallery.querySelector('figure').getBoundingClientRect().width + parseFloat(getComputedStyle(gallery).gap)), behavior: reduced ? 'instant' : 'smooth'}); }
  prev.addEventListener('click', () => step(-1));
  next.addEventListener('click', () => step(1));
  gallery.addEventListener('keydown', e => { if (e.key === 'ArrowLeft' || e.key === 'ArrowRight') { e.preventDefault(); step(e.key === 'ArrowLeft' ? -1 : 1); } });
  gallery.addEventListener('scroll', galleryState, {passive:true});
  window.addEventListener('scroll', schedule, {passive:true});
  window.addEventListener('resize', () => { schedule(); galleryState(); });
  motion(reduced);
  galleryState();
})();
