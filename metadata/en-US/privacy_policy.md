# OptionBrief Privacy Policy

**Effective Date:** December 21, 2026  
**Developer:** Fang Bao / KZG Studio (Apple Developer Team `M28HS2882B`)  
**Bundle Identifiers:** `com.kzg.optionbrief` · `com.kzg.optionbrief.widget`

## 1. Zero Personal Data Collection

OptionBrief (KZG Option House) is engineered with a strict privacy-first, local-only architecture:

- **No Account or Login Required:** You do not register an account, sign in, or submit your name, email address, phone number, brokerage credentials, or portfolio holdings.
- **Zero Tracking & Zero Ads:** OptionBrief contains no advertising SDKs, no third-party analytics or crash-telemetry SDKs, and no cross-app tracking identifiers (`IDFA`). Our App Privacy declaration is **Data Not Collected** (`NSPrivacyTracking = false`).
- **On-Device Preferences & Notes:** Your language and theme settings, custom watchlist desks, symbol thesis notes, local threshold alert rules, and cached market snapshots are stored exclusively on your device via standard iOS local storage (`UserDefaults`, `CA92.1`) and sandboxed application files. You can reset all local preferences inside Settings or remove all data at any time by uninstalling the app.

## 2. Optional Massive.com API Key (iOS Keychain Only)

OptionBrief works fully offline out of the box using its bundled historical baseline. If you choose to enable live options chain snapshots:

- **Hardware-Backed Keychain Storage:** Any Massive.com API key you enter is stored exclusively on your device inside the encrypted iOS Keychain (`kSecClassGenericPassword` with `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`). It is never written to `UserDefaults`, never logged, never backed up to KZG servers, and never shared with third parties.
- **Direct HTTPS Market Requests:** When live refresh is active in Direct mode, your device communicates directly over HTTPS with `https://api.massive.com` (or fallback `https://api.polygon.io`) solely to retrieve public option chain, aggregate, and market-status data. Your use of a Massive.com API key is governed by Massive.com's own terms and privacy policy.
- **Optional Self-Hosted Proxy Mode:** If you configure your own HTTPS relay server URL in Settings, market data requests are sent only to the endpoint you explicitly specify.
- **One-Tap Removal:** You may remove your stored API key or proxy URL at any time in **Settings -> Data Source**.

## 3. Photo Library Write-Only Access

When you explicitly tap **Save to Photos** in Export Studio to save a rendered US Options Minute Sheet PNG, iOS prompts for add-only Photo Library permission (`NSPhotoLibraryAddUsageDescription`). OptionBrief cannot read, scan, or access your existing photos.

## 4. Informational & Educational Disclaimer

OptionBrief provides options market data visualization, historical aggregate statistics, and theoretical Black-Scholes payoff modeling strictly for informational and educational purposes. It does not provide brokerage services, trade execution, or personalized investment advice.

## 5. Contact

For privacy questions or compliance requests, contact the developer at:  
**Email:** [baofang4@gmail.com](mailto:baofang4@gmail.com)
