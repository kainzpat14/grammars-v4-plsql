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
    return !isNamedIdentifierArgument();
}
