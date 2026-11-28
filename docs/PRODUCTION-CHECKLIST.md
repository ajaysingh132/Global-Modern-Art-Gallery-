# Production readiness checklist

## Implemented in repository
- [x] Responsive art-gallery storefront
- [x] Catalog category filters and text search
- [x] Local wishlist and shopping bag interactions
- [x] Next.js App Router and TypeScript foundation
- [x] Supabase browser/server client helpers
- [x] Initial relational schema and row-level security policies
- [x] Environment variable template

## Requires project credentials / owner configuration
- [ ] Create Supabase project and apply `supabase/schema.sql`
- [ ] Add Supabase URL and anon key to Vercel environment variables
- [ ] Create Stripe or other supported payment account and add server-side secrets
- [ ] Implement payment-intent / checkout API and signed webhook processing
- [ ] Configure shipping, taxes, refunds, transactional email and legal policies
- [ ] Configure domain, analytics, monitoring and backups
- [ ] Seed real artist profiles and artworks; replace editorial demo content and sample portraits
- [ ] Run dependency installation, production build, accessibility and security tests

**Security note:** Never expose Supabase service-role keys, payment secret keys, or webhook signing secrets in browser code or public repository files.
