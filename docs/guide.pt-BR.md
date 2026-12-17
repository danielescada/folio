# Guia do Fólio

[English](guide.en.md) · [Sincronização](sync.pt-BR.md) · [Desenvolvimento](development.pt-BR.md) · [Página do projeto](../README.md)

O Fólio organiza seus textos em **livros**. Dentro de cada livro, crie uma **nota** para cada capítulo, cena ou trecho. Você pode escrever e revisar sem internet no Linux e em celulares e tablets Android.

**Já instalou?** Vá para [Seu primeiro capítulo](#seu-primeiro-capítulo).

[Instalação](#instalação-e-atualização) · [Escrita](#escrita) · [Revisão](#revisão-e-ritmo) · [Contagem e leitura](#contagem-e-leitura) · [Importar e exportar](#importar-e-exportar) · [Arquivo](#arquivo-e-exclusão) · [Dados e sincronização](#dados-e-sincronização) · [Atalhos](#atalhos)

## Instalação e atualização

### Linux

Baixe o [AppImage para Linux x86-64](https://github.com/danielescada/folio/releases/download/0.0.2/Folio-x86_64.AppImage). O Fólio usa GTK 3. Abra o terminal na pasta do download e execute os dois comandos.

```sh
chmod +x Folio-x86_64.AppImage
./Folio-x86_64.AppImage
```

Se aparecer um erro de FUSE, use `./Folio-x86_64.AppImage --appimage-extract-and-run`.

### Android

Baixe o [APK para Android 8 ou posterior](https://github.com/danielescada/folio/releases/download/0.0.2/Folio-Android.apk) no celular ou tablet. Abra o arquivo e siga as instruções de instalação. O mesmo APK funciona em ARM de 32 e 64 bits e em x86-64.

### Como atualizar

Espere o salvamento terminar, [exporte seus livros](#importar-e-exportar) e feche o Fólio. No Linux, abra o novo AppImage. No Android, abra o APK e escolha **Atualizar**.

> **Desinstalar o app no Android apaga a biblioteca local.** A [versão 0.0.2](https://github.com/danielescada/folio/releases/tag/0.0.2) mantém a assinatura anterior e usa o código de instalação 12.

## Seu primeiro capítulo

1. Abra a biblioteca pelo ícone no canto superior esquerdo. Em telas largas, ela já aparece à esquerda.
2. Selecione **+** ao lado de **Meus livros**, digite o nome do livro e escolha **Confirmar**.
3. O Fólio abre a primeira nota. Dê um título a ela, por exemplo, *A travessia*, e escreva no campo abaixo.
4. O Fólio salva enquanto você escreve. Para salvar na hora, use `Ctrl+S`. Se aparecer um aviso de falha, escolha **Tentar salvar** antes de fechar.
5. Para começar outro capítulo, selecione **Nova nota** abaixo do nome do livro.

Na primeira abertura, você verá uma história de exemplo. Para guardá-la fora da lista, abra o menu **…** do livro e escolha **Arquivar livro**.

Ao alternar entre capítulos com o app aberto, o Fólio lembra a posição de leitura e recupera o cursor ou a seleção se a nota continuar na mesma revisão.

## Escrita

- **Formatar um trecho** — Selecione o texto e use a barra superior. No celular, deslize a barra para os lados para ver todos os comandos.
- **Escrever sem distrações** — Selecione o ícone de expandir para entrar no **Modo foco**. Para sair, use o mesmo botão ou `Esc`.
- **Mudar o tema** — Em **Configurações**, escolha **Claro**, **Escuro** ou **OLED**. O tema OLED usa fundo preto.
- **Mudar o idioma** — Escolha **Português** ou **English** em **Configurações**. A escolha vale para a interface e a revisão neste aparelho. Seus textos ficam como você os escreveu.
- **Mudar a fonte** — Abra **Configurações → Fonte do editor**. Cada nome aparece na própria fonte. A escolha vale para o título e o texto de todas as notas neste aparelho. As seis fontes funcionam offline e a exportação em Markdown permanece igual. Para voltar à fonte original, selecione **Source Serif 4 (padrão)**.

Em celulares e tablets, a interface se compacta quando o teclado virtual deixa pouco espaço na tela. Com um teclado externo, você também pode usar os [atalhos](#atalhos).

### Mostrar ou ocultar o Markdown

Em **Configurações**, desative **Mostrar Markdown**. O trecho `**rio**` passa a aparecer como **rio**. Ative de novo para editar os símbolos ou o endereço de um link. A exportação preserva o Markdown nos dois modos.

Com os marcadores ocultos, as setas, a seleção, a cópia e as teclas de apagar atuam sobre o texto visível. Para escrever uma palavra em negrito, pressione `Ctrl+B`, digite a palavra e pressione `Ctrl+B` de novo antes de continuar. O botão destacado na barra indica que o estilo está ativo.

Com texto selecionado, o mesmo comando aplica ou remove o negrito da seleção. O itálico (`Ctrl+I`) e o botão de tachado funcionam da mesma forma. Para criar um link, selecione o texto, toque em **Link** e informe o endereço.

| Para escrever | Digite |
| --- | --- |
| Título ou subtítulo | `# A travessia` ou `## Outra margem` |
| Negrito ou itálico | `**rio**` ou `*sino*` |
| Texto riscado | `~~ontem~~` |
| Citação | `> A noite caiu.` |
| Lista | `- Primeiro item` ou `1. Primeiro item` |

Pressione `Enter` no fim de um item para continuar a lista. Pressione `Enter` em um item vazio para sair dela. Para transformar vários parágrafos em uma lista, selecione-os e use o botão de lista. Toque no mesmo botão outra vez para remover a formatação.

## Revisão e ritmo

Escolha uma ferramenta na barra inferior. No celular, mantenha o dedo sobre um ícone para ver o nome. Percorra os resultados na horizontal e selecione um deles para localizar o trecho. Feche a ferramenta com **×**. Os destaques são temporários.

As palavras e expressões mais frequentes aparecem primeiro. Em caso de empate, vem antes a que apareceu primeiro na nota. A ferramenta **Extensão das frases** segue a ordem de leitura. Em notas longas, a contagem e a revisão se atualizam após uma breve pausa na digitação.

### Ortografia e gramática

O sublinhado **vermelho** indica uma possível falha de ortografia. O **azul** indica problemas de concordância, pontuação ou construção da frase.

Selecione um resultado e escolha uma sugestão para aplicá-la. Feche a janela para manter o original. Confira cada sugestão, especialmente em diálogos e nomes próprios.

### Repetições

Na cena abaixo, *sino* aparece três vezes e *rio* aparece duas. Selecione **sino × 3** para destacar só essa palavra. Selecione o mesmo resultado outra vez para ir à próxima ocorrência. **Mostrar todas** recupera as outras cores.

![A travessia com três ocorrências de “sino” em azul e duas de “rio” em rosa](screenshots/repetitions.pt-BR.png)

- **Ocultar palavras comuns** filtra termos frequentes e palavras de até duas letras. Desative o filtro para incluir essas palavras.
- **Agrupar flexões** reúne formas como *ando*, *andam* e *andamos* em *andar*. Por padrão, o Fólio conta cada forma separadamente.

### Classes

Abra **Todas as classes**, marque as categorias que quer ver e selecione **Aplicar**. Para ver só os verbos, use **Limpar** e marque **Verbos**.

Você pode combinar substantivos, pronomes, verbos, advérbios, adjetivos, conjunções e artigos. Cada cor representa uma classe. Um sublinhado de outra cor indica uma segunda classificação.

### Possíveis problemas

A ferramenta abre em **Clichês**. Selecione o nome do filtro para trocar de análise.

Selecione uma expressão na lista para destacar só as ocorrências dela. Selecione-a de novo para ir à próxima. Use **Mostrar todas** para voltar a ver os outros resultados.

| Filtro | O que observar |
| --- | --- |
| Clichês | Reveja expressões familiares como *num piscar de olhos*. Quando duas começam no mesmo ponto, o Fólio conta só a mais longa, como *engoliu em seco antes de responder*. |
| Palavras de preenchimento | Experimente ler a frase sem termos como *realmente*. |
| Voz passiva | Em *a carta foi escrita*, veja se vale a pena dizer quem escreveu. |
| Pronomes vagos | Em *Ana viu Maria. Ela sorriu.*, veja se o leitor sabe quem sorriu. O filtro procura referências ausentes ou mais de uma pessoa plausível. |
| Confusões frequentes | Selecione um termo para comparar usos como *mas* e *mais*. |
| Ilusões lexicais | Procure duplicações seguidas de uma a quatro palavras, como *o rio o rio*. |
| SVO | Observe se muitas frases seguem a ordem sujeito, verbo e objeto. |

Em **SVO**, ative **Apenas no início da frase** na barra de resultados. O filtro inclui *A menina leu o livro* e deixa de fora *Ontem, a menina leu o livro*. No celular, mantenha o dedo sobre o ícone ao lado de **SVO** para ver o nome da opção. A preferência fica salva no aparelho.

### Extensão das frases

Cada resultado mostra a posição da frase e quantas palavras ela tem. Por exemplo, **#2 · 4 palavras** indica que a segunda frase tem quatro palavras. Releia o trecho em voz alta para avaliar o ritmo.

| Filtro | O que o Fólio destaca |
| --- | --- |
| Curtas | Frases com até 5 palavras. |
| Longas | Frases com 30 palavras ou mais. |
| Mais curtas ou Mais longas | As menores ou maiores frases da nota, incluindo empates. |
| Mesma extensão | Frases consecutivas com o mesmo número de palavras. |
| Ritmo uniforme | Três frases seguidas com diferença de até duas palavras entre a maior e a menor. |

Se aparecer **Revisão básica**, o Fólio não conseguiu usar o modelo de idioma. As regras locais continuam ativas, com menos recursos. [Saiba como funciona a revisão offline](development.pt-BR.md#revisão-offline).

## Contagem e leitura

A revisão e a contagem usam o corpo da nota aberta. O título da nota fica de fora. O Fólio conta o texto visível dos links e ignora endereços HTTP e HTTPS, destinos de links em Markdown e trechos de código entre crases ou em blocos delimitados por crases ou tis.

Selecione a contagem de palavras ou a estimativa de páginas para mudar o formato.

| Formato | Palavras por página |
| --- | ---: |
| A4 | 450 |
| A5 | 300 |
| Livro de 14 × 21 cm | 250 |
| Manuscrito | 275 |

O Fólio arredonda para cima. Uma nota de 600 palavras ocupa cerca de 2 páginas A4 ou 3 páginas de livro. A diagramação final pode mudar esse total.

Selecione **Flesch** para ver a facilidade de leitura. A escala vai de 0 a 100. Quanto maior o valor, mais fácil tende a ser a leitura. A estimativa usa o tamanho das frases e o número de sílabas por palavra. Em textos curtos, pequenas mudanças podem alterar bastante o resultado.

## Importar e exportar

| Quero… | Onde encontrar |
| --- | --- |
| Abrir um arquivo como nova nota | Escolha **… → Importar Markdown** ao lado do livro de destino, mesmo que esteja vazio. A opção também aparece no menu da nota. |
| Salvar uma cópia da nota | No canto superior direito, escolha **… → Exportar Markdown**. |
| Salvar um livro inteiro | Na biblioteca, abra **… → Exportar livro** ao lado do livro. |

Escolha um arquivo de texto em UTF-8. Se o arquivo começar com `# Título`, esse título dá nome à nota. Caso contrário, o Fólio usa o nome do arquivo sem a extensão. Se a importação ultrapassar o limite de 16 MiB da biblioteca, o Fólio mantém a biblioteca como estava.

A exportação do livro reúne as notas ativas em um arquivo `.md`, separadas por `---`. As notas arquivadas ficam de fora. Se importar esse arquivo de volta, ele vira **uma única nota**.

## Arquivo e exclusão

Use **Arquivar nota** ou **Arquivar livro** no menu **…** do item. Se arquivar o último livro, a biblioteca ficará vazia até você criar ou restaurar um livro.

Na barra lateral, abra **Arquivo**, abaixo de **Sincronizar**.

- **Restaurar** devolve o item à biblioteca. Restaurar uma nota também restaura o livro dela, se necessário.
- Para apagar de vez, selecione a lixeira e confirme **Excluir permanentemente**.

> **Excluir um livro apaga todas as notas dele, inclusive as arquivadas.** A exclusão prevalece sobre edições offline e chega aos outros aparelhos quando você sincroniza. As cópias que você exportou continuam onde foram salvas.

## Dados e sincronização

O Fólio salva no aparelho. Para levar as alterações a outro dispositivo, abra **Sincronizar**. A troca é manual e inclui **todos os livros e itens arquivados**.

- [Bluetooth](sync.pt-BR.md#bluetooth) para trocar textos sem internet entre Linux e Android ou entre dois computadores Linux.
- [Pasta local no Linux](sync.pt-BR.md#pasta-local-no-linux) para usar o cliente de nuvem que você já tem.
- [Nuvem direta](sync.pt-BR.md#nuvem-direta) para conectar o app ao OneDrive, MEGA, Dropbox ou Google Drive no Linux e no Android.

**Faça cópias de segurança.** A sincronização também transmite exclusões. No Android, exporte seus textos antes de desinstalar. No Linux, feche o Fólio e copie a pasta `~/.local/share/folio/`. A biblioteca fica em `library.json`. O app recria os arquivos em `Markdown/` e pode sobrescrever edições feitas ali.

Se o Fólio indicar que a biblioteca foi salva, mas as cópias em `Markdown/` estão desatualizadas, confira o espaço livre e as permissões da pasta e reabra o app. O Fólio tentará gerar as cópias novamente.

## Atalhos

Consulte **Configurações → Atalhos**. O sistema pode reservar algumas combinações.

| Ação | Teclas |
| --- | --- |
| Negrito ou itálico | `Ctrl+B` ou `Ctrl+I` |
| Inserir link | `Ctrl+K` |
| Desfazer ou refazer | `Ctrl+Z` ou `Ctrl+Shift+Z` |
| Abrir Configurações | `Ctrl+,` |
| Salvar | `Ctrl+S` |
| Criar nota ou, se a biblioteca estiver vazia, criar o primeiro livro | `Ctrl+Shift+N` |
| Importar ou exportar nota | `Ctrl+O` ou `Ctrl+Shift+S` |
| Mostrar ou ocultar a biblioteca | `Ctrl+Shift+L` |
| Entrar ou sair do modo foco | `Ctrl+Shift+F` |
| Voltar ou fechar a ferramenta atual | `Esc` |
| Salvar e sair no Linux | `Ctrl+Q` ou `Ctrl+W` |

[Voltar ao início](#guia-do-fólio) · [Compilação e testes](development.pt-BR.md) · [Licenças e créditos](development.pt-BR.md#licenças-e-créditos)
