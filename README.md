# BlogNet AI

A full-stack, multi-tenant blog platform that uses Claude (Anthropic) to generate and manage site content. Built as a portfolio/learning project to explore AI-assisted content pipelines, multi-tenant Next.js routing, and Supabase RLS.

## Features

- **Multi-site management** — Create and manage multiple blogs from one dashboard
- **Site Genesis** — Describe a blog in plain text; AI configures the entire site (name, categories, pages, nav, content calendar)
- **AI content workflows** — Multi-agent pipelines (Research → Outline → Write → Edit → SEO) that produce full draft posts
- **Post editor** — Markdown editor with revision history, tags, scheduled publishing, and inline AI generation
- **Public blog rendering** — Each site renders at its own domain via dynamic `[domain]` routing
- **Analytics dashboard** — Per-site traffic and revenue tracking UI

## Tech stack

| Layer | Tech |
|---|---|
| Frontend | Next.js 14 (App Router), TypeScript |
| Auth & Database | Supabase (Postgres + Auth + Storage + RLS) |
| AI | Anthropic Claude (`claude-sonnet-4-6`) via `@anthropic-ai/sdk` |
| Styling | CSS custom properties + inline styles |
| Backend (optional) | FastAPI + Python |
| Workers (optional) | Background task queue |

## Getting started

### Prerequisites

- Node.js 18+
- A [Supabase](https://supabase.com) project
- An [Anthropic API key](https://console.anthropic.com)

### 1. Clone and install

```bash
git clone https://github.com/your-username/blog-network.git
cd blog-network/frontend
npm install
```

### 2. Configure environment

```bash
cp .env.example frontend/.env.local
```

Open `frontend/.env.local` and fill in:

```env
NEXT_PUBLIC_SUPABASE_URL=https://your-project.supabase.co
NEXT_PUBLIC_SUPABASE_ANON_KEY=your-anon-key
ANTHROPIC_API_KEY=your-anthropic-api-key
```

### 3. Set up the database

Run migrations in order from the Supabase SQL editor:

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

### 4. Run locally

```bash
cd frontend
npm run dev
```

Open [http://localhost:3000](http://localhost:3000)

## Deploying to Vercel

1. Push the repo to GitHub
2. Import the project in [Vercel](https://vercel.com) — set the **Root Directory** to `frontend`
3. Add your environment variables in the Vercel project settings
4. Deploy

For multi-tenant domain routing to work in production, configure wildcard domains (`*.yourdomain.com`) in Vercel and point your DNS accordingly.

## AI features

### Site Genesis — `/dashboard/sites/new-ai`

The fastest way to create a site. Describe your blog idea in a few sentences:

> "A blog about sustainable home renovation for first-time homeowners in cold climates"

Claude runs four sequential steps (streaming via SSE):

1. **Planning** — name, niche, tagline, audience, tone, color hint, SEO description
2. **Structure** — 5–7 categories with slugs and colors, primary navigation items
3. **Pages** — full HTML content for About, Contact, Privacy, Terms pages
4. **Keywords** — 12–15 content calendar targets with volume, competition, and priority scores

Everything is written to the database in a single transaction.

### Multi-agent workflows — `/dashboard/ai-workflows`

Three pipeline depths for generating blog posts:

| Pipeline | Agents | Time |
|---|---|---|
| Quick | Writer → SEO | ~20s |
| Research-First | Research → Writer → SEO | ~45s |
| Full Pipeline | Research → Outline → Writer → Editor → SEO | ~90s |

Run for a single site or all sites at once. Progress streams in real time via SSE.

### Inline AI in post editor

"Generate with AI" in the post editor calls Claude directly and populates the title, content, excerpt, tags, and SEO fields for the current post.

## Project structure

```
frontend/
  src/
    app/
      dashboard/        Admin UI (sites, posts, analytics, AI workflows)
      [domain]/         Public-facing blog (multi-tenant routing)
      api/
        ai/             AI API routes (generate, workflow, site-genesis)
    lib/
      ai/agents.ts      All Claude agent functions and types
      supabase/         Supabase client helpers (server + browser)
database/
  migrations/           SQL migration files (run in order)
backend/                FastAPI backend (optional, for heavy background tasks)
workers/                Background task workers (optional)
infra/                  Caddyfile for local reverse-proxy / multi-domain dev
```

## Notes

This was built as a learning/portfolio project. A fully AI-generated blog network is unlikely to qualify for ad monetization (AdSense, affiliate programs) due to content quality policies — so this codebase is best viewed as a reference implementation for:

- Multi-tenant Next.js + Supabase architecture
- Streaming multi-agent AI pipelines with SSE
- Real-time UI progress for long-running server tasks
- Supabase RLS patterns for user-owned resources

## License

MIT
