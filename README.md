# NIMC Internal IT Help Desk (Vue 3 + Supabase)

## 1. Supabase
1. Create a project at supabase.com.
2. SQL Editor: paste and run `supabase/schema.sql`.
3. Authentication > Providers > Email: keep enabled. Authentication > URL Configuration: set Site URL to your live address.
4. Settings > API: copy the Project URL and the **anon** key (never the service_role key).
5. Register through the app with a @nimc.gov.ng email, then run in SQL Editor:
   `update profiles set role='super_admin' where email='you@nimc.gov.ng';`
   Promote others the same way (officer / admin) until an admin screen exists.

## 2. Run locally
cp .env.example .env   (fill in the two values)
npm install && npm run dev

## 3. Host live
Vercel or Netlify (free): push this folder to GitHub, import the repo, add env vars
VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY, deploy. Build command `npm run build`, output `dist`.
Routing fallbacks are already included (vercel.json, public/_redirects).
For a NIMC server instead: run `npm run build` and serve `dist` with Nginx using `try_files $uri /index.html;` over HTTPS.
