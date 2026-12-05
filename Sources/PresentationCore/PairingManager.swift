import Foundation

// Written by the Mac worker (pa12-swift-pairing-manager).
public final class PairingManager {
    public enum Outcome: Equatable {
        case paired(token: String)
        case wrongCode
        case expired
        case locked(secondsLeft: Int)
        case noOffer
        case badRequest
    }

    public private(set) var devices: [PairedDevice]
    private var tokens: [String: String] = [:]
    private var offerCode: String?
    private var offerIssuedAt: Double = 0
    private var attempts = PairingAttempts()

    public init(devices: [PairedDevice] = []) {
        self.devices = devices
    }

    /// Starts a new pairing offer and returns the code to show on the Mac, for example "123 456".
    public func beginPairing(randomBytes: [UInt8], now: Double) -> String {
        let code = PairingCode.make(from: randomBytes)
        if code.isEmpty {
            offerCode = nil
            return ""
        } else {
            offerCode = code
            offerIssuedAt = now
            return PairingCode.display(code)
        }
    }

    public func submit(code: String, deviceID: String, deviceName: String, tokenBytes: [UInt8], now: Double) -> Outcome {
        if attempts.isLocked(at: now), let lockedUntil = attempts.lockedUntil {
            return .locked(secondsLeft: max(1, Int((lockedUntil - now).rounded(.up))))
        }
        
        guard let offerCode = offerCode else {
            return .noOffer
        }
        
        if !PairingExpiry.isValid(issuedAt: offerIssuedAt, now: now) {
            self.offerCode = nil
            return .expired
        }
        
        let id = deviceID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !id.isEmpty, let token = PairingToken.make(from: tokenBytes) else {
            return .badRequest
        }
        
        let entered = code.filter { $0.isASCII && $0.isNumber }.map { String($0) }.joined()
        if !PairingTokenMatch.matches(entered, offerCode) {
            attempts = attempts.recordingFailure(at: now)
            return .wrongCode
        }
        
        // Pairing successful
        let name = deviceName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? id : deviceName.trimmingCharacters(in: .whitespacesAndNewlines)
        devices = PairedDevices.adding(devices, PairedDevice(id: id, name: name, pairedAt: now))
        tokens[id] = token
        // Remove tokens for devices that are no longer in devices list
        let deviceIDs = Set(devices.map { $0.id })
        tokens = tokens.filter { deviceIDs.contains($0.key) }
        self.offerCode = nil
        attempts = attempts.recordingSuccess()
        return .paired(token: token)
    }

    public func isAuthorized(token: String?) -> Bool {
        guard let token = token, PairingToken.isWellFormed(token) else {
            return false
        }
        
        // Check if any stored token matches the provided token
        for storedToken in tokens.values {
            if PairingTokenMatch.matches(token, storedToken) {
                return true
            }
        }
        return false
    }

    public func remove(deviceID: String) {
        devices = PairedDevices.removing(devices, id: deviceID)
        tokens.removeValue(forKey: deviceID)
    }
}
