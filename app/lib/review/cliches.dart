part of 'review.dart';

// Index each language on first use. A shared prefix such as "era uma" only
// needs to be checked once, regardless of how many phrases start with it.
class _ClicheNode {
  final children = <String, _ClicheNode>{};
  bool terminal = false;
}

_ClicheNode _indexCliches(String entries) {
  final root = _ClicheNode();
  for (final phrase in entries.trim().split('\n')) {
    var node = root;
    // Keep contractions intact, but separate punctuation after a word.
    final keys = phrase.replaceAll(',', ' ,').replaceAll("' ", " ' ");
    for (final key in keys.split(' ')) {
      node = node.children.putIfAbsent(key, _ClicheNode.new);
    }
    node.terminal = true;
  }
  return root;
}

final _ptIndex = _indexCliches(_ptCliches);
final _enIndex = _indexCliches(_enCliches);

// Allow one soft line break. Only cross punctuation present in the phrase.
final _clicheGap = RegExp(
  _emphasisEdge + r"([,'’])?" + _softSpace + _emphasisEdge,
);

Iterable<TextRange> _clicheMatches(String text, bool pt) sync* {
  final root = pt ? _ptIndex : _enIndex;
  var matchedUntil = 0;
  for (final first in words.allMatches(text)) {
    if (first.start < matchedUntil) continue;
    var node = root.children[Token(first).key];
    if (node == null) continue;
    var position = first.end;
    var bestEnd = node.terminal ? position : -1;
    while (node != null && node.children.isNotEmpty) {
      final gap = _clicheGap.matchAsPrefix(text, position);
      if (gap == null) break;
      final mark = gap[1];
      if (mark != null) node = node.children[mark == '’' ? "'" : mark];
      if (node == null) break;
      final next = words.matchAsPrefix(text, gap.end);
      if (next == null) break;
      node = node.children[Token(next).key];
      position = next.end;
      if (node?.terminal == true) bestEnd = position;
    }
    // Retain the longest complete phrase even if a longer one nearly matched.
    if (bestEnd >= 0) {
      matchedUntil = bestEnd;
      yield TextRange(start: first.start, end: bestEnd);
    }
  }
}

