// Shared 1920x1080 Carein Tutorial Walkthrough Kit (faithful to Flutter Aurora Glassmorphism UI)
export const W = 1920;
export const H = 1080;

export const CAREIN = {
  navy: '#111318',
  darkSlate: '#262932',
  grey: '#4E5563',
  lightGrey: '#6E7482',
  primary: '#6F8BF7',
  primaryLight: '#AACAFD',
  softPrimary: '#EEF3FF',
  secondary: '#8F80DD',
  secondaryLight: '#B388FF',
  laserCore: '#7486EC',
  bg: '#F8F9FC',
  acne: '#EE9CA2',
  oiliness: '#F2B477',
  dullness: '#84A1FF',
  darkSpots: '#B388FF',
  redness: '#8ED4CA',
  texture: '#E87DF5',
  success: '#2E8E7E',
  rose: '#EE5D6C',
  border: '#EAECEF',
};

export async function loadCareinFonts() {
  const weights = [
    ['500', '../assets/fonts/PlusJakartaSans-Medium.ttf'],
    ['600', '../assets/fonts/PlusJakartaSans-SemiBold.ttf'],
    ['700', '../assets/fonts/PlusJakartaSans-Bold.ttf'],
    ['800', '../assets/fonts/PlusJakartaSans-ExtraBold.ttf'],
  ];
  await Promise.all(
    weights.map(async ([w, url]) => {
      try {
        const f = new FontFace('PlusJakarta', `url(${url})`, { weight: w });
        await f.load();
        document.fonts.add(f);
      } catch (_) {}
    })
  );
}

export function loadImage(src) {
  return new Promise((resolve, reject) => {
    const img = new Image();
    img.onload = () => resolve(img);
    img.onerror = () => reject(new Error('Failed: ' + src));
    img.src = src;
  });
}

export function font(weight, size) {
  return `${weight} ${size}px PlusJakarta, system-ui, sans-serif`;
}

export function roundRectPath(ctx, x, y, w, h, r) {
  const rr = Math.min(r, w / 2, h / 2);
  ctx.beginPath();
  ctx.moveTo(x + rr, y);
  ctx.arcTo(x + w, y, x + w, y + h, rr);
  ctx.arcTo(x + w, y + h, x, y + h, rr);
  ctx.arcTo(x, y + h, x, y, rr);
  ctx.arcTo(x, y, x + w, y, rr);
  ctx.closePath();
}

let _grain = null;
function getGrain() {
  if (_grain) return _grain;
  const c = document.createElement('canvas');
  c.width = 128; c.height = 128;
  const g = c.getContext('2d');
  const img = g.createImageData(128, 128);
  let seed = 2026;
  for (let i = 0; i < img.data.length; i += 4) {
    seed = (seed * 16807) % 2147483647;
    const v = seed & 255;
    img.data[i] = v; img.data[i + 1] = v; img.data[i + 2] = v; img.data[i + 3] = 8;
  }
  g.putImageData(img, 0, 0);
  _grain = c;
  return c;
}

export function drawAuroraBg(ctx, t, { shift = 0 } = {}) {
  ctx.fillStyle = CAREIN.bg;
  ctx.fillRect(0, 0, W, H);
  const blobs = [
    { x: 240 + Math.sin(t * 0.25 + shift) * 60, y: 200 + Math.cos(t * 0.2) * 40, r: 580, c: 'rgba(161,197,255,0.52)' },
    { x: 1680 + Math.cos(t * 0.22 + shift) * 60, y: 240 + Math.sin(t * 0.24) * 50, r: 560, c: 'rgba(245,227,217,0.72)' },
    { x: 1580 + Math.sin(t * 0.18) * 50, y: 900 + Math.cos(t * 0.2) * 45, r: 540, c: 'rgba(143,128,221,0.28)' },
    { x: 320 + Math.cos(t * 0.22) * 45, y: 960 + Math.sin(t * 0.18) * 40, r: 480, c: 'rgba(227,201,248,0.44)' },
  ];
  for (const b of blobs) {
    const g = ctx.createRadialGradient(b.x, b.y, 0, b.x, b.y, b.r);
    g.addColorStop(0, b.c);
    g.addColorStop(0.65, b.c.replace(/[\d.]+\)$/, '0.10)'));
    g.addColorStop(1, 'rgba(255,255,255,0)');
    ctx.fillStyle = g;
    ctx.beginPath(); ctx.arc(b.x, b.y, b.r, 0, Math.PI * 2); ctx.fill();
  }
  const pat = ctx.createPattern(getGrain(), 'repeat');
  if (pat) { ctx.fillStyle = pat; ctx.fillRect(0, 0, W, H); }
}

