-- BIBLIO-HAÏTI - Système de Quiz nommés
-- Exécuter dans Supabase SQL Editor

-- ============================================================
-- 1. Table QUIZZES (Quiz avec titre)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.quizzes (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    title TEXT NOT NULL,
    description TEXT,
    difficulty TEXT NOT NULL CHECK (difficulty IN ('facile', 'moyen', 'difficile', 'special')),
    stars_reward INTEGER NOT NULL DEFAULT 25,
    question_count INTEGER DEFAULT 0,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE public.quizzes ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Quizzes are viewable by everyone" ON public.quizzes
    FOR SELECT USING (TRUE);

CREATE POLICY "Admin can manage quizzes" ON public.quizzes
    FOR ALL USING (public.check_profile_admin(auth.uid()));

-- ============================================================
-- 2. Ajouter quiz_id aux quiz_questions
-- ============================================================
ALTER TABLE public.quiz_questions ADD COLUMN IF NOT EXISTS quiz_id UUID REFERENCES public.quizzes(id) ON DELETE CASCADE;

-- ============================================================
-- 3. RLS pour quiz_questions
-- ============================================================
ALTER TABLE public.quiz_questions ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Quiz questions are viewable by everyone" ON public.quiz_questions;
CREATE POLICY "Quiz questions are viewable by everyone" ON public.quiz_questions
    FOR SELECT USING (TRUE);

-- ============================================================
-- 4. Fonction pour compter les questions d'un quiz
-- ============================================================
CREATE OR REPLACE FUNCTION public.update_quiz_question_count()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE public.quizzes SET question_count = (
            SELECT COUNT(*) FROM public.quiz_questions WHERE quiz_id = NEW.quiz_id
        ) WHERE id = NEW.quiz_id;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE public.quizzes SET question_count = (
            SELECT COUNT(*) FROM public.quiz_questions WHERE quiz_id = OLD.quiz_id
        ) WHERE id = OLD.quiz_id;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_quiz_question_change ON public.quiz_questions;
CREATE TRIGGER on_quiz_question_change
    AFTER INSERT OR DELETE ON public.quiz_questions
    FOR EACH ROW EXECUTE FUNCTION public.update_quiz_question_count();
