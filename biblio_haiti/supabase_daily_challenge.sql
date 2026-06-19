-- BIBLIO-HAÏTI - Table Défis Quotidiens + Recommandations
-- Exécutez ce script dans l'éditeur SQL Supabase

-- ============================================================
-- 1. TABLE DAILY_CHALLENGES (Défis quotidiens)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.daily_challenges (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    title TEXT NOT NULL,
    description TEXT NOT NULL,
    challenge_type TEXT NOT NULL CHECK (challenge_type IN ('quiz', 'read_pages', 'login', 'special')),
    target_value INTEGER DEFAULT 1,
    stars_reward INTEGER NOT NULL DEFAULT 10,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE public.daily_challenges ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Challenges are viewable by everyone" ON public.daily_challenges
    FOR SELECT USING (TRUE);

CREATE POLICY "Admin can manage challenges" ON public.daily_challenges
    FOR ALL USING (public.check_profile_admin(auth.uid()));

-- ============================================================
-- 2. Insérer un défi par défaut
-- ============================================================
INSERT INTO public.daily_challenges (title, description, challenge_type, stars_reward, is_active)
VALUES (
    'Défi du Jour',
    'Répondez à 5 questions de quiz pour gagner 50 étoiles',
    'quiz',
    50,
    TRUE
);
