# TruthBazaar 🏪

**Decentralized Prediction Marketplace**

TruthBazaar is a peer-to-peer trading platform for future event outcomes, built on Stacks blockchain. Trade predictions like commodities in a trustless, transparent marketplace where truth becomes profit.

## Overview

TruthBazaar transforms prediction markets into a traditional bazaar experience - merchants create listings for future events, traders place their bets, and everyone profits from accurate predictions. No intermediaries, no manipulation, just pure market dynamics.

## Key Features

- **🏪 Listing Creation**: Merchants can list any future event for trading
- **📈 P2P Trading**: Direct peer-to-peer trading of prediction outcomes  
- **💰 Dynamic Pricing**: Real-time price discovery based on trading volume
- **🎯 Automated Settlement**: Winners automatically withdraw proportional earnings
- **⚡ Bitcoin Security**: Built on Stacks for maximum security
- **💎 Low Fees**: Only 2% commission on earnings

## How It Works

### 1. Create Listings
```clarity
(create-listing "Will Tesla stock hit $300 by Q4?" 
                "TSLA price prediction market" 
                block-height-q4 
                "stocks")
```

### 2. Place Trades
```clarity
(place-trade listing-id u1 u2000000) ;; Trade 2 STX on TRUE
(place-trade listing-id u0 u1000000) ;; Trade 1 STX on FALSE
```

### 3. Finalize & Withdraw
```clarity
(finalize-listing listing-id u1)  ;; Merchant finalizes as TRUE
(withdraw-earnings listing-id)    ;; Winners withdraw proportional earnings
```

## Contract Functions

### Public Functions

| Function | Description |
|----------|-------------|
| `create-listing` | Create a new prediction listing |
| `place-trade` | Trade on TRUE (u1) or FALSE (u0) outcomes |
| `finalize-listing` | Finalize listing result (merchant only) |
| `withdraw-earnings` | Withdraw winnings from finalized listings |

### Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-listing-info` | Get complete listing details |
| `get-trader-record` | Check trader's volume in a listing |
| `get-listing-prices` | Get current TRUE/FALSE prices |
| `get-potential-earnings` | Calculate potential winnings |
| `has-withdrawn-earnings` | Check if trader withdrew earnings |

## Trading Lifecycle

1. **Listing**: Merchant creates prediction listing with question, details, close time, and category
2. **Trading**: Traders place STX on TRUE or FALSE until close block height
3. **Finalization**: Merchant finalizes with actual outcome after close time
4. **Withdrawal**: Winners withdraw proportional share of total pool (minus 2% commission)

## Economics

- **Entry**: Pay STX to trade on outcomes
- **Winning**: Receive proportional share of losing side's STX
- **Commission**: 2% platform fee on earnings
- **Formula**: `earnings = (trader_volume / winning_pool) * total_pool * 0.98`

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u301 | `ERR_ACCESS_DENIED` | Not authorized for this action |
| u302 | `ERR_LISTING_NOT_FOUND` | Listing doesn't exist |
| u303 | `ERR_TRADING_CLOSED` | Trading period has ended |
| u304 | `ERR_TRADING_ACTIVE` | Trading still ongoing |
| u305 | `ERR_BALANCE_TOO_LOW` | Insufficient STX balance |
| u306 | `ERR_INVALID_SIDE` | Invalid side (must be 0 or 1) |
| u307 | `ERR_LISTING_FINALIZED` | Listing already finalized |
| u308 | `ERR_NO_TRADE_RECORD` | No trades in this listing |

## Usage Examples

### Create a Crypto Listing
```clarity
(create-listing 
  "Bitcoin above $80k by year end?" 
  "BTC price prediction for 2024" 
  u850000 
  "cryptocurrency")
```

### Place Trades
```clarity
;; Trade 3 STX on TRUE
(place-trade u1 u1 u3000000)

;; Trade 1.5 STX on FALSE  
(place-trade u1 u0 u1500000)
```

### Check Listing Status
```clarity
;; Get listing info
(get-listing-info u1)

;; Check current prices
(get-listing-prices u1)

;; See your trading record
(get-trader-record u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1)
```

## Marketplace Categories

- **📊 Stocks & Finance**: Stock prices, market indices, economic indicators
- **🏈 Sports**: Game outcomes, tournament winners, player statistics  
- **🗳️ Politics**: Election results, policy decisions, approval ratings
- **🪙 Cryptocurrency**: Price movements, adoption metrics, protocol upgrades
- **🎬 Entertainment**: Award shows, box office results, streaming metrics
- **🌍 Current Events**: News outcomes, weather predictions, social trends

## Security Considerations

- Listings can only be finalized by their merchants
- STX is held in contract until listing finalization
- No external dependencies or price feeds required
- All state changes are atomic and verifiable on-chain

## Development

Built with Clarity smart contracts on Stacks blockchain. The contract emphasizes simplicity, security, and gas efficiency while providing comprehensive prediction marketplace functionality.

## Comparison to Traditional Markets
