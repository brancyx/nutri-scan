import Foundation
import UIKit

struct GeminiService {
    let apiKey: String

    enum GeminiError: Error {
        case noImageData
        case noResponse
    }

    func analyze(image: UIImage, additionalContext: String = "") async throws -> FoodResult {
        guard let imageData = image.jpegData(compressionQuality: 0.1)?.base64EncodedString() else {
            throw GeminiError.noImageData
        }

        let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=\(apiKey)")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")

        let contextSuffix = additionalContext.isEmpty ? "" : "\nAdditional context from user: \(additionalContext)"
        let prompt = """
        Identify the food in this image. Return ONLY a JSON object with these keys:
        "name", "calories", "protein", "carbs", "fat", "sugar", "sodium".
        Use integers for numbers.
        Units: sugar in grams (g), sodium in milligrams (mg).
        Example: {"name": "Pizza", "calories": 285, "protein": 12, "carbs": 36, "fat": 10, "sugar": 4, "sodium": 640}\(contextSuffix)
        """

        let payload: [String: Any] = [
            "contents": [[
                "parts": [
                    ["text": prompt],
                    ["inline_data": ["mime_type": "image/jpeg", "data": imageData]]
                ]
            ]]
        ]

        request.httpBody = try? JSONSerialization.data(withJSONObject: payload)

        let (data, _) = try await URLSession.shared.data(for: request)
        let response = try JSONDecoder().decode(GeminiResponse.self, from: data)

        guard let rawText = response.candidates.first?.content.parts.first?.text else {
            throw GeminiError.noResponse
        }

        let pattern = "\\{.*\\}"
        let regex = try? NSRegularExpression(pattern: pattern, options: .dotMatchesLineSeparators)
        let nsString = rawText as NSString
        let match = regex?.firstMatch(in: rawText, options: [], range: NSRange(location: 0, length: nsString.length))

        guard let range = match?.range,
              let jsonData = nsString.substring(with: range).data(using: .utf8),
              let result = try? JSONDecoder().decode(FoodResult.self, from: jsonData) else {
            throw GeminiError.noResponse
        }

        return result
    }
}
