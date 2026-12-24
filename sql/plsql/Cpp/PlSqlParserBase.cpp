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
    return isProtectedStandardSpecPragma();
}

bool PlSqlParserBase::isProtectedStandardSpecPragma() {
    return isProtectedStandardSpec(PlSqlParser::RulePragma_declaration);
}

bool PlSqlParserBase::isProtectedStandardSpecRoutine() {
    return isProtectedStandardSpec(PlSqlParser::RuleFunction_spec)
        || isProtectedStandardSpec(PlSqlParser::RuleProcedure_spec);
}

bool PlSqlParserBase::isProtectedStandardOperatorName() {
    if (!isProtectedStandardSpecRoutine() && !isProtectedStandardSpecPragma())
        return false;
    auto *token = getTokenStream()->LT(1);
    return token != nullptr && isStandardOperatorName(token->getText());
}

bool PlSqlParserBase::isProtectedStandardInterfaceName() {
    if (!isProtectedStandardSpecPragma())
        return false;
    auto *token = getTokenStream()->LT(1);
    if (token == nullptr)
        return false;
    std::string text = token->getText();
    return isStandardOperatorName(text) || isStandardInterfaceKeyword(text);
}

bool PlSqlParserBase::isStandardInterfaceKeyword(const std::string &text) {
    if (text.size() < 3 || text.front() != '\'' || text.back() != '\'')
        return false;
    std::string inner = text.substr(1, text.size() - 2);
    // BEGIN STANDARD INTERFACE INVENTORY
    static const std::string names[] = {
        "CURRENT_DATE", "CURRENT_TIME", "CURRENT_TIMESTAMP"
    };
    // END STANDARD INTERFACE INVENTORY
    for (const auto &name : names)
        if (inner == name)
            return true;
    return false;
}

bool PlSqlParserBase::isProtectedSysOpaqueType() {
    auto *ctx = _ctx;
    if (ctx == nullptr || ctx->getRuleIndex() != PlSqlParser::RuleOpaque_type_def)
        return false;
    auto *definition = dynamic_cast<antlr4::ParserRuleContext*>(ctx->parent);
    if (definition == nullptr || definition->getRuleIndex() != PlSqlParser::RuleType_definition)
        return false;
    auto *spec = dynamic_cast<antlr4::ParserRuleContext*>(definition->parent);
    if (spec == nullptr || spec->getRuleIndex() != PlSqlParser::RuleCreate_type_spec)
        return false;
    if (_trustedSysTypeOwner != "SYS" || _trustedSysTypeName.empty())
        return false;
    auto *start = definition->getStart();
    if (start == nullptr)
        return false;
    auto *stream = getTokenStream();
    int limit = stream->index();
    int first = nextDefaultTokenIndex(start->getTokenIndex(), limit);
    if (first < 0)
        return false;
    int afterFirst = nextDefaultTokenIndex(first + 1, limit);
    std::string sourceOwner;
    bool hasOwner = false;
    int nameIndex = first;
    if (afterFirst >= 0 && stream->get(afterFirst)->getType() == PlSqlParser::PERIOD) {
        int second = nextDefaultTokenIndex(afterFirst + 1, limit);
        if (second < 0)
            return false;
        sourceOwner = stream->get(first)->getText();
        hasOwner = true;
        nameIndex = second;
        int afterSecond = nextDefaultTokenIndex(second + 1, limit);
        if (afterSecond >= 0 && stream->get(afterSecond)->getType() == PlSqlParser::PERIOD)
            return false;
    }
    if (hasOwner && !isOracleName(sourceOwner, "SYS"))
        return false;
    return isOracleCatalogName(stream->get(nameIndex)->getText(), _trustedSysTypeName);
}

bool PlSqlParserBase::isProtectedStandardCollectionParameter() {
    auto* ctx = _ctx;
    if (ctx == nullptr || ctx->getRuleIndex() != PlSqlParser::RuleParameter_name)
        return false;
    auto *parent = dynamic_cast<antlr4::ParserRuleContext*>(ctx->parent);
    bool formal = false;
    while (parent != nullptr) {
        int rule = parent->getRuleIndex();
        if (rule == PlSqlParser::RuleParameter) {
            formal = true;
            parent = dynamic_cast<antlr4::ParserRuleContext*>(parent->parent);
            continue;
        }
        if (rule == PlSqlParser::RuleConditional_parameter_spec
            || rule == PlSqlParser::RuleConditional_parameter_parameter_list_tail
            || rule == PlSqlParser::RuleConditional_parameter_function_spec_tail
            || rule == PlSqlParser::RuleConditional_parameter_procedure_spec_tail
            || rule == PlSqlParser::RuleConditional_parameter_function_spec_tail_directive
            || rule == PlSqlParser::RuleConditional_parameter_procedure_spec_tail_directive) {
            if (rule == PlSqlParser::RuleConditional_parameter_spec)
                formal = true;
            parent = dynamic_cast<antlr4::ParserRuleContext*>(parent->parent);
            continue;
        }
        if (rule == PlSqlParser::RuleFunction_spec
            || rule == PlSqlParser::RuleProcedure_spec)
            return formal && isInsideProtectedStandardSpec(parent);
        return false;
    }
    return false;
}

