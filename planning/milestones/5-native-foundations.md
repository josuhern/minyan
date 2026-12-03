# Milestone 5: Native foundations

Status: Pending. Not prepared.

Release: 2.

## Goal

Both native apps sign in against the API through clients generated from the contract, keep the session safely, and show an empty shell with the navigation of each role.

## Decisions the preparation pass must apply

Recorded in `planning/decisions.md` under the dates named.

- Native apps replace the hybrid ones (2026-12-03).
- Kotlin and Swift clients are generated from the OpenAPI file of Milestone 3 (2026-11-29).
- Every user-visible text lives in the apps' resource files from the first screen (2026-12-03).
- The refresh token is kept in the Keystore on Android and the Keychain on iOS (2026-11-29, Sessions).

## Known before preparation

Not a spec. What is already known about the work, as the starting point of the preparation pass.

- Both projects are the IDE's template: one "Hello" screen each (`minyanimandroid/app/src/main/java/com/example/minyanim/MainActivity.kt`, `minyanimios/minyanimios/minyanimios/ContentView.swift`). The Android package is still `com.example.minyanim`.
- The navigation each role needs is in `docs/05-screen-map.md`.
- The preparation pass chooses the generators, where the generated code lives, and whether it is committed or generated at build time.

## Questions for the maintainer

- The lowest Android and iOS versions the apps support.
- Whether the apps keep the identifiers of the hybrid ones (`minyanim.app` on Google Play, App Store id 1520526711), so that they arrive as an update; settled here because the Android package name is fixed from the first build.
- Whether a member can register, and an administrator register a synagogue, from the app, or only on the web.

## Built with the maintainer

It needs Android Studio and Xcode on the maintainer's machine.
