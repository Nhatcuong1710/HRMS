const nav = document.querySelector('nav'), menu = document.getElementById('menu');
menu.onclick = () => menu.setAttribute('aria-expanded', nav.classList.toggle('open'));
nav.onclick = e => { if (e.target.tagName === 'A') { nav.classList.remove('open'); menu.setAttribute('aria-expanded', false); } };

const box = document.getElementById('box'), big = document.getElementById('big');
document.querySelectorAll('.zoom').forEach(b => b.onclick = () => {
  const img = b.querySelector('img');
  big.src = img.src; big.alt = img.alt; big.className = '';
  box.showModal();
});
document.getElementById('close').onclick = () => box.close();
document.getElementById('full').onclick = () => big.classList.toggle('full');
box.onclick = e => { if (e.target === box) box.close(); };

const spy = new IntersectionObserver(entries => entries.forEach(e => {
  if (e.isIntersecting) nav.querySelectorAll('a').forEach(a => a.classList.toggle('on', a.hash === '#' + e.target.id));
}), { rootMargin: '-30% 0px -65% 0px' });
document.querySelectorAll('section').forEach(s => spy.observe(s));
