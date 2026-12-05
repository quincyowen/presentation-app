import Foundation

// Written by the PC worker (pa11-swift-airplay-merge).
public enum AirPlayReceiverList {
    public static func merge(old: [AirPlayReceiver], found: [AirPlayReceiver]) -> [AirPlayReceiver] {
        var receiverDict: [String: AirPlayReceiver] = [:]

        // Mark receivers from found as available
        for receiver in found {
            receiverDict[receiver.id] = AirPlayReceiver(id: receiver.id, name: receiver.name, model: receiver.model, isAvailable: true)
        }

        // Mark receivers from old as not available if they are not in found
        for receiver in old {
            if receiverDict[receiver.id] == nil {
                receiverDict[receiver.id] = AirPlayReceiver(id: receiver.id, name: receiver.name, model: receiver.model, isAvailable: false)
            }
        }

        // Construct the merged list and sort it
        let mergedList = receiverDict.values.sorted { (r1, r2) -> Bool in
            if r1.name.lowercased() == r2.name.lowercased() {
                return r1.id < r2.id
            }
            return r1.name.lowercased() < r2.name.lowercased()
        }

        return mergedList
    }
}
