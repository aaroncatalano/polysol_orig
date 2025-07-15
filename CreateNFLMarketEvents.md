# NFL Market Events Creation Guide

## Required Files

### Database Files
- `/supabase/migrations/create_nfl_markets.sql`
  - Creates market table entry
  - Sets up outcomes
  - Initializes volume tracking
  - Market ID format: `nfl_[away_team]_[home_team]_[date]`
    Example: `nfl_kc_sf_20250202` for Chiefs vs 49ers on September 2, 2025

### Frontend Files
- `/src/pages/SportsPage.tsx`
  - Displays NFL markets in sports section
  - Handles market filtering and sorting
  - Shows odds and volume data

- `/src/utils/sports.ts`
  - Contains NFL team data
  - Manages odds calculations
  - Handles market initialization

### Scripts
- `/scripts/add-sports-event.ts`
  - CLI tool for creating NFL events
  - Validates market data
  - Sets up initial volumes

### Example Usage

```bash
npm run add-sports-event -- \
  --type "NFL" \
  --homeTeam "San Francisco 49ers" \
  --awayTeam "Kansas City Chiefs" \
  --startTime "2025-02-02T23:30:00Z" \
  --endTime "2025-02-03T03:30:00Z" \
  --homeOdds 0.48 \
  --awayOdds 0.52 \
  --venue "Allegiant Stadium"
```

### Market ID Format
The market ID is automatically generated using this pattern:
```
nfl_[away_team]_[home_team]_[YYYYMMDD]
```

Example:
- Game: Chiefs at 49ers on September 2, 2025
- ID: `nfl_kc_sf_20250202`