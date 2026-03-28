# Recipe App

## Project Overview
A SwiftUI + SwiftData recipe app for iPhone and Mac. Users can create recipes with a title, description, ingredients, numbered steps, tips, and an optional photo. Includes a paste-and-parse feature that auto-splits pasted recipe text (including Chinese Xiaohongshu format) into structured fields.

## Build & Run
- Open `Recipe.xcodeproj` in Xcode
- Select an iPhone simulator or "My Mac" as the build destination
- Build and run (Cmd+R)

## Architecture
- **SwiftUI** for all views
- **SwiftData** for persistence (`@Model` class `Recipe`)
- Multiplatform (iOS + macOS) with `#if os(iOS)` / `#if canImport(UIKit)` conditionals for platform-specific APIs

## Key Files
- `Recipe/Item.swift` — `Recipe` data model (SwiftData `@Model`)
- `Recipe/ContentView.swift` — Main recipe list view
- `Recipe/RecipeRowView.swift` — List row component
- `Recipe/RecipeDetailView.swift` — Read-only recipe detail view
- `Recipe/RecipeFormView.swift` — Add/edit form with paste-and-parse sheet
- `Recipe/RecipeTextParser.swift` — Text parser for recipe formats (Chinese & English)
- `Recipe/RecipeApp.swift` — App entry point

## Code Style
- PascalCase for types, camelCase for properties/methods
- `@State private var` for SwiftUI state, `let` for constants
- 4-space indentation
- Use Swift async/await, avoid Combine
- Use Testing framework for unit tests, XCUIAutomation for UI tests

## Platform Conditionals
When adding platform-specific APIs:
- Use `#if canImport(UIKit)` / `#if canImport(AppKit)` for image handling (UIImage vs NSImage)
- Use `#if os(iOS)` for iOS-only modifiers (`.navigationBarTitleDisplayMode`, `.keyboardType`, `.textInputAutocapitalization`, `.presentationDetents`)
- Use `.primaryAction` / `.cancellationAction` / `.confirmationAction` toolbar placements (cross-platform)
