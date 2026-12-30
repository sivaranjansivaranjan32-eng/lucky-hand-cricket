# Lucky Hand Cricket — Backend Setup & Configuration Guide

Lucky Hand Cricket is pre-configured to use a **free Google Cloud Starter Tier** backend with **no billing account required** (subject to free-tier daily usage quotas, upgradeable later if your player base grows).

## 1. Provisioned Backend Summary

| Resource | Value |
|---|---|
| **Google Cloud / Firebase Project ID** | `strategic-purpose-w3zd3` |
| **Project Number** | `15687903563` |
| **Region** | `asia-southeast1` |
| **Database Edition** | Cloud Firestore **Enterprise** (`--free-tier-limited`) |
| **Named Database ID** | `lucky-hand-cricket-db` |
| **Real-Time Updates** | Enabled (`REALTIME_UPDATES_MODE_ENABLED`) |
| **Firebase Web App ID** | `1:15687903563:web:fd04c8eb40ea68373860ce` |
| **Firebase Android App ID** | `1:15687903563:android:b81ddb97a0984ddc3860ce` |
| **Android Package Name** | `com.luckyhandcricket.lucky_hand_cricket` |
| **Firebase Auth Providers** | Google Sign-In (`Enabled`), Email & Password (`Enabled`) |

> **Important Free-Tier Notice:** Hosting is provided through Google Cloud / Firebase Starter Tier free quotas (`--free-tier-limited`). Free-tier usage is not guaranteed unlimited forever—daily read/write/storage quotas apply. If you outgrow free limits, you can upgrade the project to standard pay-as-you-go billing in Google Cloud / Firebase Console without rewriting the app.

## 2. Enabling Native Android Google Sign-In on Your Devices

Email & Password authentication (with real Firebase email verification and password reset) works immediately out of the box.

For **native Android Google Sign-In** (the official Google account picker dialog inside the APK), Google requires your APK's **SHA-1 signing fingerprint** to be registered on the Android app inside Firebase Console:

1. Use the SHA-1 fingerprint of the prebuilt Lucky Hand Cricket APKs (`Lucky-Hand-Cricket-v1.0.0-release.apk` / `debug.apk`, currently signed with the Android debug key):
   ```text
   76:A4:34:B8:9D:F5:7B:E3:0C:F6:57:65:9F:5C:6E:FA:FD:E6:35:8E
   ```
   *(Or inspect any custom release keystore via `keytool -list -v -keystore your-release.jks`.)*
2. Open **Firebase Console** → Project `strategic-purpose-w3zd3` → **Project Settings** → **Your Apps** → **Lucky Hand Cricket Android** (`com.luckyhandcricket.lucky_hand_cricket`).
3. Click **Add fingerprint**, paste your `SHA-1` value, and save.
4. Download the updated `google-services.json` and place it in `android/app/google-services.json` if adding new OAuth clients.

## 3. Firestore Collections (`lucky-hand-cricket-db`)

- `/users/{uid}` — Public PII-free player profile (`displayName`, `avatarId`, career stats, `lastUsernameChangedAt`).
- `/users_private/{uid}` — Strictly owner-only private data (`email`, Visually Impaired Mode, text scale, commentary preferences, notification prefs, `blockedUserIds`).
- `/matches/{matchId}` — Real-time multiplayer match rooms (`one_v_one`, `team_v_team`, `bcc_tournament`) with invite codes and atomic round progression.
- `/matches/{matchId}/messages/{messageId}` — In-game match chat scoped strictly to match participants.
- `/match_history/{recordId}` — Immutable completed match history using deterministic `${matchId}_${uid}` IDs to prevent duplicate stat counting.
- `/teams/{teamId}` — Player-created cricket teams with logo presets, captain assignment, invite codes, and `/messages` team chat.
- `/tournaments/{tournamentId}` — BCC Tournaments and custom Team Tournaments (fixtures, standings, semi-finals, finals, winner).
- `/notifications/{notificationId}` — Invitations and match/tournament alerts.
- `/reports/{reportId}` — Write-only moderation reports submitted from match chat.

### Backend-Enforced 24-Hour Username Restriction

In `firestore.rules`, any update to `/users/{uid}` that changes `displayName` requires:

```cel
request.time >= resource.data.lastUsernameChangedAt + duration.value(24, 'h')
  && request.resource.data.lastUsernameChangedAt == request.time
```

This prevents bypassing the 24-hour waiting period from a modified client.

## 4. Multilingual AI Commentary Configuration

- Built-in support covers **Tamil, English, Hindi, Telugu, Kannada, and Malayalam** with **7 distinct male & female commentator profiles** per language (including Tamil profiles: **Badri, Krishnan, Aravind, Muthu, Fathima, Priya, Ananya**).
- By default, the app uses Android/Google TTS with distinct voice pitch/rate profiles and natural broadcast scripts (zero paid API required!).
- To connect a custom external AI voice/commentary backend (e.g., Gemini, OpenAI, or ElevenLabs proxy on Cloud Run), enter your HTTPS endpoint in **More → Commentary Settings → Optional External AI Commentary Endpoint**. The app sends JSON `{language, languageCode, commentatorName, style, event, batsman, score, wickets, target, winner}` and reads `{ "text": "..." }`.

## 5. Player Database Notice

The bundled BCC Tournament player catalog marks all included players clearly with `(Sample)` and `isVerifiedRealPlayer: false` so sample records are never confused with verified real-world player feeds. You can replace or extend `lib/data/players_catalog.dart` with your own verified cricket API or Firestore collection.

## 6. Deploying Firestore Rules Updates

Never commit private keys or service-account JSON files to public archives. To redeploy `firestore.rules`:

```bash
gcloud alpha firebase security-rules release "cloud.firestore/lucky-hand-cricket-db" \
  --source=firestore.rules \
  --project=strategic-purpose-w3zd3 \
  --quiet
```

## 7. Security Note on Prototype Rules

The deployed `firestore.rules` enforce authentication, PII separation, owner-only writes, participant-scoped chat, immutable match history, and the 24-hour username lock. Review and verify rules before wide public launch on Google Play Store.
