// Fólio's C ABI. Only the worker owning a handle may call it. No files,
// network, global model, or callbacks into the Flutter UI.
#include "udpipe/udpipe.h"
#include <memory>
#include <sstream>
#include <string>

using namespace ufal::udpipe;
#define FOLIO_API extern "C" __attribute__((visibility("default")))

struct Analyzer {
  std::unique_ptr<model> language;
  std::string result;
};

// model::load reads a stream sequentially. Avoid another 18 MB copy.
struct AssetBuffer : std::streambuf {
  AssetBuffer(char* bytes, size_t length) { setg(bytes, bytes, bytes + length); }
};

FOLIO_API Analyzer* folio_ud_load(char* bytes, size_t length) noexcept {
  try {
    if (!bytes || !length) return nullptr;
    AssetBuffer buffer(bytes, length);
    std::istream input(&buffer);
    std::unique_ptr<Analyzer> engine(new Analyzer);
    engine->language.reset(model::load(input));
    return engine->language ? engine.release() : nullptr;
  } catch (...) {
    return nullptr;
  }
}

FOLIO_API void folio_ud_free(Analyzer* engine) noexcept { delete engine; }

static std::string field(std::string value) {
  for (auto& c : value)
    if (c == '\t' || c == '\n' || c == '\r' || c == '\0') c = ' ';
  return value;
}

// The returned UTF-8 buffer belongs to engine until its next call. One
// tab-separated row per syntactic word, one empty row between sentences.
// Each part of a contraction maps to its original surface token.
// Level follows UdLevel in udpipe.dart: boundaries, tags, dependencies.
FOLIO_API const char* folio_ud_analyze_level(Analyzer* engine, const char* text,
                                             int level) noexcept {
  try {
    if (!engine || !text || level < 0 || level > 2) return nullptr;
    const auto& language = engine->language;
    std::unique_ptr<input_format> tokenizer(language->new_tokenizer(model::TOKENIZER_RANGES));
    if (!tokenizer) return nullptr;
    tokenizer->set_text(text);
    std::ostringstream output;
    sentence line;
    std::string error;
    while (tokenizer->next_sentence(line, error)) {
      if (level >= 1 && !language->tag(line, model::DEFAULT, error)) return nullptr;
      // Preserve POS and lemmas even in unusually long unpunctuated passages.
      if (level == 2 && line.words.size() <= 161 &&
          !language->parse(line, model::DEFAULT, error))
        return nullptr;
      auto multi = line.multiword_tokens.begin();
      for (size_t i = 1; i < line.words.size(); ++i) {
        const word& w = line.words[i];
        while (multi != line.multiword_tokens.end() && multi->id_last < w.id) ++multi;
        const token* surface = &w;
        if (multi != line.multiword_tokens.end() && multi->id_first <= w.id) surface = &*multi;
        size_t start, end;
        if (!surface->get_token_range(start, end)) return nullptr;
        output << start << '\t' << end << '\t' << w.head << '\t' << field(w.upostag)
               << '\t' << field(w.deprel) << '\t' << field(w.feats)
               << '\t' << field(w.lemma) << '\t' << field(w.form) << '\n';
      }
      output << '\n';
    }
    if (!error.empty()) return nullptr;
    engine->result = output.str();
    return engine->result.c_str();
  } catch (...) {
    return nullptr;
  }
}
