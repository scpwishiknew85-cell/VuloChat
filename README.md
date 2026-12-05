# VuloChat

An original community and chat client built with Vite, Supabase, Capacitor and Electron.

## Implemented foundation
- Supabase email/password signup and sign-in, persistent sessions, Google OAuth initiation, email verification, and password reset.
- Profile creation and display-name editing.
- Server creation, membership, text-channel creation, channel listing, message history, message sending, and Supabase Realtime message inserts.
- PostgreSQL schema with row-level security and membership-aware access policies.
- Responsive web client, Capacitor Android/iOS project generation, Electron Windows packaging, SVG branding.
- GitHub Actions workflows for web deployment, Android APK, Windows installer, and an explicitly unsigned iOS archive.

Voice/video calls, group DMs, push delivery, roles/permissions, invitations, editing/reactions, and advanced customization are not implemented yet. The iOS archive is unsigned and cannot be installed on normal devices.

## Supabase setup
1. Create a Supabase project.
2. Run Supabase/migrations/202612050001_initial_schema.sql in the SQL Editor.
3. Enable Email authentication. Configure Google OAuth and your redirect URL in Supabase Auth if needed.
4. Add the deployed domain to Supabase Auth URL Configuration.
5. Copy .env.example to .env and set VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY.
6. Run npm install and npm run dev.

Only the publishable/anon key belongs in client builds. Never expose service-role or secret keys. This migration explicitly grants authenticated table access because newly created public tables are not automatically exposed by default on newer Supabase projects; RLS remains enabled.

## GitHub Actions secrets
Set VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY as repository Actions secrets. Enable GitHub Pages with GitHub Actions as the deployment source. Artifacts appear on each Actions run.

## Local builds
Android: npm run build; npx cap add android; npx cap sync android; build with Android Studio/Gradle.
iOS: on macOS run npm run build; npx cap add ios; npx cap sync ios; configure signing in Xcode.
Windows: npm run desktop:build on Windows.

The iOS workflow output is an unsigned inspection artifact only. Normal device installation requires Apple signing certificates and a provisioning profile. Mobile push requires APNs/FCM credentials and a server-side sender. Voice/video requires signaling and TURN infrastructure.

## Status
This is an MVP foundation, not Discord feature parity. Extend functionality only alongside corresponding database authorization, backend integrations, and tests.
