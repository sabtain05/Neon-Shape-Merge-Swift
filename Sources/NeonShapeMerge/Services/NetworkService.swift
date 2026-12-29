import Foundation

@MainActor
final class NetworkService: ObservableObject {
    @Published var playerId: String = ""
