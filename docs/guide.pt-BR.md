# Fólio

O Fólio é um editor Markdown de código aberto para escrita criativa em português e inglês. Organize seus livros em capítulos ou cenas, oculte a barra lateral para escrever e use as ferramentas de revisão quando quiser. A escrita e a revisão funcionam sem internet.

**[Baixar para Linux](https://github.com/danielescada/folio/releases/download/0.0.1/Folio-x86_64.AppImage)** · **[Baixar para Android](https://github.com/danielescada/folio/releases/download/0.0.1/Folio-Android.apk)** · [Release 0.0.1 e verificação dos arquivos](https://github.com/danielescada/folio/releases/tag/0.0.1)

## Instalação e atualização

**Linux x86-64** — O AppImage inclui o motor Flutter e usa GTK 3. Para abrir o editor, execute estes comandos na pasta do download.

```sh
chmod +x Folio-x86_64.AppImage
./Folio-x86_64.AppImage
```

Se a montagem por FUSE estiver indisponível, use `./Folio-x86_64.AppImage --appimage-extract-and-run`. A biblioteca fica em `~/.local/share/folio/`. Ctrl+Q e o botão de fechar salvam as alterações antes de encerrar o app.

**Android 8 ou posterior** — Abra `Folio-Android.apk` no celular ou tablet e siga as instruções de instalação. O APK inclui ARM de 32 e 64 bits e x86-64. A permissão de internet permite sincronizar diretamente com a nuvem. A escrita, a revisão e o Bluetooth funcionam offline.

**Atualização** — Aguarde o salvamento antes de fechar a versão anterior. Por precaução, exporte seus livros. A versão 0.0.1 preserva o formato da biblioteca e das revisões. No Android, escolha atualizar. O APK usa o código de instalação 11 e mantém o identificador e o certificado da versão anterior. **Desinstalar o aplicativo apaga a biblioteca local.**

Na primeira abertura, o Fólio cria um conto de exemplo que você pode arquivar. Os dois pacotes incluem os dicionários VERO e SCOWL, o UDPipe e os modelos de português e inglês. O editor nativo usa Dart e Flutter, sem WebView, Python ou servidor local.

## Escrita

Em Configurações, escolha Claro, Escuro ou OLED (fundo preto puro). Desative **Mostrar Markdown** (*Show Markdown*) para ocultar os marcadores no editor. O texto continua formatado. Ative novamente para editar os delimitadores e o destino dos links. O tema, o idioma e essa preferência são locais de cada aparelho.

No celular, abra a biblioteca pelo ícone superior esquerdo. Deslize a barra de formatação horizontalmente para acessar os últimos comandos. Em telas largas, a biblioteca aparece ao lado da página. Com o teclado virtual aberto, a interface se compacta em janelas baixas. Com teclado externo, use Ctrl+B, Ctrl+I, Ctrl+Z, Ctrl+S e Esc. Ctrl+O importa um arquivo como nota e Ctrl+Shift+S exporta a nota em Markdown. Ctrl+Shift+F alterna o foco, Ctrl+Shift+L alterna a biblioteca e Ctrl+Shift+N cria uma nota. Alguns atalhos podem ser reservados pelo sistema.

- Use o sinal de mais ao lado de Meus livros para criar um livro. Cada nota representa uma cena, um capítulo ou uma parte.
- O primeiro campo é o título da nota. Os marcadores começam visíveis. O código Markdown permanece na nota e na exportação em qualquer modo de exibição. Selecione texto e use a barra superior, Ctrl+B ou Ctrl+I. Ctrl+S força o salvamento. Use o botão de expandir para escrever em foco e Esc para sair.
- No menu superior direito, importe ou exporte Markdown. No menu do livro, exporte todas as notas ativas juntas. Um título inicial de nível 1 vira o título da nota na importação.
- Em Configurações, escolha English ou Português para a interface e a revisão. As notas existentes mantêm o idioma original. Use Atalhos para consultar os comandos do teclado.
- A contagem e a revisão usam o corpo da nota atual. Incluem o texto visível dos links e ignoram endereços HTTP e HTTPS, destinos dos links em Markdown, código entre crases e blocos de código delimitados por crases ou tis. Clique na estimativa de páginas para escolher A4, A5, livro de 14 × 21 cm ou manuscrito. A estimativa usa palavras por página e arredonda para cima.

## Revisão e ritmo

Escolha uma ferramenta na barra inferior. Em telas pequenas, mantenha o dedo sobre um ícone para ver seu nome. Deslize a lista na horizontal ou use a roda do mouse. Toque em um resultado para selecionar o trecho correspondente. Os destaques são temporários e ficam fora do Markdown.

- **Ortografia e gramática** usa vermelho para a ortografia e azul para a revisão gramatical. As regras procuram, por exemplo, erros de concordância, espaços antes de pontuação, duplicações e construções prolixas. Para aplicar uma sugestão, selecione o resultado e depois a substituição. Feche a janela para manter o original.
- **Repetições** atribui uma cor a cada palavra. O filtro oculta termos comuns e palavras de até duas letras. Desative-o para ver tudo. Ative **Agrupar flexões** (ícone de árvore) para reunir formas como “ando”, “andam” e “andamos” em “andar”. Por padrão a busca distingue as flexões. As preferências são locais. Toque em uma palavra para isolar seus destaques e toque novamente para percorrer as ocorrências. Use **Mostrar todas** para restaurar as outras cores.
- **Classes** permite combinar substantivos, pronomes, verbos, advérbios, adjetivos, conjunções e artigos. Abra o seletor da esquerda, marque as classes desejadas e toque em **Aplicar**. Uma segunda cor sublinhada indica sobreposição.
- **Possíveis problemas** começa em **Clichês**. Abra o seletor para procurar palavras de preenchimento, voz passiva, pronomes vagos, confusões frequentes ou ilusões lexicais (duplicações de até quatro palavras). O filtro **SVO** mostra prováveis sequências de sujeito, verbo e objeto para ajudar a observar a variedade das construções. Toque num termo de **Confusões frequentes** para comparar seus usos.
- **Extensão das frases** identifica frases curtas (até 5 palavras), longas (30 ou mais) e os extremos da nota, inclusive empates. **Mesma extensão** marca frases consecutivas com contagens iguais. **Ritmo uniforme** destaca sequências de três frases cuja diferença entre a maior e a menor é de até duas palavras. Cada resultado informa a posição da frase e sua contagem.

Ao lado do contador de palavras, toque em **Flesch** para ver a estimativa de facilidade de leitura. A escala exibida vai de 0 a 100. Quanto maior o valor, mais fácil tende a ser a leitura. O cálculo usa o tamanho médio das frases e a média de sílabas por palavra, com as [fórmulas para inglês e português brasileiro](https://www.ufsm.br/app/uploads/sites/341/2024/10/guia-de-linguagem-simples.pdf#page=56). As faixas em inglês seguem a [escala de facilidade de leitura de Flesch](https://assets.publishing.service.gov.uk/media/5a82217fe5274a2e8ab57a73/0305_SimonAllan_et_al_using_readability_formulae_for_examination_questions.pdf#page=5).

### Análise offline

O idioma em Configurações escolhe o modelo. O UDPipe classifica palavras no contexto, encontra suas formas de dicionário e relaciona os termos da frase. As regras do Fólio usam essas informações para conferir a concordância mesmo com palavras entre o sujeito e o verbo, como em “As flores do jardim são bonitas”. O modelo também auxilia a identificação da voz passiva, dos pronomes vagos, da estrutura SVO e dos limites das frases.

O corretor reconhece sujeitos ligados por “e” ou “and”, inclusive quando a primeira pessoa faz parte do grupo, como em “Eu e você vamos embora”. Em perguntas como “Did she write a book?”, ele considera o auxiliar ao verificar a forma do verbo principal. Ao sugerir uma mudança de “doesn’t” para “don’t”, seleciona a contração inteira. O filtro de voz passiva destaca também auxiliares em construções como “tinha sido escrita”.

Para agilizar a revisão de capítulos, cada ferramenta solicita apenas as etapas necessárias. **Extensão das frases** usa a separação em frases. **Classes** e **Agrupar flexões** usam também a classificação e as formas de dicionário. A revisão gramatical e os filtros de voz passiva, pronomes vagos e SVO usam a análise das relações entre as palavras. O editor descarta pedidos de análise que ficaram desatualizados na fila enquanto você escrevia.

Só o modelo ativo é carregado, em segundo plano, ao abrir uma ferramenta que o utiliza. O app reaproveita parágrafos sem alterações na memória e libera o modelo após três minutos de inatividade. A primeira análise pode demorar mais. As regras locais continuam disponíveis se o modelo falhar. Nesse caso um aviso de **Revisão básica** aparece na barra. O índice Flesch usa uma estimativa leve independente, e a contagem de frases pode diferir da ferramenta de extensão.

Há ambiguidades, especialmente em diálogos, regionalismos, nomes e textos que misturam idiomas. O modelo português inclui diferentes variantes do idioma. Frases de mais de 160 unidades sintáticas mantêm a classificação e as formas de dicionário, mas não passam pelo cálculo de dependências. Confira as sugestões antes de aplicá-las.

## Arquivo e exclusão

Use o menu do livro ou da nota para arquivar. Se você arquivar o último livro, a biblioteca ficará vazia até criar ou restaurar um livro.

Na barra lateral, abra **Arquivo**, logo abaixo de **Sincronizar**. Use o ícone de restauração para recuperar um item ou a lixeira para excluí-lo permanentemente. A exclusão pede confirmação. **Excluir um livro apaga todas as notas dele, inclusive as que você arquivou separadamente.**

Atualize os dois aparelhos antes de sincronizar. A exclusão remove o conteúdo da biblioteca e a cópia Markdown gerada pelo Fólio no Linux. O app guarda identificadores e revisões sem título nem texto para evitar que cópias antigas restaurem o item. A exclusão prevalece sobre edições offline do mesmo item. Sincronize cada aparelho para aplicar a mudança. Exportações, backups e históricos externos permanecem sob seu controle.

## Dados e sincronização

No Linux, a biblioteca principal é `~/.local/share/folio/library.json`. O limite por transferência ou salvamento é 16 MiB incluindo metadados. Faça cópias de segurança com o app fechado. Em `Markdown/`, os arquivos por identificador são cópias geradas pelo app. Edições externas nessas cópias podem ser sobrescritas. Use Importar Markdown para trazer arquivos editados fora do app.

A sincronização é manual e inclui **todos os livros e itens arquivados**. Os dados ficam em texto simples. Use apenas pastas privadas e aparelhos de confiança. Edições simultâneas da mesma nota podem produzir uma segunda nota com o sufixo (2). Compare os textos e arquive a versão que não quiser manter.

### Dropbox, Google Drive, MEGA e OneDrive

No Linux, os ícones coloridos são desenhados localmente em Flutter. As referências visuais são os símbolos tradicionais de [Dropbox](https://commons.wikimedia.org/wiki/File:Dropbox_Icon.svg), [Google Drive](https://commons.wikimedia.org/wiki/File:Google_Drive_icon_%282020%29.svg), [MEGA](https://commons.wikimedia.org/wiki/File:Mega_logo.svg) e [OneDrive](https://commons.wikimedia.org/wiki/File:Microsoft_Office_OneDrive_%282019%E2%80%932025%29.svg).

**Conexão direta no Linux e Android.** Abra **Sincronizar**, escolha um serviço e toque em **Sincronizar diretamente**. Após a autorização, o Fólio lê as cópias dos aparelhos, combina as revisões e grava a cópia deste aparelho. Isso inclui todos os livros e os itens arquivados. Use a mesma conta e o mesmo cadastro de aplicativo em todos os aparelhos. Para atualizar as duas bibliotecas, sincronize no primeiro aparelho, no segundo e novamente no primeiro.

Esta distribuição não inclui cadastros OAuth de terceiros. Para Dropbox, Google Drive e OneDrive, configure o cadastro uma vez como indicado abaixo. As credenciais do aplicativo são diferentes da sua senha pessoal. Faça login com esses três provedores no navegador ou na tela de autorização do Android. Não compartilhe códigos nem credenciais em conversas.

| Serviço | Como configurar |
| --- | --- |
| Dropbox | No [console do Dropbox](https://www.dropbox.com/developers/apps), crie um aplicativo com acesso **App folder**. Habilite `files.metadata.read`, `files.content.read` e `files.content.write`. Informe a **App key** no Fólio. Autorize no navegador e cole o código de uso único. O [fluxo PKCE do Dropbox](https://developers.dropbox.com/oauth-guide) dispensa a chave secreta neste cliente. |
| OneDrive | No [Microsoft Entra](https://entra.microsoft.com/), registre um aplicativo compatível com o tipo da conta. Habilite fluxos de cliente público e a permissão delegada [Files.ReadWrite.AppFolder](https://learn.microsoft.com/en-us/graph/onedrive-sharepoint-appfolder). Informe o **Application (client) ID**. Abra a página da Microsoft, digite o código exibido pelo Fólio, retorne e confirme. O [fluxo de código de dispositivo](https://learn.microsoft.com/en-us/entra/identity-platform/v2-oauth2-device-code) pode depender das políticas da organização. |
| Google Drive | No [Google Cloud](https://console.cloud.google.com/), habilite a Drive API e configure o consentimento para `drive.appdata`. Adicione a conta à lista de usuários de teste se o projeto estiver em testes. O Fólio usa a [pasta privada do aplicativo](https://developers.google.com/workspace/drive/api/guides/appdata), invisível na interface comum do Drive. Use o mesmo projeto nos dois sistemas. |
| MEGA | Entre com e-mail, senha e código de dois fatores, se ativado. O [cliente integrado](https://github.com/t3rm1n4l/go-mega) usa a conta MEGA e transfere os arquivos de sincronização em `Folio-v1`. A senha não é salva. A sessão local fica na memória até ser esquecida ou o processo terminar. |

**Google Drive no Linux.** Crie uma credencial OAuth do tipo [aplicativo para computador](https://developers.google.com/identity/protocols/oauth2/native-app). Informe o *Client ID* e o *Client secret* no Fólio. O navegador do sistema abre para a autorização. Durante essa etapa, o app recebe a resposta em uma porta temporária de `127.0.0.1`.

**Google Drive no Android.** No mesmo projeto, crie uma credencial OAuth Android para o pacote `org.folio.writer`. O SHA-1 do certificado do APK da release 0.0.1 é `E2:F0:A6:96:3F:36:63:7E:83:7E:D4:BC:E6:B8:33:E7:DE:84:E7:B3`. Se assinar o APK com outra chave, use o SHA-1 correspondente. A [autorização nativa](https://developer.android.com/identity/authorization) requer o Google Play Services.

**Privacidade e limites.** O Fólio guarda as autorizações renováveis no chaveiro do Linux via `secret-tool` ou com criptografia vinculada ao Android Keystore. Se o armazenamento protegido estiver indisponível, a conexão poderá durar apenas a sessão. **Esquecer conexão** remove o acesso local, preservando as cópias na nuvem. Para revogar uma autorização, use a página de segurança da conta. No Android, o Google gerencia seu próprio consentimento. O Fólio não acrescenta uma camada própria de criptografia aos arquivos `.folio`. O MEGA usa a criptografia do serviço. Cada cópia pode ter até 16 MiB. A transferência direta aceita até 128 cópias e 64 MiB de dados recebidos por operação.

**Sincronização por pasta no Linux.** Para continuar usando um cliente externo, escolha **Selecionar pasta e sincronizar** ou **Usar pasta anterior**. O app mantém uma subpasta `Folio-v1` com uma cópia por aparelho. As pastas locais anteriores e as áreas das APIs podem ser diferentes. Ao mudar de método, comece pelo aparelho com a biblioteca atualizada.

Os testes automatizados usam contas simuladas e respostas controladas das APIs. A integração com contas reais e com um aparelho Android físico ainda precisa de validação. Para avaliar o serviço antes de transferir manuscritos, use uma biblioteca temporária no Linux com `FOLIO_HOME`.

### Bluetooth entre Android e Linux

1. Feche a versão antiga do Fólio no computador e inicie o programa do pacote atualizado. A pasta padrão de dados continua a mesma.
2. Ative Bluetooth clássico nos dois aparelhos e pareie-os nos ajustes do sistema. Não é necessário Wi-Fi, rede móvel ou uma conta.
3. No Android, abra Sincronizar → Bluetooth. Autorize o acesso a dispositivos próximos quando solicitado. Selecione o computador pareado e toque em **Receber**.
4. No Linux, abra Sincronizar → Bluetooth. Escolha o celular ou tablet e clique em **Conectar ao Android** em até 60 segundos.
5. Mantenha as duas telas abertas até receber a confirmação em ambas. O botão Receber inicia uma troca em ambos os sentidos. Se houver falha em um lado, repita o procedimento e confira as duas bibliotecas.

O Android anuncia o serviço Fólio via SDP. O computador consulta o canal RFCOMM, recebe as notas, combina as revisões e devolve a biblioteca. O Android verifica as revisões e salva em armazenamento privado antes de responder. No Linux, o aplicativo consulta o BlueZ via D-Bus e acessa sockets L2CAP e RFCOMM pelo Dart FFI. É preciso ter Bluetooth clássico e o serviço BlueZ ativo para sincronizar por rádio. Um adaptador limitado a BLE não atende a essa função.

Entre dois computadores Linux, use Receber em um e Conectar ao Linux no outro em até 45 segundos. Esse modo continua usando RFCOMM no canal 19.

### Teste prático antes de usar um manuscrito

- Com Wi-Fi e dados móveis desligados, crie uma nota de teste no tablet. Escreva com acentos, gire a tela, conecte o teclado e confira se a seleção e o texto permanecem na tela. Reabra o app após salvar.
- Sincronize e confira a nota no computador. Edite-a no Linux e sincronize novamente para verificar a volta.
- Edite essa nota de teste nos dois lados antes da próxima troca. Confira se as duas versões foram preservadas. Repita a troca sem editar para verificar que não aparecem cópias adicionais.

Os testes de Flutter cobrem a edição, as dimensões de tela, a composição de texto, os atalhos, as preferências, a revisão e a leitura da biblioteca anterior. O AppImage foi iniciado em sessão isolada. Os testes do protocolo FOL1 usam pares de sockets locais e verificam leituras parciais, desconexão, troca bidirecional, conflitos e confirmação após gravar. O Bluetooth por rádio e a entrada em aparelho físico Android ainda precisam de validação.

## Desenvolvimento

### Estrutura do projeto

| Pasta | Conteúdo |
| --- | --- |
| `releases/` | Saída local do empacotamento. Baixe os instaladores prontos na [release 0.0.1](https://github.com/danielescada/folio/releases/tag/0.0.1). |
| `signing/` | Pasta local opcional para a chave e as credenciais de assinatura Android. Mantenha uma cópia de segurança protegida e não compartilhe esta pasta. |
| [app/lib](../app/lib/) | Ponto de entrada em [main.dart](../app/lib/main.dart) e módulos Dart. |
| [app/lib/editor](../app/lib/editor/) | Editor Markdown, barra de ferramentas, menus, ícones e destaques. |
| [app/lib/library](../app/lib/library/) | Livros, notas, persistência, revisões, resolução de conflitos e acesso à plataforma. |
| [app/lib/review](../app/lib/review/) | Ortografia, gramática, estatísticas, vocabulários e análise com UDPipe. |
| [app/lib/sync](../app/lib/sync/) | Autorização, nuvem, protocolo Bluetooth e conexão Linux. |
| [app/assets](../app/assets/) | Fontes, dicionários, modelos e licenças redistribuídas. |
| [app/native](../app/native/) | Código nativo do UDPipe e do cliente MEGA, incluindo dependências locais. |
| [app/android](../app/android/) e [app/linux](../app/linux/) | Projetos de plataforma e [empacotamento do AppImage](../app/linux/appimage/). |
| [app/test](../app/test/) e [app/test_native](../app/test_native/) | Testes do aplicativo e testes que exigem as bibliotecas compiladas. |

### Compilação e testes

O código do editor fica em `app/lib/`. O projeto usa Flutter 3.50.3, com suporte a Linux e Android. As compilações em Linux x86-64 também precisam de Bash, CMake, compilador C e Go 1.24 ou posterior no PATH para gerar a biblioteca do MEGA. O código das dependências Go acompanha o projeto. O Android usa o pacote de autorização do Google Play Services. Execute a partir de `app/` com o Flutter no PATH.

```sh
flutter pub get
flutter analyze
flutter test
flutter build linux --release
flutter test --no-pub --dart-define=FOLIO_UDPIPE_LIB="$PWD/build/linux/x64/release/bundle/lib/libfolio_udpipe.so" test_native/udpipe_test.dart
flutter test --no-pub --dart-define=FOLIO_MEGA_LIB="$PWD/build/linux/x64/release/bundle/lib/libfolio_mega.so" test_native/mega_test.dart
flutter build apk --release
mkdir -p ../releases
install -m 644 build/app/outputs/flutter-apk/app-release.apk ../releases/Folio-Android.apk
```

A compilação Linux usa as ferramentas de desenvolvimento do Flutter para desktop e GTK 3. O seletor de arquivos fica em `app/linux/runner/`. Para usar uma biblioteca temporária, defina FOLIO_HOME ao iniciar o programa. O comando `flutter test` já inclui os testes de armazenamento e sincronização. Os identificadores públicos podem ser fornecidos nas compilações com `--dart-define=DROPBOX_APP_KEY=...` e `--dart-define=ONEDRIVE_CLIENT_ID=...`. Os [créditos do cliente MEGA](../app/assets/cloud/NOTICE.txt) e as licenças estão em `app/assets/cloud/`.

Para montar o AppImage após compilar o Linux, execute `app/linux/appimage/build.sh` na raiz com APPIMAGETOOL e APPIMAGE_RUNTIME apontando para o empacotador e o runtime x86-64. O script usa rsvg-convert para o ícone e grava o AppImage em `releases/`.

Para Android, use o SDK 36, Build Tools 36 e NDK 28.2.13676358. O acesso a arquivos e Bluetooth usa um canal de plataforma em Java. A assinatura de atualização usa `signing/local.p12` e `signing/local.properties`, ambos fora do Git e dos pacotes. O arquivo de propriedades contém `storePassword`, `keyAlias` e `keyPassword`. Guarde os dois arquivos juntos em local seguro. Sem o arquivo `.p12`, o Gradle usa a chave de depuração e a compilação resultante não atualiza o APK distribuído. Para publicação pública, configure sua própria assinatura de distribuição.

A integração nativa usa Dart FFI com uma biblioteca C++ compilada por CMake no Linux e ndk-build no Android. Os testes em `test_native/udpipe_test.dart` exigem o motor e os dois modelos. A suíte em `test/` também funciona sem a biblioteca instalada e cobre a revisão básica.

## Licença

O código próprio do Fólio usa a [licença MIT](../LICENSE). Os textos escritos no aplicativo pertencem aos respectivos autores. O [UDPipe 1.4.0](https://github.com/ufal/udpipe/tree/v1.4.0) usa MPL 2.0. Os dois [modelos BNOSAC UD 2.1](https://github.com/bnosac/udpipe.models.ud) de 11 de janeiro de 2018 são distribuídos sob CC BY-SA 4.0. Os [créditos e identificadores dos arquivos](../app/assets/udpipe/NOTICE.txt) e as licenças acompanham os pacotes. Fontes e dicionários têm licenças próprias em `app/assets/`.