export function drawGlassCard(ctx, x, y, w, h, r = 26, {
  fill = 'rgba(255,255,255,0.86)',
  border = 'rgba(255,255,255,0.94)',
  shadowColor = 'rgba(26,35,50,0.08)',
  shadowBlur = 24,
  shadowY = 10,
} = {}) {
  ctx.save();
  ctx.shadowColor = shadowColor;
  ctx.shadowBlur = shadowBlur;
  ctx.shadowOffsetY = shadowY;
  roundRectPath(ctx, x, y, w, h, r);
  ctx.fillStyle = fill;
  ctx.fill();
  ctx.restore();

  ctx.save();
  roundRectPath(ctx, x, y, w, h, r);
  ctx.lineWidth = 1.6;
  ctx.strokeStyle = border;
  ctx.stroke();
  ctx.restore();
}

export function drawPhoneFrame(ctx, x = 180, y = 65, w = 510, h = 950, { radius = 48, bg = '#F8F9FC', dark = false } = {}) {
  ctx.save();
  ctx.shadowColor = 'rgba(22, 30, 54, 0.18)';
  ctx.shadowBlur = 46;
  ctx.shadowOffsetY = 20;
  roundRectPath(ctx, x, y, w, h, radius);
  ctx.fillStyle = '#FFFFFF';
  ctx.fill();
  ctx.restore();

  ctx.save();
  roundRectPath(ctx, x + 10, y + 10, w - 20, h - 20, radius - 8);
  ctx.fillStyle = dark ? '#0B1120' : bg;
  ctx.fill();
  ctx.clip();

  // Inner subtle Aurora mesh inside phone screen (matches AuroraBackground)
  if (bg === '#F8F9FC' || dark) {
    const sx = x + 10, sy = y + 10, sw = w - 20, sh = h - 20;
    const c1 = dark ? 'rgba(111,139,247,0.18)' : 'rgba(161,197,255,0.42)';
    const c2 = dark ? 'rgba(143,128,221,0.15)' : 'rgba(245,227,217,0.55)';
    const c3 = dark ? 'rgba(156,124,242,0.12)' : 'rgba(227,201,248,0.34)';
    for (const [bx, by, br, bc] of [[sx + 40, sy + 60, 260, c1], [sx + sw - 30, sy + 180, 240, c2], [sx + 80, sy + sh - 120, 220, c3]]) {
      const gg = ctx.createRadialGradient(bx, by, 0, bx, by, br);
      gg.addColorStop(0, bc); gg.addColorStop(1, 'rgba(255,255,255,0)');
      ctx.fillStyle = gg; ctx.beginPath(); ctx.arc(bx, by, br, 0, Math.PI * 2); ctx.fill();
    }
  }

  return {
    sx: x + 10, sy: y + 10, sw: w - 20, sh: h - 20,
    close: () => {
      ctx.restore();
      ctx.save();
      roundRectPath(ctx, x + w / 2 - 54, y + 18, 108, 20, 10);
      ctx.fillStyle = 'rgba(17,19,24,0.88)';
      ctx.fill();
      roundRectPath(ctx, x, y, w, h, radius);
      ctx.lineWidth = 2.5;
      ctx.strokeStyle = 'rgba(255,255,255,0.95)';
      ctx.stroke();
      ctx.restore();
    },
  };
}

// Signature 48-Tick Segmented Progress Meter (from aurora_widgets.dart)
export function drawTickProgressMeter(ctx, x, y, w, percent) {
  const ticks = 48;
  const filled = Math.round((percent / 100) * ticks);
  const gap = w / ticks;
  for (let i = 0; i < ticks; i++) {
    const tx = x + i * gap;
    const isFilled = i < filled;
    ctx.fillStyle = isFilled ? (i > filled - 5 ? '#7C9BF0' : '#7899C6') : '#E5D5EF';
    roundRectPath(ctx, tx, y, Math.max(3, gap * 0.52), 18, 2);
    ctx.fill();
  }
}

// Signature C-Ring Gauge inside 2x2 HomeScreen Sub-Metric Tiles
export function drawCRingGauge(ctx, cx, cy, r, percent, color) {
  const start = Math.PI * 0.75;
  const span = Math.PI * 1.5;
  ctx.save();
  ctx.lineCap = 'round';
  ctx.lineWidth = 5;
  ctx.beginPath();
  ctx.arc(cx, cy, r, start, start + span);
  ctx.strokeStyle = '#EAECEF';
  ctx.stroke();

  ctx.beginPath();
  ctx.arc(cx, cy, r, start, start + span * (percent / 100));
  ctx.strokeStyle = color;
  ctx.stroke();
  ctx.restore();
}

