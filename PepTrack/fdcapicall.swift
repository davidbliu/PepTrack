//
//  fdcapicall.swift
//  PepTrack
//
//  Created by UCSC on 1/27/26.
//

import Foundation

// 'foods/search' endpoint
struct FoodSearchResponse: Codable {
    let foods: [Food]?
    let totalHits: Int
}

struct Food: Codable, Identifiable {
    let fdcId: Int? // Used as a unique ID
    let description: String?
    let dataType: String?
    let publishedDate: String?
    let foodNutrients: [Nutrient]?
    var id = UUID() // Needed for Identifiable
    
    // Map JSON keys to Swift property names if they differ
    private enum CodingKeys: String, CodingKey {
        case fdcId
        case description
        case dataType
        case publishedDate
        case foodNutrients
    }
}

// Error
enum FDCAPIError: Error {
    case invalidURL
    case networkError(Error)
    case decodingError(Error)
    case apiError(String)
}

// Search for foods using a query, our API key, returning a list of foods
func searchFoods(query: String, apiKey: String) async throws -> [Food] {
    guard let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed)
    else {
        throw FDCAPIError.invalidURL
    }

    // Use the url for our APPI call
    let urlString = "https://api.nal.usda.gov/fdc/v1/foods/search?api_key=\(apiKey)&query=\(encodedQuery)"
    guard let url = URL(string: urlString) else {
        throw FDCAPIError.invalidURL
    }
    
    // Fetch data using url
    let (data, response) = try await URLSession.shared.data(from: url)
    
    // Chekc for response
    if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
        // Handle API-specific errors or bad responses
        throw FDCAPIError.apiError("Bad response: \(httpResponse.statusCode)")
    }
    
    // Decode
    do {
        let decoder = JSONDecoder()
        let searchResponse = try decoder.decode(FoodSearchResponse.self, from: data)
        return searchResponse.foods ?? []
    } catch {
        throw FDCAPIError.decodingError(error)
    }
}

// Nutrient struct
struct Nutrient: Codable, Identifiable {
    let nutrientId: Int?
    let nutrientName: String?
    let nutrientNumber: String?
    let unitName: String?
    let value: Double?
    
    var id: Int { nutrientId ?? UUID().hashValue }
    
    // Computed properties for convenience to match expected interface
    var name: String? { nutrientName }
    var amount: Double? { value }
    
    private enum CodingKeys: String, CodingKey {
        case nutrientId
        case nutrientName
        case nutrientNumber
        case unitName
        case value
    }
}
