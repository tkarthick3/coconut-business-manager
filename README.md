# Coconut Copra Business Manager — Flutter starter

For a business buying raw coconuts from farms and processing them into copra, coconut shell and coconut husk. This starter does not include coconut-oil manufacturing.

## Purchase module (piece-based for now)
- Farm/supplier name
- Number of coconuts purchased (pieces)
- Purchase rate per coconut (₹/piece)
- Automatically calculated purchase total (pieces × rate per piece)
- Kilogram-based purchasing is intentionally left out for a later version.

## Other included starter features
- Dashboard
- Production batch entry with raw coconut input and copra/shell/husk outputs
- Processing stage notes
- Sales and expense entries
- Basic estimated inventory
- Local SQLite storage

## Run
Install Flutter SDK and Android Studio / Xcode, unzip this project, then run:
  flutter pub get
  flutter run

iOS builds require macOS and Xcode.

## Limitations
This is an early MVP starter, not a production-ready accounting system. It does not yet include kilogram-based purchasing, gross/tare weighbridge slips, supplier balances, batch traceability, drying/moisture logs, automated cost allocation, invoices, cloud backup, authentication, tax reports or audited stock reconciliation. The stock view is a simple estimate. Test and back up data before using it for live operations.

## Build an Android APK using GitHub Actions (phone-only option)

This ZIP includes a GitHub Actions workflow at `.github/workflows/build-android-apk.yml`.
It can build the Android APK in GitHub's cloud; no Flutter installation or computer is
needed on your side.

1. On your Android phone, open https://github.com in Chrome and sign in (create a free
   account if needed).
2. Create a **new public repository** named `coconut-business-manager`.
3. Extract this ZIP using your phone's Files app.
4. In the repository, use **Add file → Upload files**. Upload the contents of the
   extracted folder, including the `.github` folder and `coconut_business_manager`
   folder. If GitHub's mobile page hides these options, use Chrome's menu → **Desktop site**.
5. Commit the uploaded files to the `main` branch.
6. Open the repository's **Actions** tab. Select **Build Android APK**, then
   **Run workflow** if it has not started automatically.
7. Wait for the workflow to finish successfully. Open the completed run and download
   the artifact named `coconut-business-manager-android-apk`.
8. Extract the downloaded artifact ZIP on your phone. Tap `app-release.apk` to install.
   Android may ask you to allow Chrome or Files to install unknown apps; only allow this
   for the APK you built from your own repository.

Important:
- The first cloud build may take several minutes.
- This workflow creates the Android platform files in the cloud before building.
- This is an early starter app. Test it with sample records before using it for live
  business accounts, and keep backups. Do not enter sensitive financial data until
  you have tested the app and its data handling.
- GitHub may change its mobile interface. If a step looks different, tell me what you
  see and I can guide you screen by screen.
