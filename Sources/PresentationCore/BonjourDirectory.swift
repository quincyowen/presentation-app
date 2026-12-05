import Foundation

// Written by the PC worker (pa11-swift-bonjour-directory).
public enum BonjourDirectory {
    public static func merge(_ list: [BonjourService], adding service: BonjourService) -> [BonjourService] {
        let filteredList = list.filter { $0.name != service.name || $0.type != service.type || $0.domain != service.domain }
        let updatedList = filteredList + [service]
        return updatedList.sorted { 
            if $0.name.lowercased() == $1.name.lowercased() {
                if $0.type == $1.type {
                    return $0.domain < $1.domain
                }
                return $0.type < $1.type
            }
            return $0.name.lowercased() < $1.name.lowercased()
        }
    }

    public static func remove(_ list: [BonjourService], name: String, type: String, domain: String) -> [BonjourService] {
        return list.filter { $0.name != name || $0.type != type || $0.domain != domain }
    }
}
