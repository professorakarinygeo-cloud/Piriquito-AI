import SwiftUI
import AlarmKit

@available(iOS 26.0, *)
private struct PiriquitoAlarmData: AlarmMetadata {}

@available(iOS 26.0, *)
struct PiriquitoNativeAlarmView: View {
    @AppStorage("piriquito.alarm.id") private var storedAlarmID = ""
    @AppStorage("piriquito.alarm.date") private var storedAlarmDate = 0.0
    @State private var chosenTime = Date()
    @State private var statusText = "Nenhum alarme programado."
    @State private var busy = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Despertador Piriquito", systemImage: "alarm.fill")
                .font(.headline)
            Text("Toca mesmo com o app fechado ou a tela bloqueada, com o iPhone ligado e a permissão do iOS concedida.")
                .font(.caption)
            DatePicker("Horário", selection: $chosenTime, displayedComponents: .hourAndMinute)
                .datePickerStyle(.compact)
            HStack(spacing: 10) {
                Button("Ativar alarme") {
                    Task { await schedule() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(busy)
                Button("Cancelar alarme") {
                    Task { await cancel() }
                }
                .buttonStyle(.bordered)
                .disabled(busy || storedAlarmID.isEmpty)
            }
            Text(statusText)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("Som e volume seguem os ajustes do iOS. A mineração não é iniciada automaticamente.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .background(Color.indigo.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .onAppear {
            if storedAlarmDate > 0 {
                chosenTime = Date(timeIntervalSince1970: storedAlarmDate)
                statusText = "Último alarme: " + chosenTime.formatted(date: .abbreviated, time: .shortened)
            }
        }
    }

    private func nextAlarmDate() -> Date {
        let t = Calendar.current.dateComponents([.hour, .minute], from: chosenTime)
        return Calendar.current.nextDate(after: Date(), matching: t, matchingPolicy: .nextTime, direction: .forward)
            ?? Date().addingTimeInterval(86400)
    }

    @MainActor
    private func schedule() async {
        busy = true
        defer { busy = false }
        do {
            let manager = AlarmManager.shared
            if manager.authorizationState != .authorized {
                let granted = try await manager.requestAuthorization()
                guard granted == .authorized else {
                    statusText = "Permissão de alarmes não concedida. Habilite nos Ajustes do iPhone."
                    return
                }
            }
            let newDate = nextAlarmDate()
            let stopButton = AlarmButton(text: "Parar", textColor: .white, systemImageName: "stop.circle")
            let snoozeButton = AlarmButton(text: "Soneca", textColor: .white, systemImageName: "moon.zzz")
            let presentation = AlarmPresentation(
                alert: AlarmPresentation.Alert(
                    title: "🐦 Piriquito! Hora de acordar!",
                    stopButton: stopButton,
                    secondaryButton: snoozeButton,
                    secondaryButtonBehavior: .countdown
                )
            )
            let attributes = AlarmAttributes<PiriquitoAlarmData>(
                presentation: presentation,
                tintColor: .purple
            )
            let config = AlarmManager.AlarmConfiguration<PiriquitoAlarmData>(
                countdownDuration: Alarm.CountdownDuration(preAlert: nil, postAlert: 5 * 60),
                schedule: .fixed(newDate),
                attributes: attributes
            )
            let id = UUID()
            try await manager.schedule(id: id, configuration: config)
            if let previous = UUID(uuidString: storedAlarmID) {
                try? manager.cancel(id: previous)
            }
            storedAlarmID = id.uuidString
            storedAlarmDate = newDate.timeIntervalSince1970
            statusText = "⏰ Alarme programado para " + newDate.formatted(date: .abbreviated, time: .shortened)
        } catch {
            statusText = "Erro ao programar alarme: " + error.localizedDescription
        }
    }

    @MainActor
    private func cancel() async {
        busy = true
        defer { busy = false }
        guard let id = UUID(uuidString: storedAlarmID) else {
            statusText = "Nenhum alarme cadastrado."
            return
        }
        do {
            try AlarmManager.shared.cancel(id: id)
            storedAlarmID = ""
            storedAlarmDate = 0
            statusText = "Alarme cancelado."
        } catch {
            statusText = "Não foi possível cancelar: " + error.localizedDescription
        }
    }
}