// One lowercase phrase per line, using straight apostrophes.
const _ptCliches = '''
a alma do negócio
a boca ficou seca
a boca secou
a calmaria antes da tempestade
a cereja do bolo
a chave do sucesso
a chuva batia contra a janela
a chuva caía em torrentes
a curiosidade matou o gato
a escuridão da noite
a escuridão era tanta
a esperança é a última que morre
a essa altura do campeonato
a exceção que confirma a regra
a ferro e fogo
a ficha caiu
a garganta apertou
a garganta se fechou
a gota d'água
a gota de água
a grama do vizinho é sempre mais verde
a hora da verdade
a imensidão azul
a língua grudou no céu da boca
a luz da lua entrava pela janela
a luz dançava nas paredes
a luz no fim do túnel
a mente ficou em branco
a mentira tem perna curta
a mentira tem pernas curtas
a mil por hora
a necessidade é a mãe da invenção
a noite caiu como um manto
à noite todos os gatos são pardos
à noite, todos os gatos são pardos
a ocasião faz o ladrão
a palavra é prata, o silêncio é ouro
a peça que faltava
a perder de vista
a ponta do iceberg
a porta se abriu lentamente
a porta se fechou com um estrondo
a pressa é inimiga da perfeição
a qualquer custo
a qualquer preço
a que devo a honra
a quilômetros de distância
a sangue frio
a sensação de estar sendo observada
a sensação de estar sendo observado
a sensação de perigo
a sorte está lançada
a sorte estava lançada
a sorte favorece os audazes
a sorte favorece os corajosos
a sorte não estava do seu lado
a tensão era palpável
a tensão no ar
a terra parecia fugir debaixo de seus pés
a todo vapor
a toque de caixa
a última cartada
a última coisa que ela esperava
a última coisa que ele esperava
a última coisa que eu esperava
a última coisa que queria
a última peça do quebra-cabeça
a união faz a força
a única certeza da vida
a verdade dói
a verdade sempre vem à tona
a verdade veio à tona
a vida continua
a vida é muito curta
a vida é um sopro
a vida é uma caixinha de surpresas
a vida é uma montanha-russa
a vida não é um conto de fadas
a vida não é um mar de rosas
a vida passou diante dos olhos
a vida seguia seu curso
a vida seguia seu curso normal
a vingança é um prato que se come frio
a voz da experiência
a voz do povo é a voz de deus
a voz mal passava de um sussurro
a voz morreu na garganta
a voz não passava de um sussurro
a voz saiu num sussurro
abrir a caixa de pandora
abriu um largo sorriso
abriu um sorriso de orelha a orelha
aconteça o que acontecer
acordou banhada em suor
acordou banhado em suor
acordou com um sobressalto
acordou de um pesadelo
afastou o pensamento
água debaixo da ponte
água mole em pedra dura
água mole em pedra dura, tanto bate até que fura
água que não se bebe
águas passadas não movem moinho
águas passadas não movem moinhos
algo estava prestes a acontecer
alguma coisa não cheira bem
amor à primeira vista
andar em ovos
antes mesmo de perceber
antes que eu me desse conta
antes que fosse tarde demais
antes que pudesse abrir a boca
antes que pudesse dizer qualquer coisa
antes que pudesse pensar duas vezes
antes que pudesse piscar
antes que pudesse reagir
antes que pudesse terminar a frase
antes que se desse conta
antes só do que mal acompanhada
antes só do que mal acompanhado
antes tarde do que nunca
ao cair da noite
aos poucos mas com certeza
aos quarenta e cinco do segundo tempo
apertou os olhos para enxergar melhor
apertou os punhos
após o que pareceu uma eternidade
aquela voz em sua cabeça
aquele seria um dia como qualquer outro
aquilo era apenas o começo
aquilo era só o começo
arqueou uma sobrancelha
arregalou os olhos de espanto
arrepios na nuca
as aparências enganam
as bochechas ficaram vermelhas
as cartas estão na mesa
as cartas estavam na mesa
as coisas não são bem assim
as coisas não são o que parecem
as lágrimas brotaram
as lágrimas escorriam pelo rosto
as lágrimas rolaram pelo rosto
as lágrimas vieram à tona
as lembranças vieram à tona
as máscaras caíram
as nuvens se fecharam
as palavras ficaram entaladas na garganta
as palavras ficaram presas na garganta
as palavras fugiram
as palavras lhe faltaram
as palavras morreram na garganta
as palavras não eram necessárias
as palavras têm poder
as paredes têm ouvidos
as peças começaram a se encaixar
as peças do quebra-cabeça
as pernas bambearam
as pernas fraquejaram
assentiu com a cabeça
até o fim dos tempos
até o último dia da minha vida
até o último dia de sua vida
até o último fio de cabelo
até onde a vista alcançava
até onde os olhos podiam ver
até os nós dos dedos ficarem brancos
até que a morte nos separe
azuis como o céu
balançou a cabeça negativamente
banhada pela luz da lua
banhado pela luz da lua
belo como um deus
bem que eu avisei
borboletas no estômago
branca como a neve
branco como a neve
branco como um fantasma
cabelos cor de fogo
cabelos da cor do ouro
cabelos dourados como o sol
cabelos negros como a noite
cada coisa a seu tempo
cada fibra do meu ser
cada fibra do seu ser
cada macaco no seu galho
cada um colhe o que planta
cada um por si e deus por todos
cair a ficha
cair como uma luva
caiu como uma luva
caiu em prantos
cedo ou tarde
cerrou os dentes
cerrou os punhos
chegamos longe demais para desistir
chorou até não poder mais
chorou como um bebê
chorou como uma criança
chorou todas as lágrimas
chovia a cântaros
coçou a nuca
com a cabeça nas nuvens
com a corda no pescoço
com a faca e o queijo na mão
com a pulga atrás da orelha
com a respiração entrecortada
com cada fibra do seu ser
com lágrimas nos olhos
com o canto do olho
com o coração aos saltos
com o coração apertado
com o coração em pedaços
com o coração na garganta
com o coração nas mãos
com o coração pesado
com o pé direito
com o pé esquerdo
com o rabo entre as pernas
com o rosto em chamas
com o rosto vermelho de vergonha
com o sangue fervendo
com os olhos cheios de lágrimas
com os olhos marejados
com os pés no chão
com quem você pensa que está falando
com todas as letras
com todas as minhas forças
com todas as suas forças
com um pé na cova
com um sorriso no rosto
com um sorriso nos lábios
com unhas e dentes
como a palma da mão
como a palma de sua mão
como água e óleo
como cão e gato
como duas gotas de água
como em um filme
como em um passe de mágica
como manda o figurino
como num filme
como num passe de mágica
como pôde fazer isso comigo
como por encanto
como por milagre
como que por milagre
como se a sua vida dependesse disso
como se a vida dependesse disso
como se carregasse o mundo nas costas
como se despertasse de um longo sono
como se estivesse em transe
como se estivesse sonhando
como se fosse a coisa mais natural do mundo
como se fosse a primeira vez
como se fosse a última vez
como se fosse o último dia de sua vida
como se fosse ontem
como se fosse questão de vida ou morte
como se fosse um sonho
como se lesse seus pensamentos
como se nada tivesse acontecido
como se não bastasse
como se não existisse amanhã
como se não existisse mais ninguém
como se não fosse nada
como se não houvesse amanhã
como se não houvesse um amanhã
como se nunca tivesse existido
como se o mundo tivesse parado
como se o tempo parasse
como se o tempo tivesse congelado
como se o tempo tivesse parado
como se por encanto
como se saísse de um transe
como se sua vida dependesse daquilo
como se sua vida dependesse disso
como se tivesse levado um soco no estômago
como se tivesse lido seus pensamentos
como se tivesse visto um fantasma
como um animal acuado
como um anjo caído do céu
como um balde de água fria
como um castelo de areia
como um castelo de cartas
como um disco quebrado
como um disco riscado
como um fantasma do passado
como um ladrão na noite
como um livro aberto
como um peixe fora d'água
como um pesadelo do qual não conseguia acordar
como um poço sem fundo
como um raio
como um raio em céu azul
como um relâmpago
como um soco no estômago
como um toque de mágica
como um trovão
como uma agulha em um palheiro
como uma cena de filme
como uma criança em uma loja de doces
como uma criança numa loja de doces
como uma estátua de pedra
como uma fênix
como uma fênix das cinzas
como uma fera enjaulada
como uma luva
como uma marionete
como uma mariposa atraída pela chama
como uma mariposa atraída pela luz
como uma sombra
como você pôde fazer isso
considere-se avisado
conta a lenda que
conte comigo para o que der e vier
contou até dez
contra todas as expectativas
contra todas as previsões
contra todas as probabilidades
coração aos pulos
coração batia acelerado
coração de ouro
coração de pedra
coração disparou
coração na boca
coração na mão
coração partido
corou até a raiz dos cabelos
cortou o silêncio
cruzou os braços sobre o peito
custe o que custar
da água para o vinho
da cabeça aos pés
da noite para o dia
de arrepiar os cabelos
de bem com a vida
de boca aberta
de coração aberto
de coração leve
de corpo e alma
de cortar com uma faca
de dar água na boca
de fazer inveja
de gelar a alma
de gelar o sangue
de grão em grão, a galinha enche o papo
de mal a pior
de mãos abanando
de mãos atadas
de pedra e cal
de pernas para o ar
de pés e mãos atados
de ponta-cabeça
de repente
de sol a sol
de tirar o chapéu
de tirar o fôlego
de todo o coração
de um dia para o outro
de um jeito ou de outro
de um momento para o outro
de uma forma ou de outra
de uma hora para outra
de uma maneira ou de outra
de uma vez por todas
de vento em popa
de volta à estaca zero
de volta ao ponto de partida
debaixo de seus narizes
debaixo do meu nariz
deixou escapar um sorriso
deixou escapar um suspiro
dentes brancos como pérolas
depois da chuva vem o sol
depois da tempestade vem a bonança
depois da tempestade, vem a bonança
depois de tudo que fiz por você
depois do que pareceu uma eternidade
desatou a chorar
desde os tempos mais remotos
desde que o mundo é mundo
desde que o mundo existe
desviou o olhar rapidamente
deu de ombros
deu um sorriso tímido
deu um suspiro profundo
deu uma risada nervosa
deus ajuda quem cedo madruga
deus escreve certo por linhas tortas
devo estar ficando louca
devo estar ficando louco
disse com os dentes cerrados
disse entre dentes
diz a lenda que
dizem as más línguas
do fundo da alma
do fundo do coração
do fundo do meu coração
dois lados da mesma moeda
dos males o menor
dos pés à cabeça
duas faces da mesma moeda
duro como pedra
é a nossa única chance
é a sua última chance
é agora ou nunca
e assim começa a nossa história
e assim termina a história
é mais fácil dizer do que fazer
é mais fácil falar do que fazer
é melhor prevenir do que remediar
é melhor tarde do que nunca
é melhor você se sentar
é nossa única esperança
e o resto é história
é para o seu próprio bem
é pegar ou largar
é preciso ver para crer
é tudo ou nada
e viveram felizes para sempre
em águas profundas
em algum lugar do passado
em algum lugar entre o céu e a terra
em alto e bom som
em busca da felicidade
em busca de um novo começo
em busca de uma vida melhor
em câmera lenta
em carne e osso
em casa de ferreiro, espeto de pau
em cima do muro
em pé de guerra
em questão de segundos
em tempos imemoriais
em terra de cego, quem tem um olho é rei
em terra de cegos, quem tem um olho é rei
em um beco sem saída
em um belo dia
em um golpe de sorte
em um lugar muito distante
em um mundo perfeito
em um passe de mágica
em um piscar de olho
em um piscar de olhos
em um reino muito distante
em uma fração de segundo
em uma pequena cidade do interior
em uma terra distante
encolheu os ombros
engoliu em seco
engoliu em seco antes de responder
engoliu em seco e assentiu
engoliu em seco e desviou o olhar
engoliu o nó na garganta
entre a cruz e a espada
entre a espada e a parede
entre a razão e a emoção
entre a vida e a morte
entre mortos e feridos
entre nós e as paredes
entre o amor e o ódio
entre o céu e o inferno
entre o sonho e a realidade
entre quatro paredes
entre tapas e beijos
era apenas o começo do fim
era apenas um sonho
era bom demais para ser verdade
era como se o mundo lá fora não existisse
era só o que me faltava
era uma noite escura e tempestuosa
era uma vez
ergueu uma sobrancelha
escuro como a noite
escuro como breu
essa cidade é pequena demais para nós dois
essa é uma história para outro dia
esta cidade é pequena demais para nós dois
estamos juntos nessa
estava escrito nas estrelas
estava longe de imaginar
estava prestes a mudar para sempre
estou com um mau pressentimento
estreitou os olhos
estreitou os olhos em desconfiança
eu devo estar sonhando
eu faria qualquer coisa por você
eu faria tudo de novo
eu fiz o que tinha que fazer
eu iria até o fim do mundo
eu levaria esse segredo para o túmulo
eu não tinha escolha
eu nunca deixaria isso acontecer
eu posso explicar tudo
eu sabia que isso ia acontecer
eu te disse que isso ia acontecer
faltou-lhe o ar
fechou os olhos e respirou fundo
feito um para o outro
feito uma luva
felizes para sempre
ficou de queixo caído
ficou imóvel como uma estátua
ficou paralisada de medo
ficou paralisado de medo
ficou pregada ao chão
ficou pregado ao chão
ficou sem fôlego
filho de peixe, peixinho é
fiz o que precisava ser feito
foi amor à primeira vista
foi apenas um sonho
foi bom enquanto durou
foi como acordar de um pesadelo
foi como um soco no estômago
foi então que tudo fez sentido
foi para o seu próprio bem
foi tudo um sonho
fora da caixa
foram feitos um para o outro
forte como um touro
franziu a testa
franziu o cenho
fria como gelo
fria como o gelo
frio como gelo
frio como o gelo
frio na barriga
gelou da cabeça aos pés
guardado a sete chaves
há males que vêm para o bem
há muito e muito tempo
há muito tempo atrás
há muitos e muitos anos
há uma coisa que preciso lhe contar
ia te contar na hora certa
isso ainda não acabou
isso é uma longa história
isso está longe de acabar
isso fica entre nós
isso não está acontecendo
isso não pode estar acontecendo
isso não pode ser verdade
isso não vai ficar assim
isso só pode ser brincadeira
já era tarde demais
já vi esse filme antes
jogou a cabeça para trás
lábios vermelhos como sangue
lágrimas de alegria
lágrimas de crocodilo
lágrimas de felicidade
lágrimas escorriam por seu rosto
lágrimas inundaram seus olhos
lançou um último olhar
lavar as mãos
ledo engano
levar esse segredo para o túmulo
levava uma vida pacata
leve como uma pluma
linda como um anjo
livre como um pássaro
longe de olhares indiscretos
longe de tudo e de todos
longe dos olhos do mundo
lutando contra as lágrimas
luz no fim do túnel
luz no final do túnel
mais cedo ou mais tarde
mais rápido do que um raio
mais um dia como outro qualquer
mais uma vez o destino
mais vale um pássaro na mão do que dois voando
mais vale um pássaro na mão que dois voando
mal podia acreditar
mal podia imaginar
mal sabia
mal sabia ela
mal sabia ele
mal sabia eu
mal sabiam elas
mal sabiam eles
mas essa é outra história
mas isso é outra história
me poupe dos detalhes
melhor assim para nós dois
mergulhada em pensamentos
mergulhado em pensamentos
meu coração deu um salto
meu coração disparou
meu coração se partiu
meu mundo desabou
meu sangue gelou
mil pensamentos
minha alma gêmea
mordeu a língua
mordeu o lábio inferior
mordeu o lábio para conter um sorriso
mordeu o lábio para não chorar
mudar da água para o vinho
mudaria minha vida para sempre
mudaria o curso da história
mudaria para sempre a sua vida
mudaria sua vida para sempre
mudou o rumo da história
na alegria e na tristeza
na boca do povo
na calada da noite
na corda bamba
na hora certa e no lugar certo
na hora h
na ponta da língua
na saúde e na doença
nada mais seria como antes
nada mais seria igual
nada poderia prepará-la
nada poderia prepará-lo
nada poderia ter me preparado
nada seria como antes
nada seria como dantes
não acreditava nos próprios olhos
não acreditou no que viu
não acreditou nos próprios olhos
não adianta chorar pelo leite derramado
não adianta chorar sobre o leite derramado
não coloque todos os ovos na mesma cesta
não conseguia acreditar no que estava vendo
não conseguia acreditar no que ouvia
não conseguia acreditar no que via
não conseguia pregar o olho
não conseguiu articular uma palavra
não conseguiu conter as lágrimas
não conseguiu conter o sorriso
não conseguiu dizer uma única palavra
não conseguiu emitir um som
não consigo parar de pensar em você
não consigo tirar você da cabeça
não consigo viver sem você
não deixe para amanhã o que pode fazer hoje
não derramou uma lágrima sequer
não diga que eu não avisei
não é nada disso que você está pensando
não é o fim do mundo
não é o que parece
não é o que você está pensando
não é você, sou eu
não enquanto eu estiver viva
não enquanto eu estiver vivo
não enxergava um palmo à frente
não era o fim do mundo
não era para ser assim
não era um adeus, era um até logo
não era um sonho
não existe almoço grátis
não há bem que sempre dure
não há fumaça sem fogo
não há mal que sempre dure
não há nada como um dia após o outro
não há rosas sem espinhos
não há tempo a perder
não há tempo como o presente
não há tempo para explicações
não havia como voltar atrás
não havia mais volta
não havia tempo a perder
não havia tempo para pensar
não havia uma alma viva
não julgue um livro pela capa
não me deixou outra escolha
não me leve a mal
não pôde deixar de sorrir
não pode ficar pior
não podemos desistir agora
não poderia estar mais enganada
não poderia estar mais enganado
não podia ser coincidência
não pregou o olho
não queria que descobrisse assim
não quero perder sua amizade
não restava outra alternativa
não restava outra opção
não sabia se ria ou se chorava
não se enxergava um palmo à frente do nariz
não se julga um livro pela capa
não se pode agradar a gregos e troianos
não se pode ganhar todas
não se pode ter tudo
não se via vivalma
não sei como te dizer isso
não sei nem por onde começar
não sei viver sem você
não sou de ferro
não te conheço de algum lugar
não temos nada a perder
não temos tempo a perder
não tenho nada a perder
não teve outra escolha
não tinha mais volta
não tinha nada a perder
não vamos fazer uma tempestade em copo d'água
não vou deixar que nada aconteça com você
não vou deixar você ir
naquele exato momento
nas mãos do destino
negou com a cabeça
negra como a noite
negro como a noite
negros como a noite
nem em meus sonhos mais loucos
nem nos meus sonhos mais loucos
nem nos seus sonhos mais loucos
nem oito nem oitenta
nem que a vaca tussa
nem sinal de vida
nem só de pão vive o homem
nem tudo é o que parece
nem tudo está perdido
nem tudo estava perdido
nem tudo na vida são flores
nem tudo o que reluz é ouro
nem tudo que reluz é ouro
nem tudo são flores
nem viva alma
nenhum som saiu de sua boca
ninguém é perfeito
ninguém nunca me fez sentir assim
no calor da emoção
no calor do momento
no fim das contas
no fim do dia
no fim do mundo
no fim tudo dá certo
no final das contas
no final tudo dá certo
no fundo da alma
no fundo da minha alma
no fundo de seu coração
no fundo de sua alma
no fundo do coração
no fundo do meu coração
no fundo do poço
no fundo do seu coração
no fundo você sabe que é verdade
no limite das forças
no lugar certo e na hora certa
no lugar certo na hora certa
no lugar errado e na hora errada
no lugar errado na hora errada
no meio do nada
no momento em que menos esperava
no olho da rua
no olho do furacão
nos confins do mundo
nós vamos sair dessa
num abrir e fechar de olhos
num belo dia
num golpe de sorte
num passado distante
num passe de mágica
num piscar de olho
num piscar de olhos
num reino muito distante
num vilarejo pacato
numa cidadezinha do interior
numa fração de segundo
numa pacata cidade do interior
numa terra distante
nunca diga nunca
nunca é tarde demais
nunca é tarde para recomeçar
nunca mais se ouviu falar
nunca mais seria a mesma
nunca mais seria o mesmo
nunca me senti assim antes
nunca senti isso por ninguém
nuvens negras se acumulavam
o amor bateu à sua porta
o amor da minha vida
o amor da sua vida
o amor de sua vida
o amor é cego
o amor é lindo
o amor é mais forte que tudo
o amor está no ar
o amor está nos pequenos detalhes
o amor move montanhas
o amor vence tudo
o ar estava carregado
o ar ficou pesado
o aroma de café recém-passado
o barato sai caro
o beijo mais apaixonado
o beijo parecia durar uma eternidade
o calor de seu corpo
o calor era sufocante
o caminho estava livre
o céu azul sem uma nuvem
o céu de brigadeiro
o céu de um azul profundo
o céu desabou
o céu é o limite
o céu era o limite
o céu era um mar de estrelas
o céu se tingiu de vermelho
o céu tingido de laranja
o chão parecia ter sumido debaixo de seus pés
o chão se abriu
o chão sumiu sob seus pés
o cheiro acre de fumaça
o cheiro de café recém-passado
o cheiro de grama recém-cortada
o cheiro de morte
o cheiro de terra molhada
o começo do fim
o coração acelerou
o coração bateu mais forte
o coração batia a mil
o coração batia descompassado
o coração batia freneticamente
o coração batia loucamente
o coração batia tão forte
o coração deu um pulo
o coração deu um salto
o coração errou uma batida
o coração falhou uma batida
o coração martelava no peito
o coração parecia querer sair pela boca
o coração parecia querer saltar do peito
o coração parou de bater
o coração perdeu uma batida
o coração pulou uma batida
o coração pulsava acelerado
o coração quase parou
o coração quase saiu pela boca
o coração saltou no peito
o coração saltou uma batida
o coração se encheu de alegria
o coração se partiu
o crepitar das chamas
o crepitar do fogo
o destino bateu à porta
o destino estava selado
o destino quis
o destino tinha outros planos
o dia do acerto de contas
o eco de seus passos
o elefante na sala
o estômago deu um nó
o estômago deu uma volta
o estômago se revirou
o farfalhar das folhas
o feitiço virou contra o feiticeiro
o fim da linha
o fim de uma era
o frio cortava como uma faca
o grande amor da minha vida
o grande amor da sua vida
o grande dia chegou
o grito morreu na garganta
o hábito não faz o monge
o jogo estava apenas começando
o jogo virou
o lugar parecia parado no tempo
o mar estava revolto
o melhor ainda estava por vir
o melhor dos dois mundos
o mundo ao redor desapareceu
o mundo dá voltas
o mundo desabou
o mundo é dos espertos
o mundo é pequeno
o mundo é um ovo
o mundo girou
o mundo não gira ao seu redor
o mundo pareceu parar
o mundo parecia ter parado
o mundo parou
o outro lado da moeda
o passado o assombrava
o passado voltou para assombrá-la
o passado voltou para assombrá-lo
o peixe morre pela boca
o pesadelo estava apenas começando
o peso do mundo nos ombros
o pior ainda estava por vir
o pior cego é aquele que não quer ver
o pior já passou
o ponto sem retorno
o prazer é todo meu
o primeiro passo é sempre o mais difícil
o príncipe encantado
o que de pior pode acontecer
o que de pior poderia acontecer
o que está feito está feito
o que faz uma garota como você
o que mais pode dar errado
o que não mata fortalece
o que não me mata me fortalece
o que os olhos não veem, o coração não sente
o que pareceu uma eternidade
o que passou passou
o que poderia dar errado
o que tiver de ser será
o que vem fácil vai fácil
o resto do mundo desapareceu
o resto é história
o sabor dos seus lábios
o sangue correu mais rápido nas veias
o sangue ferveu
o sangue fugiu do rosto
o sangue gelou
o sangue gelou nas veias
o sangue subiu à cabeça
o seguro morreu de velho
o silêncio da noite
o silêncio era ensurdecedor
o silêncio era quase insuportável
o silêncio era quase palpável
o silêncio foi interrompido
o silêncio foi quebrado
o silêncio podia ser cortado com uma faca
o silêncio reinava absoluto
o silêncio reinou
o silêncio vale mais que mil palavras
o sol brilhava intensamente
o sol desapareceu no horizonte
o sol despontava no horizonte
o sol nasceu no horizonte
o sol se punha no horizonte
o som distante de trovões
o som dos próprios passos
o sorriso desapareceu de seu rosto
o sorriso morreu em seus lábios
o sussurro do vento
o tempo cura todas as feridas
o tempo cura tudo
o tempo dirá
o tempo é dinheiro
o tempo é o senhor da razão
o tempo está acabando
o tempo está se esgotando
o tempo ficou suspenso
o tempo pareceu parar
o tempo parecia ter parado
o tempo parecia ter parado ali
o tempo parecia uma eternidade
o tempo parou
o tempo parou por um instante
o tempo voa
o tique-taque do relógio
o tiro saiu pela culatra
o toque de seus lábios
o vento assobiava
o vento brincava com seus cabelos
o vento cortava como uma faca
o vento sussurrava
o vento uivava
olha só quem apareceu
olhos azuis como o mar
olhos como duas esmeraldas
olhos da cor do mar
olhos que brilhavam como estrelas
olhos que pareciam ler sua alma
olhou no fundo dos olhos
olhou por cima do ombro
onde há fumaça, há fogo
onde há vida há esperança
onde judas perdeu as botas
onde nada de interessante acontecia
onde nada nunca acontecia
onde o vento faz a curva
onde todos se conheciam
onde você esteve a minha vida toda
os dedos se entrelaçaram
os demônios do passado
os fantasmas do passado
os fins justificam os meios
os joelhos cederam
os melhores dias ainda estão por vir
os olhares se cruzaram
os olhos brilharam
os olhos não mentem
os olhos são a janela da alma
os olhos são o espelho da alma
os olhos se arregalaram de surpresa
os olhos se encheram de lágrimas
os olhos se encontraram
os opostos se atraem
os primeiros raios de sol
os últimos raios de sol
os últimos serão os primeiros
pálida como um fantasma
pálido como um fantasma
para bom entendedor, meia palavra basta
para dizer o mínimo
para encurtar a história
para fechar com chave de ouro
para o bem ou para o mal
para o que der e vier
para o resto da minha vida
para o resto de sua vida
para o resto dos meus dias
para sempre e mais um dia
para seu horror
para sua própria surpresa
para surpresa de todos
para todo o sempre
para um bom entendedor, meia palavra basta
parece que nos conhecemos há anos
pareceu uma eternidade
parecia bom demais para ser verdade
parecia um anjo
partiu meu coração
passou a mão pelos cabelos
passou os dedos pelos cabelos
pela primeira vez em muito tempo
pela primeira vez na vida
pele branca como a neve
pele de porcelana
pele macia como seda
pelo canto do olho
pelo que reza a lenda
perdeu o chão
perdeu o fôlego
perdeu-se em seus olhos
perdida em pensamentos
perdida em seus próprios pensamentos
perdido em pensamentos
perdido em seus próprios pensamentos
pior pesadelo
pisar em ovos
piscou para afastar as lágrimas
piscou várias vezes
podemos continuar amigos
poderia ter sido pior
por baixo dos panos
por bem ou por mal
por cima do meu cadáver
por força do destino
por incrível que pareça
por ironia do destino
por mais estranho que pareça
por obra do destino
por que está fazendo isso comigo
por um acaso do destino
por um fio
por um golpe de sorte
por um instante que pareceu uma eternidade
por um momento fugaz
por um segundo que pareceu uma eternidade
por um triz
precisamos conversar
preciso que confie em mim
prendeu a respiração
prendeu o fôlego
procurar uma agulha num palheiro
prometa que não vai contar a ninguém
puxou o ar para os pulmões
quando a esmola é demais
quando a vida te der limões, faça uma limonada
quando já não havia mais esperança
quando menos esperava
quando menos se espera
quando menos se esperava
quando tudo parecia estar perdido
quando tudo parecia perdido
quando um não quer dois não brigam
quando uma porta se fecha, outra se abre
quebrou o silêncio
quem ama cuida
quem avisa amigo é
quem cala consente
quem canta seus males espanta
quem canta, seus males espanta
quem com ferro fere, com ferro será ferido
quem conta um conto aumenta um ponto
quem é vivo sempre aparece
quem é você para me julgar
quem espera sempre alcança
quem não arrisca, não petisca
quem não deve, não teme
quem procura acha
quem ri por último ri melhor
quem ri por último, ri melhor
quem semeia vento colhe tempestade
quem semeia ventos colhe tempestades
quem semeia ventos, colhe tempestades
quem tem boca vai a roma
quem tem pressa come cru
quem tem telhado de vidro
quem vê cara, não vê coração
quem vive de passado é museu
quem você pensa que é
quis o destino
rápida como um raio
rápido como um raio
rápido como um relâmpago
reinava um silêncio absoluto
respirou fundo
respirou fundo e fechou os olhos
respirou fundo para se acalmar
resumindo a história
revirou os olhos
reza a lenda que
rompeu o silêncio
sabe com quem está falando
sacudiu a cabeça em sinal de negação
santo de casa não faz milagre
se a vida te der limões, faça uma limonada
se é que você me entende
se eu te contar vou ter que te matar
se perdeu naqueles olhos
se quer saber a verdade
se você me deixar explicar
segredos do passado
seja lá o que for
seja o que deus quiser
sem deixar pedra sobre pedra
sem deixar rastro
sem deixar rastros
sem deixar vestígios
sem dizer uma única palavra
sem eira nem beira
sem explicação aparente
sem hesitar um segundo sequer
sem mais nem menos
sem medir esforços
sem nenhum motivo aparente
sem papas na língua
sem pé nem cabeça
sem pensar duas vezes
sem pensar nas consequências
sem perder a pose
sem perder um segundo sequer
sem pestanejar
sem rumo e sem destino
sem saber o que a aguardava
sem saber o que a esperava
sem saber o que o aguardava
sem saber o que o esperava
sem se dar conta
sem sombra de dúvida
sem sombra de dúvidas
sem ter para onde correr
sem tirar nem pôr
sentiu o coração afundar
sentiu o coração apertar
sentiu o coração disparar
sentiu o coração parar
sentiu o rosto queimar
sentiu o sangue ferver
sentiu o sangue gelar
sentiu um arrepio na espinha
sentiu um embrulho no estômago
sentiu um frio na barriga
serviu como uma luva
seu coração deu um salto
seu coração disparou
seu destino estava selado
seu mundo desabou
seu sangue gelou
seus corpos se encaixavam
seus lábios se encontraram
seus lábios se tocaram
seus olhos faiscavam
seus olhos se encheram de lágrimas
seus olhos se encontraram
seus próprios demônios
seus rostos se aproximaram
silêncio ensurdecedor
só existiam os dois
só me faltava essa
só o tempo dirá
só o tempo poderia curar
só o tempo poderia dizer
só pode ser um pesadelo
só por cima do meu cadáver
só se vive uma vez
sob a luz prateada da lua
sob o manto da noite
sob o mesmo teto
sob o sol de rachar
sob o sol escaldante
sobre o meu cadáver
soltou a respiração que nem sabia que estava prendendo
soltou o ar que não sabia que estava prendendo
soltou um grito de dor
soltou um grito de horror
soltou um longo suspiro
soltou um suspiro cansado
soltou um suspiro de alívio
sombras dançavam nas paredes
sorriso de canto
sorriu de orelha a orelha
sorriu para si mesma
sorriu para si mesmo
sua alma gêmea
sua vida passou diante de seus olhos
suspirou de alívio
tão rápido quanto começou
tarde demais para voltar atrás
temos que conversar
tempestade em copo d'água
tempo é dinheiro
tenho um mau pressentimento
tenho uma notícia boa e uma ruim
tentou conter as lágrimas
tinha sido apenas um sonho
tinha tudo para ser um dia normal
todas as peças se encaixaram
todos os caminhos levam a roma
travou uma batalha interna
tremia como vara verde
tremia da cabeça aos pés
trocaram um olhar cúmplice
tudo acabou tão rápido quanto começou
tudo acontece por um motivo
tudo acontece por uma razão
tudo começou a fazer sentido
tudo começou com um sonho
tudo começou por acaso
tudo estava prestes a mudar
tudo estava quieto demais
tudo fazia sentido agora
tudo na vida passa
tudo não passava de um sonho
tudo não passou de um sonho
tudo ou nada
tudo parecia calmo demais
tudo parecia um sonho
tudo tem sua hora
tudo tem um limite
tudo tem um preço
tudo vai dar certo
tudo vai ficar bem
um acontecimento mudaria tudo
um amor de outras vidas
um amor impossível
um amor maior que tudo
um amor para a vida toda
um amor proibido
um amor sem fim
um anjo em forma de gente
um aperto no coração
um aperto no peito
um arrepio correu pela espinha
um arrepio de medo
um arrepio desceu pela espinha
um arrepio percorreu
um arrepio percorreu a espinha
um arrepio percorreu meu corpo
um arrepio percorreu seu corpo
um arrepio percorreu sua espinha
um arrepio percorreu todo o seu corpo
um arrepio subiu pela espinha
um beco sem saída
um beijo apaixonado
um beijo de tirar o fôlego
um beijo roubado
um breu absoluto
um breu sem fim
um brilho de malícia
um brilho nos olhos
um buraco do tamanho do mundo
um buraco no peito
um calafrio desceu pela espinha
um calafrio percorreu
um calafrio percorreu sua coluna
um calafrio percorreu sua espinha
um calor de derreter
um caminho sem volta
um cavaleiro de armadura reluzente
um cenário de tirar o fôlego
um céu salpicado de estrelas
um dia como outro qualquer
um dia de cada vez
um dia é da caça, o outro do caçador
um dia você vai entender
um dia você vai me agradecer
um divisor de águas
um erro não justifica o outro
um filme passou pela minha cabeça
um fio de esperança
um frio de cortar os ossos
um frio de rachar
um frio na espinha
um golpe de sorte
um golpe do destino
um gosto amargo na boca
um grão de areia no deserto
um grito cortou o ar
um grito de gelar o sangue
um grito rasgou o silêncio
um jogo de cartas marcadas
um jogo de gato e rato
um laço invisível
um livro aberto
um lobo em pele de cordeiro
um longo e penoso silêncio
um mal necessário
um manto de escuridão
um manto de estrelas
um manto de neve
um mar de flores
um mar de gente
um mar de lágrimas
um mar de rosas
um mau pressentimento
um milhão de pensamentos
um mistério a ser desvendado
um misto de alívio e preocupação
um misto de medo e curiosidade
um misto de raiva e tristeza
um nó na garganta
um nó no estômago
um olhar de cumplicidade
um olhar de poucos amigos
um olhar de reprovação
um olhar fulminante
um olhar penetrante
um olhar que dizia tudo
um passo à frente e dois atrás
um passo de cada vez
um peixe fora d'água
um peso a menos
um peso foi tirado de seus ombros
um peso no peito
um peso saiu de seus ombros
um peso saiu dos meus ombros
um poço de sabedoria
um por todos e todos por um
um presente de grego
um raio cortou o céu
um raio de esperança
um relâmpago iluminou o céu
um segredo guardado a sete chaves
um sentimento de déjà vu
um silêncio constrangedor
um silêncio de cortar à faca
um silêncio de morte
um silêncio desconfortável
um silêncio incômodo
um silêncio mortal
um silêncio pesado
um silêncio profundo
um silêncio sepulcral
um soco no estômago
um sol de rachar
um sonho de consumo
um sonho que se tornou realidade
um sonho tornado realidade
um sopro de esperança
um sopro de vida
um sorriso amarelo
um sorriso brincou em seus lábios
um sorriso brotou em seus lábios
um sorriso de canto de boca
um sorriso de canto de lábios
um sorriso de orelha a orelha
um sorriso de vitória
um sorriso enigmático
um sorriso lhe escapou
um sorriso malicioso
um sorriso maroto
um sorriso nos lábios
um sorriso que não chegava aos olhos
um sorriso se abriu
um sorriso se formou em seus lábios
um sorriso surgiu em seu rosto
um suspiro de alívio
um tapete de folhas
um tiro de misericórdia
um tiro no escuro
um tiro no pé
um turbilhão de emoções
um turbilhão de pensamentos
um turbilhão de sentimentos
um vazio no peito
um verdadeiro conto de fadas
um vulto encapuzado
um vulto na escuridão
uma agulha no palheiro
uma andorinha só não faz verão
uma atração irresistível
uma batalha perdida
uma beleza de tirar o fôlego
uma beleza estonteante
uma beleza sobrenatural
uma brisa suave soprava
uma caixa de pandora
uma chance em um milhão
uma coisa levou à outra
uma corrida contra o tempo
uma cortina de chuva
uma cortina de fumaça
uma densa neblina
uma dor dilacerante
uma enxurrada de lembranças
uma escuridão impenetrável
uma escuridão profunda
uma eternidade depois
uma faca de dois gumes
uma figura encapuzada
uma força inexplicável
uma gargalhada nervosa
uma gota no oceano
uma história tão antiga quanto o tempo
uma imagem vale mais que mil palavras
uma lágrima desceu pelo rosto
uma lágrima deslizou por sua face
uma lágrima escorreu
uma lágrima escorreu pelo rosto
uma lágrima rolou
uma lágrima solitária
uma lágrima solitária escorreu
uma lágrima teimosa
uma luta contra si mesma
uma luta contra si mesmo
uma luz no fim do túnel
uma luz no horizonte
uma mão lava a outra
uma montanha de problemas
uma névoa espessa
uma noite escura e tempestuosa
uma onda de alívio
uma onda de calor
uma onda de felicidade
uma onda de medo
uma onda de náusea
uma onda de pânico
uma onda de raiva
uma onda de tristeza
uma paixão arrebatadora
uma paixão avassaladora
uma pedra no sapato
uma pontada de ciúmes
uma presença atrás de si
uma questão de honra
uma questão de tempo
uma questão de vida ou morte
uma sensação de déjà vu
uma sombra passou por seu rosto
uma tempestade num copo d'água
uma via de mão dupla
vai ficar tudo bem
vamos ao que interessa
vamos direto ao ponto
venha o que vier
verdes como esmeraldas
vermelha como um tomate
vermelho como o sangue
vermelho como sangue
vermelho como um tomate
viver cada dia como se fosse o último
viveram felizes para sempre
vivia feliz e contente
viviam felizes e contentes
você ainda vai se arrepender
você consegue fazer isso
você é a única pessoa que me entende
você é boa demais para mim
você é bom demais para mim
você é tudo para mim
você está de brincadeira comigo
você faz ideia de com quem está falando
você me completa
você me deve uma explicação
você merece alguém melhor
você merece coisa melhor
você não me deixa escolha
você não mudou nada
você não sabe com quem está mexendo
você não sabe do que sou capaz
você nunca vai entender
você partiu meu coração
você precisa acreditar em mim
você sabe muito bem do que estou falando
você sabe o que fazer
você sabe o que tem que fazer
você sabe que é verdade
você só pode estar brincando
você tem que acreditar em mim
você tem que confiar em mim
você vai entender quando for mais velho
você vai pagar por isso
você vai se arrepender disso
''';

