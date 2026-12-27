# CTS Backend (MVP)

Real backend foundation for CTS company registration + accounting.

## Stack
- Supabase: Auth, Postgres database, private file Storage, Edge Functions
- Stripe: Checkout, Billing subscriptions, webhooks
- Cloudflare Pages: front end / app hosting
- Resend (or similar): transactional email

## Setup
1. Create a Supabase project (Singapore region if available).
2. Run `schema.sql` in the Supabase SQL editor.
3. Create private Storage buckets: `client-documents`, `reports`.
4. Enable email login in Supabase Auth; set site URL to your app domain.
5. Create Stripe products/prices for registration and monthly accounting plans.
6. Deploy Edge Functions for: Stripe checkout session, Stripe webhook, document signed URLs, reminder emails.
7. Set secrets only in Supabase/Cloudflare dashboards — never commit keys to GitHub:
   - SUPABASE_URL, SUPABASE_ANON_KEY (front end)
   - SUPABASE_SERVICE_ROLE_KEY (server only)
   - STRIPE_SECRET_KEY, STRIPE_WEBHOOK_SECRET (server only)
   - RESEND_API_KEY (server only)

## Roles
- client: own company only
- owner: everything, including partner cost and gap
- partner: assigned jobs only, no pricing

## Launch checklist
- Owner MFA on, backups on, restore tested
- Two-client isolation test passed
- Payment success/failure webhook test passed
- Terms, privacy, refund policy published
- Partner wholesale terms signed before taking real payment
