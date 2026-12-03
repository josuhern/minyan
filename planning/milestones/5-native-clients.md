# Milestone 5: Native clients

Status: Pending. Not prepared.

## Goal

Kotlin and Swift clients generated from the OpenAPI file compile inside the Android and iOS projects.

## Decisions the preparation pass must apply

Recorded 2026-11-29 in `planning/decisions.md`.

- This plan builds no native screens and no push notifications.

## Known before preparation

Not a spec. What is already known about the work, as the starting point of the preparation pass.

- Both projects are the IDE's template: one "Hello" screen each (`MainActivity.kt`, `ContentView.swift`).
- The preparation pass chooses the generators and where the generated code lives, and decides whether it is committed or generated at build time.

## Built with the maintainer

This milestone is built in a session with the maintainer: it needs Android Studio and Xcode on their machine.
