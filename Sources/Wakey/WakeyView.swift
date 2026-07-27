import AppKit
import SwiftUI

struct WakeyView: View {
    @ObservedObject var controller: WakeController
    @State private var pulse = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.035, green: 0.055, blue: 0.10),
                    Color(red: 0.075, green: 0.055, blue: 0.16)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(Color.cyan.opacity(controller.isAwake ? 0.16 : 0.05))
                .frame(width: 280, height: 280)
                .blur(radius: 45)
                .offset(x: 150, y: -190)

            VStack(spacing: 0) {
                header
                Spacer(minLength: 18)
                powerControl
                Spacer(minLength: 20)
                statusCard
                Spacer(minLength: 14)
                settings
                Spacer(minLength: 16)
                footer
            }
            .padding(20)
        }
        .frame(width: 360, height: 510)
        .preferredColorScheme(.dark)
        .onAppear {
            pulse = controller.isAwake
        }
        .onChange(of: controller.isAwake) { newValue in
            pulse = newValue
        }
    }

    private var header: some View {
        HStack {
            HStack(spacing: 10) {
                Image(nsImage: NSWorkspace.shared.icon(forFile: Bundle.main.bundlePath))
                    .resizable()
                    .interpolation(.high)
                    .antialiased(true)
                .frame(width: 38, height: 38)

                VStack(alignment: .leading, spacing: 1) {
                    Text("Wakey")
                        .font(.system(size: 19, weight: .bold, design: .rounded))
                    Text("Quietly keeping your Mac ready")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Button {
                NSApplication.shared.terminate(nil)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .frame(width: 26, height: 26)
                    .background(.white.opacity(0.07), in: Circle())
            }
            .buttonStyle(.plain)
            .help("Quit Wakey")
        }
    }

    private var powerControl: some View {
        Button {
            withAnimation(.spring(response: 0.42, dampingFraction: 0.72)) {
                controller.toggle()
            }
        } label: {
            ZStack {
                Circle()
                    .stroke(
                        controller.isAwake ? Color.cyan.opacity(0.20) : Color.white.opacity(0.06),
                        lineWidth: 13
                    )
                    .frame(width: 136, height: 136)
                    .scaleEffect(pulse ? 1.10 : 0.96)
                    .opacity(pulse ? 0.05 : 0.65)
                    .animation(
                        controller.isAwake
                            ? .easeInOut(duration: 1.7).repeatForever(autoreverses: true)
                            : .default,
                        value: pulse
                    )

                Circle()
                    .fill(
                        LinearGradient(
                            colors: controller.isAwake
                                ? [Color.cyan, Color(red: 0.28, green: 0.36, blue: 1)]
                                : [Color.white.opacity(0.12), Color.white.opacity(0.06)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 112, height: 112)
                    .shadow(
                        color: controller.isAwake ? .cyan.opacity(0.38) : .clear,
                        radius: 24
                    )

                Image(systemName: "power")
                    .font(.system(size: 43, weight: .semibold))
                    .foregroundStyle(.white)
            }
        }
        .buttonStyle(.plain)
        .help(controller.isAwake ? "Let Mac sleep normally" : "Keep Mac awake")
        .accessibilityLabel(controller.isAwake ? "Turn Wakey off" : "Turn Wakey on")
    }

    private var statusCard: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(controller.isAwake ? Color.green : Color.gray)
                .frame(width: 9, height: 9)
                .shadow(color: controller.isAwake ? .green.opacity(0.8) : .clear, radius: 7)

            VStack(alignment: .leading, spacing: 3) {
                Text(controller.isAwake ? "YOUR MAC IS STAYING AWAKE" : "READY WHEN YOU ARE")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(controller.isAwake ? .green : .secondary)

                TimelineView(.periodic(from: .now, by: 1)) { _ in
                    Text(statusDetail)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()
        }
        .padding(14)
        .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(.white.opacity(0.07), lineWidth: 1)
        )
    }

    private var settings: some View {
        VStack(spacing: 11) {
            HStack {
                Label("Keep awake for", systemImage: "timer")
                    .font(.system(size: 12, weight: .medium))

                Spacer()

                Picker("", selection: $controller.duration) {
                    ForEach(WakeController.DurationOption.allCases) { option in
                        Text(option.rawValue).tag(option)
                    }
                }
                .labelsHidden()
                .frame(width: 152)
                .onChange(of: controller.duration) { _ in
                    controller.durationChanged()
                }
            }

            Divider().overlay(.white.opacity(0.06))

            Toggle(isOn: Binding(
                get: { controller.launchAtLogin },
                set: { controller.setLaunchAtLogin($0) }
            )) {
                Label("Launch at login", systemImage: "arrow.up.forward.app")
                    .font(.system(size: 12, weight: .medium))
            }
            .toggleStyle(.switch)
            .controlSize(.small)

            if let error = controller.lastError {
                HStack(alignment: .top, spacing: 7) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.yellow)
                    Text(error)
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                    Spacer()
                }
            }
        }
        .padding(14)
        .background(.black.opacity(0.18), in: RoundedRectangle(cornerRadius: 14))
    }

    private var footer: some View {
        HStack(spacing: 6) {
            Image(systemName: "shield.checkered")
                .foregroundStyle(.cyan.opacity(0.85))
            Text("Uses macOS power controls · never moves your cursor")
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
        }
    }

    private var statusDetail: String {
        guard controller.isAwake else {
            return "Click the power button to begin"
        }

        let elapsed = Int(controller.elapsed)
        let hours = elapsed / 3600
        let minutes = (elapsed % 3600) / 60
        let seconds = elapsed % 60

        if hours > 0 {
            return String(format: "Active for %02d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "Active for %02d:%02d", minutes, seconds)
    }
}
