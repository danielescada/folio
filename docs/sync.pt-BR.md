# Sincronização no Fólio

[Guia do Fólio](guide.pt-BR.md) · [English](sync.md)

Abra **Sincronizar** na barra lateral. Escolha o método conforme os aparelhos e a conexão que você tem à mão.

| Quero… | Método |
| --- | --- |
| Passar um capítulo do celular ou tablet para o computador sem internet | [Bluetooth](#bluetooth) |
| Usar uma pasta que meu serviço de nuvem já sincroniza | [Pasta local no Linux](#pasta-local-no-linux) |
| Acessar a nuvem pelo próprio Fólio no Linux ou Android | [Nuvem direta](#nuvem-direta) |

> **Cada troca inclui a biblioteca inteira**, com livros, itens arquivados e exclusões. Use aparelhos de confiança e pastas privadas. O Fólio não acrescenta criptografia aos arquivos `.folio`.

Antes da primeira troca, atualize os dois aparelhos e exporte uma cópia dos textos importantes. A versão 0.0.2 tem testes automatizados com conexões e contas simuladas. O Bluetooth entre aparelhos físicos e as contas reais de nuvem ainda precisam de validação.

## Bluetooth

Instale o Fólio nos dois aparelhos. Ative o Bluetooth clássico e faça o pareamento nos ajustes do sistema. O Linux precisa do serviço BlueZ ativo. Você pode desligar o Wi-Fi e os dados móveis.

Depois de tocar em **Receber**, você pode usar **Cancelar** enquanto aguarda o outro aparelho. Assim que a conexão começar, aguarde a confirmação nos dois aparelhos.

### Entre Android e Linux

1. **No Android**, abra **Sincronizar → Bluetooth**. Se solicitado, permita o acesso a dispositivos próximos.
2. Selecione o computador e toque em **Receber**.
3. **No Linux**, abra **Sincronizar → Bluetooth** e selecione o celular ou tablet. Clique em **Conectar ao Android** em até 60 segundos.
4. Mantenha o Fólio aberto nos dois aparelhos até que ambos confirmem a troca.

**Receber** inicia uma troca nos dois sentidos. Para testar, escreva uma frase no celular, sincronize, edite a frase no computador e repita a troca. Confira o resultado no celular.

### Entre dois computadores Linux

Nos dois computadores, abra **Sincronizar → Bluetooth** e selecione o outro computador. Escolha **Receber** no primeiro e **Conectar ao Linux** no segundo em até 45 segundos.

## Pasta local no Linux

1. Abra **Sincronizar** e escolha OneDrive, MEGA, Dropbox ou Google Drive.
2. Selecione **Selecionar pasta e sincronizar**. Escolha a pasta que o cliente do serviço já sincroniza.
3. Aguarde o cliente terminar o envio e o download no outro computador. Abra o Fólio nele e selecione a pasta correspondente.
4. Nas próximas trocas, escolha **Usar pasta anterior**.

O Fólio cria uma subpasta `Folio-v1` e grava uma cópia por aparelho. Escolha a pasta que contém `Folio-v1`. Se mudar para a nuvem direta, comece pelo aparelho mais atualizado, pois os dois métodos podem usar locais diferentes.

## Nuvem direta

Abra **Sincronizar**, escolha o serviço e selecione **Sincronizar diretamente**. Use a mesma conta e o mesmo cadastro de aplicativo em todos os aparelhos. A conexão direta precisa de internet.

Para reunir alterações dos dois lados, sincronize no primeiro aparelho, depois no segundo e, por fim, no primeiro de novo.

O Fólio confere as cópias da conta antes de enviar as alterações. Se a cópia deste aparelho já for idêntica ao resultado, ele evita reenviar o mesmo arquivo. A consulta e a leitura dos arquivos ainda usam dados.

### Como conectar pela primeira vez

O MEGA usa sua conta. Para os outros três serviços, a versão 0.0.2 exige que você cadastre um aplicativo no provedor. Escolha apenas as instruções do serviço que vai usar.

#### MEGA

Informe e-mail, senha e código de dois fatores, se ativado. Selecione **Entrar e sincronizar**. O Fólio usa a pasta `Folio-v1`. A senha não fica salva e a sessão termina quando você esquece a conexão ou encerra o app.

#### Dropbox

1. No [console do Dropbox](https://www.dropbox.com/developers/apps), crie um aplicativo com acesso **App folder**.
2. Habilite `files.metadata.read`, `files.content.read` e `files.content.write`.
3. Informe a **App key** no Fólio. Autorize no navegador e cole no app o código de uso único. O [fluxo PKCE](https://developers.dropbox.com/oauth-guide) dispensa a chave secreta do aplicativo.

#### OneDrive

1. Registre o aplicativo no [Microsoft Entra](https://entra.microsoft.com/) para o tipo de conta que você usa.
2. Habilite o [fluxo de código de dispositivo](https://learn.microsoft.com/en-us/entra/identity-platform/v2-oauth2-device-code) para clientes públicos e a permissão delegada [Files.ReadWrite.AppFolder](https://learn.microsoft.com/en-us/graph/onedrive-sharepoint-appfolder).
3. Informe o **Application (client) ID** no Fólio. Escolha **Abrir Microsoft** e digite o código no site da Microsoft.
4. Volte ao Fólio e escolha **Já autorizei. Sincronizar**.

#### Google Drive

Use um único projeto no [Google Cloud](https://console.cloud.google.com/). Habilite a Drive API e configure o consentimento para `drive.appdata`. Se o projeto estiver em testes, inclua sua conta entre os usuários de teste.

- **Linux** — Crie uma credencial OAuth de [aplicativo para computador](https://developers.google.com/identity/protocols/oauth2/native-app). Informe **Client ID** e **Client secret** no Fólio. Conclua a autorização no navegador.
- **Android** — Crie uma credencial OAuth para Android com o pacote `org.folio.writer` e o SHA-1 do certificado. A [autorização no Android](https://developer.android.com/identity/authorization) usa o Google Play Services.

O [APK 0.0.2](https://github.com/danielescada/folio/releases/tag/0.0.2) usa o SHA-1 `E2:F0:A6:96:3F:36:63:7E:83:7E:D4:BC:E6:B8:33:E7:DE:84:E7:B3`. Se assinar o APK com outra chave, use o SHA-1 dela.

O Google Drive guarda as cópias na [pasta privada do aplicativo](https://developers.google.com/workspace/drive/api/guides/appdata). Essa pasta fica oculta na interface normal do Drive.

## Se algo der errado

| O que aconteceu | O que fazer |
| --- | --- |
| O aparelho não aparece | Confira o pareamento, as permissões do Android e o BlueZ no Linux. Adaptadores que só oferecem Bluetooth Low Energy não funcionam com este modo. |
| O tempo acabou ou só um aparelho confirmou | Selecione **Receber** novamente, repita a conexão no outro aparelho e confira os dois textos. |
| O app indicou que salvou apenas neste aparelho | Repita a sincronização para confirmar a outra cópia. Isso pode acontecer se a conexão cair no fim da troca ou se uma edição chegar enquanto ela estiver em curso. |
| O serviço devolveu uma lista incompleta | Espere alguns instantes e tente novamente. O Fólio interrompe o envio para evitar gravar uma versão incompleta. |
| Uma cópia da pasta é inválida | Guarde uma cópia da pasta inteira antes de mexer nela. Espere o cliente da nuvem concluir o download dos arquivos `.folio` e tente de novo. |
| Surgiu uma cópia com `(2)` no título | Os dois aparelhos podem ter editado a mesma nota. Compare as versões, reúna os trechos que quer manter e arquive a cópia extra. |
| A conexão precisa de nova autorização | Confira a conta e o cadastro do aplicativo. Se o chaveiro estiver indisponível, a autorização pode durar só uma sessão. |
| Apareceu o limite de tamanho | Cada biblioteca ou cópia aceita até 16 MiB com os metadados. A nuvem direta aceita até 128 cópias e 64 MiB recebidos por operação. Arquivar uma nota mantém o texto na biblioteca. |

## Desconectar uma conta

Quando disponível, **Esquecer conexão** remove o acesso salvo no aparelho. As cópias na nuvem permanecem. Para revogar o acesso ao serviço, use as configurações de segurança da conta. No Android, o Google gerencia a autorização do Drive.

[Voltar ao guia](guide.pt-BR.md) · [Dados e cópias de segurança](guide.pt-BR.md#dados-e-sincronização)
