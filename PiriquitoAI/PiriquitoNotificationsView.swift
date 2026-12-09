import SwiftUI
import UserNotifications

/// Notificações locais funcionam com o aplicativo fechado, desde que autorizadas pelo iOS.
/// Push remoto via APNs exige assinatura, entitlement e um servidor que envie as mensagens.
@MainActor
final class PiriquitoNotifications: ObservableObject {
    static let shared = PiriquitoNotifications()

    @Published var permissionText = "Permissão ainda não verificada."
    @AppStorage("piriquito.notifications.rewards") var rewardsEnabled = true
    @AppStorage("piriquito.notifications.secrets") var secretsEnabled = true

    private let center = UNUserNotificationCenter.current()

    func refreshPermission() async {
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            permissionText = "Notificações autorizadas."
        case .denied:
            permissionText = "Notificações bloqueadas. Ative em Ajustes > Notificações > Piriquito AI."
        case .notDetermined:
            permissionText = "Toque em Permitir notificações para começar."
        @unknown default:
            permissionText = "Não foi possível determinar a permissão."
        }
    }

    @discardableResult
    func requestPermission() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .badge, .sound])
            await refreshPermission()
            return granted
        } catch {
            permissionText = "Não foi possível solicitar a permissão."
            return false
        }
    }

    /// Agenda uma notificação local de demonstração para daqui a 10 segundos.
    func scheduleTest() async throws {
        guard await requestPermission() else { throw NotificationProblem.permissionRequired }
        let content = UNMutableNotificationContent()
        content.title = "🐦 Piriquito AI"
        content.body = "As notificações do seu iPhone estão funcionando!"
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 10, repeats: false)
        try await center.add(UNNotificationRequest(identifier: "piriquito.test", content: content, trigger: trigger))
    }

    /// Agenda avisos de uma recompensa *já registrada* por uma fonte confiável.
    /// A data informada deve ser a data oficial do servidor, nunca calculada por um código local.
    func scheduleReward(code: String, availableAt: Date) async throws {
        guard rewardsEnabled else { return }
        guard availableAt > Date() else { return }
        guard await requestPermission() else { throw NotificationProblem.permissionRequired }
        let safeCode = String(code.prefix(64))
        let identifier = "piriquito.reward." + safeCode
        center.removePendingNotificationRequests(withIdentifiers: [identifier + ".tomorrow", identifier + ".ready"])

        if let dayBefore = Calendar.current.date(byAdding: .day, value: -1, to: availableAt),
           dayBefore > Date() {
            try await schedule(
                id: identifier + ".tomorrow",
                title: "⏳ Falta um dia!",
                body: "Seu código " + safeCode + " está quase liberado.",
                at: dayBefore
            )
        }
        try await schedule(
            id: identifier + ".ready",
            title: "🎁 Recompensa disponível!",
            body: "Confira no Piriquito Rewards se o código " + safeCode + " está pronto para resgate.",
            at: availableAt
        )
    }

    func cancelReward(code: String) {
        let base = "piriquito.reward." + String(code.prefix(64))
        center.removePendingNotificationRequests(withIdentifiers: [base + ".tomorrow", base + ".ready"])
    }

    private func schedule(id: String, title: String, body: String, at date: Date) async throws {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let interval = date.timeIntervalSinceNow
        guard interval > 0 else { return }
        // Calendário permite programar prazos longos sem depender do relógio de um timer em execução.
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
        try await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    enum NotificationProblem: LocalizedError {
        case permissionRequired
        var errorDescription: String? {
            "É necessário autorizar as notificações nos Ajustes do iPhone."
        }
    }
}

struct PiriquitoNotificationsView: View {
    @StateObject private var notifications = PiriquitoNotifications.shared
    @State private var info = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Notificações do iPhone") {
                    Label(notifications.permissionText, systemImage: "bell.badge")
                    Button("Permitir notificações") {
                        Task { _ = await notifications.requestPermission() }
                    }
                    Button("Enviar notificação de teste (10 s)") {
                        Task {
                            do {
                                try await notifications.scheduleTest()
                                info = "Aviso de teste agendado. Bloqueie a tela para testar."
                            } catch {
                                info = error.localizedDescription
                            }
                        }
                    }
                }
                Section("Preferências") {
                    Toggle("Avisos de recompensas", isOn: $notifications.rewardsEnabled)
                    Toggle("Avisos de novos códigos", isOn: $notifications.secretsEnabled)
                    Text("Novos códigos exigem um serviço de envio remoto. A opção acima apenas guarda sua preferência.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("Como funciona") {
                    Text("Avisos agendados localmente podem aparecer com a tela bloqueada e o aplicativo fechado. Não são alarmes críticos e seguem as regras de som, foco e permissão do iOS.")
                    Text("Recompensas só devem ser agendadas após a confirmação da data de liberação pelo servidor. O aplicativo não cria dinheiro nem Bitcoin.")
                    Text("Push remoto requer configuração APNs, assinatura com a capacidade de push e um servidor para enviar mensagens. Ainda não está configurado.")
                }
                if !info.isEmpty { Section("Resultado") { Text(info) } }
            }
            .navigationTitle("Notificações")
            .task { await notifications.refreshPermission() }
        }
    }
}
