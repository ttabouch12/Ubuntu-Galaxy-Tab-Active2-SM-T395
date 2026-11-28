/* gta2 router cards (add-on). Fetches /api router block, renders 4 cards in the Internet section.
   Uses page helper card(k,v,s,pct,col) or st2(k,v,sub,col,frac) when global, else own markup. */
(function () {
  var ID = 'gta2-router-cards';
  var hist = [];
  function api() {
    var h = location.port === '8088' ? '' : 'http://' + location.hostname + ':8088';
    return fetch(h + '/api', { cache: 'no-store' }).then(function (r) { return r.json(); });
  }
  function dur(s) {
    if (s == null) return '–';
    var d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
    return d ? d + 'd ' + h + 'h' : h ? h + 'h ' + m + 'm' : m + 'm';
  }
  function f(x) { return x == null ? '–' : (x >= 100 ? x.toFixed(0) : x.toFixed(1)); }
  function spark(col) {
    if (hist.length < 2) return '';
    var max = Math.max.apply(null, hist.concat([1])), w = 120, h = 24;
    var pts = hist.map(function (v, i) { return (i * w / (hist.length - 1)).toFixed(1) + ',' + (h - v / max * h).toFixed(1); }).join(' ');
    return '<svg width="' + w + '" height="' + h + '" style="display:block;margin-top:4px"><polyline fill="none" stroke="' + col + '" stroke-width="1.5" points="' + pts + '"/></svg>';
  }
  function own(k, v, s, col, frac) {
    return '<div style="background:rgba(255,255,255,.04);border:1px solid rgba(255,255,255,.08);border-radius:12px;padding:10px 12px;min-width:150px;flex:1">' +
      '<div style="font-size:12px;opacity:.7">' + k + '</div>' +
      '<div style="font-size:20px;font-weight:600;color:' + col + '">' + v + '</div>' +
      '<div style="font-size:11px;opacity:.6">' + (s || '') + '</div>' +
      (frac != null ? '<div style="height:3px;background:rgba(255,255,255,.08);border-radius:2px;margin-top:6px"><div style="height:3px;width:' + Math.min(100, frac * 100) + '%;background:' + col + ';border-radius:2px"></div></div>' : '') +
      '</div>';
  }
  function mk(k, v, s, col, frac) {
    try {
      if (typeof card === 'function') return card(k, v, s, frac == null ? null : frac * 100, col);
      if (typeof st2 === 'function') return st2(k, v, s, col, frac);
    } catch (e) {}
    return own(k, v, s, col, frac);
  }
  function anchor() {
    var els = document.querySelectorAll('h1,h2,h3,h4,.sec,.section-title,.title,summary,div,span');
    for (var i = 0; i < els.length; i++) {
      var e = els[i];
      if (e.children.length === 0 && /^\s*internet\s*$/i.test(e.textContent)) return e;
    }
    return null;
  }
  function place() {
    var box = document.getElementById(ID);
    if (box && document.body.contains(box)) return box;
    box = document.createElement('div');
    box.id = ID;
    box.style.cssText = 'display:flex;flex-wrap:wrap;gap:8px;margin:8px 0';
    var a = anchor();
    if (a) {
      var sib = a.nextElementSibling;
      (sib && sib.parentNode ? sib.parentNode.insertBefore(box, sib.nextSibling) : a.parentNode.insertBefore(box, a.nextSibling));
    } else document.body.appendChild(box);
    return box;
  }
  function render(r) {
    var box = place();
    if (!r) { box.innerHTML = mk('Router', 'no data', 'gta2-router not running', '#8e9aaf'); return; }
    if (!r.ok) { box.innerHTML = mk('Router', 'error', r.error || '', '#f87171'); return; }
    var stale = Date.now() / 1000 - (r.t || 0) > 90 ? ' (stale)' : '';
    if (r.rx_mbit != null) { hist.push(r.rx_mbit); if (hist.length > 60) hist.shift(); }
    var ld = r.line_down, lu = r.line_up;
    box.innerHTML =
      mk('Home traffic (router)', '↓ ' + f(r.rx_mbit) + ' / ↑ ' + f(r.tx_mbit), 'Mbit/s' + stale + spark('#22d3ee'), '#22d3ee', ld ? (r.rx_mbit || 0) / ld : null) +
      mk('Devices online', r.clients == null ? '–' : String(r.clients), r.wan_up === false ? 'WAN DOWN' : 'WAN up', '#a78bfa', null) +
      mk('Router uptime', dur(r.uptime), r.fw || '', '#8e9aaf', null) +
      mk('Line rate', ld ? ld + ' / ' + lu : '–', 'Mbit/s down / up', '#34d399', null);
  }
  function tick() { api().then(function (j) { render(j.router); }).catch(function () {}); }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', tick); else setTimeout(tick, 500);
  setInterval(tick, 5000);
})();
