-- Row Level Security Policies for Aura Stylist
-- These policies ensure users can only access their own data

-- Enable RLS on all tables
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subscriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.look_ratings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.laundry_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.laundry_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.compatibility_checks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_preferences ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.feedback ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.style_insights ENABLE ROW LEVEL SECURITY;

-- Users table policies
CREATE POLICY "Users can view their own profile" ON public.users
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update their own profile" ON public.users
    FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Users can insert their own profile" ON public.users
    FOR INSERT WITH CHECK (auth.uid() = id);

-- Subscriptions table policies
CREATE POLICY "Users can view their own subscriptions" ON public.subscriptions
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own subscriptions" ON public.subscriptions
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own subscriptions" ON public.subscriptions
    FOR UPDATE USING (auth.uid() = user_id);

-- Look ratings table policies
CREATE POLICY "Users can view their own look ratings" ON public.look_ratings
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own look ratings" ON public.look_ratings
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own look ratings" ON public.look_ratings
    FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own look ratings" ON public.look_ratings
    FOR DELETE USING (auth.uid() = user_id);

-- Laundry sessions table policies
CREATE POLICY "Users can view their own laundry sessions" ON public.laundry_sessions
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own laundry sessions" ON public.laundry_sessions
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own laundry sessions" ON public.laundry_sessions
    FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own laundry sessions" ON public.laundry_sessions
    FOR DELETE USING (auth.uid() = user_id);

-- Laundry items table policies
CREATE POLICY "Users can view their own laundry items" ON public.laundry_items
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own laundry items" ON public.laundry_items
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own laundry items" ON public.laundry_items
    FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own laundry items" ON public.laundry_items
    FOR DELETE USING (auth.uid() = user_id);

-- Compatibility checks table policies
CREATE POLICY "Users can view compatibility checks for their sessions" ON public.compatibility_checks
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.laundry_sessions 
            WHERE id = session_id AND user_id = auth.uid()
        )
    );

CREATE POLICY "Users can insert compatibility checks for their sessions" ON public.compatibility_checks
    FOR INSERT WITH CHECK (
        EXISTS (
            SELECT 1 FROM public.laundry_sessions 
            WHERE id = session_id AND user_id = auth.uid()
        )
    );

-- Transactions table policies
CREATE POLICY "Users can view their own transactions" ON public.transactions
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own transactions" ON public.transactions
    FOR INSERT WITH CHECK (auth.uid() = user_id);

-- User preferences table policies
CREATE POLICY "Users can view their own preferences" ON public.user_preferences
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own preferences" ON public.user_preferences
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own preferences" ON public.user_preferences
    FOR UPDATE USING (auth.uid() = user_id);

-- Feedback table policies
CREATE POLICY "Users can view their own feedback" ON public.feedback
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own feedback" ON public.feedback
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own feedback" ON public.feedback
    FOR UPDATE USING (auth.uid() = user_id);

-- Style insights table policies
CREATE POLICY "Users can view their own style insights" ON public.style_insights
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own style insights" ON public.style_insights
    FOR INSERT WITH CHECK (auth.uid() = user_id);