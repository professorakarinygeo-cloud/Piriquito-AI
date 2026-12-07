# Piriquito AI para iPhone 🐦

App iOS SwiftUI com chat local básico, imagem ilustrativa offline e aba para abrir o site original da Piriquito AI.

## Gerar IPA no próprio GitHub
1. Abra **Actions** → **Build iOS IPA**.
2. Se necessário, toque em **Run workflow**.
3. Abra a execução concluída e baixe **PiriquitoAI-unsigned-IPA** em **Artifacts**.
4. Descompacte para encontrar `PiriquitoAI-unsigned.ipa`.

O workflow usa um Mac hospedado no GitHub; o usuário pode acompanhar tudo pelo Safari no iPhone. O IPA gerado é **não assinado** e não poderá ser instalado diretamente em um iPhone sem assinatura/provisionamento válidos. O Modo Desenvolvedor sozinho não resolve isso.

**Limitação funcional:** o app é um protótipo. A aba Imagem cria arte procedural, não imagens por IA. Para conversar e gerar imagens com a IA original, configure o URL HTTPS público na aba Site.

O projeto iOS é definido em `project.yml` (XcodeGen) e o código em `PiriquitoAI/`.
