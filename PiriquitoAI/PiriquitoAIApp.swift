import SwiftUI
import FirebaseCore
import FirebaseAuth

@main
struct PiriquitoAIApp: App {
    init() { FirebaseApp.configure() }
    var body: some Scene {
        WindowGroup { AccountGate() }
    }
}

struct AccountGate: View {
    @State private var user: User?
    @State private var listener: AuthStateDidChangeListenerHandle?
    @State private var ready = false
    @State private var email = ""
    @State private var password = ""
    @State private var message = ""
    @State private var busy = false

    var body: some View {
        Group {
            if !ready { ProgressView() }
            else if let user = user, user.isEmailVerified {
                VStack(spacing: 0) {
                    HStack {
                        Spacer()
                        Button("Sair") {
                            do { try Auth.auth().signOut() }
                            catch { message = "Não foi possível sair." }
                        }.padding()
                    }
                    ContentView()
                }
            } else if let user = user {
                VStack(spacing: 16) {
                    Text("Confirme seu e-mail").font(.title)
                    Text(user.email ?? "")
                    Button("Reenviar confirmação") {
                        perform { try await user.sendEmailVerification(); message = "Confira sua caixa de entrada." }
                    }
                    Button("Já confirmei") {
                        perform { try await user.reload(); self.user = Auth.auth().currentUser; ready = false; ready = true }
                    }
                    Button("Sair") { try? Auth.auth().signOut() }
                    Text(message)
                }.padding().disabled(busy)
            } else {
                VStack(spacing: 16) {
                    Text("Piriquito AI").font(.largeTitle.bold())
                    TextField("E-mail", text: $email)
                        .keyboardType(.emailAddress).textContentType(.emailAddress)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                        .textFieldStyle(.roundedBorder)
                    SecureField("Senha", text: $password).textFieldStyle(.roundedBorder)
                    Button("Entrar") {
                        perform { _ = try await Auth.auth().signIn(withEmail: email.trimmingCharacters(in: .whitespacesAndNewlines), password: password); password = "" }
                    }.buttonStyle(.borderedProminent)
                    Button("Criar conta") {
                        perform {
                            let result = try await Auth.auth().createUser(withEmail: email.trimmingCharacters(in: .whitespacesAndNewlines), password: password)
                            password = ""
                            try await result.user.sendEmailVerification()
                            message = "Confira seu e-mail."
                        }
                    }
                    Button("Esqueci minha senha") {
                        perform { try await Auth.auth().sendPasswordReset(withEmail: email.trimmingCharacters(in: .whitespacesAndNewlines)); message = "Se a conta existir, confira seu e-mail." }
                    }
                    if busy { ProgressView() }
                    Text(message).font(.footnote)
                }.padding().disabled(busy)
            }
        }
        .onAppear {
            if listener == nil {
                listener = Auth.auth().addStateDidChangeListener { _, current in
                    self.user = current
                    self.ready = true
                }
            }
        }
        .onDisappear {
            if let listener = listener { Auth.auth().removeStateDidChangeListener(listener); self.listener = nil }
        }
    }

    private func perform(_ action: @escaping @MainActor () async throws -> Void) {
        guard !busy else { return }
        busy = true
        message = ""
        Task { @MainActor in
            defer { busy = false }
            do { try await action() }
            catch { message = "Não foi possível concluir. Confira os dados e tente novamente." }
        }
    }
}