// Exact MainShell Frosted Glass Bottom Bar + Radial Gradient SCAN Orb
export function drawCareinBottomNav(ctx, sx, sy, sw, sh, activeIdx = 0, { dark = false, initial = 'A' } = {}) {
  const ny = sy + sh - 92;
  drawGlassCard(ctx, sx + 14, ny, sw - 28, 72, 36, {
    fill: dark ? 'rgba(21,30,50,0.92)' : 'rgba(255,255,255,0.90)',
    border: dark ? '#26334D' : 'rgba(255,255,255,0.95)',
    shadowBlur: 18,
  });

  const labels = ['Beranda', 'Produk', '', 'Riwayat', 'Profil'];
  const activeCol = dark ? '#F8FAFC' : CAREIN.navy;
  const inactCol = dark ? '#94A3B8' : CAREIN.lightGrey;

  labels.forEach((lb, idx) => {
    if (!lb) return;
    const ix = sx + 14 + ((sw - 28) / 5) * (idx + 0.5);
    if (idx === 4) {
      // Profile initial avatar circle
      const ag = ctx.createLinearGradient(ix - 12, ny + 14, ix + 12, ny + 38);
      ag.addColorStop(0, '#A1C5FF'); ag.addColorStop(1, '#E3C9F8');
      ctx.beginPath(); ctx.arc(ix, ny + 26, 12, 0, Math.PI * 2);
      ctx.fillStyle = ag; ctx.fill();
      ctx.lineWidth = activeIdx === 4 ? 2 : 1; ctx.strokeStyle = activeIdx === 4 ? activeCol : 'rgba(17,19,24,0.2)'; ctx.stroke();
      ctx.fillStyle = CAREIN.navy; ctx.font = font(700, 11); ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
      ctx.fillText(initial, ix, ny + 27);
    } else {
      ctx.fillStyle = idx === activeIdx ? activeCol : inactCol;
      ctx.font = font(700, 15); ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
      const iconSym = idx === 0 ? '⌂' : (idx === 1 ? '✦' : '◔');
      ctx.fillText(iconSym, ix, ny + 24);
    }
    ctx.fillStyle = idx === activeIdx ? activeCol : inactCol;
    ctx.font = font(idx === activeIdx ? 700 : 500, 12);
    ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
    ctx.fillText(lb, ix, ny + 50);
  });

  // Center Floating Glowing AI Scan Orb (radial gradient #E6ADFF -> #A879D9 -> #6F8BF7 + 4.5px white border)
  const ox = sx + sw / 2, oy = ny + 16;
  ctx.save();
  ctx.shadowColor = 'rgba(111,139,247,0.44)';
  ctx.shadowBlur = 22;
  ctx.shadowOffsetY = 6;
  const rg = ctx.createRadialGradient(ox - 12, oy - 12, 4, ox, oy, 38);
  rg.addColorStop(0, '#E6ADFF');
  rg.addColorStop(0.52, '#A879D9');
  rg.addColorStop(1, '#6F8BF7');
  ctx.beginPath(); ctx.arc(ox, oy, 34, 0, Math.PI * 2);
  ctx.fillStyle = rg; ctx.fill();
  ctx.restore();

  ctx.beginPath(); ctx.arc(ox, oy, 34, 0, Math.PI * 2);
  ctx.lineWidth = 4.5; ctx.strokeStyle = dark ? '#151E32' : '#FFFFFF'; ctx.stroke();

  // Crisp FaceScanIcon corners inside orb
  ctx.save();
  ctx.strokeStyle = '#FFFFFF'; ctx.lineWidth = 2.4; ctx.lineCap = 'round';
  for (const [dx, dy] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) {
    ctx.beginPath();
    ctx.moveTo(ox + dx * 5, oy + dy * 11);
    ctx.lineTo(ox + dx * 11, oy + dy * 11);
    ctx.lineTo(ox + dx * 11, oy + dy * 5);
    ctx.stroke();
  }
  ctx.beginPath(); ctx.arc(ox, oy, 3, 0, Math.PI * 2); ctx.fillStyle = '#FFF'; ctx.fill();
  ctx.restore();
}

