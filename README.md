# Piriquito AI para iPhone 🐦

Aplicativo SwiftUI com chat, pesquisa basica via Wikipedia, ilustracoes offline, acesso ao site original e criacao de prototipos iOS pelo **chat normal**.

## Criar aplicativo conversando

1. Abra a aba **Chat** e escreva: "Crie um app de calopsitas".
2. Responda as perguntas: nome, objetivo, funcoes, telas, estilo, cores e contas.
3. Para usar uma foto na logo, toque em **+** no chat e escolha uma imagem. Isso e opcional.
4. Confira o resumo e escreva **CRIAR**.
5. No iPhone do proprietario, autorize o GitHub no campo seguro. Opcionalmente guarde o token no Chaves deste dispositivo.
6. Acompanhe **GitHub Actions -> Piriquito App Creator** e baixe o ZIP gerado.

A foto opcional e convertida em JPEG quadrado e transmitida diretamente a API autenticada do GitHub durante o envio do pedido. Nenhuma foto e enviada apenas por responder ao questionario.

## Autorizacao e seguranca

O secret salvo em GitHub Actions **nao pode ser lido pelo app**. Para iniciar uma compilacao pelo aplicativo nesta versao, o proprietario precisa inserir um token do GitHub com acesso ao repositorio e permissao Actions: Read and write. Nunca envie tokens como mensagens. O token so fica armazenado no Keychain local se o proprietario escolher essa opcao.

Oferecer criacao para todos os usuarios sem GitHub requer um backend seguro proprio com autenticacao e limites de uso; ele ainda nao foi configurado.

## Limites do gerador

O novo chat realiza um **questionario conversacional**, mas ainda nao tem um modelo de IA que programe toda funcao solicitada. Ele gera um prototipo com inicio, galeria, lista de planejamento e bloco de anotacoes local. A logo escolhida e usada no prototipo. Login, pagamentos, IA, chat em tempo real e outras funcoes complexas nao sao geradas automaticamente.

## Gerar IPA da Piriquito AI

1. Abra **Actions -> Build iOS IPA**.
2. Abra uma execucao concluida com sucesso e baixe **PiriquitoAI-unsigned-IPA** em **Artifacts**.
3. Descompacte para encontrar o IPA sem assinatura.

O IPA nao instala diretamente no iPhone sem assinatura e provisionamento validos. O Modo Desenvolvedor sozinho nao resolve isso.

Projeto iOS: project.yml (XcodeGen), codigo em PiriquitoAI/.
