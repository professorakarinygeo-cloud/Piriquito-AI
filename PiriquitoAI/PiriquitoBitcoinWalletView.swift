import SwiftUI
import FirebaseAuth

/// Bitcoin wallet readout. Never turns app reward points into real cryptocurrency.
struct PiriquitoBitcoinWalletView: View {
    @State private var selection = 0
    @State private var address = ""
    @State private var pending = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Piriquito Wallet", systemImage: "bitcoinsign.circle.fill")
                            .font(.title2.bold())
                        Text("Bitcoin disponível").font(.subheadline)
                        Text("— BTC").font(.largeTitle.bold()).monospacedDigit()
                        Text("Saldo não conectado")
                            .font(.caption.bold())
                        Text("Nenhum provedor de custódia ou pagamentos Bitcoin está configurado.")
                            .font(.footnote)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(22)
                    .foregroundStyle(.white)
                    .background(LinearGradient(colors: [.orange, .brown], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 20))

                    Picker("Carteira", selection: $selection) {
                        Text("Saldo").tag(0)
                        Text("Sacar").tag(1)
                        Text("Histórico").tag(2)
                    }.pickerStyle(.segmented)

                    switch selection {
                    case 0:
                        Label("Recompensas pendentes: indisponíveis", systemImage: "clock")
                        Text("Os créditos do Piriquito Rewards são pontos virtuais, não BTC. Não podem ser sacados como Bitcoin.")
                            .font(.footnote).foregroundStyle(.secondary)
                        Label("Conversão: não habilitada", systemImage: "arrow.left.arrow.right")
                        Text("O saldo real será exibido somente depois de consultar um serviço de pagamentos autenticado.")
                            .font(.footnote).foregroundStyle(.secondary)
                    case 1:
                        Label("Saques indisponíveis", systemImage: "lock.shield")
                            .font(.headline)
                        Text("Precisamos de um provedor de pagamentos Bitcoin, saldo real confirmado e verificação de elegibilidade antes de liberar saques.")
                            .font(.subheadline)
                        TextField("Endereço BTC (bc1…)", text: $address)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .textFieldStyle(.roundedBorder)
                            .disabled(true)
                        Button("Sacar Bitcoin") {}.buttonStyle(.borderedProminent).disabled(true)
                        Text("Nunca informe sua chave privada ou frase de recuperação.")
                            .font(.footnote).foregroundStyle(.secondary)
                    default:
                        VStack(spacing: 12) {
                            Image(systemName: "clock.arrow.circlepath")
                                .font(.system(size: 42))
                                .foregroundStyle(.secondary)
                            Text("Nenhuma transação").font(.headline)
                            Text("Quando o serviço Bitcoin estiver conectado, apenas transações verificadas aparecerão aqui.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                    }
                }.padding()
            }
            .navigationTitle("Carteira Bitcoin")
        }
    }
}
