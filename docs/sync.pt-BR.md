# Sincronizar dois aparelhos

[English](sync.md) · [Início](../README.pt-BR.md) · [Escrita](guide.pt-BR.md) · [Revisão](review.pt-BR.md) · **Sincronização** · [Desenvolvimento](development.pt-BR.md)

Abra **Sincronizar** na biblioteca. Use o mesmo método nos dois aparelhos. O Bluetooth funciona sem internet. A nuvem direta precisa de conexão e de configuração no serviço.

| Situação | Escolha |
| --- | --- |
| Quero escrever no celular e continuar no Linux sem internet. | [Bluetooth](#bluetooth) |
| Já uso uma pasta sincronizada no Linux. | [Pasta local](#pasta-local-no-linux) |
| Quero conectar o Fólio à conta do serviço. | [Nuvem direta](#nuvem-direta) |

> **Cada troca inclui a biblioteca inteira**, com livros, notas arquivadas e exclusões. Use aparelhos de confiança e pastas privadas. O Fólio não acrescenta criptografia aos arquivos `.folio`.

[Faça uma cópia dos livros](guide.pt-BR.md#dados-e-sincronização) antes da primeira troca. Os testes automatizados simulam as conexões e as contas. Ainda faltam testes de Bluetooth entre aparelhos e de sincronização com contas reais na nuvem.

## Reutilizar ou trocar a conexão

Após a primeira troca, use **Sincronizar agora**. O menu mostra a última sincronização bem-sucedida e as mudanças pendentes. Antes de trocar de destino, você pode sincronizar com o anterior ou salvar uma cópia local em JSON. Guarde esse arquivo em local privado. Ele contém a biblioteca para recuperação e não deve ser importado como Markdown.

Use **Alterar conexão** para ajustar o serviço atual. Para trocar de serviço, selecione outro provedor em **Sincronizar**. Salvamento local e envio à nuvem são operações separadas. **Salvo** indica que o texto foi gravado neste aparelho.

## Sincronização automática com a nuvem

A sincronização automática com a nuvem vem **desativada**. Se você a ativar, o Fólio verifica a nuvem ao abrir, ao retomar o app e após uma pausa na escrita. Conflitos, autorização vencida, ausência da cópia do aparelho ou uma lista incompleta de arquivos podem interromper a troca. Confira as cópias em conflito e a conta antes de retomar. O MEGA exige novo acesso depois de fechar o app. O Bluetooth e a pasta local no Linux continuam manuais.

Ative **Automática ao abrir e após pausas** na última conexão direta com a nuvem. O Fólio aguarda cerca de dez segundos de inatividade. Ele evita envios sem alterações e tenta novamente em caso de falha temporária. Se a sincronização parar, abra **Sincronizar**, use **Revisar cópias** quando disponível e selecione o serviço para confirmar o destino. Reative a troca automática depois de resolver o problema. Mantenha o app aberto até a conclusão.

## Bluetooth

Instale o Fólio nos dois aparelhos. Ative o Bluetooth clássico e faça o pareamento nos ajustes do sistema. No Linux, o serviço BlueZ precisa estar ativo. Você pode deixar o Wi-Fi e os dados móveis desligados.

### Entre Android e Linux

1. **No celular ou tablet**, abra **Sincronizar → Bluetooth**. Se o Android pedir, permita o acesso a dispositivos próximos.
2. Selecione o computador e toque em **Receber**.
3. **No Linux**, abra **Sincronizar → Bluetooth** e selecione o celular ou tablet. Clique em **Conectar ao Android** em até 60 segundos.
4. Mantenha o Fólio aberto até que os dois aparelhos confirmem a troca.

<p align="center">
  <a href="screenshots/receive.pt-BR.png"><img src="screenshots/receive.pt-BR.png" width="368" alt="No Android, o computador já está selecionado. O botão Receber inicia a espera."></a>
  <a href="screenshots/connect.pt-BR.png"><img src="screenshots/connect.pt-BR.png" width="368" alt="No Linux, o celular está selecionado. A primeira opção é Conectar ao Android."></a>
</p>

**Receber** inicia uma troca nos dois sentidos. Use **Cancelar** se quiser parar de esperar antes da conexão. Depois que a transferência começar, aguarde a confirmação.

Para conferir o resultado, crie uma nota de teste no celular e sincronize. Acrescente uma frase no computador e repita a troca. A frase deve aparecer no celular.

### Entre dois computadores Linux

Em ambos, abra **Sincronizar → Bluetooth** e escolha o outro computador. Selecione **Receber** no primeiro. No segundo, escolha **Conectar ao Linux** em até 45 segundos.

## Pasta local no Linux

Use este método se o programa do seu serviço de nuvem já mantém uma pasta sincronizada em cada computador.

1. Abra **Sincronizar** e escolha OneDrive, MEGA, Dropbox ou Google Drive.
2. Escolha **Selecionar pasta e sincronizar** e indique a pasta que o serviço já sincroniza. Confira o destino e escolha **Confirmar e sincronizar**.
3. Espere o serviço terminar de enviar os arquivos e de baixá-los no outro computador.
4. No segundo computador, repita os passos 1 e 2 com a pasta correspondente.

O Fólio cria uma subpasta `Folio-v1` com uma cópia por aparelho. Se o caminho for `Dropbox/Romance/Folio-v1`, escolha **Romance**. Nas próximas trocas, use **Sincronizar agora** ou **Usar pasta anterior** no menu do serviço.

<p align="center">
  <a href="screenshots/sync.pt-BR.png"><img src="screenshots/sync.pt-BR.png" width="347" alt="Menu Sincronizar com Bluetooth, Dropbox, Google Drive, MEGA e OneDrive."></a>
  <a href="screenshots/cloud.pt-BR.png"><img src="screenshots/cloud.pt-BR.png" width="347" alt="No Linux, o menu Dropbox oferece Sincronizar diretamente e Selecionar pasta e sincronizar."></a>
</p>

## Nuvem direta

Em **Sincronizar**, escolha o serviço e depois **Sincronizar diretamente**. Use a mesma conta e o mesmo cadastro de aplicativo nos dois aparelhos. Confira a conta na tela de acesso do serviço antes de escolher **Confirmar e sincronizar**. Dependendo do serviço, o Fólio mostra apenas o identificador da conta ou o nome do provedor.

**Se você editou nos dois aparelhos**, sincronize primeiro no celular, depois no computador e, por fim, no celular de novo. Assim as alterações do computador também chegam ao celular.

A pasta local e a nuvem direta podem guardar os arquivos em locais diferentes. Se trocar de método, comece pelo aparelho com a versão mais recente dos textos.

### Primeira conexão

O **MEGA** aceita os dados da sua conta. Os arquivos distribuídos na 0.0.9 não incluem cadastros compartilhados para **Dropbox**, **OneDrive** ou **Google Drive**. Para esses serviços, siga as instruções abaixo. Preserve o cadastro de uma conexão que já funciona. Um cadastro diferente pode abrir outra pasta. Quem compila o app pode [configurar os identificadores dos serviços](development.pt-BR.md#cadastro-dos-serviços).

<details>
<summary><strong>MEGA</strong> · E-mail e senha</summary>

1. Informe o e-mail e a senha da conta. Se tiver ativado a autenticação em duas etapas, informe também o código.
2. Escolha **Continuar**, confira o e-mail e confirme a troca.

O Fólio usa a pasta `Folio-v1`. A senha não fica salva. A sessão termina quando você fecha o app ou esquece a conexão.

</details>

<details>
<summary><strong>Dropbox</strong> · Chave do aplicativo</summary>

1. No [console do Dropbox](https://www.dropbox.com/developers/apps), crie um aplicativo com acesso **App folder**.
2. Habilite `files.metadata.read`, `files.content.read` e `files.content.write`.
3. Copie a **App key** para o Fólio. Autorize no navegador e cole o código de uso único no app.

O Fólio pede apenas a **App key**. O [fluxo de autorização do Dropbox](https://docs.dropboxapi.com/dropbox-api/docs/oauth) usa PKCE e dispensa o **App secret**.

</details>

<details>
<summary><strong>OneDrive</strong> · Identificador do aplicativo</summary>

1. Registre um aplicativo no [Microsoft Entra](https://learn.microsoft.com/pt-br/entra/identity-platform/quickstart-register-app) para o tipo de conta que você usa.
2. Permita [login por código de dispositivo](https://learn.microsoft.com/pt-br/entra/identity-platform/v2-oauth2-device-code) para clientes públicos e adicione a permissão delegada [Files.ReadWrite.AppFolder](https://learn.microsoft.com/pt-br/graph/onedrive-sharepoint-appfolder).
3. Informe o **Application (client) ID** no Fólio. Escolha **Copiar código e abrir Microsoft**. Cole o código no site da Microsoft e autorize o acesso.
4. Volte ao Fólio. O app verifica a autorização automaticamente. Confirme a troca ou cancele a espera.

</details>

<details>
<summary><strong>Google Drive</strong> · Projeto no Google Cloud</summary>

Crie um projeto no [Google Cloud](https://console.cloud.google.com/), ative a Drive API e configure o consentimento OAuth para `drive.appdata`. Se o projeto estiver em testes, adicione sua conta aos usuários de teste.

Crie uma credencial para cada plataforma no mesmo projeto.

- **Linux** — Crie um cliente OAuth de [aplicativo para computador](https://developers.google.com/identity/protocols/oauth2/native-app). Informe **Client ID** e **Client secret** no Fólio e autorize no navegador.
- **Android** — Crie um [cliente Android](https://developer.android.com/identity/authorization) com o pacote `org.folio.writer` e a impressão digital SHA-1 do certificado. A autorização usa o Google Play Services.

O [APK oficial 0.0.9](https://github.com/danielescada/folio/releases/tag/0.0.9) usa `E2:F0:A6:96:3F:36:63:7E:83:7E:D4:BC:E6:B8:33:E7:DE:84:E7:B3`. Se você assinar o APK com outra chave, use o SHA-1 dela.

As cópias ficam na [pasta privada do aplicativo](https://developers.google.com/workspace/drive/api/guides/appdata), oculta na interface normal do Drive.

</details>

## Se algo der errado

| Situação | O que fazer |
| --- | --- |
| O aparelho não aparece | Confira o pareamento e as permissões. No Linux, verifique o BlueZ. O adaptador precisa oferecer Bluetooth clássico. |
| O tempo acabou ou só um aparelho confirmou | Repita a troca e confira a nota nos dois aparelhos. No Bluetooth, comece por **Receber**. |
| Apareceu uma cópia com `(2)` no título | Compare as duas versões. Reúna os trechos que quer manter e arquive a cópia extra. |
| O app encontrou uma cópia inválida na pasta | Guarde uma cópia da pasta inteira. Espere o download terminar e tente novamente. |
| A nuvem devolveu uma lista incompleta | O Fólio interrompeu o envio. Aguarde alguns instantes e tente de novo. |
| O app pede autorização novamente | Confira a conta e o cadastro do aplicativo. Sem acesso ao chaveiro do sistema, a autorização pode durar só uma sessão. |
| A cópia do aparelho não foi encontrada | Verifique a conta e o cadastro. Selecione o serviço e confirme o destino manualmente antes da próxima troca. |
| A biblioteca atingiu o limite | Exporte os textos antes de reduzir a biblioteca. Arquivar mantém o texto armazenado. |

Cada biblioteca ou cópia aceita até **16 MiB** com os metadados. A nuvem direta aceita até 128 cópias e 64 MiB recebidos por operação. Se a cópia deste aparelho já for idêntica ao resultado, o Fólio evita reenviá-la.

## Desconectar uma conta

Escolha **Sincronizar → Desconectar** e confirme **Esquecer conexão**. Os livros locais e os arquivos na nuvem permanecem. Para revogar a autorização, use as configurações da conta no serviço. No Android, o Google gerencia o acesso ao Drive.

[Voltar ao início](#sincronizar-dois-aparelhos) · [Cópias de segurança](guide.pt-BR.md#dados-e-sincronização)
