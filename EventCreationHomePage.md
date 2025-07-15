# Event Creation Guide

## Overview
This guide outlines the procedures for creating and managing events on KingTradeMarket across different categories: Crypto, Sports, and Politics.

## 1. Market Creation Process

### Prerequisites
- Admin wallet access
- Market details prepared:
  - Title and description
  - Start and end times
  - Outcomes with odds (must sum to 1.0)
  - Initial volume data
  - Resolution criteria

### Creating a New Market

1. **Using CLI Commands**

```bash
# Create a new market
npm run create-market -- \
  --title "Market Title" \
  --description "Detailed description" \
  --category "sports|crypto|politics" \
  --start-time "2025-03-26T00:00:00Z" \
  --end-time "2025-12-31T00:00:00Z" \
  --outcomes '[{"name":"Outcome 1","odds":0.60},{"name":"Outcome 2","odds":0.40}]'
```

2. **Category-Specific Commands**

```bash
# Sports Event (NBA Game)
npm run add-sports-event -- \
  --type "NBA" \
  --homeTeam "Lakers" \
  --awayTeam "Celtics" \
  --startTime "2025-03-20T19:00:00Z" \
  --endTime "2025-03-20T22:00:00Z" \
  --homeOdds 0.55 \
  --awayOdds 0.45 \
  --venue "Crypto.com Arena"

# Crypto Price Event
npm run create-market -- \
  --title "Bitcoin Price on Dec 31, 2025" \
  --description "What will be the price of Bitcoin (BTC) on December 31, 2025?" \
  --category crypto \
  --start-time "2025-03-26T00:00:00Z" \
  --end-time "2025-12-31T00:00:00Z" \
  --outcomes '[
    {"name":"$0-$49,999","odds":0.05},
    {"name":"$50,000-$74,999","odds":0.10},
    {"name":"$75,000-$99,999","odds":0.15},
    {"name":"$100,000-$124,999","odds":0.25},
    {"name":"$125,000-$149,999","odds":0.20},
    {"name":"$150,000-$174,999","odds":0.15},
    {"name":"$175,000+","odds":0.10}
  ]'

# Politics Event
npm run add-politics-event -- \
  --title "US Presidential Election 2024" \
  --description "Who will win the 2024 US Presidential Election?" \
  --startTime "2024-11-05T00:00:00Z" \
  --endTime "2024-11-06T00:00:00Z" \
  --outcomes '[{"name":"Candidate A","odds":0.48},{"name":"Candidate B","odds":0.52}]'
```

## 2. Volume Initialization

### Setting Initial Volume

```sql
-- Initialize market volume
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = 'Outcome A' THEN 1000000
      WHEN o.name = 'Outcome B' THEN 750000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Market Title'
)
INSERT INTO bets (
  market_id,
  outcome_id,
  amount,
  shares,
  entry_price,
  status,
  transaction_hash
)
SELECT
  market_id,
  outcome_id,
  volume,
  volume,
  1.0,
  'active',
  'initial_volume_' || outcome_id
FROM volume_data
WHERE volume > 0;
```

### Updating Market Volume

```sql
-- Update market volume
UPDATE markets
SET volume = (
  SELECT COALESCE(SUM(amount), 0)
  FROM bets
  WHERE market_id = markets.id
  AND status = 'active'
)
WHERE title = 'Market Title';
```

## 3. Database Schema Updates

### Creating New Market

```sql
-- Create market
INSERT INTO markets (
  title,
  description,
  category,
  start_time,
  end_time,
  status,
  volume
)
VALUES (
  'Market Title',
  'Market Description',
  'category',
  '2025-03-26T00:00:00Z',
  '2025-12-31T00:00:00Z',
  'active',
  0
)
RETURNING id;

-- Add outcomes
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
VALUES
  ('market_id', 'Outcome A', 0.60, 'active'),
  ('market_id', 'Outcome B', 0.40, 'active');
```

### Adding Indexes

