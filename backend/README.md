# QueueEase Backend (Node.js + Express + PostgreSQL + Socket.io)

## Quick Start

1. Copy `.env.example` to `.env` and configure `DATABASE_URL`:
   ```bash
   cp .env.example .env
   ```
2. Install dependencies:
   ```bash
   npm install
   ```
3. Run PostgreSQL migrations and seed sample data (City Hospital, State National Bank, CarePlus Clinic, Civic Passport Office, Metro Telecom):
   ```bash
   npm run migrate
   npm run seed
   ```
4. Start the API + Socket.io server:
   ```bash
   npm run dev
   ```
5. Run automated tests:
   ```bash
   npm test
   ```

## Authentication

- Production: send Firebase ID token in `Authorization: Bearer <firebase_id_token>`.
- Local Dev (`DEV_AUTH_BYPASS=true`): send `Authorization: Bearer dev:user-gautam-uid:user` or `Authorization: Bearer dev:admin-demo-uid:admin`.

## Real-time Socket.io Events

- Client emits: `join_service` (`serviceId`), `leave_service` (`serviceId`), `join_user` (`userId`)
- Server emits: `queue_updated`, `token_called`
