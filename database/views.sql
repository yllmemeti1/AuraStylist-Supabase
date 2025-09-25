-- Database Views for Aura Stylist
-- These views provide convenient access to commonly needed data combinations

-- View for user dashboard data
CREATE OR REPLACE VIEW user_dashboard AS
SELECT 
    u.id,
    u.full_name,
    u.avatar_url,
    u.coins,
    u.total_ratings,
    u.total_laundry_scans,
    u.preferred_style,
    CASE 
        WHEN s.status = 'active' AND s.current_period_end > NOW() THEN TRUE 
        ELSE FALSE 
    END as is_premium,
    s.subscription_type,
    s.current_period_end as premium_expires_at,
    COALESCE(recent_stats.avg_score, 0) as recent_avg_score,
    COALESCE(recent_stats.rating_count, 0) as recent_rating_count
FROM public.users u
LEFT JOIN public.subscriptions s ON u.id = s.user_id AND s.status = 'active'
LEFT JOIN (
    SELECT 
        user_id,
        ROUND(AVG(overall_score), 1) as avg_score,
        COUNT(*) as rating_count
    FROM public.look_ratings 
    WHERE created_at >= NOW() - INTERVAL '30 days'
    GROUP BY user_id
) recent_stats ON u.id = recent_stats.user_id;

-- View for rating history with enhanced data
CREATE OR REPLACE VIEW rating_history AS
SELECT 
    lr.id,
    lr.user_id,
    lr.image_url,
    lr.overall_score,
    lr.combination_score,
    lr.weather_compatibility_score,
    lr.style_harmony_score,
    lr.weather_condition,
    lr.temperature_range,
    lr.occasion,
    lr.season,
    lr.detected_items,
    lr.color_palette,
    lr.style_tags,
    lr.suggestions,
    lr.user_feedback,
    lr.saved,
    lr.shared,
    lr.created_at,
    -- Add some computed fields
    CASE 
        WHEN lr.overall_score >= 90 THEN 'Excellent'
        WHEN lr.overall_score >= 80 THEN 'Great'
        WHEN lr.overall_score >= 70 THEN 'Good'
        WHEN lr.overall_score >= 60 THEN 'Fair'
        ELSE 'Needs Improvement'
    END as score_category,
    CASE 
        WHEN lr.created_at >= NOW() - INTERVAL '7 days' THEN 'This Week'
        WHEN lr.created_at >= NOW() - INTERVAL '30 days' THEN 'This Month'
        WHEN lr.created_at >= NOW() - INTERVAL '90 days' THEN 'Last 3 Months'
        ELSE 'Older'
    END as time_period
FROM public.look_ratings lr;

-- View for laundry session details
CREATE OR REPLACE VIEW laundry_session_details AS
SELECT 
    ls.id,
    ls.user_id,
    ls.session_name,
    ls.water_temperature,
    ls.wash_cycle,
    ls.spin_speed,
    ls.detergent_type,
    ls.fabric_softener,
    ls.bleach_safe,
    ls.total_items,
    ls.estimated_duration,
    ls.water_usage_estimate,
    ls.energy_efficiency_score,
    ls.status,
    ls.started_at,
    ls.completed_at,
    ls.created_at,
    -- Add computed duration
    CASE 
        WHEN ls.completed_at IS NOT NULL AND ls.started_at IS NOT NULL 
        THEN EXTRACT(EPOCH FROM (ls.completed_at - ls.started_at))/60 
        ELSE NULL 
    END as actual_duration_minutes,
    -- Add item summary
    COALESCE(item_summary.fabric_types, '[]'::jsonb) as fabric_types,
    COALESCE(item_summary.color_categories, '[]'::jsonb) as color_categories,
    COALESCE(item_summary.risk_items, 0) as high_risk_items
FROM public.laundry_sessions ls
LEFT JOIN (
    SELECT 
        session_id,
        jsonb_agg(DISTINCT fabric_type) as fabric_types,
        jsonb_agg(DISTINCT color_category) as color_categories,
        COUNT(CASE WHEN compatible_with_session = FALSE THEN 1 END) as risk_items
    FROM public.laundry_items 
    GROUP BY session_id
) item_summary ON ls.id = item_summary.session_id;

