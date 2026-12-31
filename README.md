# Lucky Hand Cricket

An original, accessible, multiplayer Android hand cricket game built with **Flutter** and backed by **Google Cloud Starter Tier (Firebase Auth + Cloud Firestore Enterprise)**.

## Key Features

- **Real Authentication:** Official Google Sign-In picker with account confirmation + Email/Password sign-up, login, verification email, and password reset.
- **Visually Impaired Accessibility First:** Onboarding prompt (`"Are you visually impaired?"`), Visually Impaired Mode with high-contrast theme, extra-large touch targets, adjustable text size, spoken score/wicket/boundary announcements, and full TalkBack `Semantics` labels.
- **Profile & Statistics:** Automatic real career stats tracking (Matches Played, Won, Lost, Runs, 4s, 6s, 50s, 100s, Wickets, Highest Score), immutable Match History, and **backend-enforced 24-hour username change restriction**.
- **Four Game Modes:**
  1. **Play with Computer** (Easy / Medium / Hard AI, toss, overs, wickets, target calculation)
  2. **One vs One** (real-time Firestore multiplayer, honest matchmaking search, invite codes, live chat with report & block)
  3. **Team vs Team** (create/join clubs, logos, captain assignment, team chat, Quick Team Match & Team Tournaments)
  4. **BCC Tournament** (7-step wizard: Tournament Name → Format `90 Overs` / `2000s` / `2010s` / `2020s` → Searchable Country w/ flags → Players ordered strictly `Wicket Keepers` / `Batsmen` / `All-Rounders` / `Bowlers` → Intelligent Squad Validation → Captain Selection → Confirmation, plus Fixtures, Points Table, Semi-Finals, Finals & Champion Trophy)
- **Multilingual AI Commentary:** Tamil, English, Hindi, Telugu, Kannada, and Malayalam with 7 distinct male & female commentator voice profiles per language (including Tamil profiles: **Badri, Krishnan, Aravind, Muthu, Fathima, Priya, Ananya**), up to 3 active commentators, voice previews, optional external AI HTTPS endpoint, and **live mid-match commentator switching**.

## Documentation

- [`BACKEND_SETUP.md`](BACKEND_SETUP.md) — Provisioned Firebase Starter Tier backend, SHA-1 setup for native Google Sign-In, Firestore schema, and rules deployment.
- [`INSTALLATION.md`](INSTALLATION.md) — Installing the Android APK, TTS voice packs, TalkBack usage, and Play Store release signing.
- [`firebase-blueprint.json`](firebase-blueprint.json) — Static Firestore schema blueprint.
- [`firestore.rules`](firestore.rules) — Hardened Firestore security rules.

## Quick Verification

```bash
flutter pub get
flutter test
flutter build apk --release
```
