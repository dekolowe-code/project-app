-- BIBLIO-HAÏTI - Schéma Supabase
-- Exécutez ce script dans l'éditeur SQL de votre projet Supabase

-- Activer RLS (Row Level Security) sur toutes les tables

-- ============================================================
-- 1. TABLE PROFILES (Profils utilisateurs)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
    email TEXT NOT NULL,
    display_name TEXT NOT NULL,
    avatar_url TEXT,
    stars INTEGER DEFAULT 100,
    total_pages_read INTEGER DEFAULT 0,
    books_completed INTEGER DEFAULT 0,
    quizzes_taken INTEGER DEFAULT 0,
    quizzes_won INTEGER DEFAULT 0,
    current_streak INTEGER DEFAULT 0,
    longest_streak INTEGER DEFAULT 0,
    last_login_date TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    unlocked_badge_ids TEXT[] DEFAULT '{}',
    favorite_book_ids TEXT[] DEFAULT '{}',
    preferences JSONB DEFAULT '{}'::jsonb
);

-- RLS Policies
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own profile" ON public.profiles
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update own profile" ON public.profiles
    FOR UPDATE USING (auth.uid() = id);

-- Trigger pour créer automatiquement le profil
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.profiles (id, email, display_name, stars, created_at)
    VALUES (
        NEW.id,
        NEW.email,
        COALESCE(NEW.raw_user_meta_data->>'display_name', split_part(NEW.email, '@', 1)),
        100,
        NOW()
    );
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- ============================================================
-- 2. TABLE BOOKS (Livres)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.books (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    title TEXT NOT NULL,
    author TEXT NOT NULL,
    description TEXT,
    cover_url TEXT,
    category_id TEXT NOT NULL,
    category_name TEXT NOT NULL,
    total_pages INTEGER NOT NULL DEFAULT 0,
    rating DECIMAL(3,2) DEFAULT 0.00,
    review_count INTEGER DEFAULT 0,
    is_premium BOOLEAN DEFAULT FALSE,
    is_free BOOLEAN DEFAULT TRUE,
    star_cost INTEGER,
    tags TEXT[] DEFAULT '{}',
    language TEXT DEFAULT 'fr',
    is_recommended BOOLEAN DEFAULT FALSE,
    read_count INTEGER DEFAULT 0,
    published_date DATE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE public.books ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Books are viewable by everyone" ON public.books
    FOR SELECT USING (TRUE);

-- ============================================================
-- 3. TABLE USER_BOOKS (Progression de lecture)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.user_books (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    book_id UUID REFERENCES public.books(id) ON DELETE CASCADE NOT NULL,
    current_page INTEGER DEFAULT 0,
    is_completed BOOLEAN DEFAULT FALSE,
    is_favorite BOOLEAN DEFAULT FALSE,
    last_read_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(user_id, book_id)
);

ALTER TABLE public.user_books ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own books" ON public.user_books
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can manage own books" ON public.user_books
    FOR ALL USING (auth.uid() = user_id);

-- ============================================================
-- 4. TABLE BOOK_CHAPTERS (Chapitres des livres)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.book_chapters (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    book_id UUID REFERENCES public.books(id) ON DELETE CASCADE NOT NULL,
    title TEXT NOT NULL,
    chapter_number INTEGER NOT NULL,
    page_start INTEGER NOT NULL,
    page_end INTEGER NOT NULL,
    content TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE public.book_chapters ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Chapters are viewable by everyone" ON public.book_chapters
    FOR SELECT USING (TRUE);

-- ============================================================
-- 5. TABLE QUIZ_QUESTIONS (Questions de quiz)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.quiz_questions (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    question TEXT NOT NULL,
    options TEXT[] NOT NULL,
    correct_index INTEGER NOT NULL,
    category TEXT NOT NULL,
    difficulty TEXT NOT NULL CHECK (difficulty IN ('facile', 'moyen', 'difficile', 'special')),
    explanation TEXT,
    points INTEGER DEFAULT 10,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE public.quiz_questions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Quiz questions are viewable by everyone" ON public.quiz_questions
    FOR SELECT USING (TRUE);

-- ============================================================
-- 6. TABLE QUIZ_RESULTS (Résultats des quiz)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.quiz_results (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    difficulty TEXT NOT NULL,
    score INTEGER NOT NULL,
    total_questions INTEGER NOT NULL,
    correct_answers INTEGER NOT NULL,
    stars_earned INTEGER NOT NULL,
    completion_time INTEGER NOT NULL,
    completed_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE public.quiz_results ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own results" ON public.quiz_results
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own results" ON public.quiz_results
    FOR INSERT WITH CHECK (auth.uid() = user_id);

-- ============================================================
-- 7. TABLE BADGES (Badges)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.badges (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    description TEXT NOT NULL,
    icon_name TEXT NOT NULL,
    color INTEGER NOT NULL,
    requirement TEXT NOT NULL,
    requirement_value INTEGER NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE public.badges ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Badges are viewable by everyone" ON public.badges
    FOR SELECT USING (TRUE);

-- ============================================================
-- 8. TABLE USER_BADGES (Badges débloqués)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.user_badges (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    badge_id TEXT REFERENCES public.badges(id) ON DELETE CASCADE NOT NULL,
    unlocked_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(user_id, badge_id)
);

ALTER TABLE public.user_badges ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own badges" ON public.user_badges
    FOR SELECT USING (auth.uid() = user_id);

-- ============================================================
-- 9. TABLE DAILY_TASKS (Tâches quotidiennes)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.daily_tasks (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    task_id TEXT NOT NULL,
    title TEXT NOT NULL,
    description TEXT,
    stars_reward INTEGER NOT NULL,
    task_type TEXT NOT NULL,
    target_value INTEGER,
    current_value INTEGER DEFAULT 0,
    completed BOOLEAN DEFAULT FALSE,
    completed_at TIMESTAMP WITH TIME ZONE,
    date DATE NOT NULL DEFAULT CURRENT_DATE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(user_id, task_id, date)
);

ALTER TABLE public.daily_tasks ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own tasks" ON public.daily_tasks
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can update own tasks" ON public.daily_tasks
    FOR ALL USING (auth.uid() = user_id);

-- ============================================================
-- 10. TABLE READING_ACTIVITY (Activité de lecture)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.reading_activity (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    book_id UUID REFERENCES public.books(id) ON DELETE CASCADE,
    pages_read INTEGER NOT NULL DEFAULT 0,
    date DATE NOT NULL DEFAULT CURRENT_DATE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE public.reading_activity ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own activity" ON public.reading_activity
    FOR SELECT USING (auth.uid() = user_id);

-- ============================================================
-- FONCTIONS RPC
-- ============================================================

-- Fonction pour incrémenter les étoiles
CREATE OR REPLACE FUNCTION public.increment_stars(user_id UUID, amount INTEGER)
RETURNS VOID AS $$
BEGIN
    UPDATE public.profiles
    SET stars = stars + amount,
        updated_at = NOW()
    WHERE id = user_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Fonction pour incrémenter les quizzes joués
CREATE OR REPLACE FUNCTION public.increment_quizzes_taken(user_id UUID, passed BOOLEAN)
RETURNS VOID AS $$
BEGIN
    IF passed THEN
        UPDATE public.profiles
        SET quizzes_taken = quizzes_taken + 1,
            quizzes_won = quizzes_won + 1,
            updated_at = NOW()
        WHERE id = user_id;
    ELSE
        UPDATE public.profiles
        SET quizzes_taken = quizzes_taken + 1,
            updated_at = NOW()
        WHERE id = user_id;
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Fonction pour obtenir le total des pages lues
CREATE OR REPLACE FUNCTION public.get_total_pages_read(p_user_id UUID)
RETURNS INTEGER AS $$
DECLARE
    total INTEGER;
BEGIN
    SELECT COALESCE(SUM(pages_read), 0) INTO total
    FROM public.reading_activity
    WHERE user_id = p_user_id;
    RETURN total;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================
-- DONNÉES DE TEST
-- ============================================================

-- Insérer quelques livres de test
INSERT INTO public.books (title, author, description, category_id, category_name, total_pages, rating, is_recommended, is_free) VALUES
('L\'Art de la Guerre', 'Sun Tzu', 'Un classique intemporel sur la stratégie et la tactique militaire.', 'histoire', 'Histoire', 120, 4.8, TRUE, TRUE),
('Amour & Liberté', 'Joël Dicker', 'Un roman captivant sur les choix de la vie et la quête de liberté.', 'romans', 'Romans', 350, 4.5, TRUE, TRUE),
('Le Pouvoir du moment présent', 'Eckhart Tolle', 'Un guide spirituel pour vivre dans l\'instant présent.', 'dev-perso', 'Développement personnel', 280, 4.7, TRUE, TRUE),
('Rich Dad Poor Dad', 'Robert Kiyosaki', 'Ce que les riches enseignent à leurs enfants sur l\'argent.', 'dev-perso', 'Développement personnel', 250, 4.6, TRUE, TRUE),
('L\'Histoire d\'Haïti', 'Jean Price-Mars', 'Une exploration complète de l\'histoire haïtienne.', 'histoire', 'Histoire', 400, 4.9, TRUE, TRUE),
('Père Mapou', 'Georges Sylvain', 'Contes et légendes d\'Haïti pour les enfants.', 'enfants', 'Enfants', 80, 4.3, FALSE, TRUE);

-- Insérer des questions de quiz
INSERT INTO public.quiz_questions (question, options, correct_index, category, difficulty, explanation) VALUES
('Quelle est la capitale d\'Haïti ?', '{"Port-au-Prince", "Cap-Haïtien", "Cayes", "Jacmel"}', 0, 'Géographie', 'facile', 'Port-au-Prince est la capitale d\'Haïti depuis 1749.'),
('En quelle année Haïti a-t-elle proclamé son indépendance ?', '{"1791", "1804", "1820", "1776"}', 1, 'Histoire', 'facile', 'Haïti a proclamé son indépendance le 1er janvier 1804.'),
('Qui était le leader de la révolution haïtienne ?', '{"Simon Bolivar", "Toussaint Louverture", "Napoléon Bonaparte", "George Washington"}', 1, 'Histoire', 'facile', 'Toussaint Louverture était le leader principal de la révolution haïtienne.'),
('Quelle langue est parlée en Haïti ?', '{"Espagnol", "Français", "Créole haïtien", "Les deux B et C"}', 3, 'Culture', 'facile', 'Haïti a deux langues officielles : le français et le créole haïtien.'),
('Quel est le drapeau haïtien composé ?', '{"Rouge et bleu", "Vert et jaune", "Bleu et blanc", "Rouge et blanc"}', 0, 'Culture', 'facile', 'Le drapeau haïtien est composé de deux bandes horizontales : bleue en haut et rouge en bas.');

-- Insérer les badges
INSERT INTO public.badges (id, name, description, icon_name, color, requirement, requirement_value) VALUES
('first_read', 'Première lecture', 'Lire votre premier livre', 'menu_book', 0xFF10B981, 'books_read', 1),
('quiz_master', 'Quiz Master', 'Gagner 10 quiz', 'emoji_events', 0xFFF59E0B, 'quiz_won', 10),
('avid_reader', 'Lecteur assidu', 'Lire 1000 pages', 'local_library', 0xFF8B5CF6, 'pages_read', 1000),
('streak_7', '7 jours consécutifs', 'Se connecter 7 jours de suite', 'local_fire_department', 0xFFEF4444, 'streak', 7),
('top_10', 'Top 10 Quiz', 'Entrer dans le top 10 du classement', 'military_tech', 0xFFDC2626, 'rank', 10),
('invite_5', 'Invité 5 amis', 'Inviter 5 amis à rejoindre', 'group_add', 0xFF06B6D4, 'invites', 5);

-- ============================================================
-- VUES POUR LE CLASSEMENT
-- ============================================================

CREATE OR REPLACE VIEW public.leaderboard_readers AS
SELECT 
    p.id as user_id,
    p.display_name,
    p.avatar_url,
    p.stars,
    p.books_completed as books_read,
    p.quizzes_taken as quizzes_completed,
    RANK() OVER (ORDER BY p.stars DESC) as rank
FROM public.profiles p
ORDER BY p.stars DESC;

-- Donner les permissions sur la vue
GRANT SELECT ON public.leaderboard_readers TO authenticated;
GRANT SELECT ON public.leaderboard_readers TO anon;
