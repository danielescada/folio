# Guia do Fólio

[English](guide.en.md) · [Início](../README.pt-BR.md) · **Escrita** · [Revisão](review.pt-BR.md) · [Sincronização](sync.pt-BR.md) · [Desenvolvimento](development.pt-BR.md)

O **Fólio 0.0.9** é um editor minimalista para escrever romances, contos e ensaios. Oculte a biblioteca e as barras de ferramentas para escrever. Na hora de reler, revise uma cena ou o original inteiro.

Crie um **livro** para a sua história e uma **nota** para cada capítulo ou cena. O Fólio salva o texto no aparelho enquanto você escreve. Dá para escrever e revisar sem internet e sem criar uma conta.

**Já instalou?** [Escreva o primeiro capítulo](#seu-primeiro-capítulo) ou [revise um rascunho](review.pt-BR.md).

[Instalação](#instalação-e-atualização) · [Capítulos e busca](#organize-o-livro) · [Markdown](#mostrar-ou-ocultar-o-markdown) · [Configurações](#configurações) · [Exportação](#importar-e-exportar) · [Arquivo](#arquivo-e-exclusão) · [Atalhos](#atalhos)

## Instalação e atualização

### Linux

1. Baixe o [AppImage para Linux x86-64](https://github.com/danielescada/folio/releases/download/0.0.9/Folio-x86_64.AppImage). O Fólio usa GTK 3.
2. Abra o terminal na pasta do download e execute os dois comandos.

```sh
chmod +x Folio-x86_64.AppImage
./Folio-x86_64.AppImage
```

Se aparecer um erro de FUSE, execute `./Folio-x86_64.AppImage --appimage-extract-and-run`.

### Android

Baixe o [APK para Android 8 ou posterior](https://github.com/danielescada/folio/releases/download/0.0.9/Folio-Android.apk) no celular ou tablet. Abra o arquivo e siga as instruções de instalação. O mesmo APK funciona em ARM de 32 e 64 bits e em x86-64.

### Como atualizar

Espere o salvamento terminar, [exporte os livros](#importar-e-exportar) e feche o Fólio.

- **Linux** — Abra o novo AppImage.
- **Android** — Abra o novo APK e escolha **Atualizar**. **Desinstalar o app apaga a biblioteca local.**

<details>
<summary>Verificar o download no Linux</summary>

Salve [SHA256SUMS.txt](https://github.com/danielescada/folio/releases/download/0.0.9/SHA256SUMS.txt) na mesma pasta do AppImage ou APK. Abra o terminal nessa pasta e execute o comando abaixo. Confira se aparece `OK` ao lado do arquivo.

```sh
sha256sum --check --ignore-missing SHA256SUMS.txt
```

</details>

## Seu primeiro capítulo

Na primeira abertura, o Fólio mostra uma história de exemplo. Para começar a sua, crie outro livro.

1. Abra a **Biblioteca** pelo ícone no canto superior esquerdo. Em telas largas, ela já aparece à esquerda.
2. Se a interface estiver em inglês, escolha **Settings → Português** e feche a janela.
3. Selecione **+** ao lado de **Meus livros**. Digite o nome do livro e escolha **Confirmar**.
4. A primeira nota abre sozinha. Digite um título, como *O último barco*, e escreva no campo abaixo.
5. Para criar outro capítulo, selecione **Nova nota** abaixo do nome do livro.

<picture>
  <source media="(max-width: 600px)" srcset="screenshots/mobile-library.pt-BR.png">
  <img src="screenshots/library.pt-BR.png" alt="O livro A ilha das horas aberto na biblioteca. O capítulo O último barco está selecionado e Nova nota aparece após os capítulos.">
</picture>

Para ocultar a história de exemplo, abra **…** ao lado do nome do livro e escolha **Arquivar livro**. Você pode [restaurá-la](#arquivo-e-exclusão) depois.

O salvamento é automático. Nas telas maiores, **Salvo** aparece no alto da página. Use `Ctrl+S` para salvar na hora.

Se aparecer **Tentar salvar**, mantenha o app aberto e tente de novo. Se a falha continuar, [exporte uma cópia da nota](#importar-e-exportar) antes de sair.

## Organize o livro

Cada nota funciona como capítulo ou cena. Abra **…** ao lado do livro para mudar a ordem dos capítulos e o idioma da revisão. As duas escolhas acompanham o livro na sincronização. Se preferir seguir o idioma dos menus, escolha **Usar idioma do app**.

- **Organizar capítulos** aparece quando há pelo menos duas notas ativas. Arraste pela alça ou toque nas setas. No menu da nota também há **Mover para cima** e **Mover para baixo**.
- Pressione `Ctrl+P` ou toque na lupa da biblioteca para ir a um capítulo pelo título ou pelo nome do livro.
- Pressione `Ctrl+F` ou escolha **Localizar e substituir** no menu da nota. Marque **Livro** para pesquisar em todos os capítulos ativos. **Aa** diferencia maiúsculas de minúsculas.

<p align="center">
  <img src="screenshots/order.pt-BR.png" width="320" alt="Alças e setas ao lado dos títulos dos capítulos.">
  <img src="screenshots/find.pt-BR.png" width="320" alt="Duas ocorrências de sino em destaque nos resultados da busca.">
</p>

Expanda **Substituir** para trocar uma ocorrência ou conferir as mudanças antes de **Substituir tudo**. A busca ignora código e endereços de links. Trechos que atravessam o limite de um link ficam protegidos. Para reverter o conjunto de trocas, toque em **Desfazer** logo após a alteração.

## Escrita

Selecione um trecho e use a barra superior para formatá-lo. No celular, deslize a barra para os lados para encontrar mais botões. Se estiver usando um teclado externo, veja os [atalhos](#atalhos).

Para escrever sem as barras, toque no ícone de expandir no canto superior direito. Para sair do **Modo foco**, toque no mesmo ícone ou pressione `Esc`.

<p align="center">
  <a href="screenshots/phone.pt-BR.png"><img src="screenshots/phone.pt-BR.png" width="270" alt="O editor no celular com tema escuro, formatação no alto e revisão na parte inferior."></a>
  <a href="screenshots/focus.pt-BR.png"><img src="screenshots/focus.pt-BR.png" width="270" alt="O mesmo capítulo no Modo foco. O botão de sair fica no alto à direita."></a>
</p>

### Mostrar ou ocultar o Markdown

Desative **Configurações → Mostrar Markdown** para ver `**três vezes**` como **três vezes**. Você pode reativar os símbolos quando quiser. A exportação em Markdown preserva os símbolos. Os outros formatos mostram os estilos.

<p align="center">
  <a href="screenshots/markdown-source.pt-BR.png"><img src="screenshots/markdown-source.pt-BR.png" width="386" alt="Com Mostrar Markdown ligado, aparecem dois asteriscos de cada lado de três vezes."></a>
  <a href="screenshots/markdown.pt-BR.png"><img src="screenshots/markdown.pt-BR.png" width="386" alt="Com Mostrar Markdown desligado, três vezes aparece em negrito e a segunda linha em itálico."></a>
</p>

- **Símbolos visíveis** — Edite os marcadores e os endereços dos links diretamente no texto.
- **Símbolos ocultos** — O cursor, a seleção, a cópia e as teclas de apagar atuam no texto visível. Pressione `Ctrl+B`, escreva em negrito e pressione `Ctrl+B` de novo para voltar ao texto normal. O itálico funciona da mesma forma com `Ctrl+I`.

| Estilo | Como digitar |
| --- | --- |
| Título e subtítulo | `# O último barco` e `## No cais` |
| Negrito e itálico | `**três vezes**` e `*meia-noite*` |
| Tachado | `~~ontem~~` |
| Citação | `> O sino tocou.` |
| Lista simples ou numerada | `- Primeiro item` ou `1. Primeiro item` |

**Listas** — Pressione `Enter` no fim de um item para criar o próximo. Pressione `Enter` em um item vazio para encerrar a lista. Para formatar várias linhas de uma vez, selecione-as e use o botão de lista.

**Links** — Com os símbolos ocultos, selecione o texto, escolha **Link** e informe o endereço. Com os símbolos visíveis, digite `[Mapa](https://example.org)`.

## Configurações

Abra **Configurações** no fim da barra lateral. As escolhas ficam neste aparelho.

- **Idioma** — Escolha português ou inglês para os menus. Para revisar um texto no outro idioma, abra **… → Idioma da revisão** ao lado do livro.
- **Tema** — Claro, Escuro ou OLED. O OLED usa fundo preto.
- **Fonte do editor** — Escolha uma das seis fontes. Cada nome aparece na própria fonte. A escolha vale para o título e o corpo das notas. Para voltar à original, selecione **Source Serif 4 (padrão)**.

<p align="center">
  <a href="screenshots/settings.pt-BR.png"><img src="screenshots/settings.pt-BR.png" width="338" alt="Configurações com os controles de tema, idioma, fonte, Markdown e atalhos."></a>
  <a href="screenshots/fonts.pt-BR.png"><img src="screenshots/fonts.pt-BR.png" width="338" alt="Lista das seis fontes, entre elas Atkinson Hyperlegible Next e Literata."></a>
</p>

### Escreva com conforto

Em **Configurações → Escrita**, ajuste a largura do texto e os espaçamentos. Escolha **Parágrafo** ou **Frase** e entre no modo foco com `Ctrl+Shift+F` para atenuar o restante do texto. O modo **Máquina de escrever** acompanha a linha enquanto você digita. Você ainda pode rolar a tela para reler o texto. O Fólio guarda a posição neste aparelho enquanto a versão do capítulo for a mesma.

A **Pontuação inteligente** é opcional. Experimente digitar dois hífens no meio de uma frase. Em um livro em português, comece uma fala com dois hífens e um espaço para inserir um travessão. Desfaça uma vez para recuperar o que digitou.

<p align="center">
  <a href="screenshots/writing.pt-BR.png"><img src="screenshots/writing.pt-BR.png" width="344" alt="Ajustes de foco, rolagem, espaçamento e pontuação."></a>
</p>

## Revisão e ritmo

Escolha uma ferramenta na barra inferior e selecione um resultado para ir até o trecho. No celular, mantenha o dedo sobre um ícone para ver o nome.

Para conferir o original inteiro, abra **… → Revisar livro** ao lado do livro. Escolha uma análise e vá direto ao trecho encontrado. [Experimente os dez filtros de Possíveis problemas](review.pt-BR.md#possíveis-problemas).

[Conferir a gramática](review.pt-BR.md#ortografia-e-gramática) · [Encontrar repetições](review.pt-BR.md#repetições) · [Avaliar o ritmo](review.pt-BR.md#extensão-das-frases) · [Todas as ferramentas](review.pt-BR.md)

<details>
<summary>Ver o editor no celular e no tablet</summary>

<p align="center">
  <a href="screenshots/mobile-editor.pt-BR.png"><img src="screenshots/mobile-editor.pt-BR.png" width="220" alt="Capítulo aberto no editor do celular."></a>
  <a href="screenshots/tablet.pt-BR.png"><img src="screenshots/tablet.pt-BR.png" width="530" alt="Palavras repetidas em destaque no tablet com tema escuro."></a>
</p>

</details>

## Contagem e leitura

Toque em **Contagem de palavras** para ver o tempo de leitura, os totais da nota e do livro, a estimativa de páginas e uma meta opcional. Toque em **Flesch** para consultar a facilidade de leitura. [Entenda as estimativas](review.pt-BR.md#contagem-e-leitura).

## Importar e exportar

Abra **… → Importar Markdown** no livro de destino.

Use arquivos de texto em UTF-8. Se a primeira linha for `# Título`, ela dá nome à nota. Caso contrário, o Fólio usa o nome do arquivo. Se a importação fizer a biblioteca ultrapassar 16 MiB, o app cancela a operação.

Escolha **… → Exportar…** no menu da nota ou do livro. Use `Ctrl+Shift+S` para a nota aberta. O Fólio lembra o último formato salvo para notas e livros separadamente.

<p align="center">
  <a href="screenshots/export.pt-BR.png"><img src="screenshots/export.pt-BR.png" width="344" alt="Os cinco formatos de exportação para o livro inteiro."></a>
</p>

- **Markdown** preserva a formatação original. O livro vira um único arquivo com `---` entre os capítulos.
- **DOCX** e **ODT** geram originais editáveis com estilos de parágrafo e quebras de página entre capítulos.
- **EPUB** inclui sumário e texto que se adapta à tela do leitor.
- **PDF** inclui fontes e páginas numeradas. Escolha A4, A5 ou 14 × 21 cm. O total de páginas pode diferir da estimativa por palavras.

EPUB e PDF aceitam o nome do autor como campo opcional. Os capítulos arquivados ficam fora da exportação. A importação continua aceitando Markdown e texto em UTF-8.

Se você importar um livro em Markdown de volta, ele vira uma única nota.

## Arquivo e exclusão

Abra o menu **…** do item e escolha **Arquivar nota** ou **Arquivar livro**. Para encontrá-lo depois, abra **Arquivo** na barra lateral, abaixo de **Sincronizar**.

<p align="center">
  <a href="screenshots/book.pt-BR.png"><img src="screenshots/book.pt-BR.png" width="376" alt="Menu do livro com as opções de importar, exportar e arquivar."></a>
  <a href="screenshots/archive.pt-BR.png"><img src="screenshots/archive.pt-BR.png" width="376" alt="Arquivo com uma nota e um livro. Cada item tem um botão de restaurar e uma lixeira."></a>
</p>

- Para trazer um item de volta, use **Restaurar**. Restaurar uma nota também restaura o livro dela, se necessário.
- Para apagar o item, selecione a lixeira e confirme **Excluir permanentemente**.

> **A exclusão é definitiva.** Excluir um livro apaga todas as notas dele, inclusive as arquivadas. A exclusão prevalece sobre edições offline e chega aos outros aparelhos na próxima sincronização.

## Dados e sincronização

O Fólio salva no aparelho. Para compartilhar as alterações com outro dispositivo, abra **Sincronizar** e siga o [guia de Bluetooth e nuvem](sync.pt-BR.md).

**Guarde uma cópia separada.** A sincronização também transmite exclusões.

- **Android** — Exporte os livros para fora do app. Para guardar também uma nota arquivada, restaure a nota e exporte uma cópia.
- **Linux** — Feche o Fólio e copie `~/.local/share/folio/`. A biblioteca fica em `library.json`. O app pode sobrescrever edições feitas em `Markdown/` ao recriar esses arquivos.

Se o app avisar que salvou a biblioteca, mas as cópias Markdown estão desatualizadas, confira o espaço livre e as permissões. Reabra o Fólio para que ele tente gerá-las de novo.

## Atalhos

A lista também fica em **Configurações → Atalhos**. O sistema pode reservar algumas teclas.

| Ação | Atalho |
| --- | --- |
| Negrito ou itálico | `Ctrl+B` ou `Ctrl+I` |
| Inserir link | `Ctrl+K` |
| Desfazer ou refazer | `Ctrl+Z` ou `Ctrl+Shift+Z` |
| Localizar e substituir | `Ctrl+F` |
| Ir para capítulo | `Ctrl+P` |
| Salvar | `Ctrl+S` |
| Criar nota ou, na biblioteca vazia, o primeiro livro | `Ctrl+Shift+N` |
| Importar ou exportar uma nota | `Ctrl+O` ou `Ctrl+Shift+S` |
| Mostrar ou ocultar a biblioteca | `Ctrl+Shift+L` |
| Entrar ou sair do Modo foco | `Ctrl+Shift+F` |
| Abrir Configurações | `Ctrl+,` |
| Voltar ou fechar a ferramenta | `Esc` |
| Salvar e sair no Linux | `Ctrl+Q` ou `Ctrl+W` |

[Voltar ao início](#guia-do-fólio) · [Revisar um capítulo](review.pt-BR.md) · [Sincronizar dois aparelhos](sync.pt-BR.md)
