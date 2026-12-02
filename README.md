# ReapBW

A daily savings platform where members save daily, earn referral bonuses, and withdraw their balance.

## Tech Stack

- **Frontend:** React + TypeScript + Vite
- **Styling:** Tailwind CSS
- **Backend:** Supabase (database, auth, realtime)
- **Icons:** Lucide React

## Local Development

```bash
npm install
npm run dev
```

## Build

```bash
npm run build
```

The output is in `./dist`.

## Environment Variables

Create a `.env` file in the project root:

```
VITE_SUPABASE_URL=your_supabase_url
VITE_SUPABASE_ANON_KEY=your_supabase_anon_key
```

## Deploy on Render (Static Site)

1. Push this repo to GitHub.
2. Go to [render.com](https://render.com) and create a new **Static Site**.
3. Connect your GitHub repo.
4. Render will auto-detect `render.yaml` and configure:
   - **Build Command:** `npm run build`
   - **Publish Directory:** `./dist`
5. Add environment variables `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` in Render's dashboard.
6. Deploy.

Alternatively, the included `render.yaml` handles the configuration automatically.

## Deploy on GitHub Pages

1. Push this repo to GitHub.
2. Go to **Settings > Pages > Source** and select **GitHub Actions**.
3. The included workflow (`.github/workflows/deploy.yml`) will build and deploy automatically on every push to `main`.
4. Add the secrets `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` under **Settings > Secrets and Variables > Actions**.

The app uses relative paths (`base: './'`) so it works correctly under GitHub Pages subpaths.

## Project Structure

```
src/
  components/     Reusable UI components
  contexts/       Auth and router context providers
  hooks/          Custom React hooks
  lib/            Supabase client, types, and shared utilities
  pages/          Page-level components
supabase/
  migrations/     Database schema and RLS policy migrations
public/           Static assets (images, redirects)
```
