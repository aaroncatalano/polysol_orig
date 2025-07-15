# PolySolMarkets

A decentralized prediction market platform built on Solana.

## Scripts

### Event Management

- `scripts/add-sports-event.ts`: Create new sports events
- `scripts/add-politics-event.ts`: Create new politics events
- `scripts/test-politics-wager.ts`: Test wager placement on politics events

### Usage Examples

1. Add a new sports event:
```bash
npm run add-sports-event -- \
  --type "NBA" \
  --homeTeam "Lakers" \
  --awayTeam "Celtics" \
  --startTime "2024-03-20T19:00:00Z" \
  --endTime "2024-03-20T22:00:00Z" \
  --homeOdds 0.55 \
  --awayOdds 0.45 \
  --venue "Crypto.com Arena"
```

2. Add a new politics event:
```bash
npm run add-politics-event -- \
  --title "US Presidential Election 2024" \
  --description "Who will win the 2024 US Presidential Election?" \
  --startTime "2024-11-05T00:00:00Z" \
  --endTime "2024-11-06T00:00:00Z" \
  --outcomes '[{"name":"Candidate A","odds":0.48},{"name":"Candidate B","odds":0.52}]'
```

3. Test a politics wager:
```bash
npm run test-politics-wager
```

## Market Resolution

Markets automatically resolve 20 minutes after their end time. This delay allows for:
- Final result confirmation
- Oracle data verification
- Processing of all last-minute trades

## Developer Fees

A 4% fee is collected on all wagers and sent to the developer wallet:
`A7GZMJLFzGSPn1nYHsGhLbU5pby4q96AessVHn5qVXFZ`