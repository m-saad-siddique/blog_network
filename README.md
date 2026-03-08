# BlogNet AI

An AI-assisted blog management platform built with Next.js 14, Supabase, and Claude (Anthropic).

## What it does

- **Multi-site management** — Create and manage multiple blogs from one dashboard
- **AI content workflows** — Multi-agent pipelines (Research → Outline → Write → Edit → SEO) that generate draft posts
- **Site Genesis** — Describe a blog idea in plain text; AI configures the entire site (categories, pages, nav, content calendar)
- **Post editor** — Markdown editor with revision history, tags, and publish scheduling
- **Analytics dashboard** — Per-site traffic and revenue tracking
- **Public blog rendering** — Each site renders at its own domain via `[domain]` routing

## Tech stack

| Layer | Tech |
|---|---|
| Frontend | Next.js 14 (App Router), TypeScript |
| Database | Supabase (Postgres + Auth + Storage) |
| AI | Anthropic Claude (`claude-sonnet-4-6`) via `@anthropic-ai/sdk` |
| Styling | CSS-in-JS (inline styles + globals.css) |
| Backend (optional) | FastAPI (Python) |

## Getting started

### 1. Clone and install

```bash
git clone <repo>
cd blog_network/frontend
npm install
```

### 2. Set up Supabase

1. Create a project at [supabase.com](https://supabase.com)
2. Run migrations in order from `database/migrations/`
3. Copy your project URL and anon key

### 3. Configure environment

```bash
cp .env.example frontend/.env.local
# Edit frontend/.env.local and fill in your keys
```

Required variables:
- `NEXT_PUBLIC_SUPABASE_URL`
- `NEXT_PUBLIC_SUPABASE_ANON_KEY`
- `ANTHROPIC_API_KEY`

### 4. Run

```bash
cd frontend
npm run dev
```

Open [http://localhost:3000](http://localhost:3000)

## Database setup

Run migrations in order:

```
database/migrations/001_initial_schema.sql
database/migrations/002_storage_setup.sql
database/migrations/003_site_settings_expansion.sql
database/migrations/004_public_site_customizations_read.sql
database/migrations/005_editorial_order_and_revisions.sql
database/migrations/006_publishing_redirects.sql
database/migrations/007_affiliate_links.sql
database/migrations/008_tags_pages_nav_slots.sql
```

## AI features

### Multi-agent workflows (`/dashboard/ai-workflows`)

Three pipeline depths:
- **Quick** — Writer → SEO (~20s)
- **Research-First** — Research → Writer → SEO (~45s)
- **Full Pipeline** — Research → Outline → Writer → Editor → SEO (~90s)

Runs for a single site or all your sites at once. Real-time progress via SSE streaming.

### Site Genesis (`/dashboard/sites/new-ai`)

Describe your blog → AI generates:
- Site name, niche, tagline, description
- 5–7 categories with colors
- About, Contact, Privacy, Terms pages (full content)
- Primary navigation
- 12–15 content calendar keyword targets

### Inline AI in editor

"Generate with AI" button in the post editor calls Claude directly and populates all post fields.

## Project structure

```
frontend/          Next.js app
  src/
    app/
      dashboard/   Admin UI pages
      [domain]/    Public blog routes (multi-tenant)
      api/ai/      AI API routes (generate, workflow, site-genesis, agents)
    lib/
      ai/agents.ts All AI agent functions
      supabase/    Supabase client helpers
database/
  migrations/      SQL migration files (run in order)
backend/           FastAPI backend (optional)
workers/           Background task workers (optional)
infra/             Caddyfile for reverse proxy
```

## License

MIT
