# Desenvolvimento do Fólio

[Guia do Fólio](guide.pt-BR.md) · [Sincronização](sync.pt-BR.md) · [English](development.en.md)

O editor usa Dart e Flutter. A interface e a edição de texto funcionam sem WebView, Python ou servidor local. Para usar o app sem compilar, baixe a [versão 0.0.2](https://github.com/danielescada/folio/releases/tag/0.0.2).

[Preparação](#preparação) · [Linux e testes nativos](#linux-e-testes-nativos) · [Android](#android) · [Estrutura](#estrutura) · [Revisão offline](#revisão-offline) · [Dados](#dados) · [Licenças](#licenças-e-créditos)

## Preparação

Os comandos abaixo partem de uma cópia do repositório em Linux x86-64. Use o Flutter 3.50.3 indicado em [app/.fvmrc](../app/.fvmrc). Para compilar o cliente MEGA, coloque o Go 1.24 ou posterior no `PATH`. As dependências Go já estão no projeto.

Na raiz do repositório, entre em `app/`. Execute os demais comandos deste guia nessa pasta.

```sh
cd app
flutter pub get
flutter analyze
flutter test
```

A suíte padrão cobre edição, atalhos, layouts, revisão básica e armazenamento. Pode rodar antes da compilação nativa. O [teste de integração](../app/test/sync_integration_test.dart) usa três bibliotecas temporárias e combina o protocolo Bluetooth em uma conexão local, uma pasta compartilhada e um serviço de nuvem em memória. Ele verifica conflitos, exclusões e repetições da mesma troca.

## Linux e testes nativos

Instale as ferramentas de desenvolvimento do Flutter para Linux, Bash, CMake, Ninja, compiladores C e C++ e os arquivos de desenvolvimento do GTK 3. Compile antes de executar os testes nativos.

```sh
flutter build linux --release
lib="$PWD/build/linux/x64/release/bundle/lib"
flutter test --no-pub \
  --dart-define=FOLIO_UDPIPE_LIB="$lib/libfolio_udpipe.so" \
  --dart-define=FOLIO_MEGA_LIB="$lib/libfolio_mega.so" \
  test test_native
```

O comando acima repete os testes gerais com as bibliotecas compiladas e inclui os testes específicos de UDPipe e MEGA. Para executar apenas os testes nativos, use `test_native` como único diretório no fim do comando.

Para testar a interface sem abrir seus livros, feche o Fólio e inicie uma biblioteca separada em uma pasta temporária. O terminal mostra o caminho para você encontrá-la depois.

```sh
test_home="$(mktemp -d)"
printf '%s\n' "$test_home"
FOLIO_HOME="$test_home" ./build/linux/x64/release/bundle/writer
```

### Gerar o AppImage

Instale `rsvg-convert`. Defina `APPIMAGETOOL` com o caminho do empacotador e `APPIMAGE_RUNTIME` com o caminho do runtime x86-64. Depois da compilação Linux, execute o [script de empacotamento](../app/linux/appimage/build.sh).

```sh
./linux/appimage/build.sh
```

O script lê a versão em [pubspec.yaml](../app/pubspec.yaml) e grava `../releases/Folio-x86_64.AppImage`. Se já existir um arquivo com esse nome, ele será substituído.

## Android

Para a versão 0.0.2, testamos a compilação com JDK 25, Android SDK 36, Build Tools 36.0.0 e NDK 28.2.13676358. O Gradle usa o Google Play Services para a autorização do Drive.

```sh
flutter build apk --release
```

O APK fica em `build/app/outputs/flutter-apk/app-release.apk`. Para preparar uma cópia local com o nome usado na distribuição, execute os comandos abaixo. A opção `-n` preserva um APK que já esteja na pasta.

```sh
mkdir -p ../releases
cp -n build/app/outputs/flutter-apk/app-release.apk ../releases/Folio-Android.apk
```

### Assinatura

Sem `../signing/local.p12`, o Gradle usa a chave de depuração até no modo release. Esse APK não atualiza a instalação distribuída pelo projeto.

Para assinar sua própria distribuição, use `../signing/local.p12` e `../signing/local.properties`. O segundo arquivo contém `storePassword`, `keyAlias` e `keyPassword`. Guarde uma cópia protegida dos dois arquivos fora do Git. Atualizações precisam de uma assinatura compatível com a instalação existente.

## Estrutura

| Caminho | Onde trabalhar |
| --- | --- |
| [lib/main.dart](../app/lib/main.dart) e [lib/editor](../app/lib/editor/) | Inicialização, editor Markdown, menus, temas e destaques. |
| [lib/library](../app/lib/library/) | Livros, notas, arquivos locais, revisões e conflitos. |
| [lib/review](../app/lib/review/) | Dicionários, gramática, análise de frases e estatísticas. |
| [lib/sync](../app/lib/sync/) | Bluetooth, autorização e serviços de nuvem. |
| [assets](../app/assets/) e [native](../app/native/) | Fontes, dicionários, modelos, UDPipe e cliente MEGA. |
| [linux](../app/linux/) e [android](../app/android/) | Integração com o sistema, seleção de arquivos e compilação. |
| [test](../app/test/) e [test_native](../app/test_native/) | Testes gerais e testes com bibliotecas compiladas. |

## Revisão offline

Os pacotes incluem os dicionários VERO e SCOWL e os modelos de português e inglês. O Dart acessa a biblioteca C++ do UDPipe via FFI. O Linux usa CMake e o Android usa `ndk-build`.

O idioma em **Configurações** determina o modelo. A primeira análise pode demorar mais. O Fólio carrega o modelo em segundo plano, reaproveita parágrafos sem alterações e libera o modelo após três minutos de inatividade.

| Ferramenta | O que o modelo faz |
| --- | --- |
| Extensão das frases | Separa o texto em frases. |
| Classes e Agrupar flexões | Identifica classes e formas de dicionário. |
| Gramática, voz passiva, pronomes vagos e SVO | Relaciona as palavras na frase para orientar as regras de revisão. |

Em frases com mais de 160 unidades sintáticas, o modelo ainda classifica as palavras, mas pula a análise das relações entre elas. Se o modelo falhar, a **Revisão básica** usa regras locais e desativa o agrupamento de flexões.

O índice Flesch usa uma estimativa própria de frases e sílabas. A contagem pode diferir da análise do UDPipe. Consulte as [fórmulas para inglês e português brasileiro](https://www.ufsm.br/app/uploads/sites/341/2024/10/guia-de-linguagem-simples.pdf#page=56) e a [escala em inglês](https://assets.publishing.service.gov.uk/media/5a82217fe5274a2e8ab57a73/0305_SimonAllan_et_al_using_readability_formulae_for_examination_questions.pdf#page=5).

## Dados

- **Biblioteca** — O Linux usa `~/.local/share/folio/` ou `FOLIO_HOME`. O Android usa a pasta privada do app. Os arquivos principais são `library.json` e `settings.json`.
- **Recuperação no Linux** — O app grava `library.json` antes de atualizar os arquivos gerados em `Markdown/`. O marcador `markdown.pending` indica uma atualização incompleta. Ao abrir ou salvar novamente, o app tenta reconstruir as cópias a partir de `library.json`.
- **Configurações** — Se `settings.json` tiver JSON inválido, o app pode abrir os textos com as opções padrão. Antes de gravar uma nova preferência, preserva o arquivo inválido em `settings.invalid-<id>.json`. Uma falha de leitura da biblioteca abre uma tela de recuperação e preserva o original.
- **Exclusão** — O Fólio remove a cópia Markdown gerada no Linux e guarda identificadores e revisões sem título nem corpo. Isso evita que uma sincronização antiga restaure o conteúdo apagado.
- **Bluetooth** — O Android anuncia o serviço por SDP. O Linux usa BlueZ via D-Bus e sockets L2CAP e RFCOMM. Entre computadores Linux, o canal RFCOMM é 19. Os testes do protocolo FOL1 cobrem leituras parciais, desconexões, conflitos e confirmação após a gravação.
- **Nuvem** — A compilação aceita os identificadores públicos `--dart-define=DROPBOX_APP_KEY=...` e `--dart-define=ONEDRIVE_CLIENT_ID=...`. No Linux, o Google Drive recebe a resposta de login em uma porta temporária de `127.0.0.1`.
- **Autorizações** — O Fólio usa o chaveiro do Linux via `secret-tool` ou criptografia vinculada ao Android Keystore para guardar autorizações renováveis. O MEGA mantém a sessão na memória.

## Licenças e créditos

O código próprio do Fólio usa a [licença MIT](../LICENSE). Os textos pertencem aos respectivos autores.

- [UDPipe 1.4.0](https://github.com/ufal/udpipe/tree/v1.4.0) usa MPL 2.0. Os modelos BNOSAC UD 2.1 de 11 de janeiro de 2018 usam CC BY-SA 4.0. Consulte os [créditos e identificadores dos modelos](../app/assets/udpipe/NOTICE.txt).
- A Adobe fornece [Source Serif 4](https://github.com/adobe-fonts/source-serif) e [Source Sans 3](https://github.com/adobe-fonts/source-sans). As outras fontes vêm do Google Fonts ([Atkinson Hyperlegible Next](https://github.com/google/fonts/tree/main/ofl/atkinsonhyperlegiblenext), [EB Garamond](https://github.com/google/fonts/tree/main/ofl/ebgaramond), [IBM Plex Mono](https://github.com/google/fonts/tree/main/ofl/ibmplexmono) e [Literata](https://github.com/google/fonts/tree/main/ofl/literata)). O app inclui os [arquivos e as licenças SIL OFL 1.1](../app/assets/fonts/).
- Os [dicionários](../app/assets/dictionaries/) e o [cliente MEGA](../app/assets/cloud/NOTICE.txt) têm licenças próprias.
- Os ícones dos serviços usam referências visuais de [Dropbox](https://commons.wikimedia.org/wiki/File:Dropbox_Icon.svg), [Google Drive](https://commons.wikimedia.org/wiki/File:Google_Drive_icon_%282020%29.svg), [MEGA](https://commons.wikimedia.org/wiki/File:Mega_logo.svg) e [OneDrive](https://commons.wikimedia.org/wiki/File:Microsoft_Office_OneDrive_%282019%E2%80%932025%29.svg).

[Voltar ao guia](guide.pt-BR.md)
