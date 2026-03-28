//
//  Item.swift
//  Recipe
//
//  Created by Yikang Wang on 3/27/26.
//

import Foundation
import SwiftData

@Model
final class Recipe {
    var id: UUID
    var title: String
    var descriptionText: String
    var ingredients: String
    var steps: [String]
    var tips: [String]
    @Attribute(.externalStorage) var imageData: Data?
    var sourceURL: String
    var timestamp: Date

    init(title: String = "", descriptionText: String = "", ingredients: String = "", steps: [String] = [], tips: [String] = [], imageData: Data? = nil, sourceURL: String = "", timestamp: Date = .now) {
        self.id = UUID()
        self.title = title
        self.descriptionText = descriptionText
        self.ingredients = ingredients
        self.steps = steps
        self.tips = tips
        self.imageData = imageData
        self.sourceURL = sourceURL
        self.timestamp = timestamp
    }
}
