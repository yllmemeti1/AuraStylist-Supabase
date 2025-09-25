-- Database Functions for Aura Stylist
-- These functions provide commonly used operations and calculations

-- Function to check if user has premium subscription
CREATE OR REPLACE FUNCTION is_premium_user(user_uuid UUID)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM public.subscriptions 
        WHERE user_id = user_uuid 
        AND status = 'active' 
        AND current_period_end > NOW()
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to get user's current coin balance
CREATE OR REPLACE FUNCTION get_user_coins(user_uuid UUID)
RETURNS INTEGER AS $$
DECLARE
    coin_balance INTEGER;
BEGIN
    SELECT coins INTO coin_balance 
    FROM public.users 
    WHERE id = user_uuid;
    
    RETURN COALESCE(coin_balance, 0);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to spend coins (with validation)
CREATE OR REPLACE FUNCTION spend_coins(user_uuid UUID, amount INTEGER, description TEXT DEFAULT 'Coin spend')
RETURNS BOOLEAN AS $$
DECLARE
    current_balance INTEGER;
BEGIN
    -- Get current balance
    SELECT coins INTO current_balance 
    FROM public.users 
    WHERE id = user_uuid;
    
    -- Check if user has enough coins
    IF current_balance < amount THEN
        RETURN FALSE;
    END IF;
    
    -- Deduct coins
    UPDATE public.users 
    SET coins = coins - amount 
    WHERE id = user_uuid;
    
    -- Record transaction
    INSERT INTO public.transactions (user_id, type, coins_amount, description, status)
    VALUES (user_uuid, 'coin_spend', amount, description, 'completed');
    
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to add coins (for purchases or rewards)
CREATE OR REPLACE FUNCTION add_coins(user_uuid UUID, amount INTEGER, description TEXT DEFAULT 'Coin add')
RETURNS VOID AS $$
BEGIN
    -- Add coins
    UPDATE public.users 
    SET coins = coins + amount 
    WHERE id = user_uuid;
    
    -- Record transaction
    INSERT INTO public.transactions (user_id, type, coins_amount, description, status)
    VALUES (user_uuid, 'coin_purchase', amount, description, 'completed');
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to calculate user's style statistics
CREATE OR REPLACE FUNCTION get_user_style_stats(user_uuid UUID, days_back INTEGER DEFAULT 30)
RETURNS JSON AS $$
DECLARE
    stats JSON;
BEGIN
    SELECT json_build_object(
        'total_ratings', COUNT(*),
        'average_score', ROUND(AVG(overall_score), 1),
        'average_combination', ROUND(AVG(combination_score), 1),
        'average_weather', ROUND(AVG(weather_compatibility_score), 1),
        'average_harmony', ROUND(AVG(style_harmony_score), 1),
        'best_score', MAX(overall_score),
        'improvement_trend', 
            CASE 
                WHEN COUNT(*) < 2 THEN 0
                ELSE ROUND(
                    (AVG(CASE WHEN created_at >= NOW() - INTERVAL '7 days' THEN overall_score END) - 
                     AVG(CASE WHEN created_at < NOW() - INTERVAL '7 days' THEN overall_score END)), 1
                )
            END
    ) INTO stats
    FROM public.look_ratings 
    WHERE user_id = user_uuid 
    AND created_at >= NOW() - INTERVAL concat(days_back, ' days');
    
    RETURN stats;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to get laundry session recommendations
CREATE OR REPLACE FUNCTION get_laundry_recommendations(user_uuid UUID)
RETURNS JSON AS $$
DECLARE
    recommendations JSON;
