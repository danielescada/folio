part of 'review.dart';

enum WordClass { noun, pronoun, verb, adverb, adjective, conjunction, article }

Set<String> _list(String s) => s.split(' ').toSet();

final _pronouns = [
  _list(
    'eu tu ele ela nós vós eles elas você vocês me te se lhe lhes nos vos mim ti si comigo contigo meu minha meus minhas teu tua teus tuas seu sua seus suas nosso nossa nossos nossas isso isto aquilo este esta estes estas esse essa esses essas aquele aquela aqueles aquelas alguém ninguém tudo nada quem algo todos todas outro outra',
  ),
  _list(
    'i you he she it we they me him her us them my your his its our their mine yours hers ours theirs myself yourself himself herself itself ourselves yourselves themselves this that these those who whom which what someone somebody something nobody nothing everyone everybody everything anyone anything',
  ),
];
final _conjunctions = [
  _list(
    'e ou mas porém contudo entretanto todavia nem pois porque embora se quando enquanto como que conforme logo portanto caso então',
  ),
  _list(
    'and or but nor for yet so because although though unless while whereas if when until since as after before whether once that than',
  ),
];
final _adverbs = [
  _list(
    'não nunca sim sempre já ainda ontem amanhã hoje antes depois logo tarde cedo aqui ali lá onde dentro fora acima abaixo perto longe atrás agora muito pouco quase tão bastante mais menos bem mal talvez também só apenas até depressa devagar rápido demais assim então novamente',
  ),
  _list(
    'not never always ever often sometimes rarely usually already still then yet yesterday today tomorrow here there where now soon later very quite too almost really just much more less well badly also only perhaps maybe even again away fast hard early late together',
  ),
];
final _additionalNouns = [
  _list(
    'palavra página escola professor professora aluno aluna carro amigo amiga rapaz pai pessoa gente história livro carta poema nome mesa cadeira chão pássaro peixe pão música filme som café problema ideia exemplo frase trabalho passo voz estrada praia criança chuva comida dia sol beijo barco chave bola lugar cozinha floresta quarto cachorro cão gata cadela maçã flor cabelo olho roupa sapato folha irmã irmão rei rainha leão rato jardim sala sonho caneta telefone língua autor autora escritor escritora',
  ),
  _list(
    'word page school teacher student friend person people children men women letter poem name table chair floor bird fish bread music movie coffee problem idea example sentence work step food kiss boat key ball place kitchen forest room apple hair eye shoe leaf sister brother king queen lion mouse mice dream phone language author writer song cake meal mistake test report wall window story stories question answer bridge rain park train way thing day love world',
  ),
];
final _additionalAdjectives = [
  _list(
    'verde amarelo amarela preto preta cinza rosa forte fraco fraca claro clara difícil fácil alegre triste feliz felizes mau má ruim melhor pior linda lindo bela belo pronta pronto cansado cansada aberta aberto fechada fechado jovem curta curto gentil bonita bonito esperta esperto interessante importante preguiçoso preguiçosa doce calmo calma veloz simples escuro fundo estranho estranha curioso curiosa',
  ),
  _list(
    'yellow purple gray grey pretty nice fine angry kind clean open closed tired ready hard easy difficult right wrong strong weak wonderful lovely friendly sweet wild deep great heavy light soft cold perfect tiny huge brave smart clever smooth important strange simple clear real slow',
  ),
];
final _adjectiveEnding = [
  RegExp(
    r'(osos?|osas?|íveis|ível|ável|áveis|entos?|entas?|icas?|icos?|antes?|entes?|íssim[oa]s?)$',
  ),
  RegExp(r'(ous|ful|less|able|ible|ive|ish|ical|al|ic|ary)$'),
];
final _nounEnding = [
  RegExp(
    r'(ções|ção|dades?|agens?|mentos?|ezas?|ismos?|ância|ência|eiros?|eiras?)$',
  ),
  RegExp(r'(tion|ness|ment|ity|ship|ism|ance|ence|dom|hood|ist)s?$'),
];
final _participle = RegExp(r'(?:ad|id)[oa]s?$');
final _inflection = RegExp(
  r'(aram|eram|iram|amos|emos|imos|avam|ariam|eriam|iriam|ando|indo|endo|ou|ava|ei|asse|esse|isse)$',
);
final _ptVerbs = _list(
  'sorri sorriu sorriem sorriam construir constrói construiu construíram ler leu leram viu viram vejo ouvir ouviu fez fizeram escrever escreveu escrevi ser estar haver ter ir vir ver dizer fazer dar saber poder querer pôr sair pedir dormir sentir conseguir chegar ficar levou sabia soube deixou veio abriu deu era foram tinha havia há fazia poderia queria iria seria precisava parecia pensou devia deixado deixara voltou encontrou vinha disse virou riu correu passou fugiu vai vem teria estava foi sido sendo tendo tido fosse estejam seja sejam haja visto feito dito posto escrito lido aberta aberto entregue morto',
);
final _enVerbs = _list(
  "be been being have having had do doing did done will shall would can could may might must should go went gone see saw seen say said get got gotten made came became ran slept ate eaten wrote written read gave given found heard told took taken thought left felt brought bought knew known drank drunk spoke spoken sat stood fell fallen lost began begun built held met sent paid caught broke broken sang sung flew flown woke woken won put cut let set hit 's i'm he's she's it's we're they're you're don't doesn't didn't isn't aren't wasn't weren't",
);
final _ptInfinitive = <String, String>{};
final _ptForms = _buildPortuguese();
final _enForms = _buildEnglish();

