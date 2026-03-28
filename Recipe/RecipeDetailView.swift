//
//  RecipeDetailView.swift
//  Recipe
//
//  Created by Yikang Wang on 3/27/26.
//

import SwiftUI
import SwiftData
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

struct RecipeDetailView: View {
    let recipe: Recipe
    @Environment(\.openURL) private var openURL
    @State private var showingEditForm = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // Hero image
                if let imageData = recipe.imageData,
                   let heroImage = nativeImage(from: imageData) {
                    heroImage
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 280)
                        .clipped()
                } else {
                    LinearGradient(
                        colors: [.blue.opacity(0.12), .purple.opacity(0.08)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .frame(height: 200)
                    .overlay {
                        Image(systemName: "fork.knife")
                            .font(.system(size: 48))
                            .foregroundStyle(.secondary.opacity(0.3))
                    }
                }

                VStack(alignment: .leading, spacing: 24) {
                    // Title and description
                    VStack(alignment: .leading, spacing: 8) {
                        Text(recipe.title.isEmpty ? "Untitled Recipe" : recipe.title)
                            .font(.largeTitle)
                            .fontWeight(.bold)

                        if !recipe.descriptionText.isEmpty {
                            Text(recipe.descriptionText)
                                .font(.body)
                                .foregroundStyle(.secondary)
                        }

                        if !recipe.sourceURL.isEmpty, let url = URL(string: recipe.sourceURL) {
                            Button {
                                openURL(url)
                            } label: {
                                Label {
                                    Text(url.host ?? recipe.sourceURL)
                                        .lineLimit(1)
                                } icon: {
                                    Image(systemName: "link")
                                }
                                .font(.subheadline)
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(.blue)
                        }
                    }

                    // Ingredients
                    if !recipe.ingredients.isEmpty {
                        Divider()

                        HStack(spacing: 6) {
                            Image(systemName: "basket")
                            Text("Ingredients")
                                .font(.title3)
                                .fontWeight(.semibold)
                        }

                        Text(recipe.ingredients)
                            .font(.body)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(.green.opacity(0.05))
                            )
                    }

                    // Steps
                    if !recipe.steps.isEmpty {
                        Divider()

                        HStack(spacing: 6) {
                            Image(systemName: "list.number")
                            Text("Steps")
                                .font(.title3)
                                .fontWeight(.semibold)
                            Spacer()
                            Text("\(recipe.steps.count) total")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }

                        VStack(spacing: 12) {
                            ForEach(Array(recipe.steps.enumerated()), id: \.offset) { index, step in
                                HStack(alignment: .top, spacing: 14) {
                                    Text("\(index + 1)")
                                        .font(.subheadline)
                                        .fontWeight(.bold)
                                        .foregroundStyle(.white)
                                        .frame(width: 30, height: 30)
                                        .background(
                                            Circle()
                                                .fill(.blue.gradient)
                                        )

                                    Text(step)
                                        .font(.body)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(.top, 4)
                                }
                                .padding(12)
                                .background(
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(.blue.opacity(0.04))
                                )
                            }
                        }
                    }

                    // Tips
                    if !recipe.tips.isEmpty {
                        Divider()

                        HStack(spacing: 6) {
                            Image(systemName: "lightbulb")
                            Text("Tips")
                                .font(.title3)
                                .fontWeight(.semibold)
                        }

                        VStack(spacing: 8) {
                            ForEach(Array(recipe.tips.enumerated()), id: \.offset) { _, tip in
                                HStack(alignment: .top, spacing: 10) {
                                    Image(systemName: "lightbulb.fill")
                                        .font(.caption)
                                        .foregroundStyle(.orange)
                                        .padding(.top, 3)

                                    Text(tip)
                                        .font(.body)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                .padding(12)
                                .background(
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(.orange.opacity(0.05))
                                )
                            }
                        }
                    }
                }
                .padding(20)
            }
        }
        .navigationTitle(recipe.title.isEmpty ? "Untitled Recipe" : recipe.title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingEditForm = true
                } label: {
                    Label("Edit", systemImage: "pencil")
                }
            }
        }
        .sheet(isPresented: $showingEditForm) {
            NavigationStack {
                RecipeFormView(recipe: recipe)
            }
        }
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
}