export function drawTutorialSidebar(ctx, t, { stepLabel, title1, title2, bullets, activeIdx, logoImg }) {
  const rx = 810, rw = 950;
  if (logoImg) ctx.drawImage(logoImg, rx, 95, 42, 42);
  ctx.textAlign = 'left'; ctx.textBaseline = 'middle';
  ctx.fillStyle = CAREIN.navy; ctx.font = font(800, 28);
  ctx.fillText('Carein · Panduan Lengkap', rx + 56, 116);

  ctx.font = font(700, 22);
  const bw = ctx.measureText(stepLabel).width + 48;
  roundRectPath(ctx, rx, 175, bw, 46, 23);
  ctx.fillStyle = 'rgba(255,255,255,0.9)'; ctx.fill();
  ctx.lineWidth = 1.5; ctx.strokeStyle = 'rgba(111,139,247,0.35)'; ctx.stroke();
  ctx.fillStyle = CAREIN.primary; ctx.textAlign = 'center';
  ctx.fillText(stepLabel, rx + bw / 2, 198);

  ctx.textAlign = 'left'; ctx.textBaseline = 'top';
  ctx.fillStyle = CAREIN.navy; ctx.font = font(800, 62);
  ctx.fillText(title1, rx, 248);
  if (title2) {
    ctx.fillStyle = CAREIN.primary;
    ctx.fillText(title2, rx, 322);
  }

  const startY = title2 ? 430 : 365;
  bullets.forEach((b, i) => {
    const by = startY + i * 136;
    const active = i === activeIdx;
    const done = i < activeIdx;
    drawGlassCard(ctx, rx, by, rw, 114, 26, {
      fill: active ? 'rgba(255,255,255,0.96)' : 'rgba(255,255,255,0.62)',
      border: active ? 'rgba(111,139,247,0.65)' : 'rgba(255,255,255,0.85)',
      shadowBlur: active ? 26 : 12,
      shadowY: active ? 10 : 4,
    });
    const cx = rx + 52, cy = by + 57;
    ctx.beginPath(); ctx.arc(cx, cy, 24, 0, Math.PI * 2);
    ctx.fillStyle = active ? CAREIN.primary : (done ? CAREIN.success : '#E6EAF4'); ctx.fill();
    ctx.fillStyle = (active || done) ? '#FFFFFF' : CAREIN.grey;
    ctx.font = font(800, 22); ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
    ctx.fillText(done ? '✓' : String(i + 1), cx, cy + 1);

    ctx.textAlign = 'left';
    ctx.fillStyle = active ? CAREIN.navy : CAREIN.darkSlate;
    ctx.font = font(700, 28); ctx.fillText(b.title, rx + 98, by + 40);
    ctx.fillStyle = CAREIN.grey; ctx.font = font(500, 22);
    ctx.fillText(b.desc, rx + 98, by + 76);
  });
}

export function drawTouchCursor(ctx, t, waypoints, taps, { prog, ease, lerp, clamp }) {
  if (!waypoints.length) return;
  let x = waypoints[0].x, y = waypoints[0].y;
  for (let i = 0; i < waypoints.length - 1; i++) {
    const a = waypoints[i], b = waypoints[i + 1];
    if (t >= a.t && t <= b.t) {
      const k = ease.inOutCubic(prog(t, a.t, b.t));
      const arc = Math.sin(k * Math.PI) * -22;
      x = lerp(a.x, b.x, k); y = lerp(a.y, b.y, k) + arc;
      break;
    } else if (t > b.t) { x = b.x; y = b.y; }
  }

  let pressScale = 1;
  for (const tapT of taps) {
    const dt = t - tapT;
    if (dt >= -0.05 && dt <= 0.65) {
      if (dt >= 0 && dt <= 0.25) pressScale = 1 - 0.28 * Math.sin((dt / 0.25) * Math.PI);
      if (dt >= 0) {
        const rk = clamp(dt / 0.65);
        ctx.save(); ctx.beginPath(); ctx.arc(x, y, 24 + rk * 52, 0, Math.PI * 2);
        ctx.strokeStyle = `rgba(111,139,247,${(1 - rk) * 0.75})`; ctx.lineWidth = 4; ctx.stroke(); ctx.restore();
      }
    }
  }

  ctx.save(); ctx.translate(x, y); ctx.scale(pressScale, pressScale);
  ctx.shadowColor = 'rgba(111,139,247,0.45)'; ctx.shadowBlur = 18;
  ctx.beginPath(); ctx.arc(0, 0, 22, 0, Math.PI * 2);
  ctx.fillStyle = 'rgba(111,139,247,0.30)'; ctx.fill();
  ctx.lineWidth = 3; ctx.strokeStyle = '#FFFFFF'; ctx.stroke();
  ctx.beginPath(); ctx.arc(0, 0, 9, 0, Math.PI * 2); ctx.fillStyle = CAREIN.primary; ctx.fill();
  ctx.restore();
}