// Index conjugations by form so the classifier and agreement rules use the
// same vocabulary. The four PT columns are eu, ele, nós and eles.
Map<String, List<String>> _buildPortuguese() {
  final forms = <String, List<String>>{};
  String? infinitive;
  void row(List<String> items) {
    for (final item in items) {
      forms[item] = items;
      if (infinitive != null) _ptInfinitive[item] = infinitive;
    }
  }

  for (final verb in _list(
    'andar chegar passar ficar voltar falar cantar dançar pensar gostar amar chamar deixar olhar morar brincar estudar trabalhar comprar levar encontrar contar precisar entrar usar caminhar esperar perguntar responder abrir assistir correr comer beber viver aprender escrever vender chover pular saltar latir fechar tocar jogar pegar viajar procurar começar terminar ajudar visitar pintar observar acreditar achar resultar parecer ganhar perder mostrar considerar importar existir acontecer continuar permitir receber mudar partir',
  )) {
    infinitive = verb;
    final stem = verb.substring(0, verb.length - 2);
    final ending = verb[verb.length - 2];
    final a = ending == 'a', e = ending == 'e';
    final vowel = a ? 'a' : 'e';
    _ptVerbs.addAll([verb, stem + ending + 'ndo', stem + (a ? 'ado' : 'ido')]);
    _ptInfinitive[stem + ending + 'ndo'] = verb;
    _ptInfinitive[stem + (a ? 'ado' : 'ido')] = verb;
    row([stem + 'o', stem + vowel, stem + ending + 'mos', stem + vowel + 'm']);
    final base = stem + (a ? 'ava' : 'ia');
    row([base, base, stem + (a ? 'ávamos' : 'íamos'), base + 'm']);
    final pastStem = a
        ? stem
              .replaceFirst(RegExp(r'c$'), 'qu')
              .replaceFirst(RegExp(r'g$'), 'gu')
              .replaceFirst(RegExp(r'ç$'), 'c')
        : stem;
    row([
      pastStem + (a ? 'ei' : 'i'),
      stem +
          (a
              ? 'ou'
              : e
              ? 'eu'
              : 'iu'),
      stem + ending + 'mos',
      stem + ending + 'ram',
    ]);
    row([verb + 'ei', verb + 'á', verb + 'emos', verb + 'ão']);
  }
  infinitive = null;
  for (final r in [
    'sou é somos são',
    'era era éramos eram',
    'fui foi fomos foram',
    'estou está estamos estão',
    'tenho tem temos têm',
    'tinha tinha tínhamos tinham',
    'vou vai vamos vão',
    'faço faz fazemos fazem',
    'fiz fez fizemos fizeram',
    'posso pode podemos podem',
    'quero quer queremos querem',
    'vejo vê vemos veem',
    'sei sabe sabemos sabem',
    'dou dá damos dão',
    'venho vem vimos vêm',
    'digo diz dizemos dizem',
    'disse disse dissemos disseram',
    'leio lê lemos leem',
    'ouço ouve ouvimos ouvem',
    'mantenho mantém mantemos mantêm',
    'estava estava estávamos estavam',
    'havia havia havíamos haviam',
    'durmo dorme dormimos dormem',
    'sinto sente sentimos sentem',
    'li leu lemos leram',
    'vi viu vimos viram',
    'ouvi ouviu ouvimos ouviram',
    'sorri sorriu sorrimos sorriram',
    'saí saiu saímos saíram',
  ]) {
    row(r.split(' '));
  }
  return forms;
}

