# ⚡ SparkReach — P2P EV Charging Platform

A full-stack Flutter + Node.js application for peer-to-peer EV charging.

---

## 📁 Project Structure

```
sparkreach/
├── lib/                          # Flutter frontend
│   ├── main.dart                 # App entry point + ProviderScope
│   └── src/
│       ├── core/
│       │   ├── theme/            # AppTheme, SparkGradients, colors
│       │   ├── routing/          # GoRouter with role-based guards
│       │   └── api_client/       # Dio HTTP client + all endpoints
│       ├── features/
│       │   ├── auth/             # Login, Register, Splash + Riverpod providers
│       │   ├── map_discovery/    # flutter_map, OSM tiles, station markers
│       │   ├── booking/          # Razorpay flow, booking history, detail
│       │   ├── host_dashboard/   # Charger management, earnings chart
│       │   └── admin_panel/      # Metrics, user/station management
│       └── shared/
│           └── widgets/          # SparkButton, SparkTextField
├── backend/                      # Node.js REST API
│   ├── src/
│   │   ├── server.js             # Express app entry
│   │   ├── config/
│   │   │   ├── database.js       # MySQL connection pool
│   │   │   ├── migrate.js        # Schema creation
│   │   │   └── seed.js           # Demo data seeding
│   │   ├── routes/               # auth, stations, bookings, payments, admin
│   │   └── middleware/           # JWT auth, role guards, error handler
│   ├── package.json
│   └── .env.example
└── pubspec.yaml
```

---

## 🚀 Quick Start

### Prerequisites
- Flutter 3.x SDK
- Node.js 18+
- MySQL 8.x
- A Razorpay test account (free at razorpay.com)

---

### 1. Flutter Frontend

```bash
cd sparkreach
flutter pub get
flutter run
```

> **Demo mode**: The app works fully offline with sample data. No backend required for UI exploration.

---

### 2. Node.js Backend

```bash
cd sparkreach/backend
cp .env.example .env
# Edit .env with your MySQL credentials and Razorpay keys
npm install
npm run migrate   # Creates all tables
npm run seed      # Populates demo data
npm run dev       # Starts server with nodemon
```

The API will run at `http://localhost:3000`.

Update `lib/src/core/api_client/api_client.dart` → `ApiConfig.baseUrl` to match.

---

### 3. Razorpay Setup

1. Sign up at [razorpay.com](https://razorpay.com)
2. Get your **Test Key ID** and **Test Key Secret**
3. Add them to `backend/.env`
4. Replace `rzp_test_YOUR_KEY_HERE` in `booking_provider.dart` with your Key ID

---

## 🔑 Demo Credentials

| Role  | Email              | Password |
|-------|--------------------|----------|
| Rider | rider@demo.com     | demo123  |
| Host  | host@demo.com      | demo123  |
| Admin | admin@demo.com     | demo123  |

> Tap the demo chips on the login screen for instant access.

---

## ✨ Core Features

### Role Management (Riverpod)
- `AuthNotifier` — handles login, register, session restore from SharedPreferences
- `RoleNotifier` — manages Host ↔ Rider toggle **without logout**
- `activeRoleProvider` — drives the entire UI shell dynamically

### Location Privacy (flutter_map)
- **Before booking**: riders see only approximate (~500m fuzzy) coordinates
- **After payment**: `BookingNotifier` calls the backend which returns exact coords
- Exact location is revealed via animated map marker + address overlay

### Payment Flow (Razorpay)
```
Rider taps "Book" 
  → POST /bookings (creates pending booking)
  → POST /payments/create-order (gets Razorpay order ID)
  → Razorpay SDK opens checkout UI
  → On success: POST /payments/verify (validates signature)
  → PATCH /bookings/:id/confirm (confirms + unlocks exact location)
  → Map animates to reveal exact pin
```

### Admin Dashboard
- Fully responsive: sidebar layout on tablets/web, tab layout on mobile
- KPI cards: users, stations, bookings, revenue
- Monthly revenue line chart (fl_chart)
- Host approval / ban / unban flows

---

## 🎨 Design System

| Token | Value |
|-------|-------|
| `primaryGreen` | `#00E676` |
| `primaryTeal` | `#00897B` |
| `electricBlue` | `#00B0FF` |
| `darkSlate` | `#0D1B2A` |
| `darkCard` | `#162840` |

Fonts: **Space Grotesk** (headings) + **Inter** (body)

---

## 🗄️ Database Schema

```
users → host_profiles, rider_profiles
stations (host_id FK) → bookings (rider_id, host_id, station_id FK)
bookings → payments, reviews, disputes
```

Key privacy design: `stations` table stores **both** `approx_lat/lng` and `exact_lat/lng`. The API **never** returns exact coordinates unless a confirmed booking exists for the requesting rider.

---

## 📦 Key Dependencies

### Flutter
| Package | Purpose |
|---------|---------|
| `flutter_riverpod` | State management |
| `go_router` | Declarative routing |
| `flutter_map` | OpenStreetMap integration |
| `razorpay_flutter` | Payment SDK |
| `dio` | HTTP client |
| `fl_chart` | Charts & graphs |
| `google_fonts` | Typography |
| `shimmer` | Loading states |
| `geolocator` | Device GPS |

### Node.js
| Package | Purpose |
|---------|---------|
| `express` | REST API framework |
| `mysql2` | MySQL driver with promises |
| `jsonwebtoken` | JWT auth |
| `bcryptjs` | Password hashing |
| `razorpay` | Payment order creation |
| `helmet` | Security headers |
| `express-rate-limit` | DDoS protection |

---

## 🔄 Phase Completion Status

| Phase | Feature | Status |
|-------|---------|--------|
| 1 | Riverpod Auth + Role Toggle | ✅ Complete |
| 2 | App Shell + Role-based Nav | ✅ Complete |
| 3 | flutter_map Discovery Screen | ✅ Complete |
| 4 | Booking + Razorpay Flow | ✅ Complete |
| 5 | Exact Location Reveal | ✅ Complete |
| 6 | Admin Dashboard (Responsive) | ✅ Complete |

---

## 📱 Android Setup (Required for Razorpay)

Add to `android/app/src/main/AndroidManifest.xml` inside `<application>`:
```xml
<activity android:name="com.razorpay.CheckoutActivity" android:theme="@style/Checkout"/>
```

Add to `android/app/build.gradle`:
```gradle
android {
    ...
    defaultConfig {
        ...
        minSdkVersion 21
    }
}
```

---

## 🍎 iOS Setup

Add to `ios/Runner/Info.plist`:
```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>SparkReach needs location to find nearby charging stations.</string>
<key>NSLocationAlwaysUsageDescription</key>
<string>SparkReach uses location to guide you to charging stations.</string>
```

---

*Built with 💚 — SparkReach, charge smarter.*
