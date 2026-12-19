# Publishing ChronoDial on Google Play

The code side is ready. These steps need your own Google account. You can do them all from a browser on your phone or computer. No Android Studio needed: GitHub builds the app.

**Package name:** `com.sasankurd.chronodial` (permanent)
**Privacy policy:** https://chronodial.b5gnjhd6jj.workers.dev/privacy.html
**Account deletion page:** https://chronodial.b5gnjhd6jj.workers.dev/privacy.html#delete

---

## 1. Create a Play Console developer account

play.google.com/console → sign up → choose **Personal** → pay the one-time $25 fee → verify your identity (ID document) and your Android phone. Verification can take a few days.

> **New personal accounts must run a closed test first:** at least 12 testers, opted in for 14 days in a row, before you can publish to everyone. Line up 15–20 friends, family or colleagues with Android phones now. Each one needs a Google account.

## 2. Create the app

Play Console → Create app.

- App name: ChronoDial · Default language: English (United States)
- App · Free
- Accept the declarations

## 3. Build the app bundle

The upload key (the file that signs every update you publish) has to be stored in GitHub first. Ask Claude to finish that step. After that:

github.com/sasankurd/chronodial → Actions → **Android release (Play Store bundle)** → Run workflow. When it finishes (about 10 minutes), open the run and download **chronodial-N.aab** from Artifacts. Unzip it to get `app-release.aab`.

## 4. Upload to a closed test

Play Console → your app → Test and release → Testing → **Closed testing** → Create track (or use "Alpha") → Testers: create an email list with your testers → Create new release → upload `app-release.aab`.

When asked, keep **Play App Signing** on (the default). Google holds the final signing key, so a lost upload key can be replaced.

Release name: `1.0.0`. Release notes:
> First release of ChronoDial.

Send testers the opt-in link from the Testers tab. They must tap **Become a tester** and install the app. The 14 days start once 12 of them are opted in.

## 5. Store listing

Grow users → Store presence → Main store listing.

**Short description** (80 characters max):
> A mechanical dial for focus: Pomodoro, flow, HIIT, breathing and sleep sounds.

**Full description:**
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
> Three hardware skins, four themes and 20 languages including Kurdish (Sorani and Kurmanji). Streaks and a focus heatmap keep you honest.
>
> No ads. No tracking. Works fully offline. Sign in with Google or Apple only if you want your stats backed up across devices.

**Graphics** (files are in the `store/` folder):
- App icon: `store/play_icon_512.png`
- Feature graphic: `store/play_feature_graphic_1024x500.png`
- Phone screenshots: 2–8 images. Take them on your phone once the test build is installed.

**Category:** Productivity · **Contact email:** your email · **Website:** optional.

## 6. App content (Policy → App content)

- **Privacy policy:** the URL above.
- **Ads:** No, the app contains no ads.
- **App access:** All functionality is available without special access. Sign-in is optional.
- **Content rating:** start the questionnaire, category *Utility / Productivity*, answer **No** to everything. Expected rating: Everyone / PEGI 3.
- **Target audience:** 13 and over. This keeps you out of the stricter Families programme.
- **News app:** No. **Government app:** No. **Financial features:** none. **Health:** none.
- **Data safety:**
  - Does your app collect or share user data? **Yes**
  - Is data encrypted in transit? **Yes**
  - Can users request deletion? **Yes**. Deletion URL: the account deletion page above.
  - Data types collected: **Personal info → Name, Email address**; **App activity → Other user-generated content** (focus stats).
  - For each: collected, **not shared**, **optional** (only if the user signs in), purpose **App functionality** and **Account management**.

## 7. Apply for production

After 14 days with 12+ opted-in testers: Dashboard → **Apply for production** → answer the questions about your test. Google usually replies within 7 days. Then promote the closed-test release to Production and send it for review.

## 8. Every update after that

Bump `version:` in `pubspec.yaml` (for example `1.0.1+1`), run the **Android release** workflow again, and upload the new `.aab` to the track you want. The build number goes up automatically with every run.

**Optional, saves the manual upload:** Play Console → Setup → API access → create a Google Cloud service account with *Release manager* permission → download its JSON key → add it as the GitHub secret `PLAY_SERVICE_ACCOUNT_JSON`. The workflow then uploads each build to Internal testing as a draft on its own. Google requires the very first upload to be done by hand (step 4).

## Firebase on Android (for sign-in)

Only needed when you turn sign-in on (see APP_STORE.md step 6). In the Firebase project:

1. Add an **Android** app with package `com.sasankurd.chronodial`.
2. Add two SHA-1 fingerprints to it: the upload key's (Claude can give you this) and the **app signing key** from Play Console → Test and release → App integrity → App signing.
3. Send Claude the Android `API_KEY`, `APP_ID` and the **Web client ID** (Authentication → Sign-in method → Google → Web SDK configuration).

Before you publish, replace `CONTACT_EMAIL` in `web_extra/privacy.html` with your email.
