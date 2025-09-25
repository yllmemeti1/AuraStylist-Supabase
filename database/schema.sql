-- Aura Stylist Database Schema
-- Complete database design for AI-powered personal stylist and laundry assistant

-- Enable RLS and create extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Users table (extends Supabase auth.users)
CREATE TABLE public.users (
    id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
    email TEXT UNIQUE NOT NULL,
    full_name TEXT,
    avatar_url TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- App-specific user data
    coins INTEGER DEFAULT 0,
    total_ratings INTEGER DEFAULT 0,
    total_laundry_scans INTEGER DEFAULT 0,
    preferred_style TEXT, -- casual, formal, trendy, classic
    location TEXT, -- for weather-based recommendations
    timezone TEXT DEFAULT 'UTC',
    
    -- Preferences
    dark_mode_enabled BOOLEAN DEFAULT false,
    notifications_enabled BOOLEAN DEFAULT true,
    weather_alerts_enabled BOOLEAN DEFAULT true,
    
    -- Onboarding status
    onboarding_completed BOOLEAN DEFAULT false,
    onboarding_step INTEGER DEFAULT 0
);

-- Subscriptions table
CREATE TABLE public.subscriptions (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    subscription_type TEXT NOT NULL, -- 'premium_monthly', 'premium_yearly'
    status TEXT NOT NULL, -- 'active', 'cancelled', 'expired', 'trial'
    stripe_subscription_id TEXT UNIQUE,
    current_period_start TIMESTAMP WITH TIME ZONE,
    current_period_end TIMESTAMP WITH TIME ZONE,
    cancel_at_period_end BOOLEAN DEFAULT false,
    trial_start TIMESTAMP WITH TIME ZONE,
    trial_end TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Look ratings table
CREATE TABLE public.look_ratings (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    image_url TEXT NOT NULL, -- Stored in Supabase Storage
    
    -- AI Analysis Results
    overall_score INTEGER NOT NULL CHECK (overall_score >= 0 AND overall_score <= 100),
    combination_score INTEGER NOT NULL CHECK (combination_score >= 0 AND combination_score <= 100),
    weather_compatibility_score INTEGER NOT NULL CHECK (weather_compatibility_score >= 0 AND weather_compatibility_score <= 100),
    style_harmony_score INTEGER NOT NULL CHECK (style_harmony_score >= 0 AND style_harmony_score <= 100),
    
    -- Context data
    weather_condition TEXT, -- 'sunny', 'rainy', 'cold', 'hot', etc.
    temperature_range TEXT, -- '20-25°C', '68-77°F'
    occasion TEXT, -- 'casual', 'work', 'date', 'formal', 'workout'
    season TEXT, -- 'spring', 'summer', 'fall', 'winter'
    
    -- Analysis metadata
    detected_items JSONB, -- Array of detected clothing items
    color_palette JSONB, -- Detected colors in the outfit
    style_tags JSONB, -- Array of style tags
    
    -- Improvement suggestions (premium feature)
    suggestions JSONB, -- Array of improvement suggestions
    alternative_items JSONB, -- Suggested alternative items
    
    -- Engagement
    user_feedback INTEGER, -- User's own rating 1-5
    saved BOOLEAN DEFAULT false,
    shared BOOLEAN DEFAULT false,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Laundry sessions table
CREATE TABLE public.laundry_sessions (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    session_name TEXT DEFAULT 'Laundry Session',
    
    -- Washing settings
    water_temperature TEXT NOT NULL, -- 'cold', 'warm', 'hot'
    wash_cycle TEXT NOT NULL, -- 'normal', 'delicate', 'heavy_duty', 'quick'
    spin_speed TEXT NOT NULL, -- 'low', 'medium', 'high'
    detergent_type TEXT, -- 'regular', 'delicate', 'color_safe'
    fabric_softener BOOLEAN DEFAULT false,
    bleach_safe BOOLEAN DEFAULT false,
    
    -- Session metadata
    total_items INTEGER DEFAULT 0,
    estimated_duration TEXT, -- '30 minutes', '1 hour'
    water_usage_estimate TEXT, -- 'low', 'medium', 'high'
    energy_efficiency_score INTEGER, -- 1-10
    
    -- Status
    status TEXT DEFAULT 'pending', -- 'pending', 'in_progress', 'completed'
    started_at TIMESTAMP WITH TIME ZONE,
    completed_at TIMESTAMP WITH TIME ZONE,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Laundry items table
CREATE TABLE public.laundry_items (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    session_id UUID REFERENCES public.laundry_sessions(id) ON DELETE CASCADE NOT NULL,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    
    -- Item identification
    care_label_image_url TEXT NOT NULL, -- Stored in Supabase Storage
    item_name TEXT, -- User-provided or AI-detected
    item_type TEXT, -- 'shirt', 'pants', 'dress', 'underwear', etc.
    fabric_type TEXT, -- 'cotton', 'polyester', 'wool', 'silk', etc.
    color_category TEXT, -- 'white', 'light', 'dark', 'bright'
    
    -- AI-detected care instructions
    care_instructions JSONB NOT NULL, -- Parsed care label data
    wash_temperature_max INTEGER, -- Maximum temperature in Celsius
    tumble_dry_safe BOOLEAN DEFAULT false,
    iron_safe BOOLEAN DEFAULT false,
    dry_clean_only BOOLEAN DEFAULT false,
    bleach_safe BOOLEAN DEFAULT false,
    
    -- Compatibility flags
    compatible_with_session BOOLEAN DEFAULT true,
    compatibility_warnings JSONB, -- Array of warning messages
    
    -- User interaction
    user_confirmed BOOLEAN DEFAULT false,
    notes TEXT, -- User notes about the item
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Compatibility checks table (for mixed loads)
CREATE TABLE public.compatibility_checks (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    session_id UUID REFERENCES public.laundry_sessions(id) ON DELETE CASCADE NOT NULL,
    
    -- Compatibility analysis
    compatible BOOLEAN NOT NULL,
    risk_level TEXT NOT NULL, -- 'low', 'medium', 'high'
    warnings JSONB, -- Array of specific warnings
    recommendations JSONB, -- Array of recommendations
    
    -- Analysis details
    temperature_conflicts JSONB,
    color_bleeding_risk JSONB,
    fabric_compatibility JSONB,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Transactions table (for coin purchases and subscriptions)
CREATE TABLE public.transactions (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    
    -- Transaction details
    type TEXT NOT NULL, -- 'coin_purchase', 'subscription', 'coin_spend'
    amount DECIMAL(10,2), -- USD amount for purchases
    coins_amount INTEGER, -- Coins purchased or spent
    
    -- Payment details
    stripe_payment_intent_id TEXT,
    stripe_charge_id TEXT,
    payment_method TEXT, -- 'card', 'apple_pay', 'google_pay'
    
    -- Status
    status TEXT NOT NULL, -- 'pending', 'completed', 'failed', 'refunded'
    
    -- Metadata
    description TEXT,
    metadata JSONB,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- User preferences table (for detailed app settings)
CREATE TABLE public.user_preferences (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE UNIQUE NOT NULL,
    
    -- Rating preferences
    auto_save_ratings BOOLEAN DEFAULT true,
    share_ratings_by_default BOOLEAN DEFAULT false,
    weather_integration_enabled BOOLEAN DEFAULT true,
    
    -- Laundry preferences
    default_wash_temperature TEXT DEFAULT 'cold',
    default_detergent_type TEXT DEFAULT 'regular',
    eco_mode_enabled BOOLEAN DEFAULT false,
    
    -- Notification preferences
    rating_reminders BOOLEAN DEFAULT true,
    laundry_completion_alerts BOOLEAN DEFAULT true,
    weekly_style_tips BOOLEAN DEFAULT true,
    promotional_emails BOOLEAN DEFAULT false,
    
    -- Privacy preferences
    data_sharing_enabled BOOLEAN DEFAULT false,
    analytics_enabled BOOLEAN DEFAULT true,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Feedback table (for user feedback on AI analysis)
CREATE TABLE public.feedback (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    
    -- Reference to what the feedback is about
    rating_id UUID REFERENCES public.look_ratings(id) ON DELETE CASCADE,
    laundry_session_id UUID REFERENCES public.laundry_sessions(id) ON DELETE CASCADE,
    
    -- Feedback details
    feedback_type TEXT NOT NULL, -- 'rating_accuracy', 'suggestion_quality', 'care_label_accuracy'
    rating INTEGER CHECK (rating >= 1 AND rating <= 5),
    comment TEXT,
    
    -- Metadata
    helpful_count INTEGER DEFAULT 0,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Style insights table (for tracking user style evolution)
CREATE TABLE public.style_insights (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    
    -- Time period
    period_start DATE NOT NULL,
    period_end DATE NOT NULL,
    
    -- Insights data
    average_rating DECIMAL(3,1),
    most_worn_colors JSONB,
    style_evolution JSONB,
    improvement_areas JSONB,
    achievements JSONB,
    
    -- Recommendations
    suggested_purchases JSONB,
    seasonal_recommendations JSONB,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create indexes for better performance
CREATE INDEX idx_users_email ON public.users(email);
CREATE INDEX idx_subscriptions_user_id ON public.subscriptions(user_id);
CREATE INDEX idx_subscriptions_status ON public.subscriptions(status);
CREATE INDEX idx_look_ratings_user_id ON public.look_ratings(user_id);
CREATE INDEX idx_look_ratings_created_at ON public.look_ratings(created_at DESC);
CREATE INDEX idx_look_ratings_overall_score ON public.look_ratings(overall_score);
CREATE INDEX idx_laundry_sessions_user_id ON public.laundry_sessions(user_id);
CREATE INDEX idx_laundry_sessions_status ON public.laundry_sessions(status);
CREATE INDEX idx_laundry_items_session_id ON public.laundry_items(session_id);
CREATE INDEX idx_laundry_items_user_id ON public.laundry_items(user_id);
CREATE INDEX idx_transactions_user_id ON public.transactions(user_id);
CREATE INDEX idx_transactions_type ON public.transactions(type);
CREATE INDEX idx_feedback_rating_id ON public.feedback(rating_id);
CREATE INDEX idx_feedback_laundry_session_id ON public.feedback(laundry_session_id);
CREATE INDEX idx_style_insights_user_id ON public.style_insights(user_id);
CREATE INDEX idx_style_insights_period ON public.style_insights(period_start, period_end);

-- Add updated_at triggers
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON public.users FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_subscriptions_updated_at BEFORE UPDATE ON public.subscriptions FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_look_ratings_updated_at BEFORE UPDATE ON public.look_ratings FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_laundry_sessions_updated_at BEFORE UPDATE ON public.laundry_sessions FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_laundry_items_updated_at BEFORE UPDATE ON public.laundry_items FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_transactions_updated_at BEFORE UPDATE ON public.transactions FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_user_preferences_updated_at BEFORE UPDATE ON public.user_preferences FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();