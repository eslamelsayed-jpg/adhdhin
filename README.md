# أذِّن · Adhdhin

Prayer times and adhan, for every country and every governorate.

Adhdhin computes the five daily prayers plus sunrise for the place you are in,
using that country's own calculation method, in that place's own timezone. The
whole world gazetteer ships inside the app, so location search and the
calculation both work with no network at all.

## What is in here

```
lib/
  core/tokens.dart          colours, fonts and metrics sampled from the locked design
  data/places.dart          the bundled gazetteer: countries, regions, cities
  data/prayer_engine.dart   calculation methods, high-latitude rules, timezones
  data/locator.dart         device position -> nearest governorate, offline
  features/splash           opening screen (once per cold start)
  features/home             today's times for the chosen place
  features/location         country -> governorate -> city picker, with search
  features/about            the About screen
assets/
  data/                     generated gazetteer (see "Data" below)
  fonts/                    IBM Plex Sans Arabic, Noto Nastaliq Urdu
  branding/                 the locked launcher artwork
tool/verify.dart            prints what the app computes, for the accuracy check
```

## Build

```bash
flutter pub get
flutter build apk --release --target-platform android-arm64
```

The APK lands in `build/app/outputs/flutter-apk/app-release.apk`. It is signed
with the debug key: this project ships as a direct APK, not through Google Play,
so a release keystore is only needed if the app is ever published.

## Data

The gazetteer in `assets/data` is generated, not hand written:

* **GeoNames** (`cities500`, `admin1CodesASCII`, `countryInfo`, `alternateNames`)
  for coordinates, administrative regions, timezones and Arabic place names.
  GeoNames is licensed CC BY 4.0 — https://www.geonames.org/
* **CLDR** for Arabic country names.

It is rebuilt with `python3 tool/build_places.py` (downloads the dumps, writes
the three TSV files). Coverage: every country, every admin-1 region that exists
in the source, and every settlement of 5,000 people or more.

## Calculation methods

`lib/data/prayer_engine.dart` maps each country to the method its authority
actually publishes with: Egyptian General Authority for Egypt and Sudan, Umm
al-Qura for Saudi Arabia and the Gulf, Karachi for South Asia, ISNA for North
America, Moonsighting Committee for the British Isles, Singapore for South-East
Asia, Diyanet for Turkey, Tehran for Iran, Muslim World League as the neutral
default. Hanafi Asr for South Asia; night-division rules above 48° latitude.

## Audio

The adhan and dua recordings are **not** in this repository. They come from
third-party sources whose rights are not settled, so committing them here would
publish them. They are injected into the APK at build time from a local
`assets/audio/` folder that is git-ignored, and the downloadable voices are
served from the project owner's own storage.
