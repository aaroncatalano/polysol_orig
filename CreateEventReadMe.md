# Event Creation Guide

## Overview
This guide outlines the procedures for creating new events on KingTradeMarket across different categories: Crypto, Sports, and Politics.

## General Requirements

1. Event Information
   - Title: Clear and concise
   - Description: Detailed explanation of the event
   - Category: Crypto, Sports, or Politics
   - Start Time: When betting opens
   - End Time: When betting closes
   - Resolution Source: Official source for outcome verification

2. Outcomes
   - At least two possible outcomes
   - Odds must sum to 1.0 (100%)
   - Clear resolution criteria

3. Market Rules
   - Resolution criteria
   - Data sources
   - Handling edge cases
   - Dispute resolution process

## Creating Events

### 1. Crypto Events

```bash
npm run create-market -- \
  --title "Bitcoin Price on Dec 31, 2025" \
  --description "What will be the price of Bitcoin (BTC) on December 31, 2025 at 00:00 UTC?" \
  --category crypto \
  --start-time "2024-03-26T00:00:00Z" \
  --end-time "2025-12-31T00:00:00Z" \
  --outcomes '[
    {"name": "$0 - $49,999", "odds": 0.05},
    {"name": "$50,000 - $74,999", "odds": 0.10},
    {"name": "$75,000 - $99,999", "odds": 0.15},
    {"name": "$100,000 - $124,999", "odds": 0.25},
    {"name": "$125,000 - $149,999", "odds": 0.20},
    {"name": "$150,000 - $174,999", "odds": 0.15},
    {"name": "$175,000+", "odds": 0.10}
  ]'
```

### 2. Sports Events

```bash
# NBA Game
npm run add-sports-event -- \
  --type "NBA" \
  --homeTeam "Lakers" \
  --awayTeam "Celtics" \
  --startTime "2024-04-10T19:00:00Z" \
  --endTime "2024-04-10T22:00:00Z" \
  --homeOdds 0.55 \
  --awayOdds 0.45 \
  --venue "Crypto.com Arena"

# EPL Match
npm run add-sports-event -- \
  --type "EPL" \
  --homeTeam "Manchester City" \
  --awayTeam "Arsenal" \
  --startTime "2024-04-14T15:30:00Z" \
  --endTime "2024-04-14T17:30:00Z" \
  --homeOdds 0.40 \
  --awayOdds 0.35 \
  --drawOdds 0.25 \
  --venue "Etihad Stadium"
```

### 3. Politics Events

```bash
npm run add-politics-event -- \
  --title "US Presidential Election 2024" \
  --description "Who will win the 2024 US Presidential Election?" \
  --startTime "2024-11-05T00:00:00Z" \
  --endTime "2024-11-06T00:00:00Z" \
  --outcomes '[
    {"name": "Candidate A", "odds": 0.48},
    {"name": "Candidate B", "odds": 0.52}
  ]'
```

## Templates

### 1. Crypto Event Template
```typescript
const CRYPTO_EVENT_TEMPLATE = {
  title: "Asset Price Event",
  description: "What will be the price of [ASSET] on [DATE] at [TIME] UTC?",
  category: "crypto",
  imageUrl: "https://images.unsplash.com/...",
  outcomes: [
    { name: "Range 1", odds: 0.XX },
    { name: "Range 2", odds: 0.XX },
    // Add more ranges
  ],
  rules: [
    "Price determined by [SOURCE]",
    "Price must be maintained for 1 hour",
    "All times in UTC",
    "Multiple price oracle sources used"
  ]
};
```

### 2. Sports Event Template
```typescript
const SPORTS_EVENT_TEMPLATE = {
  title: "[TEAM A] vs [TEAM B]",
  description: "[LEAGUE] game between [TEAM A] and [TEAM B]",
  category: "sports",
  imageUrl: "https://images.unsplash.com/...",
  startTime: "YYYY-MM-DDTHH:mm:ssZ",
  endTime: "YYYY-MM-DDTHH:mm:ssZ",
  venue: "[VENUE NAME]",
  outcomes: [
    { name: "[TEAM A]", odds: 0.XX },
    { name: "[TEAM B]", odds: 0.XX },
    { name: "Draw", odds: 0.XX } // For soccer/EPL
  ]
};
```

### 3. Politics Event Template
```typescript
const POLITICS_EVENT_TEMPLATE = {
  title: "[EVENT NAME]",
  description: "[Detailed description of the political event]",
  category: "politics",
  imageUrl: "https://images.unsplash.com/...",
  startTime: "YYYY-MM-DDTHH:mm:ssZ",
  endTime: "YYYY-MM-DDTHH:mm:ssZ",
  outcomes: [
    { name: "Outcome 1", odds: 0.XX },
    { name: "Outcome 2", odds: 0.XX }
  ],
  rules: [
    "Resolution based on [OFFICIAL SOURCE]",
    "Specific conditions for resolution",
    "Handling of edge cases"
  ]
};
```

## Validation Rules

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

## Best Practices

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

## Testing

Before creating a live event:

1. Verify all parameters
2. Test with sample data
3. Check resolution scenarios
4. Validate odds calculations
5. Review market rules

## Support

For technical support:
1. Check existing documentation
2. Review similar events
3. Contact dev team
4. Submit GitHub issue