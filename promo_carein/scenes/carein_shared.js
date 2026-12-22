// Shared Carein Aurora Glassmorphism design tokens, font loader, and drawing primitives
// All scenes import this so colors, glass surfaces, shadows, and typography stay 100% cohesive.

export const W = 1080;
export const H = 1920;

export const CAREIN = {
  // Inks
  navy: '#111318',
  darkSlate: '#262932',
  grey: '#4E5563',
  lightGrey: '#6E7482',
  // Brand
  primary: '#6F8BF7',
  primaryLight: '#AACAFD',
  softPrimary: '#EEF3FF',
  secondary: '#8F80DD',
  secondaryLight: '#B388FF',
  laserCore: '#7486EC',
  // Aurora mesh pastels
  bg: '#F8F9FC',
  auroraSky: '#A1C5FF',
  auroraPeach: '#F5E3D9',
  auroraViolet: '#8F80DD',
  auroraOrchid: '#E3C9F8',
  // 6 Metric Pastels
  acne: '#EE9CA2',
  oiliness: '#F2B477',
  dullness: '#84A1FF',
  darkSpots: '#B388FF',
  redness: '#8ED4CA',
  texture: '#E87DF5',
  // Status
  success: '#2E8E7E',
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
    img.onerror = () => reject(new Error('Failed to load ' + src));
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

// Deterministic subtle grain pattern to eliminate gradient banding
let _grainPattern = null;
function getGrainCanvas() {
  if (_grainPattern) return _grainPattern;
  const c = document.createElement('canvas');
  c.width = 128;
  c.height = 128;
  const g = c.getContext('2d');
  const img = g.createImageData(128, 128);
  let seed = 1337;
  for (let i = 0; i < img.data.length; i += 4) {
    seed = (seed * 16807) % 2147483647;
    const v = (seed & 255);
    img.data[i] = v;
    img.data[i + 1] = v;
    img.data[i + 2] = v;
    img.data[i + 3] = 9; // very subtle 3.5% opacity grain
  }
  g.putImageData(img, 0, 0);
  _grainPattern = c;
  return c;
}

export function drawAuroraBg(ctx, t, { dark = false, shift = 0 } = {}) {
  ctx.fillStyle = dark ? '#0B1120' : CAREIN.bg;
  ctx.fillRect(0, 0, W, H);

  const blobs = dark
    ? [
        { x: 160 + Math.sin(t * 0.4 + shift) * 55, y: 240 + Math.cos(t * 0.3) * 40, r: 520, c: 'rgba(111,139,247,0.24)' },
        { x: 920 + Math.cos(t * 0.35 + shift) * 50, y: 540 + Math.sin(t * 0.4) * 50, r: 480, c: 'rgba(143,128,221,0.20)' },
        { x: 860 + Math.sin(t * 0.25) * 45, y: 1220 + Math.cos(t * 0.35) * 45, r: 540, c: 'rgba(156,124,242,0.16)' },
        { x: 200 + Math.cos(t * 0.3) * 40, y: 1580 + Math.sin(t * 0.28) * 40, r: 460, c: 'rgba(111,139,247,0.16)' },
      ]
    : [
        { x: 140 + Math.sin(t * 0.4 + shift) * 60, y: 220 + Math.cos(t * 0.3) * 45, r: 580, c: 'rgba(161,197,255,0.58)' },
        { x: 940 + Math.cos(t * 0.35 + shift) * 55, y: 480 + Math.sin(t * 0.4) * 50, r: 520, c: 'rgba(245,227,217,0.75)' },
        { x: 880 + Math.sin(t * 0.25) * 50, y: 1180 + Math.cos(t * 0.35) * 50, r: 560, c: 'rgba(143,128,221,0.34)' },
        { x: 180 + Math.cos(t * 0.3) * 45, y: 1560 + Math.sin(t * 0.28) * 45, r: 500, c: 'rgba(227,201,248,0.48)' },
      ];

  for (const b of blobs) {
    const grad = ctx.createRadialGradient(b.x, b.y, 0, b.x, b.y, b.r);
    grad.addColorStop(0, b.c);
    grad.addColorStop(0.65, b.c.replace(/[\d.]+\)$/, '0.12)'));
    grad.addColorStop(1, 'rgba(255,255,255,0)');
    ctx.fillStyle = grad;
    ctx.beginPath();
    ctx.arc(b.x, b.y, b.r, 0, Math.PI * 2);
    ctx.fill();
  }

  // Subtle deterministic grain to prevent gradient banding
  const pat = ctx.createPattern(getGrainCanvas(), 'repeat');
  if (pat) {
    ctx.save();
    ctx.fillStyle = pat;
    ctx.fillRect(0, 0, W, H);
    ctx.restore();
  }
}