Map<String, List<String>> _buildEnglish() {
  final forms = <String, List<String>>{};
  for (final base in _list(
    'be have do go come take see say write read eat drink sleep walk talk sit stand run jump play open close love like need want know tell make think look work live feel find hear watch speak study sing dance start stop laugh smile cry call become show leave turn grow sound keep help bring buy sell build give ask answer pass try move wait use believe learn change remember forget paint hold send chase bark rain seem enjoy visit cook hit travel fly arrive carry understand put ride hope reach finish wash clean swim drive listen stay fall catch cross meet follow kiss place cut win notice wear disappear',
  )) {
    final third = switch (base) {
      'be' => 'is',
      'have' => 'has',
      _ when RegExp(r'[^aeiou]y$').hasMatch(base) =>
        base.substring(0, base.length - 1) + 'ies',
      _ when RegExp(r'(o|s|x|z|ch|sh)$').hasMatch(base) => base + 'es',
      _ => base + 's',
    };
    final row = [base, third];
    forms[base] = forms[third] = row;
  }
  for (final row in [
    ['am', 'is', 'are'],
    ['was', 'was', 'were'],
  ]) {
    for (final word in row) {
      forms[word] = row;
    }
  }
  return forms;
}

bool _verb(String w, bool pt) => pt
    ? _ptForms.containsKey(w) ||
          _ptVerbs.contains(w) ||
          (w.length > 4 &&
              !const {
                'quando',
                'mundo',
                'cidade',
                'vida',
                'ainda',
                'cuidado',
                'estado',
                'segundo',
                'dinheiro',
                'marido',
                'sentido',
                'passado',
              }.contains(w) &&
              (_inflection.hasMatch(w) || _participle.hasMatch(w)))
    : _enForms.containsKey(w) ||
          _enVerbs.contains(w) ||
          (w.length > 4 &&
              !const {
                'morning',
                'evening',
                'spring',
                'thing',
                'building',
                'ceiling',
                'something',
                'nothing',
                'everything',
                'anything',
              }.contains(w) &&
              (w.endsWith('ing') || w.endsWith('ed')));

bool _known(String w, Set<String> dictionary) =>
    dictionary.contains(w) ||
    (w.length > 3 &&
        w.endsWith('s') &&
        dictionary.contains(w.substring(0, w.length - 1)));

bool _noun(String w, int lang) =>
    (lang == 0 && _ptNouns.containsKey(w)) ||
    _known(w, _lex[lang][2]) ||
    _known(w, _additionalNouns[lang]) ||
    _nounEnding[lang].hasMatch(w);
bool _adjective(String w, int lang) =>
    (lang == 0 && _ptAdjectives.containsKey(w)) ||
    _known(w, _lex[lang][1]) ||
    _known(w, _additionalAdjectives[lang]) ||
    (!w.endsWith('mente') && _adjectiveEnding[lang].hasMatch(w));

Set<WordClass> _classify(List<Token> tokens, int i, bool pt) {
  final lang = pt ? 0 : 1, token = tokens[i], w = token.key;
  final previous = i == 0 ? '' : tokens[i - 1].key;
  final article = _lex[lang][0].contains(w);
  final pronoun =
      _pronouns[lang].contains(w) ||
      (pt &&
          const {'a', 'o', 'as', 'os'}.contains(w) &&
          i + 1 < tokens.length &&
          _verb(tokens[i + 1].key, pt));
  final conjunction = _conjunctions[lang].contains(w);
  final adverb =
      _adverbs[lang].contains(w) ||
      (pt
          ? w.endsWith('mente') && w.length > 6
          : w.endsWith('ly') &&
                !_additionalAdjectives[1].contains(w) &&
                w.length > 3);
  final verb =
      _verb(w, pt) ||
      (pt &&
          i > 0 &&
          const {
            'para',
            'de',
            'a',
            'vou',
            'vai',
            'quero',
            'pode',
          }.contains(previous) &&
          (w.endsWith('ar') || w.endsWith('er') || w.endsWith('ir')));
  final name =
      token.capitalized &&
      !pronoun &&
      !article &&
      !conjunction &&
      !adverb &&
      !verb &&
      (i + 1 < tokens.length && _verb(tokens[i + 1].key, pt) ||
          i > 0 && !_lex[lang][0].contains(previous));
  final adjective = !name && _adjective(w, lang);
  final noun =
      name ||
      _noun(w, lang) ||
      (!article &&
          !pronoun &&
          !conjunction &&
          !adverb &&
          !adjective &&
          !verb &&
          (_lex[lang][0].contains(previous) || _adjective(previous, lang)));
  return {
    if (noun) WordClass.noun,
    if (pronoun) WordClass.pronoun,
    if (verb) WordClass.verb,
    if (adverb) WordClass.adverb,
    if (adjective) WordClass.adjective,
    if (conjunction) WordClass.conjunction,
    if (article) WordClass.article,
  };
}
