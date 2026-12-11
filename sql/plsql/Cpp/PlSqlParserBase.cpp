#include "PlSqlParserBase.h"
#include "PlSqlParser.h"

bool PlSqlParserBase::isSolidusSeparator() {
    auto* stream = dynamic_cast<antlr4::CommonTokenStream*>(getTokenStream());
    auto* solidus = stream->LT(1);
    if (solidus == nullptr || solidus->getType() != PlSqlParser::SOLIDUS)
        return false;

    size_t solidusLine = solidus->getLine();

    auto* prev = stream->LT(-1);
    if (prev != nullptr && prev->getType() != antlr4::Token::EOF && prev->getLine() == solidusLine)
        return false;

    auto* next = stream->LT(2);
    if (next != nullptr && next->getType() != antlr4::Token::EOF && next->getLine() == solidusLine)
        return false;

    return true;
}

bool PlSqlParserBase::isLineStart() {
    auto* stream = dynamic_cast<antlr4::CommonTokenStream*>(getTokenStream());
    auto* token = stream->LT(1);
    if (token == nullptr)
        return false;

    auto* prev = stream->LT(-1);
    if (prev == nullptr || prev->getType() == antlr4::Token::EOF)
        return true;

    return prev->getLine() < token->getLine();
}

bool PlSqlParserBase::isNewlineSeparator() {
    return isLineStart();
}

bool PlSqlParserBase::isNotMleStatementStart() {
    return !isMleStatementStart();
}

bool PlSqlParserBase::IsNotNumericFunction() {
    auto* stream = dynamic_cast<antlr4::CommonTokenStream*>(getTokenStream());
    auto* lt1 = stream->LT(1);
    auto* lt2 = stream->LT(2);
    if ((lt1->getType() == PlSqlParser::SUM ||
         lt1->getType() == PlSqlParser::COUNT ||
         lt1->getType() == PlSqlParser::AVG ||
         lt1->getType() == PlSqlParser::MIN ||
         lt1->getType() == PlSqlParser::MAX ||
         lt1->getType() == PlSqlParser::ROUND ||
         lt1->getType() == PlSqlParser::LEAST ||
         lt1->getType() == PlSqlParser::GREATEST) &&
         lt2->getType() == PlSqlParser::LEFT_PAREN)
        return false;
    return true;
}

bool PlSqlParserBase::isNotStartOfJoin() {
    auto* stream = dynamic_cast<antlr4::CommonTokenStream*>(getTokenStream());
    auto* lt1 = stream->LT(1);
    if (lt1->getType() == PlSqlParser::JOIN ||
        lt1->getType() == PlSqlParser::INNER ||
        lt1->getType() == PlSqlParser::CROSS ||
        lt1->getType() == PlSqlParser::NATURAL ||
        lt1->getType() == PlSqlParser::PARTITION ||
        lt1->getType() == PlSqlParser::FULL ||
        lt1->getType() == PlSqlParser::LEFT ||
        lt1->getType() == PlSqlParser::RIGHT ||
        lt1->getType() == PlSqlParser::OUTER)
        return false;
    return true;
}

bool PlSqlParserBase::isNotBulkCollect() {
    auto* stream = dynamic_cast<antlr4::CommonTokenStream*>(getTokenStream());
    auto* lt1 = stream->LT(1);
    auto* lt2 = stream->LT(2);
    return lt1->getType() != PlSqlParser::BULK || lt2->getType() != PlSqlParser::COLLECT;
}

bool PlSqlParserBase::isProtectedStandardExceptionInit() {
    auto* ctx = _ctx;
    if (ctx == nullptr || ctx->getRuleIndex() != PlSqlParser::RulePragma_declaration)
        return false;
    antlr4::ParserRuleContext *child = ctx;
    auto *parent = dynamic_cast<antlr4::ParserRuleContext*>(ctx->parent);
    while (parent != nullptr) {
        int rule = parent->getRuleIndex();
        if (rule == PlSqlParser::RulePackage_obj_spec
            || rule == PlSqlParser::RulePackage_spec_selection_directive_body
            || rule == PlSqlParser::RulePackage_spec_selection_directive) {
            child = parent;
            parent = dynamic_cast<antlr4::ParserRuleContext*>(parent->parent);
            continue;
        }
        if (rule == PlSqlParser::RuleCreate_package)
            return child->getRuleIndex() == PlSqlParser::RulePackage_obj_spec
                && isSysStandardCreatePackage(parent);
        return false;
    }
    return false;
}

bool PlSqlParserBase::isSysStandardCreatePackage(antlr4::ParserRuleContext *createPackage) {
    auto *start = createPackage->getStart();
    if (start == nullptr)
        return false;

    auto *stream = getTokenStream();
    int limit = stream->index();
    int packageIndex = -1;
    for (int i = nextDefaultTokenIndex(start->getTokenIndex(), limit); i >= 0; i = nextDefaultTokenIndex(i + 1, limit)) {
        if (stream->get(i)->getType() == PlSqlParser::PACKAGE) {
            packageIndex = i;
            break;
        }
    }
    if (packageIndex < 0)
        return false;

    int nameIndex = nextDefaultTokenIndex(packageIndex + 1, limit);
    if (nameIndex < 0)
        return false;
    if (stream->get(nameIndex)->getType() == PlSqlParser::IF) {
        nameIndex = nextDefaultTokenIndex(nameIndex + 1, limit);
        if (nameIndex >= 0 && stream->get(nameIndex)->getType() == PlSqlParser::NOT)
            nameIndex = nextDefaultTokenIndex(nameIndex + 1, limit);
        if (nameIndex >= 0 && stream->get(nameIndex)->getType() == PlSqlParser::EXISTS)
            nameIndex = nextDefaultTokenIndex(nameIndex + 1, limit);
    }
    if (nameIndex < 0)
        return false;

    int dotIndex = nextDefaultTokenIndex(nameIndex + 1, limit);
    if (dotIndex < 0 || stream->get(dotIndex)->getType() != PlSqlParser::PERIOD)
        return false;
    int packageNameIndex = nextDefaultTokenIndex(dotIndex + 1, limit);
    if (packageNameIndex < 0)
        return false;

    return isOracleName(stream->get(nameIndex)->getText(), "SYS")
        && isOracleName(stream->get(packageNameIndex)->getText(), "STANDARD");
}

int PlSqlParserBase::nextDefaultTokenIndex(int from, int limit) {
    auto *stream = getTokenStream();
    for (int i = from; i < limit; i++) {
        auto *token = stream->get(i);
        if (token->getType() == antlr4::Token::EOF)
            return -1;
        if (token->getChannel() == antlr4::Token::DEFAULT_CHANNEL)
            return i;
    }
    return -1;
}

bool PlSqlParserBase::isOracleName(const std::string &text, const std::string &expected) {
    if (text.size() >= 2 && text.front() == '"' && text.back() == '"')
        return text.substr(1, text.size() - 2) == expected;
    std::string folded = text;
    for (auto &c : folded) c = static_cast<char>(std::toupper(static_cast<unsigned char>(c)));
    return folded == expected;
}

bool PlSqlParserBase::isQuotedNegativeInteger() {
    auto *token = getTokenStream()->LT(1);
    if (token == nullptr)
        return false;
    const std::string text = token->getText();
    if (text.size() < 4)
        return false;
    if (text.front() != '\'' || text.back() != '\'' || text[1] != '-')
        return false;
    for (size_t i = 2; i + 1 < text.size(); i++) {
        if (text[i] < '0' || text[i] > '9')
            return false;
    }
    return text.size() >= 4;
}
