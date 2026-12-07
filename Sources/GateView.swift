import SwiftUI

/// Journaling screen. No back/close button or other tabs —
/// the only way out is the "Do you really want to open the app?" card at the bottom.
/// "No" is always enabled; "Yes" is enabled only after 1 min + 50 chars (excluding whitespace).
struct GateView: View {
    @EnvironmentObject private var store: GateStore
    @Environment(\.scenePhase) private var scenePhase
    @FocusState private var editorFocused: Bool

    var body: some View {
        let app = store.target ?? .youtube

        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text("You were about to open \(app.displayName)")
                    .font(.subheadline).foregroundStyle(.secondary)
                Text("How are you feeling,\nand what's going on right now?")
                    .font(.title2.bold())
            }

            ZStack(alignment: .topLeading) {
                TextEditor(text: $store.draft)
                    .focused($editorFocused)
                    .scrollContentBackground(.hidden)
                    .padding(8)
                if store.draft.isEmpty {
                    Text("e.g. Stuck on my assignment and frustrated. Wanted a break, so I tapped it out of habit…")
                        .foregroundStyle(.tertiary)
                        .padding(.horizontal, 13).padding(.vertical, 16)
                        .allowsHitTesting(false)
                }
            }
            .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemBackground)))
            .frame(maxHeight: .infinity)

            ConditionRow(
                done: store.timeSatisfied,
                label: store.timeSatisfied ? "1 minute passed" : "\(store.remainingSeconds)s left",
                progress: Double(store.elapsed) / Double(Rules.requiredSeconds))

            ConditionRow(
                done: store.textSatisfied,
                label: "\(store.charCount) / \(Rules.requiredChars) characters (excluding spaces)",
                progress: Double(store.charCount) / Double(Rules.requiredChars))

            DecisionCard(onYes: { editorFocused = false; store.confirmOpen() },
                         onNo:  { editorFocused = false; store.decline() })
        }
        .padding()
        // iPad: keep the writing area at a readable width, centered
        .frame(maxWidth: 720)
        .frame(maxWidth: .infinity)
        // time only runs while in the foreground (active); the clock itself lives in GateStore
        .onAppear {
            editorFocused = true
            store.setForeground(scenePhase == .active)
        }
        .onDisappear { store.setForeground(false) }
        .onChange(of: scenePhase) { _, newPhase in
            store.setForeground(newPhase == .active)
        }
        .interactiveDismissDisabled(true)
    }
}

/// "Do you really want to open the app?" card, always visible on the journal screen.
/// After 1 min + 50 chars the user must pick an open time (nothing preselected); only then is "Yes" enabled.
private struct DecisionCard: View {
    @EnvironmentObject private var store: GateStore
    let onYes: () -> Void
    let onNo: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            Text("Do you really want to open the app?")
                .font(.headline)
            if !store.canOpen {
                Text("\"Yes\" unlocks after 1 minute and 50 characters")
                    .font(.caption).foregroundStyle(.secondary)
            } else {
                DurationPicker()
                if store.openMinutes == nil {
                    Text("Choose how long to open it (5 min – 1 h)")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            HStack(spacing: 12) {
                Button(action: onNo) {
                    Text("No").frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(.bordered)

                Button(action: onYes) {
                    Text(store.canConfirm ? "Yes, for \(formatMinutes(store.openMinutes ?? 0))" : "Yes")
                        .frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!store.canConfirm)
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 14).strokeBorder(.quaternary))
        .animation(.default, value: store.canConfirm)
    }
}

/// "Open for [time]" — 5 min … 1 h, 5-minute steps. Each menu item writes straight to GateStore.
private struct DurationPicker: View {
    @EnvironmentObject private var store: GateStore

    var body: some View {
        HStack(spacing: 8) {
            Text("Open for").font(.subheadline)
            Menu {
                ForEach(Rules.passOptions, id: \.self) { m in
                    Button(formatMinutes(m)) { store.setOpenMinutes(m) }
                }
            } label: {
                MenuLabel(text: store.openMinutes.map(formatMinutes) ?? "– min")
            }
        }
    }
}

private struct MenuLabel: View {
    let text: String
    var body: some View {
        HStack(spacing: 4) {
            Text(text).monospacedDigit()
            Image(systemName: "chevron.up.chevron.down").font(.caption2)
        }
        .font(.subheadline.weight(.semibold))
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(Capsule().fill(Color(.secondarySystemBackground)))
    }
}

private struct ConditionRow: View {
    let done: Bool
    let label: String
    let progress: Double

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: done ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(done ? .green : .secondary)
            VStack(alignment: .leading, spacing: 4) {
                Text(label).font(.footnote.monospacedDigit())
                ProgressView(value: min(progress, 1))
                    .tint(done ? .green : .accentColor)
            }
        }
    }
}
