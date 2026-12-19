# Publishing ChronoDial to the App Store

Everything in the code is ready. These steps need your own accounts, so only you can do them. Do them in order. No Mac is needed: GitHub's macOS machines build and upload the app.

**Bundle ID:** `com.sasankurd.chronodial` (permanent)
**Privacy policy URL:** https://chronodial.b5gnjhd6jj.workers.dev/privacy.html

---

## 1. Join the Apple Developer Program

developer.apple.com/programs → Enroll ($99/year). Approval usually takes 1–2 days. As an individual, your name is shown as the seller.

## 2. Register the app ID

developer.apple.com → Certificates, Identifiers & Profiles → Identifiers → **+** → App IDs → App.

- Description: ChronoDial
- Bundle ID (explicit): `com.sasankurd.chronodial`
- Capabilities: tick **Sign in with Apple**

## 3. Create the app in App Store Connect

appstoreconnect.apple.com → Apps → **+** → New App.

- Platform: iOS · Name: ChronoDial · Primary language: English
- Bundle ID: pick `com.sasankurd.chronodial` · SKU: `chronodial-ios`

## 4. Create an App Store Connect API key

App Store Connect → Users and Access → Integrations → App Store Connect API → **+**.

- Name: GitHub · Access: **Admin** (needed so GitHub can create signing certificates)
- Download the `.p8` file. Apple lets you download it **once**.
- Note the **Key ID** and the **Issuer ID** shown on that page.
- Your **Team ID** is on developer.apple.com → Account → Membership details.

## 5. Add four secrets to GitHub

github.com/sasankurd/chronodial → Settings → Secrets and variables → Actions → New repository secret:

| Name | Value |
|---|---|
| `APPSTORE_KEY_ID` | Key ID from step 4 |
| `APPSTORE_ISSUER_ID` | Issuer ID from step 4 |
| `APPSTORE_API_PRIVATE_KEY` | The full text of the `.p8` file, including the BEGIN/END lines |
| `APPLE_TEAM_ID` | Team ID from step 4 |

## 6. Set up Firebase (for sign-in and backup)

Until this is done the app still works, and Settings says sign-in isn't set up yet.

1. console.firebase.google.com → Add project → name it ChronoDial. Google Analytics isn't needed.
2. **Authentication** → Get started → Sign-in method → enable **Google** and **Apple**.
3. **Firestore Database** → Create database (production mode, nearest region) → Rules tab → paste the contents of `firestore.rules` from this repo → Publish.
4. Project settings → Your apps → add an **iOS** app with bundle ID `com.sasankurd.chronodial`. Download `GoogleService-Info.plist`.
5. Add a **Web** app too (for the Cloudflare site) and copy its config.
6. Authentication → Settings → Authorized domains → add `chronodial.b5gnjhd6jj.workers.dev`.
7. Send Claude the values from `GoogleService-Info.plist` (`API_KEY`, `GOOGLE_APP_ID`, `GCM_SENDER_ID`, `PROJECT_ID`, `CLIENT_ID`, `REVERSED_CLIENT_ID`) and the web config. These are public identifiers, not passwords. Claude fills them into `lib/firebase_options.dart` and `ios/Runner/Info.plist`.

Sign in with Apple **on the website** additionally needs an Apple "Services ID". On iPhone it works without one, so it can wait.

## 7. Upload a build

github.com/sasankurd/chronodial → Actions → **iOS release (upload to App Store Connect)** → Run workflow.

After about 20 minutes the build shows up in App Store Connect → TestFlight. Install it on your iPhone with the TestFlight app and try everything once.

## 8. Fill in the App Store listing

App Store Connect → your app → the version page.

**Screenshots:** iPhone 6.9" display, 1320 × 2868 px, 3 to 10 images. Take them in TestFlight on your phone. Apple scales them for other sizes.

**Subtitle** (30 characters max):
> Mechanical focus timer

**Description:**
> ChronoDial turns your phone into a precision instrument for focus. Turn the machined dial to set a session, feel every detent click under your thumb, and watch the glowing arc unwind.
>
> Seven instruments in one dial:
> • Deep Work: Pomodoro sessions with automatic breaks
> • Flowtime: count up and earn a break worth 20% of your flow
> • Interval: work, rest and rounds with 3-2-1 cues
> • Breathwork: Box, 4-7-8 and Resonant breathing with a living orb
> • Sleep Mixer: brown noise, rain, fan and vinyl with a gentle fade-out
> • Desk Clock: Classic, Digital and Old Money watch faces
> • Blind Stop: stop a hidden stopwatch exactly on target
>
> Three hardware skins, four themes and 20 languages including Kurdish. Streaks and a focus heatmap keep you honest.
>
> No ads. No tracking. Works fully offline. Sign in with Apple or Google only if you want your stats backed up across devices.

**Keywords** (100 characters max):
> focus,timer,pomodoro,productivity,study,breathing,hiit,interval,sleep,sounds,clock,flow

**Support URL:** your contact page or `mailto:` link. **Marketing URL:** optional.
**Category:** Productivity (secondary: Health & Fitness) · **Price:** Free · **Age rating:** 4+

**App Privacy** (the privacy "nutrition label"):
- Data collected: **Contact Info → Name, Email Address** and **User Content → Other User Content** (focus stats).
- For each: used for **App Functionality**, **linked to the user**, **not** used for tracking.
- Everything else: not collected.

**Notes for the App Review team:**
> Sign-in is optional and only enables backup and sync of the user's own stats. Every feature works without an account. Accounts can be deleted in Settings → Account → Delete account. Sign in with Apple is offered next to Google sign-in.

## 9. Submit for review

Add the TestFlight build to the version → Add for Review → Submit. Review usually takes 1–3 days. If Apple asks for changes, paste their message to Claude.

---

### What's already handled in the code

- Sign in with Apple is offered with Google sign-in, as Apple requires (guideline 4.8).
- Sign-in is optional, and nothing is locked behind it (5.1.1).
- Account deletion is in the app and revokes the Sign in with Apple token (5.1.1(v)).
- Privacy policy page with a link to it in Settings (5.1.1(i)).
- Encryption export answer set in Info.plist, so you aren't asked on every upload.
- iPhone-only, portrait, app icon without transparency, Sign in with Apple entitlement.

### Before you submit, replace

- `CONTACT_EMAIL` in `web_extra/privacy.html`: an email address where people can reach you.
