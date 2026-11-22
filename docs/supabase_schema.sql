-- ============================================================
-- CAREIN / AISKIN: SQL untuk tabel & storage di Supabase
-- Jalankan ini di Supabase Dashboard → SQL Editor
-- ============================================================

-- 1. Tabel utama riwayat analisis kulit
CREATE TABLE IF NOT EXISTS public.skin_analysis (
  id          UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id     UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  created_at  TIMESTAMPTZ DEFAULT now() NOT NULL,

  -- Hasil skor
  score       INTEGER NOT NULL CHECK (score BETWEEN 0 AND 100),
  skin_type   TEXT NOT NULL,
  insight     TEXT NOT NULL,
  image_url   TEXT,

  -- 6 Parameter metrik individual (0–100)
  acne        NUMERIC(5,1) NOT NULL DEFAULT 0,
  oiliness    NUMERIC(5,1) NOT NULL DEFAULT 0,
  dullness    NUMERIC(5,1) NOT NULL DEFAULT 0,
  dark_spot   NUMERIC(5,1) NOT NULL DEFAULT 0,
  redness     NUMERIC(5,1) NOT NULL DEFAULT 0,
  texture     NUMERIC(5,1) NOT NULL DEFAULT 0
);

-- Jika tabel sudah pernah dibuat sebelumnya, jalankan baris ini untuk menambah kolom foto:
ALTER TABLE public.skin_analysis ADD COLUMN IF NOT EXISTS image_url TEXT;

-- 2. Row Level Security: setiap user hanya bisa lihat dan kelola datanya sendiri
ALTER TABLE public.skin_analysis ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view own analyses" ON public.skin_analysis;
CREATE POLICY "Users can view own analyses"
  ON public.skin_analysis FOR SELECT
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can insert own analyses" ON public.skin_analysis;
CREATE POLICY "Users can insert own analyses"
  ON public.skin_analysis FOR INSERT
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can delete own analyses" ON public.skin_analysis;
CREATE POLICY "Users can delete own analyses"
  ON public.skin_analysis FOR DELETE
  USING (auth.uid() = user_id);

-- 3. Index untuk query riwayat terbaru
CREATE INDEX IF NOT EXISTS idx_skin_analysis_user_date
  ON public.skin_analysis (user_id, created_at DESC);

-- 4. Setup Supabase Storage Bucket untuk Foto Analisis (Opsional/Direkomendasikan)
-- Buat bucket public 'skin_photos' di Storage Supabase:
INSERT INTO storage.buckets (id, name, public)
VALUES ('skin_photos', 'skin_photos', true)
ON CONFLICT (id) DO NOTHING;

-- Policy agar user bisa upload foto ke bucket 'skin_photos'
CREATE POLICY "Users can upload skin photos"
  ON storage.objects FOR INSERT
  TO authenticated, anon
  WITH CHECK (bucket_id = 'skin_photos');

CREATE POLICY "Public can view skin photos"
  ON storage.objects FOR SELECT
  TO public
  USING (bucket_id = 'skin_photos');