-- View for user style insights
CREATE OR REPLACE VIEW user_style_insights AS
SELECT 
    u.id as user_id,
    u.full_name,
    u.preferred_style,
    stats.total_ratings,
    stats.avg_overall_score,
    stats.avg_combination_score,
    stats.avg_weather_score,
    stats.avg_harmony_score,
    stats.best_score,
    stats.most_common_occasion,
    stats.dominant_colors,
    stats.style_consistency,
    trend.score_trend,
    trend.improvement_rate
FROM public.users u
LEFT JOIN (
    SELECT 
        user_id,
        COUNT(*) as total_ratings,
        ROUND(AVG(overall_score), 1) as avg_overall_score,
        ROUND(AVG(combination_score), 1) as avg_combination_score,
        ROUND(AVG(weather_compatibility_score), 1) as avg_weather_score,
        ROUND(AVG(style_harmony_score), 1) as avg_harmony_score,
        MAX(overall_score) as best_score,
        MODE() WITHIN GROUP (ORDER BY occasion) as most_common_occasion,
        MODE() WITHIN GROUP (ORDER BY color_palette) as dominant_colors,
        ROUND(STDDEV(overall_score), 1) as style_consistency
    FROM public.look_ratings 
    WHERE created_at >= NOW() - INTERVAL '90 days'
    GROUP BY user_id
) stats ON u.id = stats.user_id
LEFT JOIN (
    SELECT 
        user_id,
        CASE 
            WHEN COUNT(*) >= 4 THEN
                ROUND((
                    AVG(CASE WHEN created_at >= NOW() - INTERVAL '14 days' THEN overall_score END) - 
                    AVG(CASE WHEN created_at < NOW() - INTERVAL '14 days' THEN overall_score END)
                ), 1)
            ELSE 0
        END as score_trend,
        CASE 
            WHEN COUNT(*) >= 4 AND 
                 AVG(CASE WHEN created_at >= NOW() - INTERVAL '14 days' THEN overall_score END) > 
                 AVG(CASE WHEN created_at < NOW() - INTERVAL '14 days' THEN overall_score END)
            THEN 'Improving'
            WHEN COUNT(*) >= 4 AND 
                 AVG(CASE WHEN created_at >= NOW() - INTERVAL '14 days' THEN overall_score END) < 
                 AVG(CASE WHEN created_at < NOW() - INTERVAL '14 days' THEN overall_score END)
            THEN 'Declining'
            ELSE 'Stable'
        END as improvement_rate
    FROM public.look_ratings 
    WHERE created_at >= NOW() - INTERVAL '30 days'
    GROUP BY user_id
) trend ON u.id = trend.user_id;

-- View for premium analytics
CREATE OR REPLACE VIEW premium_analytics AS
SELECT 
    DATE_TRUNC('month', s.created_at) as month,
    COUNT(*) as new_subscriptions,
    COUNT(CASE WHEN s.status = 'active' THEN 1 END) as active_subscriptions,
    COUNT(CASE WHEN s.subscription_type = 'premium_monthly' THEN 1 END) as monthly_subs,
    COUNT(CASE WHEN s.subscription_type = 'premium_yearly' THEN 1 END) as yearly_subs,
    AVG(EXTRACT(EPOCH FROM (s.current_period_end - s.current_period_start))/86400) as avg_subscription_days
FROM public.subscriptions s
GROUP BY DATE_TRUNC('month', s.created_at)
ORDER BY month DESC;

-- View for laundry care insights
CREATE OR REPLACE VIEW care_label_insights AS
SELECT 
    fabric_type,
    COUNT(*) as item_count,
    AVG(wash_temperature_max) as avg_max_temp,
    COUNT(CASE WHEN tumble_dry_safe = TRUE THEN 1 END) * 100.0 / COUNT(*) as tumble_dry_percentage,
    COUNT(CASE WHEN iron_safe = TRUE THEN 1 END) * 100.0 / COUNT(*) as iron_safe_percentage,
    COUNT(CASE WHEN dry_clean_only = TRUE THEN 1 END) * 100.0 / COUNT(*) as dry_clean_percentage,
    COUNT(CASE WHEN bleach_safe = TRUE THEN 1 END) * 100.0 / COUNT(*) as bleach_safe_percentage,
    MODE() WITHIN GROUP (ORDER BY color_category) as most_common_color
FROM public.laundry_items
WHERE created_at >= NOW() - INTERVAL '90 days'
GROUP BY fabric_type
HAVING COUNT(*) >= 5
ORDER BY item_count DESC;