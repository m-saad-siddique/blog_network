# BlogNet AI — Database

## Supabase Migrations

All database schema is managed via SQL migration files. To apply:

### 1. Open Supabase SQL Editor
Go to: `https://supabase.com/dashboard/project/YOUR_PROJECT/sql`

### 2. Run Migrations in Order

| File | Description |
|---|---|
| `001_initial_schema.sql` | All tables, RLS policies, indexes, triggers, and default templates |

### 3. Copy → Paste → Run

Open each `.sql` file, copy the entire contents, paste into the SQL Editor, and click **Run**.

## Tables

| Table | Description | Belongs To |
|---|---|---|
| `profiles` | User profiles (extends auth.users) | auth.users |
| `templates` | Blog design templates | — (global) |
| `sites` | Blog sites | profiles (user_id) |
| `site_customizations` | Per-section customization config | sites |
| `categories` | Post categories | sites |
| `posts` | Blog articles | sites |
| `content_calendar` | Keyword → article pipeline | sites |
| `analytics` | Traffic + revenue data | sites, posts |
| `shorts` | Video pipeline | sites, posts |
| `sponsors` | Sponsor CRM | sites |
| `guest_submissions` | Guest post submissions | sites |

## RLS (Row Level Security)

All tables have RLS enabled:
- **Users** can only access data for their own sites
- **Public** can read published posts and active site configs
- **Service role key** bypasses RLS (used by backend/workers)
