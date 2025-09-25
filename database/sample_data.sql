-- Sample Data for Aura Stylist
-- This file contains sample data for testing and development

-- Sample users (Note: In production, these would be created through Supabase Auth)
-- These are just for reference - actual user creation happens through auth.users

-- Sample user preferences
INSERT INTO public.user_preferences (user_id, auto_save_ratings, weather_integration_enabled, default_wash_temperature, eco_mode_enabled) VALUES
('550e8400-e29b-41d4-a716-446655440001', true, true, 'cold', true),
('550e8400-e29b-41d4-a716-446655440002', false, true, 'warm', false);

-- Sample look ratings
INSERT INTO public.look_ratings (
    user_id, image_url, overall_score, combination_score, weather_compatibility_score, 
    style_harmony_score, weather_condition, temperature_range, occasion, season,
    detected_items, color_palette, style_tags, user_feedback, saved
) VALUES 
(
    '550e8400-e29b-41d4-a716-446655440001',
    'https://example.com/outfit1.jpg',
    85, 90, 80, 85,
    'sunny', '20-25°C', 'casual', 'summer',
    '["white t-shirt", "blue jeans", "white sneakers"]'::jsonb,
    '["white", "blue", "navy"]'::jsonb,
    '["casual", "comfortable", "classic"]'::jsonb,
    4, true
),
(
    '550e8400-e29b-41d4-a716-446655440001',
    'https://example.com/outfit2.jpg',
    92, 95, 88, 93,
    'partly cloudy', '18-22°C', 'work', 'fall',
    '["navy blazer", "white shirt", "grey trousers", "black shoes"]'::jsonb,
    '["navy", "white", "grey", "black"]'::jsonb,
    '["professional", "sophisticated", "timeless"]'::jsonb,
    5, true
),
(
    '550e8400-e29b-41d4-a716-446655440002',
    'https://example.com/outfit3.jpg',
    78, 75, 82, 76,
    'rainy', '15-18°C', 'casual', 'spring',
    '["black hoodie", "dark jeans", "rain boots"]'::jsonb,
    '["black", "dark blue", "brown"]'::jsonb,
    '["casual", "weather-appropriate", "practical"]'::jsonb,
    3, false
);

-- Sample laundry sessions
INSERT INTO public.laundry_sessions (
    user_id, session_name, water_temperature, wash_cycle, spin_speed, 
    detergent_type, fabric_softener, total_items, estimated_duration, 
    energy_efficiency_score, status
) VALUES 
(
    '550e8400-e29b-41d4-a716-446655440001',
    'Weekly Wash', 'cold', 'normal', 'medium',
    'regular', true, 8, '45 minutes',
    8, 'completed'
),
(
    '550e8400-e29b-41d4-a716-446655440001',
    'Delicate Items', 'cold', 'delicate', 'low',
    'delicate', false, 3, '60 minutes',
    9, 'completed'
),
(
    '550e8400-e29b-41d4-a716-446655440002',
    'Mixed Load', 'warm', 'normal', 'high',
    'regular', true, 12, '50 minutes',
    6, 'pending'
);

-- Sample laundry items
INSERT INTO public.laundry_items (
    session_id, user_id, care_label_image_url, item_name, item_type, 
    fabric_type, color_category, care_instructions, wash_temperature_max, 
    tumble_dry_safe, iron_safe, bleach_safe, compatible_with_session, user_confirmed
) VALUES 
(
    (SELECT id FROM public.laundry_sessions WHERE session_name = 'Weekly Wash'),
    '550e8400-e29b-41d4-a716-446655440001',
    'https://example.com/care_label1.jpg',
    'Cotton T-Shirt', 'shirt', 'cotton', 'white',
    '{"max_temp": 30, "tumble_dry": true, "iron": true, "bleach": true}'::jsonb,
    30, true, true, true, true, true
),
(
    (SELECT id FROM public.laundry_sessions WHERE session_name = 'Weekly Wash'),
    '550e8400-e29b-41d4-a716-446655440001',
    'https://example.com/care_label2.jpg',
    'Denim Jeans', 'pants', 'denim', 'dark',
    '{"max_temp": 30, "tumble_dry": true, "iron": true, "bleach": false}'::jsonb,
    30, true, true, false, true, true
),
(
    (SELECT id FROM public.laundry_sessions WHERE session_name = 'Delicate Items'),
    '550e8400-e29b-41d4-a716-446655440001',
    'https://example.com/care_label3.jpg',
    'Silk Blouse', 'shirt', 'silk', 'light',
    '{"max_temp": 20, "tumble_dry": false, "iron": false, "bleach": false}'::jsonb,
    20, false, false, false, true, true
);

-- Sample transactions
INSERT INTO public.transactions (
    user_id, type, amount, coins_amount, description, status
) VALUES 
(
    '550e8400-e29b-41d4-a716-446655440001',
    'coin_purchase', 4.99, 50, '50 Coins Pack', 'completed'
),
(
    '550e8400-e29b-41d4-a716-446655440001',
    'coin_spend', null, 10, 'Premium Style Analysis', 'completed'
),
(
    '550e8400-e29b-41d4-a716-446655440002',
    'subscription', 9.99, null, 'Premium Monthly Subscription', 'completed'
);

-- Sample subscriptions
INSERT INTO public.subscriptions (
    user_id, subscription_type, status, current_period_start, 
    current_period_end, trial_start, trial_end
) VALUES 
(
    '550e8400-e29b-41d4-a716-446655440002',
    'premium_monthly', 'active', 
    NOW() - INTERVAL '15 days', 
    NOW() + INTERVAL '15 days',
    NOW() - INTERVAL '22 days',
    NOW() - INTERVAL '15 days'
);

-- Sample feedback
INSERT INTO public.feedback (
    user_id, rating_id, feedback_type, rating, comment
) VALUES 
(
    '550e8400-e29b-41d4-a716-446655440001',
    (SELECT id FROM public.look_ratings WHERE overall_score = 85 LIMIT 1),
    'rating_accuracy', 4, 'The analysis was pretty accurate, though I think the weather score could be higher.'
),
(
    '550e8400-e29b-41d4-a716-446655440001',
    (SELECT id FROM public.look_ratings WHERE overall_score = 92 LIMIT 1),
    'suggestion_quality', 5, 'Excellent suggestions! Really helped me improve my professional look.'
);

-- Sample compatibility checks
INSERT INTO public.compatibility_checks (
    session_id, compatible, risk_level, warnings, recommendations
) VALUES 
(
    (SELECT id FROM public.laundry_sessions WHERE session_name = 'Weekly Wash'),
    true, 'low',
    '[]'::jsonb,
    '["All items are compatible", "Use cold water as recommended"]'::jsonb
),
(
    (SELECT id FROM public.laundry_sessions WHERE session_name = 'Mixed Load'),
    false, 'high',
    '["Temperature conflict detected", "Color bleeding risk"]'::jsonb,
    '["Separate light and dark items", "Use cold water to prevent damage"]'::jsonb
);

-- Update user coin balances based on transactions
UPDATE public.users SET coins = 40 WHERE id = '550e8400-e29b-41d4-a716-446655440001';
UPDATE public.users SET coins = 0 WHERE id = '550e8400-e29b-41d4-a716-446655440002';