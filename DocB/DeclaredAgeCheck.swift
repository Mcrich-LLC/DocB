#if os(iOS) || os(macOS)
@preconcurrency import DeclaredAgeRange
import SwiftUI

extension View {
    /// Requests an age range once per launch when the system requires it.
    @ViewBuilder
    func checkDeclaredAge(started: Binding<Bool>) -> some View {
        if #available(iOS 26.4, macOS 26.4, *) {
            modifier(DeclaredAgeCheck(started: started))
        } else {
            self
        }
    }
}

/// Requests the required age signal without retaining it.
@available(iOS 26.4, macOS 26.4, *)
private struct DeclaredAgeCheck: ViewModifier {
    @Environment(\.requestAgeRange) private var requestAgeRange
    /// Tracks the request across windows for this launch.
    @Binding var started: Bool

    private nonisolated static func requiresAgeRange() async throws -> Bool {
        try await AgeRangeService.shared.requiredRegulatoryFeatures.contains(.declaredAgeRangeRequired)
    }

    func body(content: Content) -> some View {
        content.task {
            guard !started else { return }
            started = true
            do {
                guard try await Self.requiresAgeRange() else {
                    #if DEBUG
                    print("[AgeRange] Request not required")
                    #endif
                    return
                }
                _ = try await requestAgeRange(ageGates: 13, 16, 18)
                #if DEBUG
                print("[AgeRange] Request completed")
                #endif
            } catch {
                #if DEBUG
                let failure = error as NSError
                print("[AgeRange] Check failed: \(failure.domain) (\(failure.code))")
                #endif
            }
        }
    }
}
#endif