BEGIN
    WITH user_history AS (
        SELECT 
            water_temperature,
            wash_cycle,
            COUNT(*) as usage_count
        FROM public.laundry_sessions 
        WHERE user_id = user_uuid 
        AND status = 'completed'
        AND created_at >= NOW() - INTERVAL '90 days'
        GROUP BY water_temperature, wash_cycle
    ),
    preferred_settings AS (
        SELECT 
            water_temperature,
            wash_cycle,
            ROW_NUMBER() OVER (ORDER BY usage_count DESC) as rank
        FROM user_history
    )
    SELECT json_build_object(
        'preferred_temperature', 
            (SELECT water_temperature FROM preferred_settings WHERE rank = 1),
        'preferred_cycle', 
            (SELECT wash_cycle FROM preferred_settings WHERE rank = 1),
        'eco_friendly_tip', 
            CASE 
                WHEN (SELECT water_temperature FROM preferred_settings WHERE rank = 1) = 'hot' 
                THEN 'Consider using cold water to save energy and protect fabrics'
                ELSE 'Great job using energy-efficient settings!'
            END
    ) INTO recommendations;
    
    RETURN recommendations;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to check care label compatibility
CREATE OR REPLACE FUNCTION check_item_compatibility(session_uuid UUID, new_item_care JSONB)
RETURNS JSON AS $$
DECLARE
    compatibility_result JSON;
    existing_items RECORD;
    warnings TEXT[] := '{}';
    compatible BOOLEAN := TRUE;
BEGIN
    -- Check against existing items in the session
    FOR existing_items IN 
        SELECT care_instructions, item_type, fabric_type 
        FROM public.laundry_items 
        WHERE session_id = session_uuid
    LOOP
        -- Check temperature compatibility
        IF (new_item_care->>'max_temp')::INTEGER < (existing_items.care_instructions->>'max_temp')::INTEGER THEN
            warnings := array_append(warnings, 'Temperature conflict detected - use lower temperature');
            compatible := FALSE;
        END IF;
        
        -- Check bleach compatibility
        IF (new_item_care->>'bleach_safe')::BOOLEAN = FALSE AND 
           (existing_items.care_instructions->>'bleach_safe')::BOOLEAN = TRUE THEN
            warnings := array_append(warnings, 'Cannot use bleach due to mixed items');
        END IF;
        
        -- Check fabric softener compatibility
        IF existing_items.fabric_type = 'athletic' AND (new_item_care->>'fabric_softener_safe')::BOOLEAN = TRUE THEN
            warnings := array_append(warnings, 'Avoid fabric softener with athletic wear');
        END IF;
    END LOOP;
    
    SELECT json_build_object(
        'compatible', compatible,
        'warnings', warnings,
        'risk_level', 
            CASE 
                WHEN array_length(warnings, 1) = 0 THEN 'low'
                WHEN array_length(warnings, 1) <= 2 THEN 'medium'
                ELSE 'high'
            END
    ) INTO compatibility_result;
    
    RETURN compatibility_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to update user rating counts
CREATE OR REPLACE FUNCTION update_user_rating_count()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE public.users 
        SET total_ratings = total_ratings + 1 
        WHERE id = NEW.user_id;
        RETURN NEW;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE public.users 
        SET total_ratings = total_ratings - 1 
        WHERE id = OLD.user_id;
        RETURN OLD;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- Function to update user laundry scan count
CREATE OR REPLACE FUNCTION update_user_laundry_count()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE public.users 
        SET total_laundry_scans = total_laundry_scans + 1 
        WHERE id = NEW.user_id;
        RETURN NEW;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE public.users 
        SET total_laundry_scans = total_laundry_scans - 1 
        WHERE id = OLD.user_id;
        RETURN OLD;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- Create triggers to automatically update user counts
CREATE TRIGGER trigger_update_rating_count
    AFTER INSERT OR DELETE ON public.look_ratings
    FOR EACH ROW EXECUTE FUNCTION update_user_rating_count();

CREATE TRIGGER trigger_update_laundry_count
    AFTER INSERT OR DELETE ON public.laundry_items
    FOR EACH ROW EXECUTE FUNCTION update_user_laundry_count();