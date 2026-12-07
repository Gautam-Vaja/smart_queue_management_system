# QueueEase — Smart Queue Management System

Full-stack mobile queue management platform built with **Flutter (GetX)**, **Node.js + Express**, **PostgreSQL**, **Socket.io**, and **Firebase Auth / FCM**.

## Project Structure

```
.
├─ backend/                 # Node.js + Express + PostgreSQL + Socket.io API
│  ├─ src/
│  │  ├─ config/            # env, pg Pool + transactions, Firebase Admin
│  │  ├─ db/                # SQL migrations & seed data
│  │  ├─ middleware/        # Firebase Auth verification, role guards, error handler
│  │  ├─ services/          # Queue engine, Socket.io, FCM notifications, Admin reports
│  │  ├─ controllers/       # Route handlers
│  │  ├─ routes/            # /auth, /organizations, /tokens, /admin
│  │  └─ jobs/              # node-cron no-show auto-skip & daily cleanup
│  └─ tests/                # Backend unit & HTTP integration tests
└─ lib/                     # QueueEase Flutter app (User + Admin)
   ├─ core/                 # Theme (#2563EB, Inter, M3), constants, Dio, Socket.io
   ├─ models/               # AppUser, Organization, ServiceItem, QueueToken, Admin models
   ├─ services/             # AuthService, QueueApiService (live + offline demo fallback), NotificationService
   ├─ controllers/          # GetX controllers (Auth, Home, Token, Admin)
   ├─ widgets/              # Reusable cards, buttons, status chips, empty/error states
   └─ screens/              # Auth, User (Home, Services, Book, My Token, History, Profile), Admin
```

## Quick Start

### 1. Backend (`backend/`)

```bash
cd backend
cp .env.example .env
npm install
npm run migrate
npm run seed
npm run dev
```

Run backend tests:

```bash
npm test
```

### 2. Flutter App (`lib/`)

```bash
flutter pub get
flutter run
```

To point the Flutter app at a custom server URL (default is `http://10.0.2.2:4000/api` on Android emulator and `http://localhost:4000/api` elsewhere):

```bash
flutter run --dart-define=API_BASE_URL=http://<YOUR_LOCAL_IP>:4000/api
```

> If no backend server is running locally yet, QueueEase automatically enters **Demo Mode** on connection error so all User and Admin screens can still be explored end to end.
