import AVFoundation
import SwiftUI

struct LessonView: View {
    let day: DailyLesson
    @State private var speaker = AVSpeechSynthesizer()
    @State private var noVoice = false

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Text(day.date, format: .dateTime.weekday(.wide).month(.wide).day())
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                StrokePlayer(character: day.lesson.character)
                HStack {
                    Text(day.lesson.pinyin).font(.system(.largeTitle, design: .serif))
                    Button("Listen in Mandarin", systemImage: "speaker.wave.2.fill") {
                        guard let voice = AVSpeechSynthesisVoice(language: "zh-CN") else {
                            noVoice = true
                            return
                        }
                        speaker.stopSpeaking(at: .immediate)
                        let utterance = AVSpeechUtterance(string: day.lesson.character)
                        utterance.voice = voice
                        utterance.rate = 0.42
                        speaker.speak(utterance)
                    }
                    .labelStyle(.iconOnly)
                    .frame(width: 44, height: 44)
                    .background(Color.vermilion.opacity(0.1), in: Circle())
                }
                Text(day.lesson.gloss).font(.title2).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding()
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .onDisappear { speaker.stopSpeaking(at: .immediate) }
        .alert("Mandarin voice unavailable", isPresented: $noVoice) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Download a Mandarin Chinese voice in Accessibility settings, then try again.")
        }
    }
}

private struct StrokePlayer: View {
    let character: String
    let paths: [Path]
    @State private var step: Int
    @State private var playing = false

    init(character: String) {
        self.character = character
        paths = StrokeBook.shared?.paths(for: character) ?? []
        _step = State(initialValue: paths.count)
    }

    var body: some View {
        if paths.isEmpty {
            Text(character).font(.system(size: 144))
            Text("Stroke order unavailable")
        } else {
            VStack(spacing: 18) {
                Canvas { context, size in
                    context.scaleBy(x: size.width / 1024, y: size.height / 1024)
                    var grid = Path()
                    for (x, y) in [(0.0, 0.0), (0, 512), (0, 1024), (512, 0)] {
                        grid.move(to: CGPoint(x: x, y: y))
                        grid.addLine(to: CGPoint(x: 1024 - x, y: 1024 - y))
                    }
                    context.stroke(grid, with: .color(.secondary.opacity(0.4)), style: StrokeStyle(lineWidth: 3, dash: [16, 16]))
                    for (index, path) in paths.enumerated() {
                        let ink: Color = index >= step ? .secondary.opacity(0.14) :
                            (index == step - 1 && step < paths.count ? .vermilion : .primary)
                        context.fill(path, with: .color(ink))
                    }
                }
                .aspectRatio(1, contentMode: .fit)
                .frame(maxWidth: 290)
                .background(Color(uiColor: .systemBackground))
                .overlay(Rectangle().stroke(.secondary.opacity(0.3)))
                .accessibilityLabel(Text(character))
                Text("Stroke \(step) of \(paths.count)").font(.subheadline.monospacedDigit())
                HStack(spacing: 30) {
                    Button("Previous stroke", systemImage: "backward.end.fill") {
                        playing = false
                        step -= 1
                    }.disabled(step <= 1)
                    Button(playing ? "Pause" : "Play stroke order", systemImage: playing ? "pause.fill" : "play.fill") {
                        if step == paths.count { step = 1 }
                        playing.toggle()
                    }
                    .foregroundStyle(.white)
                    .background(Color.vermilion, in: Circle())
                    Button("Next stroke", systemImage: "forward.end.fill") {
                        playing = false
                        step += 1
                    }.disabled(step == paths.count)
                }
                .labelStyle(.iconOnly)
                .buttonStyle(StrokeButtonStyle())
            }
            .task(id: playing) {
                guard playing else { return }
                while step < paths.count {
                    do { try await Task.sleep(for: .milliseconds(650)) }
                    catch { return }
                    step += 1
                }
                playing = false
            }
            .onDisappear { playing = false }
        }
    }
}

private struct StrokeButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(width: 48, height: 48)
            .contentShape(Circle())
            .opacity(enabled ? (configuration.isPressed ? 0.5 : 1) : 0.3)
    }
}
