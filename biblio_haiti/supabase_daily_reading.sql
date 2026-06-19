-- Add daily reading tracking to profiles table
ALTER TABLE public.profiles 
ADD COLUMN IF NOT EXISTS pages_read_today integer DEFAULT 0,
ADD COLUMN IF NOT EXISTS last_read_date timestamp with time zone;

-- Comment for the new columns
COMMENT ON COLUMN public.profiles.pages_read_today IS 'Number of pages the user has read today';
COMMENT ON COLUMN public.profiles.last_read_date IS 'The last date the user read a book, used to reset the daily pages counter';