bool PlSqlParserBase::isProtectedStandardSpec(int expectedRule) {
    auto* ctx = _ctx;
    if (ctx == nullptr || ctx->getRuleIndex() != expectedRule)
        return false;
    return isInsideProtectedStandardSpec(ctx);
}

bool PlSqlParserBase::isInsideProtectedStandardSpec(antlr4::ParserRuleContext *ctx) {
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

    int nextIndex = nextDefaultTokenIndex(nameIndex + 1, limit);
    if (nextIndex < 0)
        return false;

    if (stream->get(nextIndex)->getType() == PlSqlParser::PERIOD) {
        int packageNameIndex = nextDefaultTokenIndex(nextIndex + 1, limit);
        if (packageNameIndex < 0)
            return false;
        return isOracleName(stream->get(nameIndex)->getText(), "SYS")
            && isOracleName(stream->get(packageNameIndex)->getText(), "STANDARD");
    }

    return _trustedStandardSpecOwner == "SYS"
        && isOracleName(stream->get(nameIndex)->getText(), "STANDARD");
}

bool PlSqlParserBase::isStandardOperatorName(const std::string &text) {
    if (text.size() < 3)
        return false;
    if (text.front() != '\'' || text.back() != '\'')
        return false;
    std::string inner = text.substr(1, text.size() - 2);
    // BEGIN STANDARD OPERATOR INVENTORY
    static const std::string names[] = {
        "(+)", "!=", "!=ALL", "!=ANY",
        "!=SOME", "*", "**", "+",
        "-", "/", "<", "<=",
        "<=ALL", "<=ANY", "<=SOME", "<ALL",
        "<ANY", "<SOME", "=", "=ALL",
        "=ANY", "=SOME", ">", ">=",
        ">=ALL", ">=ANY", ">=SOME", ">ALL",
        ">ANY", ">SOME", "IS A SET", "IS DANGLING",
        "IS EMPTY", "IS INFINITE", "IS NAN", "IS NOT A SET",
        "IS NOT DANGLING", "IS NOT EMPTY", "IS NOT INFINITE", "IS NOT NAN",
        "IS NOT NULL", "IS NULL", "LIKE", "LIKE2",
        "LIKE4", "LIKEC", "MOD", "MULTISET_EXCEPT_ALL",
        "MULTISET_EXCEPT_DISTINCT", "MULTISET_INTERSECT_ALL", "MULTISET_INTERSECT_DISTINCT", "MULTISET_UNION_ALL",
        "MULTISET_UNION_DISTINCT", "NOT", "NOT_LIKE", "NOT_LIKE2",
        "NOT_LIKE4", "NOT_LIKEC", "PRIOR", "REM",
        "REMAINDER", "SUBMULTISET", "||"
    };
    // END STANDARD OPERATOR INVENTORY
    for (const auto &name : names)
        if (inner == name)
            return true;
    return false;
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

bool PlSqlParserBase::isOracleCatalogName(const std::string &text, const std::string &canonicalName) {
    if (canonicalName.empty())
        return false;
    if (text.size() >= 2 && text.front() == '"' && text.back() == '"') {
        std::string inner = text.substr(1, text.size() - 2);
        std::string decoded;
        for (size_t i = 0; i < inner.size(); ++i) {
            if (inner[i] == '"' && i + 1 < inner.size() && inner[i + 1] == '"') {
                decoded.push_back('"');
                ++i;
            } else {
                decoded.push_back(inner[i]);
            }
        }
        return decoded == canonicalName;
    }
    std::string folded = text;
    for (auto &c : folded)
        c = static_cast<char>(std::toupper(static_cast<unsigned char>(c)));
    return folded == canonicalName;
}

bool PlSqlParserBase::isOracleName(const std::string &text, const std::string &expected) {
    if (text.size() >= 2 && text.front() == '"' && text.back() == '"')
        return text.substr(1, text.size() - 2) == expected;
    std::string folded = text;
    for (auto &c : folded) c = static_cast<char>(std::toupper(static_cast<unsigned char>(c)));
    return folded == expected;
}

/**
 * True for a symbolic character length bound in a scalar PL/SQL
 * declaration: precision_part -> datatype -> type_spec -> declaration rule.
 * SQL type definitions, CAST/table expressions, non-character datatypes and
 * other contexts stay restricted to the legacy literal precision_part form.
 */
bool PlSqlParserBase::isPlsqlCharacterLength() {
    auto *ctx = _ctx;
    if (ctx == nullptr)
        return false;
    int rule = ctx->getRuleIndex();
    antlr4::ParserRuleContext *datatype = nullptr;
    if (rule == PlSqlParser::RulePrecision_part)
        datatype = dynamic_cast<antlr4::ParserRuleContext *>(ctx->parent);
    else if (rule == PlSqlParser::RuleDatatype)
        datatype = ctx;
    else
        return false;
    if (datatype == nullptr || datatype->getRuleIndex() != PlSqlParser::RuleDatatype)
        return false;
    auto *typeSpec = dynamic_cast<antlr4::ParserRuleContext *>(datatype->parent);
    if (typeSpec == nullptr || typeSpec->getRuleIndex() != PlSqlParser::RuleType_spec)
        return false;
    auto *start = datatype->getStart();
    auto *stream = getTokenStream();
    auto *previous = stream == nullptr ? nullptr : stream->LT(-1);
    if (start == nullptr || previous == nullptr
            || previous->getType() == antlr4::Token::EOF
            || !isPlsqlCharacterType(start->getText())
            || !isPlsqlCharacterTypeTail(previous->getText()))
        return false;
    auto *owner = dynamic_cast<antlr4::ParserRuleContext *>(typeSpec->parent);
    if (owner == nullptr)
        return false;
    switch (owner->getRuleIndex()) {
        case PlSqlParser::RuleVariable_declaration:
        case PlSqlParser::RuleSubtype_declaration:
        case PlSqlParser::RuleParameter:
        case PlSqlParser::RuleConditional_parameter_spec:
        case PlSqlParser::RuleCursor_declaration:
        case PlSqlParser::RuleParameter_spec:
        case PlSqlParser::RuleCreate_function_body:
        case PlSqlParser::RuleFunction_spec:
        case PlSqlParser::RuleFunction_body:
        case PlSqlParser::RuleConditional_parameter_function_tail:
        case PlSqlParser::RuleConditional_parameter_function_spec_tail:
            return true;
        case PlSqlParser::RuleField_spec:
            return hasParentRule(owner, {PlSqlParser::RuleRecord_type_def,
                PlSqlParser::RuleType_declaration});
        case PlSqlParser::RuleRef_cursor_type_def:
        case PlSqlParser::RuleTable_type_def:
        case PlSqlParser::RuleVarray_type_def:
            return hasParentRule(owner, {PlSqlParser::RuleType_declaration});
        case PlSqlParser::RuleTable_indexed_by_part:
            return hasParentRule(owner, {PlSqlParser::RuleTable_type_def,
                PlSqlParser::RuleType_declaration});
        default:
            return false;
    }
}

bool PlSqlParserBase::hasParentRule(antlr4::ParserRuleContext *ctx,
                                    std::initializer_list<int> rules) {
    auto *parent = dynamic_cast<antlr4::ParserRuleContext *>(ctx->parent);
    for (int rule : rules) {
        if (parent == nullptr || parent->getRuleIndex() != rule)
            return false;
        parent = dynamic_cast<antlr4::ParserRuleContext *>(parent->parent);
    }
    return true;
}

bool PlSqlParserBase::isPlsqlCharacterType(const std::string &text) {
    std::string folded = text;
    for (auto &c : folded)
        c = static_cast<char>(std::toupper(static_cast<unsigned char>(c)));
    return folded == "VARCHAR2" || folded == "VARCHAR" || folded == "CHAR" ||
        folded == "CHARACTER" || folded == "NCHAR" || folded == "NVARCHAR2" ||
        folded == "STRING" || folded == "NATIONAL";
}

bool PlSqlParserBase::isPlsqlCharacterTypeTail(const std::string &text) {
    std::string folded = text;
    for (auto &c : folded)
        c = static_cast<char>(std::toupper(static_cast<unsigned char>(c)));
    return folded == "VARCHAR2" || folded == "VARCHAR" || folded == "CHAR" ||
        folded == "CHARACTER" || folded == "NCHAR" || folded == "NVARCHAR2" ||
        folded == "STRING" || folded == "NATIONAL" || folded == "VARYING";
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

bool PlSqlParserBase::isNamedIdentifierArgument() {
    auto *stream = dynamic_cast<antlr4::CommonTokenStream*>(getTokenStream());
    auto *first = stream->LT(1);
    if (first == nullptr)
        return false;
    int type = first->getType();
    if (type == PlSqlParser::INTRODUCER || type == PlSqlParser::NULL_ ||
        type == PlSqlParser::DEFAULT)
        return false;
    auto *second = stream->LT(2);
    auto *third = stream->LT(3);
    if (second == nullptr || third == nullptr ||
        second->getType() != PlSqlParser::EQUALS_OP ||
        third->getType() != PlSqlParser::GREATER_THAN_OP)
        return false;
    const std::string text = first->getText();
    if (text.empty())
        return false;
    if (text.front() == '"')
        return text.size() >= 2 && text.back() == '"';
    auto isAlpha = [](char c) {
        return (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z');
    };
    if (!isAlpha(text.front()))
        return false;
    for (size_t i = 1; i < text.size(); i++) {
        char c = text[i];
        if (!(isAlpha(c) || (c >= '0' && c <= '9') || c == '_' || c == '$' || c == '#'))
            return false;
    }
    return true;
}

bool PlSqlParserBase::isNotNamedIdentifierArgument() {
    if (_predictionPredicatesDisabled)
        return true;
    return !isNamedIdentifierArgument();
}

bool PlSqlParserBase::isCallDotContinuation() {
    if (_predictionPredicatesDisabled)
        return true;
    auto *stream = dynamic_cast<antlr4::CommonTokenStream*>(getTokenStream());
    if (stream->LA(1) != PlSqlParser::PERIOD)
        return true;
    if (stream->LA(2) == PlSqlParser::INTRODUCER)
        return true;
    auto *prev = stream->LT(-1);
    if (prev != nullptr && prev->getType() == PlSqlParser::RIGHT_PAREN)
        return true;
    for (int pos = -2; pos >= -64; pos--) {
        auto *token = stream->LT(pos);
        if (token == nullptr || token->getType() == antlr4::Token::EOF)
            return false;
        int type = token->getType();
        if (type == PlSqlParser::AT_SIGN)
            return true;
        if (type == PlSqlParser::SEMICOLON || type == PlSqlParser::LEFT_PAREN ||
            type == PlSqlParser::RIGHT_PAREN || type == PlSqlParser::COMMA ||
            type == PlSqlParser::CALL || type == PlSqlParser::BEGIN ||
            type == PlSqlParser::END)
            return false;
    }
    return false;
}

bool PlSqlParserBase::isFunctionArgumentsDone() {
    if (_predictionPredicatesDisabled)
        return true;
    auto *stream = dynamic_cast<antlr4::CommonTokenStream*>(getTokenStream());
    if (stream->LA(1) != PlSqlParser::LEFT_PAREN)
        return true;
    if (stream->LA(2) == PlSqlParser::PLUS_SIGN &&
        stream->LA(3) == PlSqlParser::RIGHT_PAREN)
        return true;
    int next = stream->LA(2);
    return next == PlSqlParser::SELECT || next == PlSqlParser::WITH;
}

bool PlSqlParserBase::isGeneralElementDottedChainDone() {
    if (_predictionPredicatesDisabled)
        return true;
    auto *stream = dynamic_cast<antlr4::CommonTokenStream*>(getTokenStream());
    if (stream->LA(1) != PlSqlParser::PERIOD)
        return true;
    auto *next = stream->LT(2);
    if (next == nullptr)
        return true;
    if (isCollectionMethodName(next->getType()) &&
        isDirectCollectionMethodCallExpression())
        return true;
    std::string text = next->getText();
    bool quoted = text.size() >= 2 && text.front() == '"' && text.back() == '"';
    if (quoted)
        return false;
    if (text.empty())
        return true;
    char c0 = text.front();
    if (!(c0 == '_' || (c0 >= 'A' && c0 <= 'Z') || (c0 >= 'a' && c0 <= 'z')))
        return true;
    for (size_t i = 1; i < text.size(); i++) {
        char c = text[i];
        if (!((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') ||
              (c >= '0' && c <= '9') || c == '_' || c == '$' || c == '#'))
            return true;
    }
    return false;
}

int PlSqlParserBase::skipBalancedTokens(int index, int open, int close) {
    auto *stream = dynamic_cast<antlr4::CommonTokenStream*>(getTokenStream());
    int depth = 0;
    for (int i = index, guard = 0; guard < 10000; i++, guard++) {
        auto *token = stream->LT(i);
        if (token == nullptr || token->getType() == antlr4::Token::EOF)
            return -1;
        if (token->getType() == open) {
            depth++;
        } else if (token->getType() == close) {
            depth--;
            if (depth == 0)
                return i + 1;
        }
    }
    return -1;
}

bool PlSqlParserBase::standardFunctionSuffixAllowed(int pos) {
    auto *stream = dynamic_cast<antlr4::CommonTokenStream*>(getTokenStream());
    auto *token = stream->LT(pos);
    if (token == nullptr || token->getType() == antlr4::Token::EOF)
        return true;
    if (token->getType() == PlSqlParser::LEFT_BRACKET) {
        int after = skipBalancedTokens(pos, PlSqlParser::LEFT_BRACKET,
            PlSqlParser::RIGHT_BRACKET);
        if (after < 0)
            return false;
        auto *following = stream->LT(after);
        if (following == nullptr || following->getType() == antlr4::Token::EOF)
            return true;
        int ft = following->getType();
        return ft != PlSqlParser::PERIOD && ft != PlSqlParser::LEFT_PAREN &&
            ft != PlSqlParser::LEFT_BRACKET;
    }
    return token->getType() != PlSqlParser::PERIOD &&
        token->getType() != PlSqlParser::LEFT_PAREN;
}

bool PlSqlParserBase::isStandardFunctionCall() {
    auto *stream = dynamic_cast<antlr4::CommonTokenStream*>(getTokenStream());
    auto *first = stream->LT(1);
    if (first == nullptr)
        return false;
    std::string text = first->getText();
    if (text.empty())
        return false;
    char c0 = text.front();
    if (!((c0 >= 'A' && c0 <= 'Z') || (c0 >= 'a' && c0 <= 'z')))
        return false;
    for (size_t j = 1; j < text.size(); j++) {
        char c = text[j];
        if (!((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') ||
              (c >= '0' && c <= '9') || c == '_' || c == '$' || c == '#'))
            return false;
    }
    if (stream->LA(2) != PlSqlParser::LEFT_PAREN)
        return false;
    int pos = skipBalancedTokens(2, PlSqlParser::LEFT_PAREN, PlSqlParser::RIGHT_PAREN);
    if (pos < 0)
        return false;
    if (stream->LA(pos) == PlSqlParser::KEEP &&
        stream->LA(pos + 1) == PlSqlParser::LEFT_PAREN) {
        pos = skipBalancedTokens(pos + 1, PlSqlParser::LEFT_PAREN,
            PlSqlParser::RIGHT_PAREN);
        if (pos < 0)
            return false;
    }
    auto *next = stream->LT(pos);
    if (next == nullptr)
        return false;
    int nextType = next->getType();
    if (nextType == PlSqlParser::PERIOD) {
        auto *after = stream->LT(pos + 1);
        if (after == nullptr)
            return false;
        int afterType = after->getType();
        if (isCollectionMethodName(afterType) &&
            isDirectCollectionMethodCallExpression())
            return true;
        if (afterType == PlSqlParser::COUNT || afterType == PlSqlParser::FIRST ||
            afterType == PlSqlParser::LAST || afterType == PlSqlParser::LIMIT)
            return standardFunctionSuffixAllowed(pos + 2);
        if (afterType == PlSqlParser::EXISTS || afterType == PlSqlParser::NEXT ||
            afterType == PlSqlParser::PRIOR) {
            if (stream->LA(pos + 2) != PlSqlParser::LEFT_PAREN)
                return false;
            int afterMethod = skipBalancedTokens(pos + 2, PlSqlParser::LEFT_PAREN,
                PlSqlParser::RIGHT_PAREN);
            if (afterMethod < 0)
                return false;
            return standardFunctionSuffixAllowed(afterMethod);
        }
        return false;
    }
    if (nextType == PlSqlParser::LEFT_PAREN)
        return false;
    return standardFunctionSuffixAllowed(pos);
}

bool PlSqlParserBase::isNotStandardFunctionCall() {
    if (_predictionPredicatesDisabled)
        return true;
    return !isStandardFunctionCall();
}

static std::string upperAscii(const std::string &text) {
    std::string out = text;
    for (auto &c : out)
        c = static_cast<char>(std::toupper(static_cast<unsigned char>(c)));
    return out;
}

static bool quotedStringText(const std::string &text) {
    if (text.empty())
        return false;
    if (text.front() == '\'')
        return true;
    return text.size() >= 2 && (text[0] == 'N' || text[0] == 'n') && text[1] == '\'';
}

bool PlSqlParserBase::looksLikeSimpleCallStart() {
    auto *stream = dynamic_cast<antlr4::CommonTokenStream*>(getTokenStream());
    auto *first = stream->LT(1);
    if (first == nullptr)
        return false;
    std::string text = first->getText();
    if (text.empty())
        return false;
    char c0 = text.front();
    if (!((c0 >= 'A' && c0 <= 'Z') || (c0 >= 'a' && c0 <= 'z')))
        return false;
    for (size_t i = 1; i < text.size(); i++) {
        char c = text[i];
        if (!((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') ||
              (c >= '0' && c <= '9') || c == '_' || c == '$' || c == '#'))
            return false;
    }
    return stream->LA(2) == PlSqlParser::LEFT_PAREN;
}

bool PlSqlParserBase::isStandardFunctionAllowed() {
    if (_predictionPredicatesDisabled)
        return true;
    if (!looksLikeSimpleCallStart())
        return true;
    auto *stream = dynamic_cast<antlr4::CommonTokenStream*>(getTokenStream());
    auto *first = stream->LT(1);
    if (first != nullptr && (first->getType() == PlSqlParser::REGULAR_ID ||
        first->getText().size() == 1))
        return isStandardFunctionCall();
    return true;
}

bool PlSqlParserBase::isSimpleExpressionToken(antlr4::Token *token) {
    if (token == nullptr)
        return false;
    int t = token->getType();
    if (t == PlSqlParser::UNSIGNED_INTEGER ||
        t == PlSqlParser::APPROXIMATE_NUM_LIT ||
        t == PlSqlParser::CHAR_STRING ||
        t == PlSqlParser::NATIONAL_CHAR_STRING_LIT ||
        t == PlSqlParser::NULL_ || t == PlSqlParser::TRUE ||
        t == PlSqlParser::FALSE || t == PlSqlParser::DBTIMEZONE ||
        t == PlSqlParser::SESSIONTIMEZONE || t == PlSqlParser::MINVALUE ||
        t == PlSqlParser::MAXVALUE || t == PlSqlParser::DEFAULT ||
        t == PlSqlParser::BINDVAR || t == PlSqlParser::DELIMITED_ID)
        return true;
    std::string text = token->getText();
    if (text.empty())
        return false;
    char c0 = text.front();
    if (!((c0 >= 'A' && c0 <= 'Z') || (c0 >= 'a' && c0 <= 'z')))
        return false;
    for (size_t i = 1; i < text.size(); i++) {
        char c = text[i];
        if (!((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') ||
              (c >= '0' && c <= '9') || c == '_' || c == '$' || c == '#'))
            return false;
    }
    return true;
}

bool PlSqlParserBase::isNotStringFunctionCall() {
    if (_predictionPredicatesDisabled)
        return true;
    auto *stream = dynamic_cast<antlr4::CommonTokenStream*>(getTokenStream());
    auto *first = stream->LT(1);
    if (first == nullptr)
        return true;
    std::string name = upperAscii(first->getText());
    if (name != "SUBSTR" && name != "TO_CHAR" && name != "DECODE" && name != "CHR" &&
        name != "NVL" && name != "TRIM" && name != "TO_DATE")
        return true;
    if (stream->LA(2) != PlSqlParser::LEFT_PAREN)
        return true;
    std::vector<std::pair<int,int>> args;
    int start = 3;
    for (int i = 3, guard = 0; guard < 10000; i++, guard++) {
        auto *token = stream->LT(i);
        if (token == nullptr || token->getType() == antlr4::Token::EOF)
            return true;
        int tt = token->getType();
        if (tt == PlSqlParser::LEFT_PAREN || tt == PlSqlParser::LEFT_BRACKET ||
            tt == PlSqlParser::RIGHT_BRACKET)
            return true;
        if (tt == PlSqlParser::RIGHT_PAREN) {
            if (i > start)
                args.emplace_back(start, i - 1);
            break;
        }
        if (tt == PlSqlParser::COMMA) {
            if (i > start)
                args.emplace_back(start, i - 1);
            start = i + 1;
        }
    }
    if (args.empty())
        return true;
    if (name == "CHR") {
        if (args.size() != 1)
            return true;
        auto span = args[0];
        if (span.second - span.first != 2)
            return true;
        auto *expr = stream->LT(span.first);
        auto *usingTok = stream->LT(span.first + 1);
        auto *nchar = stream->LT(span.first + 2);
        if (expr == nullptr || usingTok == nullptr || nchar == nullptr)
            return true;
        if (!isSimpleExpressionToken(expr) ||
            usingTok->getType() != PlSqlParser::USING ||
            nchar->getType() != PlSqlParser::NCHAR_CS)
            return true;
        return false;
    }
    if (name == "TO_CHAR" || name == "TO_DATE") {
        if (args.size() > 3)
            return true;
        for (size_t a = 0; a < args.size(); a++) {
            auto span = args[a];
            if (span.first != span.second)
                return true;
            auto *tok = stream->LT(span.first);
            if (tok == nullptr)
                return true;
            if (a == 0) {
                if (!isSimpleExpressionToken(tok))
                    return true;
            } else if (tok->getType() != PlSqlParser::CHAR_STRING &&
                       tok->getType() != PlSqlParser::NATIONAL_CHAR_STRING_LIT) {
                return true;
            }
        }
        return false;
    }
    if (name == "NVL" && args.size() != 2)
        return true;
    if (name == "SUBSTR" && args.size() != 2 && args.size() != 3)
        return true;
    if (name == "TRIM" && args.size() != 1)
        return true;
    for (auto span : args) {
        if (span.first != span.second)
            return true;
        auto *tok = stream->LT(span.first);
        if (tok == nullptr || !isSimpleExpressionToken(tok))
            return true;
    }
    return false;
}

bool PlSqlParserBase::isBindVariableStart() {
    auto *stream = dynamic_cast<antlr4::CommonTokenStream*>(getTokenStream());
    int type = stream->LA(1);
    if (type == PlSqlParser::BINDVAR || type == PlSqlParser::COLON)
        return true;
    int pos = 1;
    while (pos <= 64) {
        auto *token = stream->LT(pos);
        if (token == nullptr || token->getType() == antlr4::Token::EOF ||
            token->getType() == PlSqlParser::LOOP ||
            token->getType() == PlSqlParser::SEMICOLON)
            return false;
        if (token->getType() == PlSqlParser::IN) {
            int after = stream->LA(pos + 1);
            if (after == PlSqlParser::BINDVAR || after == PlSqlParser::COLON)
                return true;
            if (after == PlSqlParser::LEFT_PAREN) {
                int depth = 1;
                int orderClauses = 0;
                int offsetClauses = 0;
                int fetchClauses = 0;
                for (int i = pos + 2, guard = 0; guard < 10000; i++, guard++) {
                    auto *inner = stream->LT(i);
                    if (inner == nullptr || inner->getType() == antlr4::Token::EOF)
                        return false;
                    int it = inner->getType();
                    if (it == PlSqlParser::LEFT_PAREN) {
                        depth++;
                    } else if (it == PlSqlParser::RIGHT_PAREN) {
                        depth--;
                        if (depth == 0)
                            return false;
                    } else if (depth == 1) {
                        if (it == PlSqlParser::FOR &&
                            stream->LA(i + 1) == PlSqlParser::UPDATE)
                            return true;
                        if (it == PlSqlParser::ORDER &&
                            stream->LA(i + 1) == PlSqlParser::BY) {
                            orderClauses++;
                            if (orderClauses > 1 || offsetClauses > 0 || fetchClauses > 0)
                                return true;
                        } else if (it == PlSqlParser::OFFSET) {
                            offsetClauses++;
                            if (offsetClauses > 1 || fetchClauses > 0)
                                return true;
                        } else if (it == PlSqlParser::FETCH &&
                                   (stream->LA(i + 1) == PlSqlParser::APPROXIMATE ||
                                    stream->LA(i + 1) == PlSqlParser::APPROX ||
                                    stream->LA(i + 1) == PlSqlParser::EXACT ||
                                    stream->LA(i + 1) == PlSqlParser::FIRST ||
                                    stream->LA(i + 1) == PlSqlParser::NEXT)) {
                            fetchClauses++;
                            if (fetchClauses > 1)
                                return true;
                        }
                    }
                }
            }
            return false;
        }
        pos++;
    }
    return false;
}

bool PlSqlParserBase::isCursorLoopExpressionNeeded() {
    if (_predictionPredicatesDisabled)
        return true;
    auto *stream = dynamic_cast<antlr4::CommonTokenStream*>(getTokenStream());
    int pos = 1;
    while (true) {
        auto *token = stream->LT(pos);
        if (token == nullptr || token->getType() == antlr4::Token::EOF)
            return true;
        std::string text = upperAscii(token->getText());
        if (text == "IN")
            break;
        if (text == "LOOP" || text == ";")
            return true;
        if (++pos > 64)
            return true;
    }
    int depth = 0;
    for (int i = pos + 1, guard = 0; guard < 10000; i++, guard++) {
        auto *token = stream->LT(i);
        if (token == nullptr || token->getType() == antlr4::Token::EOF)
            return true;
        std::string text = token->getText();
        if (text == "(" || text == "[") {
            depth++;
            continue;
        }
        if (text == ")" || text == "]") {
            depth--;
            continue;
        }
        if (depth != 0)
            continue;
        std::string upper = upperAscii(text);
        if (upper == "LOOP")
            return false;
        if (upper == "AND" || upper == "OR" || upper == "NOT" || upper == "MULTISET" ||
            upper == "MEMBER" || upper == "SUBMULTISET" || upper == "IN" ||
            upper == "BETWEEN" || upper == "LIKE" || upper == "LIKEC" ||
            upper == "LIKE2" || upper == "LIKE4" || upper == "IS" || upper == "CURSOR" ||
            upper == "=" || upper == "!=" || upper == "<>" || upper == "<" ||
            upper == ">" || upper == "<=" || upper == ">=" || upper == "!" ||
            upper == "^" || upper == "<->" || upper == "<=>" || upper == "<#>")
            return true;
    }
    return true;
}

bool PlSqlParserBase::isTableFunctionShape() {
    auto *stream = dynamic_cast<antlr4::CommonTokenStream*>(getTokenStream());
    auto *first = stream->LT(1);
    if (first == nullptr)
        return false;
    std::string firstText = first->getText();
    if (upperAscii(firstText) == "XMLTABLE")
        return false;
    bool firstQuoted = firstText.size() >= 2 && firstText.front() == '"' && firstText.back() == '"';
    if (!firstQuoted) {
        if (firstText.empty())
            return false;
        char c0 = firstText.front();
        if (!((c0 >= 'A' && c0 <= 'Z') || (c0 >= 'a' && c0 <= 'z')))
            return false;
        for (size_t j = 1; j < firstText.size(); j++) {
            char c = firstText[j];
            if (!((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') ||
                  (c >= '0' && c <= '9') || c == '_' || c == '$' || c == '#'))
                return false;
        }
    }
    auto *second = stream->LT(2);
    if (second != nullptr && second->getText() == "(")
        return true;
    if (second != nullptr && second->getText() == ".") {
        auto *after = stream->LT(3);
        if (after == nullptr)
            return false;
        std::string text = after->getText();
        bool quoted = text.size() >= 2 && text.front() == '"' && text.back() == '"';
        if (!quoted) {
            if (text.empty())
                return false;
            char c0 = text.front();
            if (!(c0 == '_' || (c0 >= 'A' && c0 <= 'Z') || (c0 >= 'a' && c0 <= 'z')))
                return false;
            for (size_t j = 1; j < text.size(); j++) {
                char c = text[j];
                if (!((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') ||
                      (c >= '0' && c <= '9') || c == '_' || c == '$' || c == '#'))
                    return false;
            }
        }
        auto *fourth = stream->LT(4);
        return fourth != nullptr && fourth->getText() == "(";
    }
    return false;
}

bool PlSqlParserBase::isNotTableFunctionShape() {
    if (_predictionPredicatesDisabled)
        return true;
    return !isTableFunctionShape();
}

bool PlSqlParserBase::isNotDatatypeFirst() {
    if (_predictionPredicatesDisabled)
        return true;
    auto *stream = dynamic_cast<antlr4::CommonTokenStream*>(getTokenStream());
    auto *first = stream->LT(1);
    if (first == nullptr)
        return true;
    std::string name = upperAscii(first->getText());
    static const char* names[] = {
        "BINARY_INTEGER", "PLS_INTEGER", "NATURAL", "BINARY_FLOAT", "BINARY_DOUBLE",
        "NATURALN", "POSITIVE", "POSITIVEN", "SIGNTYPE", "SIMPLE_INTEGER", "NVARCHAR2",
        "DEC", "INTEGER", "INT", "NUMERIC", "SMALLINT", "NUMBER", "DECIMAL", "DOUBLE",
        "FLOAT", "REAL", "NCHAR", "NATIONAL", "LONG", "CHAR", "CHARACTER", "VARCHAR2",
        "VARCHAR", "STRING", "RAW", "BOOLEAN", "DATE", "ROWID", "UROWID", "YEAR",
        "MONTH", "DAY", "HOUR", "MINUTE", "SECOND", "SDO_GEOMETRY", "TIMEZONE_HOUR",
        "TIMEZONE_MINUTE", "TIMEZONE_REGION", "TIMEZONE_ABBR", "TIME", "TIMESTAMP",
        "TIMESTAMP_UNCONSTRAINED", "TIMESTAMP_TZ_UNCONSTRAINED",
        "TIMESTAMP_LTZ_UNCONSTRAINED", "YMINTERVAL_UNCONSTRAINED",
        "DSINTERVAL_UNCONSTRAINED", "BFILE", "BLOB", "CLOB", "NCLOB", "MLSLABEL",
        "XMLTYPE", "JSON", "VECTOR", "INTERVAL", "DOMAIN"
    };
    bool found = false;
    for (const char *n : names) {
        if (name == n) {
            found = true;
            break;
        }
    }
    if (!found)
        return true;
    auto *next = stream->LT(2);
    if (next == nullptr)
        return true;
    std::string nextText = next->getText();
    if (nextText == "." || (!nextText.empty() && nextText.front() == '%'))
        return true;
    if (name == "VECTOR")
        return nextText != "(";
    if (name == "INTERVAL") {
        std::string upper = upperAscii(nextText);
        return upper != "YEAR" && upper != "DAY";
    }
    if (name == "DOMAIN") {
        bool quoted = nextText.size() >= 2 && nextText.front() == '"' &&
            nextText.back() == '"';
        if (quoted)
            return false;
        if (nextText.empty())
            return true;
        char c0 = nextText.front();
        return !(c0 == '_' || (c0 >= 'A' && c0 <= 'Z') || (c0 >= 'a' && c0 <= 'z'));
    }
    if (name == "NATIONAL") {
        std::string upper = upperAscii(nextText);
        return upper != "CHAR" && upper != "CHARACTER";
    }
    return false;
}

bool PlSqlParserBase::isCollectionMethodName(int type) {
    return type == PlSqlParser::DELETE || type == PlSqlParser::EXTEND ||
        type == PlSqlParser::TRIM;
}

bool PlSqlParserBase::isDirectCollectionMethodCallExpression() {
    antlr4::ParserRuleContext *ctx = _ctx;
    while (ctx != nullptr) {
        if (ctx->getRuleIndex() == PlSqlParser::RuleExpression) {
            auto *parent = dynamic_cast<antlr4::ParserRuleContext*>(ctx->parent);
            return parent != nullptr &&
                parent->getRuleIndex() == PlSqlParser::RuleCollection_method_call;
        }
        ctx = dynamic_cast<antlr4::ParserRuleContext*>(ctx->parent);
    }
    return false;
}
