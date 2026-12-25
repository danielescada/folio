# Fólio 0.0.9 · Guia de teste

[English](preview.en.md) · [Versão publicada](guide.pt-BR.md) · [Plano de desenvolvimento](roadmap.md)

Este guia descreve a versão local em desenvolvimento. Os links de download do GitHub ainda apontam para a 0.0.3.

## Organize o livro

Cada nota funciona como capítulo ou cena. Abra **…** ao lado do livro para mudar a ordem dos capítulos e o idioma da revisão. As duas escolhas acompanham o livro na sincronização. Se preferir seguir o idioma dos menus, escolha **Usar idioma do app**.

- **Organizar capítulos** aparece quando há pelo menos duas notas ativas. Arraste pela alça ou toque nas setas. No menu da nota também há **Mover para cima** e **Mover para baixo**.
- Pressione `Ctrl+P` ou toque na lupa da biblioteca para ir a um capítulo pelo título ou pelo nome do livro.
- Pressione `Ctrl+F` ou escolha **Localizar e substituir** no menu da nota. Marque **Livro** para pesquisar em todos os capítulos ativos. **Aa** diferencia maiúsculas de minúsculas.

<p align="center">
  <img src="screenshots/preview/order.pt-BR.png" width="320" alt="Alças e setas ao lado dos títulos dos capítulos.">
  <img src="screenshots/preview/find.pt-BR.png" width="320" alt="Duas ocorrências de sino em destaque nos resultados da busca.">
</p>

Expanda **Substituir** para trocar uma ocorrência ou conferir as mudanças antes de **Substituir tudo**. A busca ignora código e endereços de links. Trechos que atravessam o limite de um link ficam protegidos. Para reverter o conjunto de trocas, toque em **Desfazer** logo após a alteração.

## Escreva com conforto

Em **Configurações → Escrita**, ajuste a largura do texto e os espaçamentos. Escolha **Parágrafo** ou **Frase** e entre no modo foco com `Ctrl+Shift+F` para atenuar o restante do texto. O modo **Máquina de escrever** acompanha a linha enquanto você digita. Você ainda pode rolar a tela para reler o texto. O Fólio guarda a posição neste aparelho enquanto a versão do capítulo for a mesma.

A **Pontuação inteligente** é opcional. Experimente digitar dois hífens no meio de uma frase. Em um livro em português, comece uma fala com dois hífens e um espaço para inserir um travessão. Desfaça uma vez para recuperar o que digitou.

## Revise o rascunho

| Abra | Experimente |
| --- | --- |
| **Repetições → Distância entre repetições** | Verifique o mesmo parágrafo, 50, 100 ou 250 palavras, ou o capítulo todo. As palavras comuns entram no cálculo da distância mesmo quando ocultas. |
| **Possíveis problemas** | Confira filtros de percepção, redundâncias e sequências de três frases que começam com a mesma palavra. Mantenha a ênfase e o ritmo quando forem intencionais. |
| **Extensão das frases** | Encontre parágrafos com até 10 palavras, com 120 ou mais, ou sequências de três com tamanho semelhante. Separe os parágrafos com uma linha em branco. |
| **Contagem de palavras** | Compare os totais do capítulo e do livro, defina uma meta local ou altere a estimativa de páginas. O tempo de leitura considera 220 palavras por minuto. |
| **Menu do livro → Revisar livro** | Escolha uma análise. Toque no capítulo e depois no trecho. Cancele quando quiser. Ao repetir a análise na mesma sessão, o Fólio reaproveita os resultados dos capítulos sem alterações. |

## Exporte sem internet

Escolha **… → Exportar…** no menu da nota ou do livro. Use `Ctrl+Shift+S` para a nota aberta. O Fólio lembra o último formato salvo para notas e livros separadamente.

<p align="center">
  <img src="screenshots/preview/writing.pt-BR.png" width="320" alt="Opções de foco, rolagem, espaçamento e pontuação.">
  <img src="screenshots/preview/export.pt-BR.png" width="320" alt="Cinco formatos no menu de exportação do livro.">
</p>

- **Markdown** preserva a formatação original. O livro vira um único arquivo com `---` entre os capítulos.
- **DOCX** e **ODT** geram originais editáveis com estilos de parágrafo e quebras de página entre capítulos.
- **EPUB** inclui sumário e texto que se adapta à tela do leitor.
- **PDF** inclui fontes e páginas numeradas. Escolha A4, A5 ou 14 × 21 cm. O total de páginas pode diferir da estimativa por palavras.

EPUB e PDF aceitam o nome do autor como campo opcional. Os capítulos arquivados ficam fora da exportação. A importação continua aceitando Markdown e texto em UTF-8.

## Sincronize com cuidado

Abra **Sincronizar**, escolha o serviço, autorize o acesso e confirme a troca. **A sincronização inclui a biblioteca inteira, os itens arquivados e as exclusões.** Use a mesma conta e o mesmo cadastro de aplicativo nos dois aparelhos. Ainda é possível usar um cadastro personalizado. Confira as [instruções de conexão](sync.pt-BR.md#primeira-conexão) se o app pedir credenciais.

Após a primeira troca, use **Sincronizar agora**. O menu mostra a última sincronização bem-sucedida e as mudanças pendentes. Antes de trocar de destino, você pode sincronizar com o anterior ou salvar uma cópia local em JSON. Guarde esse arquivo em local privado. Ele contém a biblioteca para recuperação e não deve ser importado como Markdown.

A sincronização automática com a nuvem vem **desativada**. Se você a ativar, o Fólio verifica a nuvem ao abrir, ao retomar o app e após uma pausa na escrita. Conflitos, autorização vencida, ausência da cópia do aparelho ou uma lista incompleta de arquivos podem interromper a troca. Confira as cópias em conflito e a conta antes de retomar. O MEGA exige novo acesso depois de fechar o app. O Bluetooth e a pasta local no Linux continuam manuais.
