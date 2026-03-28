//
//  RecipeFormView.swift
//  Recipe
//
//  Created by Yikang Wang on 3/27/26.
//

import SwiftUI
import SwiftData
import PhotosUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

struct RecipeFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var recipe: Recipe?

    @State private var title: String = ""
    @State private var descriptionText: String = ""
    @State private var ingredients: String = ""
    @State private var steps: [String] = [""]
    @State private var tips: [String] = []
    @State private var imageData: Data?
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var sourceURL: String = ""
    @State private var pasteText: String = ""
    @State private var showingPasteSheet = false

    private var isNewRecipe: Bool { recipe == nil }

    var body: some View {
        Form {
            // Paste & Parse + Source URL
            Section {
                Button {
                    showingPasteSheet = true
                } label: {
                    Label("Paste Recipe Text", systemImage: "doc.on.clipboard")
                }

                HStack {
                    Image(systemName: "link")
                        .foregroundStyle(.secondary)
                    TextField("Paste recipe URL here...", text: $sourceURL)
                        .textContentType(.URL)
                        .autocorrectionDisabled()
                        #if os(iOS)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        #endif
                }

                if let url = URL(string: sourceURL), url.scheme != nil {
                    Button {
                        openURL(url)
                    } label: {
                        Label("Open in Browser", systemImage: "arrow.up.right.square")
                            .font(.caption)
                    }
                }
            } header: {
                Text("Import")
            } footer: {
                Text("Paste text copied from a website to auto-fill title, steps, ingredients, and tips.")
            }

            // Photo section
            Section {
                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                    Group {
                        if let imageData, let photo = nativeImage(from: imageData) {
                            photo
                                .resizable()
                                .scaledToFill()
                                .frame(maxWidth: .infinity)
                                .frame(height: 200)
                                .clipped()
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        } else {
                            VStack(spacing: 10) {
                                Image(systemName: "photo.on.rectangle.angled")
                                    .font(.system(size: 32))
                                    .foregroundStyle(.secondary)
                                Text("Tap to add a photo")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 140)
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                    .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [8, 4]))
                                    .foregroundStyle(.quaternary)
                            )
                        }
                    }
                }
                .buttonStyle(.plain)

                if imageData != nil {
                    Button("Remove Photo", role: .destructive) {
                        withAnimation {
                            imageData = nil
                            selectedPhoto = nil
                        }
                    }
                    .font(.caption)
                }
            }

            // Title & description
            Section("Details") {
                TextField("Recipe Title", text: $title)
                    .font(.title3)
                TextField("Description or notes...", text: $descriptionText, axis: .vertical)
                    .lineLimit(3...6)
            }

            // Ingredients
            Section("Ingredients") {
                TextField("e.g. eggs, flour, butter...", text: $ingredients, axis: .vertical)
                    .lineLimit(3...8)
            }

            // Steps
            Section {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, _ in
                    HStack(alignment: .top, spacing: 10) {
                        Text("\(index + 1)")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundStyle(.white)
                            .frame(width: 22, height: 22)
                            .background(Circle().fill(.blue.gradient))
                            .padding(.top, 6)

                        TextField("Describe step \(index + 1)...", text: $steps[index], axis: .vertical)
                            .lineLimit(2...5)
                    }
                }
                .onDelete(perform: deleteSteps)
                .onMove(perform: moveSteps)

                Button {
                    withAnimation {
                        steps.append("")
                    }
                } label: {
                    Label("Add Step", systemImage: "plus.circle.fill")
                        .foregroundStyle(.blue)
                }
            } header: {
                HStack {
                    Text("Steps")
                    Spacer()
                    Text("\(steps.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.count) added")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            // Tips
            if !tips.isEmpty {
                Section {
                    ForEach(Array(tips.enumerated()), id: \.offset) { index, _ in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "lightbulb")
                                .font(.caption)
                                .foregroundStyle(.orange)
                                .padding(.top, 6)

                            TextField("Tip \(index + 1)...", text: $tips[index], axis: .vertical)
                                .lineLimit(2...4)
                        }
                    }
                    .onDelete(perform: deleteTips)

                    Button {
                        withAnimation {
                            tips.append("")
                        }
                    } label: {
                        Label("Add Tip", systemImage: "plus.circle.fill")
                            .foregroundStyle(.orange)
                    }
                } header: {
                    Text("Tips")
                }
            }
        }
        .navigationTitle(isNewRecipe ? "New Recipe" : "Edit Recipe")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") {
                    dismiss()
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    save()
                }
                .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                .fontWeight(.semibold)
            }
        }
        .onAppear {
            if let recipe {
                title = recipe.title
                descriptionText = recipe.descriptionText
                ingredients = recipe.ingredients
                steps = recipe.steps.isEmpty ? [""] : recipe.steps
                tips = recipe.tips
                imageData = recipe.imageData
                sourceURL = recipe.sourceURL
            }
        }
        .onChange(of: selectedPhoto) { _, newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self) {
                    imageData = data
                }
            }
        }
        .sheet(isPresented: $showingPasteSheet) {
            NavigationStack {
                PasteParseSheet(pasteText: $pasteText) { parsed in
                    applyParsedRecipe(parsed)
                }
            }
            #if os(iOS)
            .presentationDetents([.large])
            #endif
        }
    }

    private func applyParsedRecipe(_ parsed: RecipeTextParser.ParsedRecipe) {
        withAnimation {
            if !parsed.steps.isEmpty {
                steps = parsed.steps
            }
            if !parsed.title.isEmpty && title.isEmpty {
                title = parsed.title
            }
            if !parsed.description.isEmpty && descriptionText.isEmpty {
                descriptionText = parsed.description
            }
            if !parsed.ingredients.isEmpty && ingredients.isEmpty {
                ingredients = parsed.ingredients
            }
            if !parsed.tips.isEmpty {
                tips = parsed.tips
            }
        }
    }

    private func deleteSteps(at offsets: IndexSet) {
        steps.remove(atOffsets: offsets)
        if steps.isEmpty {
            steps = [""]
        }
    }

    private func deleteTips(at offsets: IndexSet) {
        tips.remove(atOffsets: offsets)
    }

    private func moveSteps(from source: IndexSet, to destination: Int) {
        steps.move(fromOffsets: source, toOffset: destination)
    }

    private func nativeImage(from data: Data) -> Image? {
        #if canImport(UIKit)
        guard let uiImage = UIImage(data: data) else { return nil }
        return Image(uiImage: uiImage)
        #elseif canImport(AppKit)
        guard let nsImage = NSImage(data: data) else { return nil }
        return Image(nsImage: nsImage)
        #endif
    }

    private func save() {
        let filteredSteps = steps.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        let filteredTips = tips.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }

        if let recipe {
            recipe.title = title.trimmingCharacters(in: .whitespaces)
            recipe.descriptionText = descriptionText.trimmingCharacters(in: .whitespaces)
            recipe.ingredients = ingredients.trimmingCharacters(in: .whitespaces)
            recipe.steps = filteredSteps
            recipe.tips = filteredTips
            recipe.imageData = imageData
            recipe.sourceURL = sourceURL.trimmingCharacters(in: .whitespaces)
        } else {
            let newRecipe = Recipe(
                title: title.trimmingCharacters(in: .whitespaces),
                descriptionText: descriptionText.trimmingCharacters(in: .whitespaces),
                ingredients: ingredients.trimmingCharacters(in: .whitespaces),
                steps: filteredSteps,
                tips: filteredTips,
                imageData: imageData,
                sourceURL: sourceURL.trimmingCharacters(in: .whitespaces)
            )
            modelContext.insert(newRecipe)
        }

        dismiss()
    }
}

