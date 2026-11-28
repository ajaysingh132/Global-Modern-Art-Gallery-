# Global Modern Art Gallery
A premium, mobile-first international art gallery and commerce experience for discovering original works from independent artists.

## Current build
- Responsive editorial storefront with mobile navigation
- Curated artwork catalog with category filters and live search
- Artwork cards, wishlist interaction, and client-side shopping bag
- Artist discovery, gallery story, newsletter section, responsive footer
- Next.js App Router, React, TypeScript
- Supabase client dependencies and environment template prepared

## Run locally
```bash
npm install
cp .env.example .env.local
npm run dev
```
Open http://localhost:3000.

## Environment
Configure Supabase URL and public anon key before enabling accounts, catalog persistence, artist dashboards and admin workflows. Keep service-role and payment secrets server-side only.

## Production roadmap
1. Supabase schema, row-level security, storage buckets, seed catalog
2. Authentication, artist onboarding, customer accounts, admin roles
3. Product detail pages, inventory, orders, shipping, tax and payment checkout
4. Multilingual content and currency localization
5. Virtual exhibitions, authenticity certificates, SEO, analytics, accessibility and QA

## Important
The current bag is a front-end demonstration. Checkout and newsletter submission are not connected to payment or email providers. Do not accept live payments until provider setup, webhook verification, order persistence, tax, shipping and refunds are configured and tested.
