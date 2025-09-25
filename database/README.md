# Aura Stylist Database Design

## Overview

This database design supports a comprehensive AI-powered personal stylist and laundry assistant app. The schema is optimized for Supabase with PostgreSQL and includes Row Level Security (RLS) policies for data protection.

## Core Features Supported

### 1. User Management & Authentication
- User profiles with preferences and app-specific data
- Subscription management (premium monthly/yearly)
- Coin-based microtransaction system
- Comprehensive user preferences and settings

### 2. AI Look Rating System
- Outfit photo analysis with multiple scoring dimensions
- Weather compatibility assessment
- Style harmony evaluation
- Personalized improvement suggestions (premium feature)
- Rating history with filtering and search capabilities

### 3. AI Laundry Assistant
- Care label scanning and analysis
- Washing machine setting recommendations
- Compatibility checking between items
- Session-based laundry management
- Fabric and care instruction tracking

### 4. Monetization System
- Subscription tiers with feature gating
- Coin purchases and spending tracking
- Transaction history and payment processing
- Premium feature access control

## Database Structure

### Core Tables

#### `users`
Extends Supabase auth.users with app-specific data
- Profile information and preferences
- Coin balance and usage statistics
- Onboarding progress tracking
- Style preferences and location data

#### `subscriptions`
Manages premium subscription status
- Subscription type and billing cycle
- Active/cancelled/expired status tracking
- Trial period management
- Integration with Stripe for payments

#### `look_ratings`
Stores AI analysis results for outfit photos
- Multi-dimensional scoring (combination, weather, style harmony)
- Context data (weather, occasion, season)
- Detected items and color analysis
- Premium suggestions and alternatives
- User engagement tracking (saved, shared, feedback)

#### `laundry_sessions`
Groups laundry items into washing sessions
- Washing machine settings and recommendations
- Session progress tracking
- Energy efficiency scoring
- Duration estimation and actual timing

#### `laundry_items`
Individual clothing items within laundry sessions
- Care label analysis results
- Fabric type and care instruction parsing
- Compatibility flags and warnings
- User confirmations and notes

### Supporting Tables

#### `compatibility_checks`
Automated analysis of mixed laundry loads
- Risk assessment and warnings
- Temperature and chemical conflicts
- Fabric compatibility analysis
- Recommendations for safe washing

#### `transactions`
Financial transaction tracking
- Coin purchases and spending
- Subscription payments
- Payment method and status tracking
- Stripe integration data

#### `user_preferences`
Detailed app configuration settings
- Rating and laundry preferences
- Notification settings
- Privacy and data sharing controls
- Default washing preferences

#### `feedback`
User feedback on AI analysis quality
- Rating accuracy assessment
- Suggestion quality evaluation
- Help improve AI models
- Community feedback aggregation

#### `style_insights`
Periodic analysis of user style evolution
- Style trend tracking over time
- Improvement area identification
- Seasonal recommendations
- Achievement tracking

## Security Features

### Row Level Security (RLS)
- All tables have RLS enabled
- Users can only access their own data
- Policies prevent data leakage between users
- Admin functions use SECURITY DEFINER

### Data Privacy
- Sensitive payment data stored securely
- Image URLs reference Supabase Storage with proper access controls
- Personal data is encrypted and access-controlled
- GDPR-compliant data handling

## Performance Optimizations

### Indexing Strategy
- Primary indexes on user_id for all user-related tables
- Composite indexes for common query patterns
- Performance indexes on frequently filtered columns
- Time-based indexes for historical data queries

### Query Optimization
- Materialized views for complex analytics
- Efficient JSON operations for metadata
- Optimized triggers for count maintenance
- Proper foreign key relationships

## Database Functions

### User Management
- `is_premium_user()` - Check subscription status
- `get_user_coins()` - Get current coin balance
- `spend_coins()` - Validated coin spending
- `add_coins()` - Coin purchase processing

### Analytics
- `get_user_style_stats()` - Style performance metrics
- `get_laundry_recommendations()` - Personalized settings
- `check_item_compatibility()` - Real-time compatibility check

### Automation
- Automatic user count updates (ratings, laundry scans)
- Updated timestamp maintenance
- Subscription status tracking

## Useful Views

### `user_dashboard`
Complete user overview with subscription status and recent performance

### `rating_history`
Enhanced rating data with computed categories and time periods

### `laundry_session_details`
Comprehensive session data with item summaries and computed metrics

### `user_style_insights`
Style analysis with trends and improvement tracking

### `premium_analytics`
Subscription metrics for business intelligence

### `care_label_insights`
Fabric care patterns and statistics

## Setup Instructions

1. **Install Schema**
   ```sql
   -- Run in order:
   \i schema.sql
   \i rls_policies.sql
   \i functions.sql
   \i views.sql
   ```

2. **Load Sample Data** (Development only)
   ```sql
   \i sample_data.sql
   ```

3. **Configure Supabase Storage**
   - Create buckets for outfit photos: `make-f2a1455e-outfits`
   - Create buckets for care labels: `make-f2a1455e-care-labels`
   - Set appropriate storage policies

4. **Environment Variables**
   - Configure Stripe keys for payments
   - Set up any external AI service API keys
   - Configure email service for notifications

## Migration Strategy

For production deployments:
1. Apply schema changes during maintenance windows
2. Use database migrations for version control
3. Backup data before major changes
4. Test migrations in staging environment
5. Monitor performance after deployment

## Monitoring & Maintenance

### Performance Monitoring
- Track query performance on high-traffic tables
- Monitor index usage and effectiveness
- Watch for N+1 query patterns in application code
- Regular VACUUM and ANALYZE operations

### Data Maintenance
- Archive old ratings and sessions (>1 year)
- Clean up expired subscription records
- Prune old transaction logs
- Monitor storage usage for images

### Security Auditing
- Regular RLS policy review
- Access pattern analysis
- Data export compliance checks
- Payment security monitoring

## Integration Points

### Supabase Features
- Real-time subscriptions for live updates
- Storage for outfit photos and care labels
- Auth integration with user profiles
- Edge functions for AI processing

### External Services
- Stripe for payment processing
- AI services for image analysis
- Weather APIs for compatibility checking
- Email services for notifications

## Backup & Recovery

### Backup Strategy
- Daily automated backups of complete database
- Point-in-time recovery capabilities
- Separate backup of Supabase Storage buckets
- Regular backup restoration testing

### Disaster Recovery
- Multi-region backup storage
- Database replication for high availability
- Recovery time objectives (RTO) planning
- Business continuity procedures

This database design provides a solid foundation for the Aura Stylist app while maintaining security, performance, and scalability for future growth.