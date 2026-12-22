# Carein — Tutorial Walkthrough Style (`style.md`)

**Look in one sentence:** A bright, editorial Aurora Glassmorphism interactive app walkthrough (`1920 × 1080`, 16:9) where a realistic touch-orb cursor guides the viewer tap-by-tap through every Carein screen, accompanied by clear Indonesian dubbing.

**The star:** The **Interactive Carein Smartphone UI & Touch-Orb Cursor** — real app screens (`Onboarding → Login → Home → 468-Point Scanner → 6-Metric Report → Products → AM/PM Routine → History → Profile/Settings`) staged beside clean step-by-step callout cards.

**Above all:** **Clear, unhurried, and easy to follow.** Every tap has anticipation, a ripple ring, and immediate UI feedback synced to the Indonesian voiceover.

## Specs & Sound Plan
- **Format:** `1920 × 1080` (16:9), `24 fps`, **`217.0 s` (3m 37s)**, rendered to `.mp4`.
- **Kind & `mix.py --context`:** `voice-led`.
  - Indonesian Dubbing (`Microsoft Andika id-ID`): `-16 LUFS` reference anchor.
  - Soft Aurora Ambient Music Bed (`120 BPM`): `-26 LUFS` under voiceover (smoothly ducked).
  - Subtle dry UI tap/toggle/chime SFX: `-22 dBFS`, placed at tap timestamps.
  - Master output: `-14 LUFS` integrated, `<= -1.0 dBTP` true peak.
