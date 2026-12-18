// Compact readability-style extractor: score block elements by text density
// minus link density, return the best container's HTML as JSON.
(function () {
  var best = null;
  var bestScore = 0;
  var blocks = document.querySelectorAll(
    'article, main, [role="main"], div, section'
  );
  for (var i = 0; i < blocks.length; i++) {
    var el = blocks[i];
    var text = (el.innerText || '').trim();
    if (text.length < 300) continue;
    var linkLen = 0;
    var links = el.querySelectorAll('a');
    for (var j = 0; j < links.length; j++) {
      linkLen += (links[j].innerText || '').length;
    }
    var score = text.length * (1 - Math.min(linkLen / text.length, 0.9));
    // Prefer article/main semantic containers.
    if (el.tagName === 'ARTICLE' || el.tagName === 'MAIN') score *= 1.25;
    if (score > bestScore) {
      bestScore = score;
      best = el;
    }
  }
  if (!best) return null;
  var clone = best.cloneNode(true);
  var junk = clone.querySelectorAll(
    'script, style, iframe, form, button, nav, aside, .ad, [class*="advert"]'
  );
  for (var k = junk.length - 1; k >= 0; k--) junk[k].remove();
  var imgs = clone.querySelectorAll('img');
  for (var m = 0; m < imgs.length; m++) {
    imgs[m].style.maxWidth = '100%';
    imgs[m].style.height = 'auto';
    // Lazy-loading attributes often hide the real src.
    var ds = imgs[m].getAttribute('data-src') || imgs[m].getAttribute('data-lazy-src');
    if (ds && !imgs[m].src) imgs[m].src = ds;
  }
  return JSON.stringify({ title: document.title || '', html: clone.innerHTML });
})();
