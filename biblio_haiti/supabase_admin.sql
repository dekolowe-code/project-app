-- BIBLIO-HAÏTI - Mise à jour Schéma Admin
-- Exécutez APRÈS le script principal supabase_schema.sql

-- ============================================================
-- 1. Ajouter colonne is_admin au profile + colonnes fichiers aux books
-- ============================================================

-- Ajouter le rôle admin
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS is_admin BOOLEAN DEFAULT FALSE;

-- Ajouter colonnes fichiers aux livres
ALTER TABLE public.books ADD COLUMN IF NOT EXISTS file_url TEXT;
ALTER TABLE public.books ADD COLUMN IF NOT EXISTS file_type TEXT CHECK (file_type IN ('pdf', 'epub', 'txt', NULL));
ALTER TABLE public.books ADD COLUMN IF NOT EXISTS file_size BIGINT;
ALTER TABLE public.books ADD COLUMN IF NOT EXISTS isbn TEXT;
ALTER TABLE public.books ADD COLUMN IF NOT EXISTS publisher TEXT;
ALTER TABLE public.books ADD COLUMN IF NOT EXISTS added_by UUID REFERENCES auth.users(id);
ALTER TABLE public.books ADD COLUMN IF NOT EXISTS external_url TEXT;

-- ============================================================
-- 2. Supprimer les données de test (optionnel, décommentez si besoin)
-- ============================================================
-- DELETE FROM public.books WHERE title IN ('L''Art de la Guerre', 'Amour & Liberté', 'Le Pouvoir du moment présent', 'Rich Dad Poor Dad', 'L''Histoire d''Haïti', 'Père Mapou');
-- DELETE FROM public.quiz_questions;

-- ============================================================
-- 3. RLS Policies Admin
-- ============================================================

-- Admin peut tout faire sur books
CREATE POLICY "Admin can manage books" ON public.books
    FOR ALL USING (
        EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND is_admin = TRUE)
    );

-- Admin peut tout faire sur quiz_questions
CREATE POLICY "Admin can manage quiz questions" ON public.quiz_questions
    FOR ALL USING (
        EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND is_admin = TRUE)
    );

-- Admin peut voir tous les profils
CREATE POLICY "Admin can view all profiles" ON public.profiles
    FOR SELECT USING (
        EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND is_admin = TRUE)
    );

-- Admin peut mettre à jour les profils
CREATE POLICY "Admin can update all profiles" ON public.profiles
    FOR UPDATE USING (
        EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND is_admin = TRUE)
    );

-- ============================================================
-- 4. Storage Buckets (exécuter dans Supabase Dashboard > Storage)
-- ============================================================
-- Créez ces buckets manuellement dans le Dashboard Supabase :
--   Bucket 1: "book-covers"   (public: true)
--   Bucket 2: "book-files"    (public: false)
--
-- Policies Storage (exécuter dans l'éditeur SQL) :

-- book-covers : tout le monde peut voir, admin peut uploader
INSERT INTO storage.buckets (id, name, public) VALUES ('book-covers', 'book-covers', true)
ON CONFLICT (id) DO NOTHING;

INSERT INTO storage.buckets (id, name, public) VALUES ('book-files', 'book-files', false)
ON CONFLICT (id) DO NOTHING;

-- Policy: lecture publique des couvertures
CREATE POLICY "Public can view book covers" ON storage.objects
    FOR SELECT USING (bucket_id = 'book-covers');

-- Policy: admin peut uploader des couvertures
CREATE POLICY "Admin can upload book covers" ON storage.objects
    FOR INSERT WITH CHECK (
        bucket_id = 'book-covers'
        AND EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND is_admin = TRUE)
    );

-- Policy: admin peut supprimer des couvertures
CREATE POLICY "Admin can delete book covers" ON storage.objects
    FOR DELETE USING (
        bucket_id = 'book-covers'
        AND EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND is_admin = TRUE)
    );

-- Policy: admin peut voir les fichiers livres
CREATE POLICY "Admin can view book files" ON storage.objects
    FOR SELECT USING (
        bucket_id = 'book-files'
        AND EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND is_admin = TRUE)
    );

-- Policy: admin peut uploader des fichiers livres
CREATE POLICY "Admin can upload book files" ON storage.objects
    FOR INSERT WITH CHECK (
        bucket_id = 'book-files'
        AND EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND is_admin = TRUE)
    );

-- Policy: admin peut supprimer des fichiers livres
CREATE POLICY "Admin can delete book files" ON storage.objects
    FOR DELETE USING (
        bucket_id = 'book-files'
        AND EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND is_admin = TRUE)
    );

-- Policy: utilisateurs authentifiés peuvent voir les fichiers livre (pour lire)
CREATE POLICY "Authenticated can view book files" ON storage.objects
    FOR SELECT USING (
        bucket_id = 'book-files'
        AND auth.role() = 'authenticated'
    );

-- ============================================================
-- 5. Fonction pour vérifier si admin
-- ============================================================
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM public.profiles
        WHERE id = auth.uid() AND is_admin = TRUE
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================
-- 6. Mettre un utilisateur admin (remplacez l'UUID par le vôtre)
-- ============================================================
-- UPDATE public.profiles SET is_admin = TRUE WHERE id = 'VOTRE_USER_UUID_ICI';

-- ============================================================
-- 7. Table ACHATS + RPC decrement_stars
-- ============================================================

CREATE TABLE IF NOT EXISTS public.purchases (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    book_id UUID REFERENCES public.books(id) ON DELETE CASCADE NOT NULL,
    stars_spent INTEGER NOT NULL,
    purchased_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(user_id, book_id)
);

ALTER TABLE public.purchases ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own purchases" ON public.purchases
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own purchases" ON public.purchases
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE OR REPLACE FUNCTION public.decrement_stars(p_user_id UUID, p_amount INTEGER)
RETURNS VOID AS $$
BEGIN
    UPDATE public.profiles
    SET stars = stars - p_amount, updated_at = NOW()
    WHERE id = p_user_id AND stars >= p_amount;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
