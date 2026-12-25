# Desenvolvimento do Fólio

[English](development.en.md) · [Início](../README.pt-BR.md) · [Escrita](guide.pt-BR.md) · [Revisão](review.pt-BR.md) · [Sincronização](sync.pt-BR.md) · **Desenvolvimento**

Este guia mostra como compilar o [Fólio 0.0.9](https://github.com/danielescada/folio/releases/tag/0.0.9) no Linux x86-64. Para instalar o app pronto, veja o [guia de uso](guide.pt-BR.md#instalação-e-atualização).

[Preparação](#preparação) · [Linux](#linux-e-testes-nativos) · [AppImage](#gerar-o-appimage) · [Android](#android) · [Código](#estrutura) · [Dados](#dados) · [Licenças](#licenças-e-créditos)

## Cadastro dos serviços

O cadastro é opcional. Você pode compilar e usar o editor, a revisão offline, os cinco formatos de exportação e o Bluetooth sem credenciais de nuvem. Os binários publicados usam configuração manual dos serviços.

Para configurar os cadastros ao compilar, passe `--dart-define-from-file=/caminho/externo/folio.json` a cada comando de compilação do Flutter. Use o mesmo cadastro nos aparelhos que compartilham os textos. O arquivo é opcional. Os valores ficam dentro do app. Use apenas credenciais destinadas a clientes públicos instalados.

| Serviço | Configuração |
| --- | --- |
| Dropbox | `DROPBOX_APP_KEY`. Para voltar pelo navegador no Linux, cadastre `http://127.0.0.1:PORTA/` e defina `DROPBOX_LOOPBACK_PORT` com essa porta. A entrada manual do código continua disponível. |
| OneDrive | `ONEDRIVE_CLIENT_ID`. Use `ONEDRIVE_LOOPBACK` com valor `true` no Linux para um cliente público configurado para retorno local. Por padrão, o app usa código de dispositivo e aguarda a confirmação automaticamente. |
| Google Drive | O Linux usa `GOOGLE_DESKTOP_CLIENT_ID` e `GOOGLE_DESKTOP_CLIENT_SECRET` do cliente para computador. O Android usa o pacote e o certificado de assinatura cadastrados no mesmo projeto do Google. |
| MEGA | Não exige configuração ao compilar. A sessão fica na memória. |

Consulte o [cadastro dos serviços](sync.pt-BR.md#primeira-conexão). Nunca inclua senhas, tokens de renovação ou credenciais confidenciais de clientes web.

## Preparação

O Flutter compila o editor. As bibliotecas nativas incluem o UDPipe em C++ e o cliente MEGA em Go.

1. Instale Git, Go 1.24 ou posterior e a versão do Flutter [indicada no projeto](../app/.fvmrc), atualmente 3.50.3. Confira se `flutter` e `go` estão no `PATH`. As dependências Go já vêm no repositório.
2. Baixe o código e entre na pasta do app. Se já tem uma cópia local, execute `cd app` na raiz do projeto.

```sh
git clone --branch 0.0.9 https://github.com/danielescada/folio.git
cd folio/app
```

**Execute todos os comandos a seguir em `app/`.** Comece pelas verificações básicas.

```sh
flutter pub get
flutter analyze
flutter test
```

Esses testes cobrem edição, telas, armazenamento, revisão básica e sincronização simulada. Eles podem rodar antes da compilação das bibliotecas nativas.

## Linux e testes nativos

Instale o ambiente de desenvolvimento do Flutter para Linux, incluindo Bash, CMake, Ninja, compiladores C e C++ e os arquivos de desenvolvimento do GTK 3.

```sh
flutter build linux --release
```

### Abrir com uma biblioteca temporária

Feche o Fólio antes de começar. Os comandos criam uma pasta vazia para os dados de teste, mostram o caminho no terminal e abrem o app compilado.

```sh
test_home="$(mktemp -d)"
printf '%s\n' "$test_home"
FOLIO_HOME="$test_home" ./build/linux/x64/release/bundle/writer
```

### Testar as bibliotecas compiladas

```sh
lib="$PWD/build/linux/x64/release/bundle/lib"
flutter test --no-pub \
  --dart-define=FOLIO_UDPIPE_LIB="$lib/libfolio_udpipe.so" \
  --dart-define=FOLIO_MEGA_LIB="$lib/libfolio_mega.so" \
  test test_native
```

Esse comando executa as duas suítes. Para rodar apenas os testes nativos, troque `test test_native` por `test_native`.

O [teste de integração](../app/test/sync_integration_test.dart) conecta três bibliotecas temporárias. Ele verifica o protocolo Bluetooth em conexões locais, uma pasta compartilhada e uma nuvem em memória. A troca por rádio e o acesso a contas reais precisam de testes separados.

### Gerar o AppImage

Instale `rsvg-convert`. Defina `APPIMAGETOOL` com o caminho do executável do empacotador e `APPIMAGE_RUNTIME` com o caminho do runtime x86-64. Compile a versão Linux e rode o [script de empacotamento](../app/linux/appimage/build.sh).

```sh
./linux/appimage/build.sh
```

O script lê a versão em [pubspec.yaml](../app/pubspec.yaml) e substitui `../releases/Folio-x86_64.AppImage` se o arquivo já existir.

## Android

Compilamos a versão 0.0.9 com JDK 25, Android SDK 36, Build Tools 36.0.0 e NDK 28.2.13676358. O Gradle executa o `ndk-build` em `app/native/` com caminhos relativos. Assim, a pasta do projeto pode ter espaços no nome.

```sh
flutter build apk --release
```

O APK fica em `build/app/outputs/flutter-apk/app-release.apk`. O comando `cp -n` só copia o arquivo para `releases/` se ainda não houver outro com o mesmo nome.

```sh
mkdir -p ../releases
cp -n build/app/outputs/flutter-apk/app-release.apk ../releases/Folio-Android.apk
```

### Assinatura

**Sem uma chave local, até a compilação de distribuição usa a chave de depuração.** Esse APK não atualiza uma instalação assinada com a chave oficial do projeto.

Para distribuir sua própria versão, guarde estes arquivos fora do Git e mantenha uma cópia de segurança protegida.

- `../signing/local.p12` guarda a chave de assinatura.
- `../signing/local.properties` define `storePassword`, `keyAlias` e `keyPassword`.

## Estrutura

| Para trabalhar em… | Comece por |
| --- | --- |
| Inicialização, edição, menus e destaques | [main.dart](../app/lib/main.dart) e [editor](../app/lib/editor/) |
| Livros, notas, armazenamento e conflitos | [library](../app/lib/library/) |
| Gramática, classes e contagens | [review](../app/lib/review/) |
| Bluetooth e autorização na nuvem | [sync](../app/lib/sync/) |
| Fontes, dicionários, modelos e código nativo | [assets](../app/assets/) e [native](../app/native/) |
| Geração offline de DOCX, ODT, EPUB e PDF | [Exportação](../app/lib/export/) e [testes de formato](../app/test/publication_test.dart) |
| Seletores de arquivos e compilação por plataforma | [linux](../app/linux/) e [android](../app/android/) |
| Documentação e capturas de tela | [Guias](./) e [imagens](screenshots/) |
| Testes de regressão | [test](../app/test/) e [test_native](../app/test_native/) |

### Testes de exportação

O app gera os arquivos em Dart. LibreOffice, Calibre e EPUBCheck servem apenas para validação. Para salvar amostras em um diretório temporário, execute estes comandos em `app/`.

```sh
samples=$(mktemp -d)
flutter test --dart-define=FOLIO_EXPORT_CHECK="$samples" test/publication_test.dart
ls "$samples"
```

## Revisão offline

Os dois pacotes trazem os dicionários VERO e SCOWL e os modelos do UDPipe para português e inglês. O Dart chama o [adaptador em C++](../app/native/folio_udpipe.cpp) via FFI. O Linux usa CMake e o Android usa `ndk-build`.

| Ferramenta | Como usa o UDPipe |
| --- | --- |
| Extensão das frases | Identifica os limites das frases. |
| Classes e Agrupar flexões | Identifica classes e formas de dicionário. |
| Gramática, voz passiva, pronomes vagos e SVO | Usa as relações entre palavras para analisar a frase. |

O **Idioma da revisão** do livro determina o modelo. Por padrão, ele segue o idioma das Configurações. A [análise em segundo plano](../app/lib/review/udpipe.dart) carrega um modelo por vez, reaproveita parágrafos sem alterações e libera o modelo após três minutos de inatividade. Acima de 160 palavras sintáticas por frase, o UDPipe classifica as palavras e pula a análise de dependências.

Se o modelo falhar, a **Revisão básica** usa regras locais e desativa o agrupamento de flexões. O [índice Flesch](../app/lib/review/reading.dart) estima frases e sílabas de forma independente. Consulte as [fórmulas para inglês e português brasileiro](https://www.ufsm.br/app/uploads/sites/341/2024/10/guia-de-linguagem-simples.pdf#page=56) e a [escala em inglês](https://assets.publishing.service.gov.uk/media/5a82217fe5274a2e8ab57a73/0305_SimonAllan_et_al_using_readability_formulae_for_examination_questions.pdf#page=5).

## Dados

O Linux usa `~/.local/share/folio/` ou `FOLIO_HOME`. O Android usa a pasta privada do app.

- **Biblioteca** — `library.json` guarda os livros e as notas. Se a leitura falhar, o Fólio preserva o arquivo e permite tentar de novo. A ordem dos capítulos e o idioma da revisão têm contadores de revisão independentes.
- **Preferências** — Se `settings.json` contiver JSON inválido, o Fólio abre com as opções padrão. Antes de gravar novas preferências, guarda o original em `settings.invalid-<id>.json`.
- **Cópias no Linux** — O app gera os arquivos em `Markdown/`. Se encontrar `markdown.pending`, tenta concluir a atualização ao abrir ou salvar. Edite as notas pelo app para preservar as alterações.

A exclusão permanente remove o texto da biblioteca e dos arquivos gerados. Para evitar que uma cópia antiga restaure o conteúdo, o Fólio guarda os identificadores do item e de suas revisões, sem título nem texto.

### Implementação da sincronização

- **Bluetooth** — O Android anuncia o serviço por SDP. O Linux usa BlueZ via D-Bus e sockets L2CAP e RFCOMM. Entre computadores Linux, o canal RFCOMM é 19. Consulte os [testes do protocolo FOL1](../app/test/protocol_test.dart).
- **Nuvem** — Antes do envio automático ou rápido, o Fólio verifica se a cópia anterior deste aparelho está presente. Se ela não for encontrada, confirme o destino novamente. Veja [cadastro dos serviços](#cadastro-dos-serviços).
- **Credenciais** — O Fólio guarda autorizações renováveis no chaveiro do Linux via `secret-tool` ou as criptografa com uma chave do Android Keystore. A sessão do MEGA fica na memória.

## Licenças e créditos

O PDF incorpora a EB Garamond e usa a IBM Plex Mono para código. Os dois arquivos estáticos de negrito da EB Garamond foram gerados com peso 700 a partir das fontes variáveis incluídas. A [licença da EB Garamond](../app/assets/fonts/EBGaramond-OFL.txt) acompanha o app.

O código próprio do Fólio usa a [licença MIT](../LICENSE). Os textos pertencem aos respectivos autores.

- [UDPipe 1.4.0](https://github.com/ufal/udpipe/tree/v1.4.0) usa MPL 2.0. Os modelos BNOSAC UD 2.1 de 11 de janeiro de 2018 usam CC BY-SA 4.0. Consulte os [créditos e identificadores dos modelos](../app/assets/udpipe/NOTICE.txt).
- A Adobe fornece [Source Serif 4](https://github.com/adobe-fonts/source-serif) e [Source Sans 3](https://github.com/adobe-fonts/source-sans). As outras fontes vêm do Google Fonts ([Atkinson Hyperlegible Next](https://github.com/google/fonts/tree/main/ofl/atkinsonhyperlegiblenext), [EB Garamond](https://github.com/google/fonts/tree/main/ofl/ebgaramond), [IBM Plex Mono](https://github.com/google/fonts/tree/main/ofl/ibmplexmono) e [Literata](https://github.com/google/fonts/tree/main/ofl/literata)). O app inclui os [arquivos e as licenças SIL OFL 1.1](../app/assets/fonts/).
- Os [dicionários](../app/assets/dictionaries/), o [cliente MEGA e as bibliotecas de login no Android](../app/assets/cloud/NOTICE.txt) têm licenças próprias.
- Os ícones dos serviços usam referências visuais de [Dropbox](https://commons.wikimedia.org/wiki/File:Dropbox_Icon.svg), [Google Drive](https://commons.wikimedia.org/wiki/File:Google_Drive_icon_%282020%29.svg), [MEGA](https://commons.wikimedia.org/wiki/File:Mega_logo.svg) e [OneDrive](https://commons.wikimedia.org/wiki/File:Microsoft_Office_OneDrive_%282019%E2%80%932025%29.svg).

[Voltar ao início](#desenvolvimento-do-fólio) · [Guia de uso](guide.pt-BR.md)
