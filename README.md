# NutriScan

NutriScan is a standalone SwiftUI nutrition tracking app extracted from a larger local prototype. It lets you log meals from AI-analyzed photos, search a Supabase-backed food catalog, and track daily nutrition totals.

## Features

- Scan a food photo and estimate nutrition with Gemini
- Search foods from a Supabase catalog
- Add, edit, and delete nutrition entries
- Track daily totals for calories, protein, carbs, fat, sugar, and sodium
- Use mock scan mode in the simulator

## Requirements

- Xcode 16+
- iOS 18.6 deployment target
- A Gemini API key
- A Supabase project with the expected tables

## Setup

1. Copy `.env.sample` to a local xcconfig or set the same values in Xcode build settings.
2. Fill in these values locally:
   - `GEMINI_API_KEY`
   - `SUPABASE_URL`
   - `SUPABASE_ANON_KEY`
3. Open `NutriScan/NutriScan.xcodeproj` in Xcode.
4. Let Xcode resolve the `supabase-swift` package.
5. Update the bundle identifier and signing team for your account.
6. Build and run.

## Supabase package

This project uses:

- `https://github.com/supabase-community/supabase-swift`
- minimum version `2.5.1`

## Notes

- The committed project contains placeholders only and no real credentials.
- Camera and photo-library usage descriptions are already configured in the target settings.
- The app expects `food_entries` and `food_catalog` tables to exist in Supabase.
