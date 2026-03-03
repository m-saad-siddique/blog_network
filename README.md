# BlogNet AI

> **Autonomous AI-powered multi-site blog network platform.**
> Create content, drive traffic, monetize, and optimize — with minimal human intervention.

![Status](https://img.shields.io/badge/phase-1_foundation-7c6aff)
![Stack](https://img.shields.io/badge/next.js_14-black?logo=nextdotjs)
![Stack](https://img.shields.io/badge/fastapi-009688?logo=fastapi&logoColor=white)
![Stack](https://img.shields.io/badge/supabase-3ecf8e?logo=supabase&logoColor=white)
![Stack](https://img.shields.io/badge/docker-2496ed?logo=docker&logoColor=white)

---

## What is BlogNet AI?

A single platform that powers **multiple niche blogs**, each with its own domain, template, and monetization strategy. Six AI agents handle keyword research, content writing, video creation, analytics, optimization, and sponsor outreach — all running on autopilot.

### Revenue Streams
- **AdSense** — automated ad placement
- **Affiliate Links** — AI-inserted contextual links
- **Direct Sponsors** — AI pitches and manages sponsors
- **Platform License** — sell BlogNet as SaaS (Phase 5)

---

## Tech Stack

| Layer | Technology |
|---|---|
| **Frontend** | Next.js 14 (App Router), TypeScript, Tailwind CSS |
| **Auth & Database** | Supabase (Auth, PostgreSQL, Storage, RLS) |
| **Backend API** | FastAPI (Python 3.12), Pydantic v2 |
| **Workers** | Celery 5.4, Redis 7 (broker + cache) |
| **AI** | Claude API (content), ElevenLabs (TTS), SerpAPI (keywords) |
| **Proxy** | Caddy 2 (reverse proxy, auto-SSL) |
| **Infrastructure** | Docker Compose, Cloudflare (edge CDN) |

---

## Project Structure

```
blog_network/
├── .env                          # Root env vars (Docker Compose reads this)
├── .env.example                  # Template — commit this, not .env
├── docker-compose.yml            # Orchestrates 5 services
│
├── infra/
│   └── Caddyfile                 # Reverse proxy: /api→backend, *→frontend
│
├── frontend/                     # Next.js 14
│   ├── Dockerfile
│   ├── .env.local                # Local dev vars (without Docker)
│   └── src/
│       ├── middleware.ts          # Auth route protection
│       ├── lib/supabase/          # Client, server, middleware helpers
│       └── app/
│           ├── page.tsx           # Landing page
│           ├── auth/login/        # Login page
│           ├── auth/signup/       # Signup page
│           ├── auth/signout/      # Signout route
│           └── dashboard/         # Protected dashboard
│
├── backend/                      # FastAPI
│   ├── Dockerfile
│   ├── .env                      # Local dev vars (without Docker)
│   ├── main.py                   # App entry + CORS + routers
│   └── app/routers/
│       ├── health.py              # GET /api/v1/health
│       ├── sites.py               # Sites CRUD
│       ├── posts.py               # Posts CRUD
│       └── content.py             # AI job triggers
│
└── workers/                      # Celery
    ├── Dockerfile
    ├── .env                      # Local dev vars (without Docker)
    ├── celery_app.py             # Redis broker + Beat schedule
    └── agents/
        ├── keyword_agent.py       # Weekly keyword research
        └── content_agent.py       # Daily article generation
```

---

## Quick Start

### Prerequisites
- [Docker](https://docs.docker.com/get-docker/) & Docker Compose
- [Supabase](https://supabase.com) project (free tier works)

### 1. Clone & Configure

```bash
git clone <your-repo-url> blog_network
cd blog_network

# Edit the root .env with your actual keys
nano .env
```

Fill in your Supabase URL, anon key, service role key, and API keys.

### 2. Run with Docker Compose

```bash
# Build and start all 5 services
docker-compose up --build -d

# Check all containers are running
docker-compose ps

# View logs
docker-compose logs -f frontend
docker-compose logs -f backend
docker-compose logs -f worker
```

### 3. Access

| Service | URL |
|---|---|
| **Landing Page** | http://localhost:3000 |
| **Login** | http://localhost:3000/auth/login |
| **Dashboard** | http://localhost:3000/dashboard |
| **API Health** | http://localhost:8000/api/v1/health |
| **API Docs** | http://localhost:8000/api/docs |
| **Via Caddy** | http://localhost (routes to all services) |

### 4. Run Without Docker (Local Dev)

```bash
# Frontend
cd frontend
npm install
npm run dev          # → localhost:3000

# Backend (separate terminal)
cd backend
pip install -r requirements.txt
uvicorn main:app --reload   # → localhost:8000

# Worker (separate terminal)
cd workers
pip install -r requirements.txt
celery -A celery_app worker --loglevel=info

# Redis (required for workers)
docker run -d -p 6379:6379 redis:7-alpine
```

---

## Environment Variables

All env vars are documented in `.env.example`. Here's what each one does:

| Variable | Required | Used By | Purpose |
|---|---|---|---|
| `NEXT_PUBLIC_SUPABASE_URL` | ✅ | Frontend | Supabase project URL |
| `NEXT_PUBLIC_SUPABASE_ANON_KEY` | ✅ | Frontend | Supabase public (anon) key |
| `SUPABASE_SERVICE_ROLE_KEY` | ✅ | Backend, Workers | Supabase admin key (bypasses RLS) |
| `REDIS_URL` | ✅ | Backend, Workers | Redis connection string |
| `CLAUDE_API_KEY` | ⬚ | Workers | Claude AI for content generation |
| `ELEVENLABS_API_KEY` | ⬚ | Workers | Text-to-speech for video shorts |
| `SERP_API_KEY` | ⬚ | Workers | Keyword research via SerpAPI |
| `RESEND_API_KEY` | ⬚ | Workers | Transactional email |
| `BACKEND_CORS_ORIGINS` | ⬚ | Backend | Allowed CORS origins |

✅ = Required to start &nbsp; ⬚ = Required for specific features

---

## Architecture

```
Browser → Cloudflare (CDN) → Caddy :80/:443
                                ├── /api/*  → FastAPI :8000
                                └── /*      → Next.js :3000
                                                ├── Supabase (Auth + DB + Storage)
                                                └── Redis → Celery Workers
                                                              ├── Keyword Agent
                                                              └── Content Agent
```

### Auth Flow
- **Not logged in** → Landing page → Login/Signup buttons
- **After login** → Redirect to `/dashboard`
- **Admin route** → Hidden path (not `/admin`)
- **Blog sites** → Public only, no auth (multi-domain)

### Docker Services

| Service | Image | Port | Role |
|---|---|---|---|
| `frontend` | node:20-alpine | 3000 | Next.js SSR |
| `backend` | python:3.12-slim | 8000 | REST API |
| `worker` | python:3.12-slim | — | AI background jobs |
| `redis` | redis:7-alpine | 6379 | Queue + cache |
| `caddy` | caddy:2-alpine | 80, 443 | Reverse proxy |

---

## Build Phases

| Phase | Focus | Status |
|---|---|---|
| **1. Foundation** | Project structure, Docker, auth, landing page, API stubs | ✅ Current |
| **2. Core CMS** | Supabase schema, site CRUD, post editor, templates | ⬚ Next |
| **3. AI Engine** | Claude integration, keyword research, content pipeline | ⬚ Planned |
| **4. Monetization** | AdSense, affiliates, sponsor outreach, analytics | ⬚ Planned |
| **5. Scale** | Multi-domain, video shorts, optimization loop, SaaS | ⬚ Planned |

---

## Useful Commands

```bash
# Docker
docker-compose up --build -d       # Start all services
docker-compose down                 # Stop all services
docker-compose logs -f <service>    # Tail logs
docker-compose exec backend bash    # Shell into container

# Frontend
cd frontend && npm run build        # Production build
cd frontend && npm run lint         # Lint check

# Backend
cd backend && uvicorn main:app --reload   # Dev server

# Workers
cd workers && celery -A celery_app worker --loglevel=info  # Start worker
cd workers && celery -A celery_app beat --loglevel=info     # Start scheduler
```

---

## License

Private project. All rights reserved.