// MARK: - Paste & Parse Sheet

struct PasteParseSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var pasteText: String
    var onParse: (RecipeTextParser.ParsedRecipe) -> Void

    @State private var preview: RecipeTextParser.ParsedRecipe?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Text editor area
            VStack(alignment: .leading, spacing: 8) {
                Text("Paste the recipe text below — numbered steps, bullet points, section headers, and tips will be auto-detected.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                TextEditor(text: $pasteText)
                    .font(.body)
                    .frame(minHeight: 200)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(.separator, lineWidth: 1)
                    )
                    .onChange(of: pasteText) { _, newValue in
                        if !newValue.isEmpty {
                            preview = RecipeTextParser.parse(newValue)
                        } else {
                            preview = nil
                        }
                    }
            }
            .padding()

            // Preview
            if let preview, !preview.steps.isEmpty {
                Divider()

                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        if !preview.title.isEmpty {
                            Label(preview.title, systemImage: "textformat")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        if !preview.ingredients.isEmpty {
                            Label("Ingredients detected", systemImage: "basket")
                                .font(.caption)
                                .foregroundStyle(.green)
                        }

                        Label("\(preview.steps.count) step\(preview.steps.count == 1 ? "" : "s") detected", systemImage: "list.number")
                            .font(.caption)
                            .foregroundStyle(.blue)

                        VStack(alignment: .leading, spacing: 4) {
                            ForEach(Array(preview.steps.prefix(5).enumerated()), id: \.offset) { index, step in
                                HStack(alignment: .top, spacing: 8) {
                                    Text("\(index + 1).")
                                        .font(.caption)
                                        .fontWeight(.bold)
                                        .foregroundStyle(.blue)
                                    Text(step)
                                        .font(.caption)
                                        .lineLimit(2)
                                }
                            }
                            if preview.steps.count > 5 {
                                Text("... and \(preview.steps.count - 5) more")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        if !preview.tips.isEmpty {
                            Label("\(preview.tips.count) tip\(preview.tips.count == 1 ? "" : "s") detected", systemImage: "lightbulb")
                                .font(.caption)
                                .foregroundStyle(.orange)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                }
                .frame(maxHeight: 200)
            }

            Spacer()
        }
        .navigationTitle("Paste Recipe Text")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Import") {
                    if let preview {
                        onParse(preview)
                    } else {
                        let parsed = RecipeTextParser.parse(pasteText)
                        onParse(parsed)
                    }
                    dismiss()
                }
                .fontWeight(.semibold)
                .disabled(pasteText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
    }
}