```sql
-- Add indexes for better performance
CREATE INDEX IF NOT EXISTS idx_markets_category_status 
ON markets (category, status);

CREATE INDEX IF NOT EXISTS idx_outcomes_market_name 
ON outcomes (market_id, name);

CREATE INDEX IF NOT EXISTS idx_bets_market_volume 
ON bets (market_id, status, amount) 
WHERE status = 'active';
```

## 4. Market ID Generation

### Automatic ID Generation

The system automatically generates UUIDs for new markets. Example pattern:

```sql
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

ALTER TABLE markets 
ALTER COLUMN id SET DEFAULT uuid_generate_v4();
```

### Manual ID Assignment

If needed, you can specify a custom ID:

```sql
INSERT INTO markets (
  id,
  title,
  description,
  category,
  start_time,
  end_time,
  status
)
VALUES (
  'custom-id-here',
  'Market Title',
  'Description',
  'category',
  '2025-03-26T00:00:00Z',
  '2025-12-31T00:00:00Z',
  'active'
);
```

## 5. Validation Rules

1. Title & Description
   - Title: 3-100 characters
   - Description: 10-500 characters
   - No special characters except basic punctuation

2. Dates
   - Start time must be in the future
   - End time must be after start time
   - Valid ISO 8601 format

3. Odds
   - Must be between 0 and 1
   - Sum must equal 1.0
   - Maximum 4 decimal places

4. Categories
   - Must be one of: "crypto", "sports", "politics"
   - Case sensitive

## 6. Best Practices

1. Event Creation
   - Use clear, unambiguous titles
   - Provide detailed descriptions
   - Include all relevant rules
   - Set reasonable timeframes

2. Outcome Definition
   - Clear, mutually exclusive outcomes
   - Reasonable odds distribution
   - Cover all possible scenarios

3. Resolution Criteria
   - Use reliable data sources
   - Define clear resolution rules
   - Document edge cases

4. Market Management
   - Monitor market activity
   - Update odds as needed
   - Respond to user queries
   - Document all changes

## 7. Testing

Before creating a live event:

1. Verify all parameters
2. Test with sample data
3. Check resolution scenarios
4. Validate odds calculations
5. Review market rules

## 8. Support

For technical support:
1. Check existing documentation
2. Review similar events
3. Contact dev team
4. Submit GitHub issue

## 9. Common Issues and Solutions

1. Volume Not Updating
```sql
-- Fix market volume
UPDATE markets m
SET volume = (
  SELECT COALESCE(SUM(amount), 0)
  FROM bets b
  WHERE b.market_id = m.id
  AND b.status = 'active'
);
```

2. Missing Market ID
```sql
-- Find market by title
SELECT id, title, status 
FROM markets 
WHERE title = 'Market Title';
```

3. Invalid Odds
```sql
-- Verify odds sum to 1.0
SELECT 
  market_id,
  SUM(odds) as total_odds
FROM outcomes
GROUP BY market_id
HAVING ABS(SUM(odds) - 1.0) > 0.0001;
```

## 10. Monitoring and Maintenance

1. Volume Tracking
```sql
-- Track volume changes
CREATE OR REPLACE FUNCTION update_market_volume()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE markets
  SET 
    volume = (
      SELECT COALESCE(SUM(amount), 0)
      FROM bets
      WHERE market_id = NEW.market_id
      AND status = 'active'
    ),
    updated_at = now()
  WHERE id = NEW.market_id;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_market_volume_trigger
  AFTER INSERT OR UPDATE OR DELETE ON bets
  FOR EACH ROW
  EXECUTE FUNCTION update_market_volume();
```

2. Market Status Updates
```sql
-- Update expired markets
UPDATE markets
SET status = 'expired'
WHERE status = 'active'
AND end_time < now();
```

3. Audit Logging
```sql
-- Log market changes
INSERT INTO audit_logs (
  action,
  entity_type,
  entity_id,
  metadata
)
VALUES (
  'MARKET_UPDATE',
  'markets',
  market_id,
  jsonb_build_object(
    'field', 'volume',
    'old_value', old_volume,
    'new_value', new_volume,
    'timestamp', now()
  )
);
```