const _enCliches = '''
a beacon of hope
a bird in the hand
a bird in the hand is worth two in the bush
a bitter taste in my mouth
a blanket of darkness
a blanket of snow
a blanket of stars
a blessing in disguise
a blood-curdling scream
a bloodcurdling scream
a bolt of lightning lit up the sky
a bone-chilling wind
a breath i didn't know i was holding
a canopy of stars
a carpet of fallen leaves
a carpet of leaves
a chain is only as strong as its weakest link
a chill down my spine
a chill hung in the air
a chill in the air
a chill ran down
a chill ran down her spine
a chill ran down his spine
a chill ran down my spine
a chill went down
a chiseled jaw
a clap of thunder
a closely guarded secret
a cloudless blue sky
a crooked smile
a cruel twist of fate
a damsel in distress
a dark and mysterious past
a dark and stormy night
a dazzling smile
a dead end
a deafening crash
a deafening roar
a deafening silence
a deathly silence
a devilish grin
a double edged sword
a double-edged sword
a dream come true
a drop in the ocean
a fate worse than death
a feeling of dread
a figure emerged from the shadows
a fine line between love and hate
a fish out of water
a flash of lightning
a forbidden love
a force to be reckoned with
a friend in need is a friend indeed
a gentle breeze blew
a glimmer of hope
a glint of mischief
a grin spread across her face
a grin spread across his face
a gut feeling
a heart of gold
a heart of pure gold
a heavy sigh
a heavy silence
a hint of a smile
a hooded figure
a hopeless romantic
a hush fell over the room
a kiss that took my breath away
a knight in shining armor
a knight in shining armour
a knot in her stomach
a knot in his stomach
a knot in my stomach
a knowing smile
a leap of faith
a lifetime ago
a little voice in my head
a living nightmare
a long awkward silence
a long long time ago
a long time ago
a long uncomfortable silence
a look of pure terror
a lopsided grin
a lump formed in her throat
a lump formed in his throat
a lump formed in my throat
a lump in her throat
a lump in his throat
a lump in my throat
a man of few words
a match made in heaven
a matter of life and death
a matter of time
a million thoughts
a million thoughts raced through my mind
a million-dollar smile
a mischievous glint
a mischievous grin
a necessary evil
a needle in a haystack
a pang of guilt
a pang of jealousy
a pang of regret
a penny for your thoughts
a penny saved is a penny earned
a picture is worth a thousand words
a piece of cake
a race against time
a ray of hope
a roller coaster of emotions
a rollercoaster of emotions
a rolling stone gathers no moss
a rush of adrenaline
a sad smile
a scream pierced the night
a sea of faces
a sea of green
a sea of people
a sea of red
a sea of tears
a sea of unfamiliar faces
a sense of foreboding
a sense of impending doom
a shadow crossed his face
a shadow passed over her face
a shadowy figure
a shiver of anticipation
a shiver ran down
a shiver ran down her spine
a shiver ran down his spine
a shiver ran down my spine
a shot in the dark
a sigh of relief
a sight for sore eyes
a sight to behold
a single tear
a single tear escaped
a single tear rolled down her cheek
a single tear rolled down his cheek
a single tear rolled down my cheek
a single tear slid down her cheek
a sinking feeling
a sinking feeling in the pit of my stomach
a sleepy little village
a slippery slope
a small town where everyone knew everyone
a smile crept across her face
a smile crept across his face
a smile lit up her face
a smile lit up his face
a smile played on her lips
a smile played on his lips
a smile spread across her face
a smile spread across his face
a smile spread across my face
a smile that could light up a room
a smile that didn't reach her eyes
a smile that didn't reach his eyes
a smile touched her lips
a smile touched his lips
a smile tugged at her lips
a smile tugged at his lips
a smile tugged at the corners of her mouth
a smile tugged at the corners of his mouth
a stab of fear
a stab of pain
a stitch in time saves nine
a stolen kiss
a stone's throw away
a surge of adrenaline
a tale as old as time
a tear rolled down her cheek
a tear rolled down his cheek
a tear rolled down my cheek
a thick blanket of fog
a thick blanket of snow
a ticking time bomb
a twinkle in her eye
a twinkle in his eye
a twist of fate
a two-way street
a vision of beauty
a voice like honey
a voice like velvet
a watched pot never boils
a wave of anger
a wave of fear
a wave of nausea
a wave of panic
a wave of relief
a weight had been lifted
a weight lifted from her shoulders
a weight lifted from his shoulders
a weight lifted off my shoulders
a whirlwind of emotions
a whisper of a voice
a wicked grin
a wolfish grin
a wry smile
absence makes the heart grow fonder
actions speak louder than words
after everything i've done for you
after what felt like an eternity
after what seemed like an eternity
against all odds
against her better judgment
against his better judgment
against my better judgment
all bark and no bite
all bets are off
all dressed up and nowhere to go
all for one and one for all
all for one, and one for all
all good things come to an end
all good things must come to an end
all hell broke loose
all hope was lost
all in a day's work
all is fair in love and war
all of a sudden
all over the map
all roads lead to rome
all that glitters is not gold
all that glitters isn't gold
all was not as it seemed
all was right with the world
all's fair in love and war
all's well that ends well
an accident waiting to happen
an apple a day keeps the doctor away
an awkward silence
an eerie silence
an eye for an eye and a tooth for a tooth
an irresistible attraction
an ominous feeling
an open book
an uncomfortable silence
an undeniable attraction
an uneasy silence
an unreadable expression
and the rest is history
and they lived happily ever after
another day, another dollar
another nail in the coffin
arched an eyebrow
as black as coal
as clear as day
as different as night and day
as far as the eye can see
as far as the eye could see
as far back as i can remember
as fast as lightning
as fate would have it
as good as gold
as good as it gets
as happy as a clam
as if by magic
as if by some miracle
as if her life depended on it
as if his life depended on it
as if in a trance
as if it had never happened
as if it were yesterday
as if my life depended on it
as if nothing had ever happened
as if nothing had happened
as if on cue
as if out of thin air
as if reading her mind
as if reading his mind
as if reading my mind
as if their lives depended on it
as if there were no tomorrow
as if waking from a deep sleep
as if waking from a dream
as if we were the only two people in the world
as luck would have it
as old as the hills
as old as time
as pretty as a picture
as quickly as it had begun
as quickly as it started
as stubborn as a mule
as suddenly as it had begun
as white as snow
at a loss for words
at least it can't get any worse
at long last
at the crack of dawn
at the eleventh hour
at the end of the day
at the last minute
at the top of her lungs
at the top of his lungs
away from prying eyes
back to square one
back to the drawing board
balled her hands into fists
balled his hands into fists
barking up the wrong tree
bathed in moonlight
bathed in silver moonlight
be careful what you wish for
beauty is in the eye of the beholder
beauty is only skin deep
before anyone could react
before he could react
before he could stop himself
before he knew it
before i could react
before i could stop myself
before i knew it
before it was too late
before she could react
before she could stop herself
before she knew it
before the words were out of my mouth
before they knew it
before you knew it
better late than never
better safe than sorry
better the devil you know
better to be safe than sorry
between a rock and a hard place
birds chirped in the trees
birds of a feather flock together
bit down on my lip
bit her lower lip
bit his lower lip
bit my lower lip
bit off more than he could chew
bit off more than she could chew
bit the bullet
bite off more than you can chew
bite the bullet
black as night
black as pitch
blinked away the tears
blinked back tears
blinked in disbelief
blood boiled
blood drained from her face
blood drained from his face
blood froze in her veins
blood froze in his veins
blood froze in my veins
blood is thicker than water
blood ran cold
blood rushed to my cheeks
blood rushed to my head
blood turned to ice
blue as the ocean
blushed to the roots of her hair
bolted upright in bed
born with a silver spoon
boys will be boys
break the ice
breath came in short gasps
breath caught in her throat
breath caught in his throat
breath caught in my throat
breath hitched
breathed a sigh of relief
broke out in a cold sweat
broke the ice
broke the silence
broken heart
burned into my memory
burning the candle at both ends
burning the midnight oil
burst into tears
bury the hatchet
but no words came out
but that's another story
butterflies in her stomach
butterflies in his stomach
butterflies in my stomach
by hook or by crook
by some miracle
by the light of the moon
by the skin of her teeth
by the skin of his teeth
by the skin of my teeth
calm before the storm
caught between a rock and a hard place
caught in the crossfire
caught red-handed
changed her life forever
changed his life forever
changed my life forever
chasing a ghost
chilled to the bone
chip on her shoulder
chip on his shoulder
choked back a sob
clear as crystal
clenched her fists
clenched his fists
clenched his jaw
clenched my fists
close but no cigar
cocked an eyebrow
cold as ice
cold as stone
color drained from her face
color drained from his face
colour drained from her face
colour drained from his face
come back to haunt me
come hell or high water
come rain or shine
come what may
consider yourself warned
cool as a cucumber
could barely see a thing
couldn't believe her eyes
couldn't believe his eyes
couldn't believe my eyes
couldn't bring myself to speak
couldn't help but
couldn't help but smile
couldn't see my hand in front of my face
couldn't suppress a smile
couldn't tear my eyes away
crashed her lips against his
crashed his lips against mine
cried like a baby
cried myself to sleep
cross that bridge when we come to it
crossed her arms over her chest
crossed his arms over his chest
cry over spilled milk
cry over spilt milk
crying over spilled milk
crying over spilt milk
crystal clear
curiosity killed the cat
cut a long story short
cut the tension with a knife
cut through the silence
cut to the chase
danger lurked around every corner
dark as night
dark clouds gathered
dead as a doornail
dead in the water
deafening silence
deep blue eyes
deep down inside
desperate times call for desperate measures
diamond in the rough
didn't know what hit her
didn't know what hit him
disappeared into thin air
do i know you from somewhere
do unto others as you would have them do unto you
do you know who i am
do you want the good news or the bad news
don't bite the hand that feeds you
don't count your chickens before they hatch
don't judge a book by its cover
don't put all your eggs in one basket
don't say i didn't warn you
don't shoot the messenger
don't you dare die on me
down to the wire
drew a deep breath
drew in a sharp breath
easier said than done
easy as abc
easy as pie
easy come, easy go
electricity crackled between them
emerald green eyes
every cloud has a silver lining
every dog has its day
every fiber of her being
every fiber of his being
every fiber of my being
every fibre of my being
every man for himself
every nerve in my body
every step of the way
everything but the kitchen sink
everything changed in an instant
everything fell into place
everything happens for a reason
everything is going to be okay
everything was about to change
everything will be all right
everything will be okay
everything's going to be fine
exchanged a knowing glance
eye of the beholder
eyes as blue as the ocean
eyes as blue as the sky
eyes darted around the room
eyes flashed with anger
eyes like emeralds
eyes like pools of liquid chocolate
eyes like sapphires
eyes narrowed dangerously
eyes sparkled with mischief
eyes the color of the ocean
eyes widened in horror
eyes widened in shock
eyes widened in surprise
face the music
face to face with death
face turned beet red
fall on deaf ears
familiarity breeds contempt
famous last words
fancy meeting you here
far and wide
far from prying eyes
fast as lightning
faster than a speeding bullet
faster than the speed of light
fate had other plans
feet were rooted to the spot
fell head over heels
fell on deaf ears
fight fire with fire
fighting back tears
fighting her own demons
fighting his own demons
first things first
fit like a glove
fits like a glove
flaming red hair
float like a butterfly
folded her arms across her chest
folded his arms across his chest
food for thought
fools rush in
footsteps echoed down the hall
for all eternity
for as long as anyone could remember
for as long as he could remember
for as long as i can remember
for as long as she could remember
for better or for worse
for better or worse
for old times' sake
for the first time in a long time
for the first time in forever
for the rest of my days
for what felt like an eternity
for what seemed like an eternity
forever and a day
forgive and forget
fortune favors the bold
fortune favours the bold
fought back tears
free as a bird
from bad to worse
from head to toe
from rags to riches
from the ashes
from the bottom of her heart
from the bottom of his heart
from the bottom of my heart
from the ground up
frozen in fear
frozen with fear
furrowed her brow
furrowed his brow
gasped for air
gazed into her eyes
gazed into his eyes
get a taste of your own medicine
get back on your feet
get the ball rolling
give it your best shot
go out on a limb
go the extra mile
go with the flow
going down in flames
going through the motions
good things come to those who wait
grasping at straws
great minds think alike
green with envy
grinned from ear to ear
grinning from ear to ear
had i known then what i know now
had no idea what lay ahead
had no idea what was about to happen
had no idea what was going to happen
had no idea what was in store
had seen better days
hair as black as night
hair like spun gold
hair stood on end
hanging by a thread
happily ever after
happy as a clam
hard as a rock
has seen better days
haunted by her past
haunted by his past
haunted by the past
have your cake and eat it too
haven't we met before
he bit his lower lip
head in the clouds
head over heels
head over heels in love
heart came to a standstill
heart did a little flip
heart hammered
heart hammered in her chest
heart hammered in his chest
heart hammered in my chest
heart in her throat
heart in his throat
heart in my mouth
heart in my throat
heart missed a beat
heart nearly stopped
heart of gold
heart of stone
heart of the matter
heart pounded in her chest
heart pounded in his chest
heart pounded in my chest
heart pounding in her chest
heart pounding in his chest
heart raced
heart sank
heart shattered into a million pieces
heart skipped a beat
heart thudded in her chest
heart thudded in his chest
heart was beating out of her chest
heart was beating out of his chest
heart was beating out of my chest
heart was pounding
heat flooded my cheeks
heat rose to my cheeks
heaved a sigh of relief
held her breath
held his breath
held my breath
held my breath and waited
hell hath no fury
hell on earth
her eyes filled with tears
her heart jumped into her throat
her heart leapt into her throat
her heart was in her mouth
her mouth went dry
her one true love
her stomach churned
her stomach dropped
her world came crashing down
her worst nightmare
here today, gone tomorrow
hindsight is always twenty-twenty
his eyes filled with tears
his heart jumped into his throat
his heart leapt into his throat
his heart was in his mouth
his lips crashed against hers
his lips crashed against mine
his mouth went dry
his one true love
his stomach churned
his stomach dropped
his world came crashing down
his worst nightmare
history repeats itself
hit the nail on the head
home is where the heart is
home sweet home
hope for the best
hope for the best, prepare for the worst
hope springs eternal
how can i ever forgive you
how can i ever repay you
how could you do this to me
how hard could it be
how much worse could it get
hung in the air
i bit my lower lip
i can explain everything
i can't get you out of my head
i can't live without you
i can't stop thinking about you
i could tell you but then i'd have to kill you
i did what i had to do
i didn't mean for this to happen
i didn't want you to find out this way
i don't know how to tell you this
i don't know where to begin
i don't like the look of this
i don't like the sound of that
i had no choice
i had no idea what was coming
i hate to break it to you
i have a bad feeling about this
i have good news and bad news
i have nothing to lose
i knew this would happen
i must be dreaming
i must be losing my mind
i never meant to hurt you
i remember it as if it were yesterday
i remember it like it was yesterday
i should have known better
i think you'd better sit down
i told you so
i will always love you
i won't let anything happen to you
i would do anything for you
i would follow you to the ends of the earth
i'd do anything for you
i'd do it all over again
i'll see you in hell
i'm not going to let you die
i've got a bad feeling about this
i've got a funny feeling
i've got good news and bad news
i've got nothing to lose
i've never felt this way about anyone
i've never felt this way before
i've seen this movie before
ice in her veins
ice in his veins
if i knew then what i know now
if i told you i'd have to kill you
if looks could kill
if only he had known
if only i had known
if only she had known
if the shoe fits
if there's a will there's a way
if you can't beat them, join them
if you can't stand the heat
if you play with fire
ignorance is bliss
in a cruel twist of fate
in a distant land
in a faraway land
in a flash
in a galaxy far away
in a heartbeat
in a hushed whisper
in a kingdom far away
in a land far away
in a land far far away
in a league of her own
in a league of his own
in a moment of clarity
in a perfect world
in a quiet corner of the world
in a shocking turn of events
in a sleepy little town
in a split second
in a strange twist of fate
in a time long forgotten
in a voice barely above a whisper
in a world unlike our own
in an instant
in an unexpected turn of events
in cold blood
in days gone by
in her wildest dreams
in his wildest dreams
in hot water
in less time than it takes to tell
in my heart of hearts
in my wildest dreams
in one ear and out the other
in the back of beyond
in the blink of an eye
in the blink of an eye it was over
in the cold light of day
in the dead of night
in the dead of summer
in the dead of winter
in the distance a wolf howled
in the distant past
in the eye of the beholder
in the heat of the moment
in the inky darkness
in the middle of nowhere
in the modern world
in the nick of time
in the not too distant future
in the not-too-distant future
in the right place at the right time
in the space of a heartbeat
in the time it took to blink
in the twinkling of an eye
in the wink of an eye
in the wrong hands
in the wrong place at the wrong time
in this day and age
in today's world
it all came together
it all made sense now
it all started on a day like any other
it broke her heart
it broke his heart
it broke my heart
it can't get any worse
it felt like a punch to the gut
it goes without saying
it had all been a dream
it is what it is
it must have been the wind
it seemed like an ordinary day
it seems like only yesterday
it started out like any other day
it takes two to tango
it was a dark and stormy night
it was a day like any other
it was a night to remember
it was all a dream
it was fun while it lasted
it was just a dream
it was just another day
it was just another ordinary day
it was just the beginning
it was like a punch to the gut
it was only a dream
it was only the beginning
it was over before it began
it was over before it started
it was supposed to be a normal day
it was too late to turn back
it was too quiet
it's a long story
it's a matter of time
it's a small world
it's a small world after all
it's a small world, after all
it's all going to be okay
it's all in your head
it's all or nothing
it's always darkest before dawn
it's always darkest before the dawn
it's better to be safe than sorry
it's do or die
it's easier said than done
it's for your own good
it's going to be all right
it's going to be okay
it's just the wind
it's never too late
it's not over yet
it's not rocket science
it's not the end of the world
it's not what it looks like
it's not what you think
it's not you, it's me
it's now or never
it's only a matter of time
it's our only hope
jack of all trades
jack of all trades, master of none
just a matter of time
just another day in paradise
just when all seemed lost
just when i thought things couldn't get any worse
just when things couldn't get any worse
keep your eyes peeled
keep your friends close and your enemies closer
keep your head above water
kill two birds with one stone
kissed me passionately
knees went weak
knocked the breath out of me
knocked the wind out of me
knowledge is power
knuckles turned white
last but certainly not least
last but not least
last chance to turn back
leave no stone unturned
left no stone unturned
legs turned to jelly
let out a bitter laugh
let out a breath he didn't know he was holding
let out a breath he hadn't realized he was holding
let out a breath i didn't know i was holding
let out a breath i hadn't realized i was holding
let out a breath she didn't know she was holding
let out a breath she hadn't realized she was holding
let out a long sigh
let out a shaky breath
let out a sigh of relief
let out the breath i didn't know i was holding
let out the breath she'd been holding
let sleeping dogs lie
let the cat out of the bag
let's cut to the chase
let's get down to business
let's get one thing straight
let's get this over with
life goes on
life is a journey
life is full of surprises
life is too short
life is what you make it
life isn't a fairy tale
life went on as usual
life would never be the same
life's too short
light as a feather
light at the end of the tunnel
lightning flashed across the sky
like a bat out of hell
like a bolt from the blue
like a bolt of lightning
like a broken record
like a bull in a china shop
like a caged animal
like a child on christmas morning
like a cornered animal
like a deer caught in headlights
like a deer caught in the headlights
like a deer in headlights
like a deer in the headlights
like a dog with a bone
like a dream come true
like a fish out of water
like a hot knife through butter
like a house of cards
like a kid in a candy store
like a moth to a flame
like a phoenix from the ashes
like a punch to the gut
like a puppet on a string
like a scene from a movie
like a slap in the face
like a thief in the night
like a ticking time bomb
like a ton of bricks
like a weight had been lifted off my shoulders
like an open book
like cats and dogs
like clockwork
like father, like son
like looking for a needle in a haystack
like mother, like daughter
like moths to a flame
like night and day
like oil and water
like shooting fish in a barrel
like something out of a movie
like taking candy from a baby
like the back of her hand
like the back of his hand
like the back of my hand
like there was no tomorrow
like two peas in a pod
like water off a duck's back
lips as red as blood
little did anyone know
little did he know
little did i know
little did she know
little did they know
little did we know
live and let live
live each day as if it were your last
live life to the fullest
locked eyes
long story short
long time no see
look before you leap
look what the cat dragged in
looks can be deceiving
lost for words
lost in a sea of faces
lost in her own thoughts
lost in his own thoughts
lost in thought
lost myself in her eyes
lost myself in his eyes
love at first glance
love at first sight
love conquers all
love is blind
love is in the air
love knows no bounds
love makes the world go round
love of my life
made for each other
made her blood run cold
made his blood run cold
made my blood boil
made my blood run cold
made my hair stand on end
made my skin crawl
make a long story short
make ends meet
make the best of a bad situation
many moons ago
materialized out of thin air
melted into his arms
memories came flooding back
miles from civilization
mind was racing
mind went blank
money doesn't grow on trees
money talks
more than meets the eye
much to her dismay
much to her surprise
much to his dismay
much to his surprise
much to my surprise
must have been my imagination
my better half
my eyes filled with tears
my hands were tied
my head was spinning
my heart ached
my heart jumped into my throat
my heart leapt into my throat
my heart was in my mouth
my jaw hit the floor
my life flashed before my eyes
my mouth went dry
my one true love
my stomach churned
my stomach did a flip
my stomach dropped
my stomach sank
my world came crashing down
my worst nightmare
narrowed her eyes
narrowed his eyes
necessity is the mother of invention
never a dull moment
never in a million years
never in her wildest dreams
never in his wildest dreams
never in my wildest dreams
never judge a book by its cover
never looked back
never say never
never to be heard from again
never to be seen again
no good deed goes unpunished
no matter what happens
no one could have predicted
no pain, no gain
no rest for the wicked
no signs of life
no time like the present
no turning back
nodded in agreement
not a cloud in the sky
not a living soul
not a sign of life
not a soul in sight
not all that glitters is gold
not if i can help it
not on my watch
nothing could have prepared her
nothing could have prepared him
nothing could have prepared me
nothing could have prepared them
nothing is as it seems
nothing lasts forever
nothing ventured, nothing gained
nothing was as it seemed
nothing would ever be the same
now or never
off the beaten path
older than the hills
on a cold winter's night
on a night like any other
on a warm summer's evening
on cloud nine
on that fateful day
on that fateful night
on the edge of my seat
on the horns of a dilemma
on the other side of the coin
on the verge of tears
on thin ice
on top of the world
once and for all
once in a blue moon
once in a lifetime
once upon a time
one day at a time
one foot in the grave
one for all and all for one
one for all, and all for one
one in a million
one step at a time
one step forward, two steps back
one thing led to another
only time will tell
opposites attract
our eyes met
our lips met
our lips touched
out of nowhere
out of sight, out of mind
out of the blue
out of the corner of her eye
out of the corner of his eye
out of the corner of my eye
out of the frying pan and into the fire
out of thin air
over my dead body
over the moon
pale as a ghost
palms began to sweat
paralyzed with fear
piercing blue eyes
pitch-black darkness
plunged into darkness
porcelain skin
practice makes perfect
pride comes before a fall
prince charming
quick as a flash
quick as lightning
quiet as a church mouse
quiet as a mouse
quirked an eyebrow
rain beat against the windows
raining cats and dogs
raised a single eyebrow
raised an eyebrow
ran a hand through his hair
ran a hand through my hair
ran her fingers through her hair
ran his fingers through his hair
ran like the wind
raven-black hair
red as a beet
red as a tomato
red as blood
released a breath she didn't realize she was holding
released the breath he didn't know he was holding
released the breath i didn't know i was holding
released the breath she didn't know she was holding
revenge is a dish best served cold
right under her nose
right under his nose
right under my nose
rise from the ashes
rolled her eyes
rolled his eyes
rolled my eyes
rome wasn't built in a day
rooted to the spot
rub salt in the wound
rubbed my eyes in disbelief
rubbed the back of his neck
rugged good looks
run like the wind
sat bolt upright in bed
saved by the bell
screamed at the top of my lungs
seconds felt like hours
seconds stretched into minutes
seeing is believing
seemingly out of nowhere
sent a shiver down
sent chills down her spine
sent chills down his spine
sent chills down my spine
sent shivers down her spine
sent shivers down his spine
sent shivers down my spine
shadows danced on the walls
shaking like a leaf
she bit her lower lip
shook her head in disbelief
shook his head in disbelief
shook my head in disbelief
shook the thought away
shrugged her shoulders
shrugged his shoulders
silence descended on the room
silence fell over the room
silence filled the room
silence hung in the air
silence is golden
silent as the grave
since the beginning of time
since the dawn of time
since time immemorial
skin as smooth as silk
sleep like a baby
slept like a baby
slept like a log
slow and steady wins the race
small world isn't it
smooth sailing
snapped back to reality
so cold it hurt
so far, so good
soft as silk
someday you'll understand
something doesn't feel right
something was terribly wrong
sooner or later
sparks flew
speak of the devil
star-crossed lovers
stared at her in disbelief
stared at him in disbelief
stared in disbelief
stared in open-mouthed horror
stay with me now
stepped out of the shadows
sticks and stones may break my bones
still waters run deep
stomach twisted into knots
stood frozen to the spot
stood rooted to the spot
stood stock still
stopped dead in her tracks
stopped dead in his tracks
stopped dead in my tracks
storm clouds gathered
straight from the horse's mouth
stretching as far as the eye could see
strike while the iron is hot
strong as an ox
struggled to catch her breath
struggled to catch his breath
struggled to catch my breath
sucked in a breath
sucked in a sharp breath
swallowed hard
swept her off her feet
swept me off my feet
take a walk down memory lane
take it or leave it
take it to the grave
take this secret to my grave
tall, dark and handsome
tall, dark, and handsome
tears blurred my vision
tears filled her eyes
tears filled his eyes
tears glistened in her eyes
tears of joy
tears of relief
tears pricked my eyes
tears ran down her face
tears rolled down her cheeks
tears rolled down his cheeks
tears rolled down my cheeks
tears sprang to my eyes
tears streamed down
tears stung my eyes
tears welled up
tell my family i love them
that's a story for another day
that's easy for you to say
the air crackled with electricity
the air was electric
the air was thick with tension
the apple doesn't fall far from the tree
the aroma of freshly brewed coffee
the ball is in your court
the beginning of the end
the best is yet to come
the best of both worlds
the best thing since sliced bread
the best things in life are free
the best was yet to come
the bigger they are, the harder they fall
the blind leading the blind
the breeze rustled the leaves
the calm before the storm
the city slept
the city that never sleeps
the clock is ticking
the clock was ticking
the coast was clear
the corners of her mouth turned up
the corners of her mouth twitched
the corners of his mouth turned up
the corners of his mouth twitched
the cover of night
the damage was done
the distant rumble of thunder
the door creaked open
the early bird catches the worm
the easy way or the hard way
the elephant in the room
the end justifies the means
the end of the world as we know it
the ends justify the means
the eye of the storm
the faintest hint of a smile
the feeling of being watched
the feeling that i was being watched
the final nail in the coffin
the final piece of the puzzle
the final straw
the first rays of dawn
the first rays of sunlight
the first rays of the morning sun
the flickering light of the fire
the ghost of a smile
the ghosts of her past
the ghosts of his past
the ghosts of the past
the grass is always greener
the grass is always greener on the other side
the ground opened up
the ground seemed to shift beneath her feet
the ground seemed to shift beneath his feet
the ground seemed to shift beneath my feet
the hair on the back of her neck stood up
the hair on the back of his neck stood up
the hair on the back of my neck stood up
the hairs on my arms stood up
the hairs on the back of her neck
the hairs on the back of his neck
the hairs on the back of my neck
the heavens opened up
the icing on the cake
the last rays of the setting sun
the last straw
the last thing on my mind
the light at the end of the tunnel
the love of her life
the love of his life
the love of my life
the metallic smell of blood
the metallic taste of blood
the missing piece of the puzzle
the moon cast an eerie glow
the moon hung high in the sky
the moon hung low in the sky
the more the merrier
the most beautiful woman i had ever seen
the nightmare was only beginning
the other side of the coin
the pale light of the moon
the pen is mightier than the sword
the pieces fell into place
the pieces of the puzzle
the pit of her stomach
the pit of his stomach
the pit of my stomach
the pleasure is all mine
the point of no return
the pot calling the kettle black
the rain came down in sheets
the rain pounded against the windows
the rest is history
the rest of the world faded away
the road less traveled
the road to hell is paved with good intentions
the rustling of leaves
the silence hung heavy in the air
the silence stretched between them
the silence stretched on
the silence was broken
the silence was deafening
the silver light of the moon
the sky was ablaze
the sky was the color of lead
the sky's the limit
the smell of burning flesh
the smell of freshly brewed coffee
the smell of freshly cut grass
the smell of smoke filled the air
the smell of stale sweat
the smile faded from her face
the smile faded from his face
the smile never reached her eyes
the smile never reached his eyes
the sound of crashing waves
the sound of my own heartbeat
the stars were aligned
the stars winked down
the stench of death
the straw that broke the camel's back
the streets were eerily quiet
the stuff of nightmares
the sun blazed overhead
the sun dipped below the horizon
the sun peeked over the horizon
the sun rose over the horizon
the sun sank below the horizon
the sun was high in the sky
the tables had turned
the tables were turned
the tension in the room was palpable
the tension was palpable
the tension was so thick
the tension was thick enough to cut with a knife
the tip of the iceberg
the truth came out
the truth hurts
the truth will set you free
the waves crashed against the shore
the weight of the world
the weight of the world on her shoulders
the weight of the world on his shoulders
the wind blew through her hair
the wind cut like a knife
the wind howled
the wind howled outside
the wind in my hair
the wind whispered
the windows to the soul
the words echoed in her mind
the words echoed in his mind
the words echoed in my head
the words hung in the air
the words stuck in my throat
the world around them disappeared
the world around us faded away
the world as we knew it
the world came crashing down
the world is your oyster
the world stood still
the world stopped spinning
the world was her oyster
the world was his oyster
the world was my oyster
the worst was yet to come
the writing was on the wall
their eyes met
their faces inches apart
their fingers intertwined
their lips met
there are two sides to every story
there is no time like the present
there was no turning back
there was no turning back now
there wasn't a soul in sight
there's no place like home
there's no smoke without fire
there's no such thing as a free lunch
there's no time like the present
there's no time to explain
there's no time to lose
there's not a moment to lose
there's only one way to find out
there's plenty of fish in the sea
there's something fishy
there's something i need to tell you
there's something you should know
they lived happily ever after
they say that time heals all wounds
things were about to change
things would never be the same
think outside the box
thinking outside the box
third time's the charm
this can't be happening
this can't be real
this has to be a joke
this is far from over
this is our only chance
this is your last chance
this isn't over
this isn't what it looks like
this isn't what you think
this must be a dream
this never leaves this room
this town ain't big enough for the both of us
this town isn't big enough for the both of us
this was only the beginning
threw caution to the wind
threw her head back and laughed
threw his head back and laughed
threw in the towel
through clenched teeth
through gritted teeth
through thick and thin
throw caution to the wind
throw in the towel
till death do us part
time and time again
time flies
time flies when you're having fun
time heals all wounds
time is money
time is of the essence
time is running out
time seemed to stand still
time seemed to stop
time slowed to a crawl
time stood still
time was of the essence
time will tell
to add insult to injury
to cut a long story short
to everyone's surprise
to her utter surprise
to his utter surprise
to make a long story short
to my utter surprise
to the bitter end
to the ends of the earth
to what do i owe the pleasure
too good to be true
too little, too late
too stunned to speak
took a deep breath
took a deep steadying breath
took her breath away
took his breath away
took my breath away
two sides of the same coin
two wrongs don't make a right
unbeknownst to anyone
unbeknownst to her
unbeknownst to him
unbeknownst to me
unbeknownst to them
unbeknownst to us
under cover of darkness
under the cloak of darkness
under the cover of darkness
until death do us part
until my knuckles turned white
until the cows come home
until the day i die
until the end of time
vanished into thin air
voice barely above a whisper
voice caught in her throat
voice caught in his throat
voice caught in my throat
voice trembled with emotion
voice was barely a whisper
voice was barely above a whisper
wait for the other shoe to drop
waiting for the other shoe to drop
walk on eggshells
walking on eggshells
water under the bridge
we can do this the easy way
we can still be friends
we can't give up now
we have no time to lose
we have to stop meeting like this
we meet again
we need to talk
we were meant to be together
we'll get through this
we're all in this together
we're in this together
we're running out of time
we've come too far to turn back
we've got company
we've got nothing to lose
weak in the knees
what a pleasant surprise
what could possibly go wrong
what did i do to deserve this
what doesn't kill me makes me stronger
what doesn't kill you makes you stronger
what felt like hours
what goes around comes around
what seemed like hours
what will be will be
what will be, will be
what's a girl like you doing in a place like this
what's the worst that could happen
whatever it takes
whatever the cost
when all is said and done
when all seemed lost
when he least expected it
when hell freezes over
when i least expected it
when it rains it pours
when it rains, it pours
when life gives you lemons
when life gives you lemons, make lemonade
when one door closes another opens
when pigs fly
when push comes to shove
when she least expected it
when the dust settled
when the going gets tough
when the going gets tough, the tough get going
when you least expect it
where everyone knew everyone else
where have you been all my life
where nothing ever happened
where there's a will there's a way
where there's smoke there's fire
white as a ghost
white as a sheet
who are you to judge
who do you think you are
with a heavy heart
with a sinking heart
with all my heart
with all my heart and soul
with bated breath
without a doubt
without a moment's hesitation
without a second thought
without a shadow of a doubt
without a trace
without a word of warning
without breaking stride
without further ado
without missing a beat
without so much as a word
without warning
woke in a cold sweat
woke up in a cold sweat
woke up with a start
woke with a start
words died in her throat
words died in his throat
words died in my throat
worked like a charm
would change her life forever
would change his life forever
would change my life forever
would change the course of history
would never be the same again
wrapped his arms around her
written in the stars
you can lead a horse to water
you can't be serious
you can't have it both ways
you can't have your cake and eat it too
you can't judge a book by its cover
you can't teach an old dog new tricks
you complete me
you could cut the tension with a knife
you could hear a pin drop
you deserve better than me
you didn't hear it from me
you don't have to do this
you don't know what you're talking about
you don't know who you're dealing with
you have got to be kidding me
you have no idea what i'm capable of
you have no idea what you're getting into
you have no idea who you're dealing with
you have to believe me
you have to trust me
you haven't seen the last of me
you know exactly what i mean
you know what i'm talking about
you know what you have to do
you leave me no choice
you mean everything to me
you mean the world to me
you might want to sit down
you need to trust me
you only live once
you owe me an explanation
you reap what you sow
you win some, you lose some
you'll live to regret this
you'll never get away with this
you'll pay for this
you'll regret this
you'll thank me later
you'll understand when you're older
you're going to be fine
you're going to have to trust me
you're too good for me
you've got to be kidding me
you've got to believe me
you've left me no choice
your secret is safe with me
''';