export function drawGlassCard(ctx, x, y, w, h, r = 32, {
  fill = 'rgba(255,255,255,0.82)',
  border = 'rgba(255,255,255,0.92)',
  shadowColor = 'rgba(26,35,50,0.08)',
  shadowBlur = 32,
  shadowY = 14,
} = {}) {
  ctx.save();
  ctx.shadowColor = shadowColor;
  ctx.shadowBlur = shadowBlur;
  ctx.shadowOffsetX = 0;
  ctx.shadowOffsetY = shadowY;
  roundRectPath(ctx, x, y, w, h, r);
  ctx.fillStyle = fill;
  ctx.fill();
  ctx.restore();

  // Crisp top-left specular glass border
  ctx.save();
  roundRectPath(ctx, x, y, w, h, r);
  ctx.lineWidth = 2;
  ctx.strokeStyle = border;
  ctx.stroke();
  ctx.restore();
}

export function drawStepBadge(ctx, cx, y, text, alpha = 1) {
  if (alpha <= 0.001) return;
  ctx.save();
  ctx.globalAlpha = alpha;
  ctx.font = font(700, 26);
  const tw = ctx.measureText(text).width;
  const bw = tw + 56;
  const bh = 54;
  const bx = cx - bw / 2;
  const by = y;

  roundRectPath(ctx, bx, by, bw, bh, 27);
  ctx.fillStyle = 'rgba(255,255,255,0.86)';
  ctx.shadowColor = 'rgba(111,139,247,0.16)';
  ctx.shadowBlur = 18;
  ctx.shadowOffsetY = 6;
  ctx.fill();
  ctx.shadowBlur = 0;
  ctx.lineWidth = 1.8;
  ctx.strokeStyle = 'rgba(111,139,247,0.35)';
  ctx.stroke();

  ctx.fillStyle = CAREIN.primary;
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  ctx.fillText(text, cx, by + bh / 2 + 1);
  ctx.restore();
}

export function drawHeadline(ctx, cx, y, line1, line2 = '', alpha = 1, yOffset = 0) {
  if (alpha <= 0.001) return;
  ctx.save();
  ctx.globalAlpha = alpha;
  ctx.textAlign = 'center';
  ctx.textBaseline = 'top';
  ctx.fillStyle = CAREIN.navy;
  ctx.font = font(800, 62);
  ctx.fillText(line1, cx, y + yOffset);
  if (line2) {
    ctx.fillStyle = CAREIN.primary;
    ctx.fillText(line2, cx, y + 76 + yOffset);
  }
  ctx.restore();
}

export function drawPhoneFrame(ctx, x, y, w, h, { radius = 56, bg = '#F8F9FC' } = {}) {
  // Outer soft shadow + pearl titanium bezel
  ctx.save();
  ctx.shadowColor = 'rgba(22, 30, 54, 0.16)';
  ctx.shadowBlur = 54;
  ctx.shadowOffsetY = 24;
  roundRectPath(ctx, x, y, w, h, radius);
  ctx.fillStyle = '#FFFFFF';
  ctx.fill();
  ctx.restore();

  // Inner screen clip
  ctx.save();
  roundRectPath(ctx, x + 12, y + 12, w - 24, h - 24, radius - 10);
  ctx.fillStyle = bg;
  ctx.fill();
  ctx.clip();
  return {
    sx: x + 12,
    sy: y + 12,
    sw: w - 24,
    sh: h - 24,
    close: () => {
      ctx.restore();
      // Top dynamic island pill + glass bezel rim
      ctx.save();
      roundRectPath(ctx, x + w / 2 - 72, y + 26, 144, 28, 14);
      ctx.fillStyle = 'rgba(17,19,24,0.88)';
      ctx.fill();
      roundRectPath(ctx, x, y, w, h, radius);
      ctx.lineWidth = 3;
      ctx.strokeStyle = 'rgba(255,255,255,0.95)';
      ctx.stroke();
      ctx.restore();
    },
  };
}
