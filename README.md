# InvestmentTracker

A cross-platform investment tracking application built with Swift and SwiftUI for iOS 17+ and macOS 14+. Track stocks, ETFs, and cryptocurrency in a unified portfolio with real-time prices, technical analysis, and personalized DCA investment recommendations.

## Features

- **Real-time Portfolio Tracking** - Live price updates for stocks, ETFs, and crypto
- **Interactive Dashboard** - Portfolio summary, ticker grid with LazyVGrid, pull-to-refresh
- **Ticker Detail View** - Price charts (Swift Charts), technical indicators (RSI, SMA, EMA, MACD, Bollinger Bands), sentiment analysis, and news
- **Investment Plan Calculator** - Dollar-cost averaging recommendations based on configurable monthly budget ($230 default)
- **Investment Advisor** - Automated weekly top picks with scoring based on valuation, momentum, allocation gaps, and volatility
- **Add/Edit/Remove Tickers** - Search with debounced API calls, duplicate checking, asset type configuration
- **Cross-platform** - iOS (iPhone) and macOS with adaptive layouts
- **Dark Mode** - Full dark mode support with adjusted cream tones
- **Haptic Feedback** - Tactile responses on iOS interactions

## Default Tickers

| Ticker | Name | Type |
|--------|------|------|
| ADBE.US | Adobe Inc. | Stock |
| GOOGL.US | Alphabet Inc. | Stock |
| CNDX.UK | NASDAQ 100 ETF | ETF |
| NVO.US | Novo Nordisk | Stock |
| SPY5.UK | S&P 500 ETF | ETF |
| SFM.US | Sprouts Farmers Market | Stock |
| AMD.US | AMD Inc. | Stock |
| BTC | Bitcoin | Crypto |
| NVDA.US | NVIDIA Corp. | Stock |
| ETH | Ethereum | Crypto |
| AMZN.US | Amazon.com | Stock |
| LLY.US | Eli Lilly | Stock |
| META.US | Meta Platforms | Stock |

## Architecture

```
InvestmentTracker/
├── Models/
│   ├── AssetType.swift          # Asset types, sentiment, default tickers
│   ├── PortfolioItem.swift      # SwiftData model for portfolio holdings
│   ├── MarketData.swift         # Market data, price points, technical indicators, news
│   └── InvestmentPlan.swift     # DCA plan, recommendations, schedule
├── ViewModels/
│   ├── DashboardViewModel.swift      # Portfolio loading, price refresh, filtering
│   ├── TickerDetailViewModel.swift   # Charts, technical analysis, news
│   ├── InvestmentPlanViewModel.swift  # DCA calculator, recommendation generation
│   └── AddTickerViewModel.swift      # Ticker search, validation, adding
├── Views/
│   ├── Dashboard/
│   │   └── DashboardView.swift       # Main dashboard with ticker grid
│   ├── TickerDetail/
│   │   └── TickerDetailView.swift    # Detailed view with charts and indicators
│   ├── InvestmentPlan/
│   │   └── InvestmentPlanView.swift  # DCA settings and recommendations
│   └── Components/
│       ├── SkeletonView.swift        # Shimmer loading placeholders
│       ├── TickerCardView.swift      # Compact ticker display card
│       ├── PortfolioSummaryCard.swift # Hero portfolio value card
│       └── AddTickerSheet.swift      # Add ticker form sheet
├── Services/
│   ├── API/
│   │   ├── APIService.swift          # Protocols, error types, config
│   │   ├── AlphaVantageService.swift # Stock/ETF quotes and history
│   │   ├── CoinGeckoService.swift    # Crypto quotes and history
│   │   ├── FinnhubService.swift      # Backup quotes and news
│   │   └── PriceService.swift        # Unified service with caching/fallback
│   ├── Persistence/
│   │   └── PersistenceService.swift  # SwiftData + UserDefaults
│   └── InvestmentAdvisor.swift       # Scoring engine for recommendations
├── Utilities/
│   ├── ColorExtensions.swift         # Brand colors, hex init, adaptive colors
│   └── HapticManager.swift          # Cross-platform haptics, animations
├── Resources/
│   ├── Config.xcconfig               # API key configuration
│   ├── Info.plist                    # App metadata
│   └── MockData.swift               # Preview and test data
├── Tests/
│   └── TechnicalIndicatorTests.swift # Unit tests for business logic
├── InvestmentTrackerApp.swift        # App entry point, ContentView, Settings
└── Package.swift                     # Swift Package Manager support
```

**Pattern:** MVVM (Model-View-ViewModel) with service layer

## Setup Instructions

### 1. Clone the Repository

```bash
git clone <repository-url>
cd InvestmentTracker
```

### 2. API Key Configuration

The app uses three APIs. Only Alpha Vantage requires a key for full functionality:

**Alpha Vantage (Stocks/ETFs):**
1. Sign up at https://www.alphavantage.co/support/#api-key
2. Copy `Resources/Config.xcconfig` and add your key:
   ```
   ALPHA_VANTAGE_API_KEY = your_key_here
   ```
3. Free tier: 25 requests/day (the app caches aggressively to stay within limits)

**CoinGecko (Crypto):**
- No API key needed for the free tier
- Unlimited requests with reasonable rate limiting

**Finnhub (Backup):**
1. Sign up at https://finnhub.io/register
2. Add to Config.xcconfig:
   ```
   FINNHUB_API_KEY = your_key_here
   ```
3. Free tier: 60 calls/minute

Alternatively, set environment variables:
```bash
export ALPHA_VANTAGE_API_KEY=your_key_here
export FINNHUB_API_KEY=your_key_here
```

### 3. Build and Run

**Xcode:**
1. Open `InvestmentTracker/` as a Swift Package in Xcode 15+
2. Select your target device (iPhone or Mac)
3. Build and Run (Cmd+R)

**Requirements:**
- Xcode 15.0+
- iOS 17.0+ / macOS 14.0+
- Swift 5.9+

## API Rate Limiting Strategy

| API | Limit | Strategy |
|-----|-------|----------|
| Alpha Vantage | 25/day | Primary for stocks. Counter resets daily. Falls back to Finnhub. |
| CoinGecko | Unlimited | Primary for crypto. Batch requests where possible. |
| Finnhub | 60/min | Backup for stocks. Also provides news. |

All responses are cached with a **15-minute TTL**. The unified `PriceService` automatically routes requests to the correct API and handles failover.

## Output Format

Each ticker displays as:
```
[TICKER]: $[PRICE] (📈/📉) [±X%] today | [±Y%] week | Sentiment: [BULL/BEAR/NEUTRAL]
```

Investment recommendations:
```
🎯 THIS WEEK'S TOP PICK: [TICKER] - $50 investment recommended because [rationale]
```

## Design

- **Primary Background:** Cream White `#FAF9F6`
- **Accent Color:** Forest Green `#2D5F4C`
- **Dark Mode:** Adapted dark tones with `#1C1C1E` background
- Spring animations for price changes
- Shimmer skeleton loading states
- Card-based layout with subtle shadows

## License

This project is provided as-is for personal portfolio tracking.
