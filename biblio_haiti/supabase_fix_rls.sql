-- BIBLIO-HAÏTI - Correction RLS Admin (exécuter EN REMPLACANT les anciennes policies)
-- Ce script corrige la récursion infinie dans les policies admin

-- ============================================================
-- 1. Supprimer les anciennes policies admin qui causent la récursion
-- ============================================================
DROP POLICY IF EXISTS "Admin can manage books" ON public.books;
DROP POLICY IF EXISTS "Admin can manage quiz questions" ON public.quiz_questions;
DROP POLICY IF EXISTS "Admin can view all profiles" ON public.profiles;
DROP POLICY IF EXISTS "Admin can update all profiles" ON public.profiles;

-- ============================================================
-- 2. Créer une fonction SECURITY DEFINER pour vérifier admin
-- ============================================================
CREATE OR REPLACE FUNCTION public.check_is_admin()
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM auth.users
        WHERE id = auth.uid()
        AND raw_user_meta_data->>'is_admin' = 'true'
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER STABLE;

-- Alternative: vérifier via la table profiles sans récursion
-- en utilisant SECURITY DEFINER (contourne les RLS)
CREATE OR REPLACE FUNCTION public.check_profile_admin(p_user_id UUID)
RETURNS BOOLEAN AS $$
DECLARE
    result BOOLEAN;
BEGIN
    SELECT is_admin INTO result
    FROM public.profiles
    WHERE id = p_user_id;
    RETURN COALESCE(result, FALSE);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER STABLE;

-- ============================================================
-- 3. Recréer les policies admin sans récursion
-- ============================================================

-- Admin peut tout faire sur books (utilise la fonction SECURITY DEFINER)
CREATE POLICY "Admin can manage books" ON public.books
    FOR ALL USING (public.check_profile_admin(auth.uid()));

-- Admin peut tout faire sur quiz_questions
CREATE POLICY "Admin can manage quiz questions" ON public.quiz_questions
    FOR ALL USING (public.check_profile_admin(auth.uid()));

-- Admin peut voir tous les profils
CREATE POLICY "Admin can view all profiles" ON public.profiles
    FOR SELECT USING (
        public.check_profile_admin(auth.uid()) OR auth.uid() = id
    );

-- Admin peut mettre à jour les profils
CREATE POLICY "Admin can update all profiles" ON public.profiles
    FOR UPDATE USING (
        public.check_profile_admin(auth.uid()) OR auth.uid() = id
    );

-- ============================================================
-- 4. Policies Storage corrigées (aussi SECURITY DEFINER)
-- ============================================================
DROP POLICY IF EXISTS "Admin can upload book covers" ON storage.objects;
DROP POLICY IF EXISTS "Admin can delete book covers" ON storage.objects;
DROP POLICY IF EXISTS "Admin can view book files" ON storage.objects;
DROP POLICY IF EXISTS "Admin can upload book files" ON storage.objects;
DROP POLICY IF EXISTS "Admin can delete book files" ON storage.objects;

CREATE POLICY "Admin can upload book covers" ON storage.objects
    FOR INSERT WITH CHECK (
        bucket_id = 'book-covers'
        AND public.check_profile_admin(auth.uid())
    );

CREATE POLICY "Admin can delete book covers" ON storage.objects
    FOR DELETE USING (
        bucket_id = 'book-covers'
        AND public.check_profile_admin(auth.uid())
    );

CREATE POLICY "Admin can view book files" ON storage.objects
    FOR SELECT USING (
        bucket_id = 'book-files'
        AND public.check_profile_admin(auth.uid())
    );

CREATE POLICY "Admin can upload book files" ON storage.objects
    FOR INSERT WITH CHECK (
        bucket_id = 'book-files'
        AND public.check_profile_admin(auth.uid())
    );

CREATE POLICY "Admin can delete book files" ON storage.objects
    FOR DELETE USING (
        bucket_id = 'book-files'
        AND public.check_profile_admin(auth.uid())
    );
