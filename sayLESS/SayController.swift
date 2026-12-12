import Foundation
import AppKit

struct VoiceOption: Identifiable, Hashable {
    let id: NSSpeechSynthesizer.VoiceName
    let name: String
    let locale: String

    var displayLabel: String {
        locale.isEmpty ? name : "\(name) (\(locale))"
    }
}

final class SayController: ObservableObject {
    @Published var voices: [VoiceOption] = []
    @Published var selectedVoice: VoiceOption?
    @Published var rateWPM: Double = 185
    @Published var isSpeaking: Bool = false
    @Published var statusMessage: String = "Ready"

    private var currentProcess: Process?

    init() {
        loadVoices()
    }

    func loadVoices() {
        let parsed: [VoiceOption] = NSSpeechSynthesizer.availableVoices.map { voiceName in
            let attrs = NSSpeechSynthesizer.attributes(forVoice: voiceName)
            let name = attrs[.name] as? String ?? voiceName.rawValue
            let locale = attrs[.localeIdentifier] as? String ?? ""
            return VoiceOption(id: voiceName, name: name, locale: locale)
        }
        .sorted { $0.displayLabel.localizedCaseInsensitiveCompare($1.displayLabel) == .orderedAscending }

        self.voices = parsed
        let defaultVoice = NSSpeechSynthesizer.defaultVoice
        self.selectedVoice = parsed.first(where: { $0.id == defaultVoice }) ?? parsed.first
    }

    func speak(text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            statusMessage = "Enter text before speaking."
            return
        }

        stop()

        var args: [String] = ["-r", String(Int(rateWPM))]
        if let voice = selectedVoice {
            args.append(contentsOf: ["-v", voice.name])
        }
        args.append(trimmed)

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/say")
        process.arguments = args
        process.terminationHandler = { [weak self] proc in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.isSpeaking = false
                if self.currentProcess === proc {
                    self.currentProcess = nil
                }
                if proc.terminationStatus == 0 {
                    self.statusMessage = "Finished speaking."
                }
            }
        }

        do {
            try process.run()
            currentProcess = process
            isSpeaking = true
            statusMessage = "Speaking with \(selectedVoice?.name ?? "default voice")..."
        } catch {
            statusMessage = "Failed to launch /usr/bin/say: \(error.localizedDescription)"
        }
    }

    func stop() {
        if let process = currentProcess, process.isRunning {
            process.terminate()
        }
        currentProcess = nil
        isSpeaking = false
        statusMessage = "Stopped."
    }

    func exportAIFF(text: String, outputURL: URL) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            statusMessage = "Enter text before exporting."
            return
        }

        var args: [String] = ["-r", String(Int(rateWPM))]
        if let voice = selectedVoice {
            args.append(contentsOf: ["-v", voice.name])
        }
        args.append(contentsOf: ["-o", outputURL.path, trimmed])

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/say")
        process.arguments = args

        do {
            try process.run()
            process.waitUntilExit()
            if process.terminationStatus == 0 {
                statusMessage = "Saved \(outputURL.lastPathComponent)"
            } else {
                statusMessage = "Export exited with code \(process.terminationStatus)."
            }
        } catch {
            statusMessage = "Export failed: \(error.localizedDescription)"
        }
    }
}
