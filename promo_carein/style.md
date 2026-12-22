# Carein — Motion Video Style & Direction (`style.md`)

**Look in one sentence:** A luminous, tactile Aurora Pearl & Frosted Glassmorphism product film where Carein's real app UI floats in soft 2.5D depth, guided by precision violet-blue AI light.

**The star:** The **Aurora Glassmorphism UI & Iridescent AI Scan Light** — soft translucent pearl surfaces (`#FFFFFF` / `#F8F9FC`) illuminated by diffused pastel aurora blobs (`#A1C5FF`, `#F5E3D9`, `#8F80DD`, `#E3C9F8`) and anchored by Carein's Brand Blue-Violet (`#6F8BF7` → `#8F80DD`).

**Above all:** **Clear, trustworthy, and unmistakably Carein.** Every frame must feel like holding a real, crafted skincare companion — never a dark cyberpunk HUD or a generic flat SaaS template.

## What is fixed vs. what is open
- **Fixed by brief & project:**
  - Orientation: **9:16 Portrait** (`1080 × 1920`), **30 fps**, **60.0 s** total duration.
  - Content: **How to use Carein** (Scan → 6-Metric Report → Curated Products & AM/PM Routine) + **Key Benefits** (Progress & Daily Reminders, Offline-Capable Hybrid AI, Privacy).
  - Audio: Background music (`120 BPM`, 2.0 s/bar) + restrained, dry, tactile UI/scan sound effects (`music-led`, no voiceover).
  - Brand assets: `assets/carein_logo.png` (`1024 × 1017`), real product PNGs (`assets/products/`), `Plus Jakarta Sans` (500/600/700/800).
- **Open (our creative direction):**
  - Staging in 2.5D Aurora space with subtle camera push/drift, spring overshoots, staggered metric cards, and clean `gl-transitions` (`crosswarp`, `Directional`, `fade`) aligned to musical bars.

## Palette, Type & Motion
- **Canvas & Surfaces:** Light Aurora Canvas `#F8F9FC`, Frosted Pearl Surface `rgba(255,255,255,0.82)` with `1.5 px` specular top-left rim, Hairline Border `#EAECEF`, Primary Ink `#111318`, Secondary Ink `#4E5563`.
- **Brand & Laser:** Primary `#6F8BF7`, Secondary `#8F80DD`, Light `#AACAFD`, Laser Core `#7486EC`.
- **6 Metric Pastels:** Acne `#EE9CA2`, Oiliness `#F2B477`, Dullness `#84A1FF`, Dark Spots `#B388FF`, Redness `#8ED4CA`, Texture `#E87DF5`.
- **Type:** `Plus Jakarta Sans` (`700/800` for short headlines 54–76 px; `600` for labels >= 28 px so nothing falls below legibility on a phone).
- **Safe Zones (9:16):** Critical headlines, faces, and cards sit inside `y = 220..1620`, `x = 76..1004` (clear of TikTok/Reels/Shorts top & bottom UI).
- **Motion:** Disney principles — anticipation before big moves, `spring({ stiffness: 180, damping: 14 })` for card landings, `stagger` for metric grids, continuous slow camera drift or secondary shimmer so no held frame looks frozen (except the final 1.5 s CTA settle).

## Sound Plan
- **Kind & `mix.py --context`:** `music-led` (120 BPM warm electronic-pop / Rhodes-pad groove, exact 60.0 s, 2.0 s/bar).
- **Prominent SFX (restrained, 0.2–1.0 per 10 s):**
  - Scan laser lock & shutter snap (`scenes/02-how-scan.html`)
  - Score bar completion chime (`scenes/03-how-report.html`)
  - Routine toggle / check confirm (`scenes/04-how-routine.html`)
  - Final Carein logo sting (`scenes/07-cta.html`)
- **Loudness target:** `-14 LUFS` integrated, `<= -1.0 dBTP` true peak.

## Never List
- **Never** use dark neon/cyberpunk black backgrounds, generic HUD telemetry clutter, or stock template drop shadows.
- **Never** put a loud whoosh on every cut or pop on every staggered card.
- **Never** let gradients band — apply subtle deterministic film grain/dither on aurora washes.
- **Never** let text drop below `26 px` at 1080 width or leave the 9:16 safe zone.

## Bars (`direction.md` §6)
1. Every frame paused anywhere works as a clean Carein poster.
2. Zero jitter, popping, or un-eased linear stops (`motlab check` clean).
3. Clear top-left key light direction, tinted shadows (`#1A2332` / `#6F8BF7` alpha), no banding.
4. Real Carein logo & product PNGs crisp at full scale; vector UI sharp at 4K (`?scale=2`).
5. Audio passes `motlab audio-check` with zero clipping (`<= -1.0 dBTP`).

## Shot Plan (60.0 s total, 120 BPM)
| # | Scene | Time (Video) | Dur | Overlap | Energy | Purpose & Transition |
|---|---|---:|---:|---:|---|---|
| 1 | `scenes/01-hook.html` | 0.0 – 6.5 s | 6.5 s | — | Build | Hook: Aurora Home UI + pulsing SCAN button → `crosswarp` (0.5 s) |
| 2 | `scenes/02-how-scan.html` | 6.0 – 15.5 s | 9.5 s | 0.5 s | Build → Hit | Tata Cara 1: 468-point Face Mesh + laser sweep + shutter snap → `Directional` (0.5 s) |
| 3 | `scenes/03-how-report.html` | 15.0 – 26.5 s | 11.5 s | 0.5 s | Payoff 1 | Tata Cara 2 + Manfaat 1: Landmark pins + Score 84 + 6 Metric Cards → `crosswarp` (0.5 s) |
| 4 | `scenes/04-how-routine.html` | 26.0 – 36.5 s | 10.5 s | 0.5 s | Calm → Build | Tata Cara 3 + Manfaat 2: Real product cards + AM/PM checklist → `Directional` (0.5 s) |
| 5 | `scenes/05-benefit-track.html` | 36.0 – 46.5 s | 10.5 s | 0.5 s | Build | Manfaat 3: Skin score trend chart + Daily reminders + Privacy → `fade` (0.5 s) |
| 6 | `scenes/06-benefit-hybrid.html` | 46.0 – 53.5 s | 7.5 s | 0.5 s | Peak | Manfaat 4: Hybrid AI (Server + Offline) & Dynamic Themes → `fade` (0.5 s) |
| 7 | `scenes/07-cta.html` | 53.0 – 60.0 s | 7.0 s | 0.5 s | Hold | End Card: Real Carein Logo + CTA "Mulai Scan Kulitmu" + Non-medical note |
*(Sum of durations `6.5 + 9.5 + 11.5 + 10.5 + 10.5 + 7.5 + 7.0 = 63.0 s` minus `6 × 0.5 s = 3.0 s` overlap = **exact 60.0 s**!)*
