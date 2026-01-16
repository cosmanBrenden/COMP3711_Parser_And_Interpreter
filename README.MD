# Introduction

## What This Program Includes

This program includes both parts of the project, combined into one parser and one interpreter.

## Prerequisites

Ensure that the REPL for the Chez-Scheme dialect of lisp is installed on your machine. For MacOS and Linux, this can be done using Homebrew:
```brew install chezscheme```

Be advised that on Debian/Ubuntu distributions, a slightly out of date version of the REPL is available on "apt".

For Windows, download their installer from https://github.com/cisco/ChezScheme/releases/tag/v10.3.0

## Running It

Open your command prompt and start the REPL by typing:
```scheme```

Then enter the following lines to load the program:
```
> [load "parser.scm"]
> [load "interpreter.scm"]
```

The functions that to use are: 
- ```(evaluate-string str)``` to evaluate a line with the interpreter,
- ```(parse-string str)``` to generate tokens (though the evaluate-string already does this), 
- ```(test-interpreter)``` to test the interpreter,
- and ```(test-parser)``` to test the parser.

## AI Disclosure

For the first part of the project, most of it was AI generated, using Deepseek. I intended to use what it generated as a starting point for part one, but what it generated was mostly correct to the specifications outlined in the handout, and I managed to get it running as intended with some debugging. 

The second part of the project and the documentation, I wrote these myself.

# How It Works

## At A Higher Level

### The Parser
The parser is an LR parser, as it parses tokens left to right, and then implicitely pushes nodes of the AST onto the call stack as tokens are read, and then needs to reverse the tokens once the end (rightmost derivation) is reached.
### The Interpreter
The interpreter is pretty simple, it recursively processes nodes of the AST using depth first search (i.e. no queue used). Variables are put on a lookup table as they are defined. Very standard.
## Pseudocode

### The Parser
#### Lexer
This function generates tokens for the parser to parse.
```
name: lex
input: input-str, a string to tokenize
output: tokens, a list of tokens

append a whitespace to input-str

tokens := []
pos := 0 //position index

while pos != length of input-str:
    if pos = length of input-str - 1:
        reverse tokens
        pos := pos + 1
    curr := character at pos of input-str
    if curr is a whitespace, do:
        pos := next index that isn't a whitespace
        continue
    else if curr is a digit, do:
        read digits until a non digit is read
        if a number is read, make a token, append it to tokens
        pos := last positiion read
    else if curr is a letter, do:
        read characters until something that isn't a letter, number, or underscore is read
        id := the substring that was read
        if id = let, do:
            append a let token to tokens
        else if id = in, do:
            append an in token to tokens
        else if id = true, do:
            append a true boolean token to tokens
        else if id = false, do:
            append a false boolean token to tokens
        else if id = if, do:
            append an if token to tokens
        else if id = then, do:
            append a then token to tokens
        else if id = else, do:
            append an else token to tokens
        else, do:
            append an id token to tokens
        pos := last position read
        continue
    else if curr is part of an and or or, do:
        read the next character
        if the read string is "&&", append an and token to tokens
        if the read string is "||", append an and token to tokens
        pos := last position read
        continue
    else if curr is part of a comparator, do:
        read the next character
        // <, >, <=, >=, !=, ==
        if the read string is a valid comparator, append the appropriate token to tokens
        else if there was a single "=", append an equals token to tokens
        pos := last position read
        continue
    else if curr is a "+", do:
        append a plus token to tokens
        pos := pos + 1
        continue
    else if curr is a "-", do:
        append a minus token to tokens
        pos := pos + 1
        continue
    else if curr is a "*", do:
        append a times token to tokens
        pos := pos + 1
        continue
    else if curr is a "(", do:
        append a lparen token to tokens
        pos := pos + 1
        continue
    else if curr is a ")", do:
        append a rparen token to tokens
        pos := pos + 1
        continue

return tokens
```
#### Parsing An Expression
The grammar:
```
 <expr> ::= "let" <identifier> "=" <expr> "in" <expr>
          | "if" <expr> "then" <expr> "else" <expr>
          | <or-expr>
```
This is the entry-point to the grammar, where variable assignment and if statements take precedence.
```
name: parse-expr
input: tokens, a list of tokens
output: A parse tree and a list of remaining tokens

if the first 3 tokens are let, id, and equals, do:
    e1, tokens_after_e1 := parse-expr(tokens beyond the first 3)
    if tokens_after_e1 is not empty, do:
        ensure the next token is "in" in tokens_after_e1
        e2, tokens_after_e2 := parse-expr(tokens after "in" in tokens_after_e1)
        return a "let" tree with e1 and e2, along with the remaining tokens after e2
else if the first token is if, do:
    e1, tokens_after_e1 := parse-expr(tokens beyond the first token)
    if tokens_after_e1 is not empty, do:
        ensure the next token is "else" in tokens_after_e1
        e2, tokens_after_e2 := parse-expr(tokens after "then" in tokens_after_e1)
        if tokens_after_e1 is not empty, do:
            ensure the next token is "else" in tokens_after_e1
            e3, tokens_after_e3 := parse-expr(tokens after "else" in tokens_after_e2)
        return an "iff" tree with e1, e2, and e3, along with the remaining tokens after e3
else, do:
    parse-or-expr(tokens)
```

#### Parsing An Or Expression
The grammar:
```
<or-expr> ::= <and-expr> ("||" <and-expr>)*
            | <and-expr>
```

```
name: parse-or-expr
input: tokens, a list of tokens
output: A parse tree and a list of remaining tokens

e1, tokens_after_e1 := parse-and-expr(tokens)
if the next token of tokens_after_e1 is "||", do:
    // Because 0 or more "or" expressions
    e2, tokens_after_e2 := parse-or-expr(tokens_after_e1 after "||")
    return an "or" tree with e1 and e2, along with the remaining tokens after e2
else, do:
    return an "and" tree with e1, along with the remaining tokens after e1
```

#### Parsing An And Expression
The grammar:
```
<and-expr> ::= <cmp-expr> ("&&" <cmp-expr>)*
             | <cmp-expr>
```

```
name: parse-and-expr
input: tokens, a list of tokens
output: A parse tree and a list of remaining tokens

e1, tokens_after_e1 := parse-cmp-expr(tokens)
if the next token of tokens_after_e1 is "&&", do:
    // Because 0 or more "and" expressions
    e2, tokens_after_e2 := parse-and-expr(tokens_after_e1 after "&&")
    return an "and" tree with e1 and e2, along with the remaining tokens after e2
else, do:
    return a "comparator" tree with e1, along with the remaining tokens after e1
```
#### Parsing A Comparator Expression
The grammar:
```
<cmp-expr> ::= <aexpr> ( "<" | "<=" | ">" | ">=" | "==" | "!=" ) <aexpr>
             | <aexpr>
```

```
name: parse-cmp-expr
input: tokens, a list of tokens
output: A parse tree and a list of remaining tokens

e1, tokens_after_e1 := parse-aexpr(tokens)
ensure that the first token of tokens_after_e1 is a comparator
e2, tokens_after_e2 := parse-and-expr(tokens_after_e1 after the comparator)
return a "comparator" tree with e1 and e2, along with the remaining tokens after e2
```

#### Parsing An Add Expression
The grammar:
```
<aexpr> ::= <aexpr> "+" <term>
          | <aexpr> "-" <term>
          | <term>
```
Deepseek wrote this a little differently than the grammar specfies. Instead, for addition and subtraction, the first variable is a "<term>" and the second is a "<aexpr>". I would have done the same, as it makes more sense to build an addition tree from the right.

Consider 1 + 1 + 1 + 1 rather than ((1 + 1) + 1) + 1, the first one makes more sense.
```
name: parse-aexpr
input: tokens, a list of tokens
output: A parse tree and a list of remaining tokens

left, tokens_after_left := parse-term(tokens)
if the first token of tokens_after_left is a plus or minus, do
    right, tokens_after_right := parse-and-expr(tokens_after_left after the plus/minus)
    return a "addition" tree with left and right, along with the remaining tokens after right
else, do:
    return a "term" tree with left, along with the remaining tokens after left
```

#### Parsing A Term Expression
The grammar:
```
<term> ::= <term> "*" <factor>
         | <factor>
```
Much like with addition, here I also do things in reverse of how things where specified, for the same reasons.
```
name: parse-term
input: tokens, a list of tokens
output: A parse tree and a list of remaining tokens

left, tokens_after_left := parse-term(tokens)
if the first token of tokens_after_left is a times token, do
    right, tokens_after_right := parse-and-expr(tokens_after_left after the times token)
    return a "term" tree with left and right, along with the remaining tokens after right
else, do:
    return a "factor" tree with left, along with the remaining tokens after left
```
####
The grammar:
```
 <factor> ::= <number>
            | "true" | "false"
            | <identifier>
            | "(" <expr> ")"
```
```
name: parse-factor
input: tokens, a list of tokens
output: A parse tree and a list of remaining tokens

curr_token := the first token in tokens

if curr_token is a number, do:
    return a number tree with curr token, along with the tokens after it
else if curr_token is a boolean, do:
    return a boolean tree with curr token, along with the tokens after it
else if curr_token is an identifier, do:
    return an identifier tree with curr token, along with the tokens after it
else if curr_token is a left parenthesis, do:
    lp := a left parenthesis token made from curr_token
    e1, tokens_after_e1 := parse-expr(tokens after curr_token)
    rp := a right parenthesis token made from the first token of tokens_after_e1
    return a factor tree with lp, e1, rp, along with the tokens after rp
```
### The Interpreter

#### Evaluating An AST

For the interpreter, the environment "env", is the lookup table for variable assignment, and every time a variable is assigned in the AST, that obviously gets added to the environment.

```
name: eval-ast
input: ast-node, a node of an AST, env, a variable lookup table to use for variable assignment
output: What the passed AST evaluates to, which should be an integer, or a boolean

// Numbers
if ast-node's type is "num", do:
    return its value and env
// Booleans
else if ast-node's type is "bool", do:
    return its value and env
// Variable
else if ast-node's type is "var", do:
    return the value mapped to it in env and env
// Addition
else if ast-node's type is "add", do:
    sum := eval-ast(ast-node's left child, env) + eval-ast(ast-node's right child, env)
    return sum
// Subtraction
else if ast-node's type is "sub", do:
    sub := eval-ast(ast-node's left child, env) - eval-ast(ast-node's right child, env)
    return sub
// Multiplication
else if ast-node's type is "mul", do:
    prod := eval-ast(ast-node's left child, env) * eval-ast(ast-node's right child, env)
    return prod
// Less than comparisons
else if ast-node's type is "lt-expr", do:
    cmp := eval-ast(ast-node's left child, env) < eval-ast(ast-node's right child, env)
    return cmp
// Lesser than or equal to comparisons
else if ast-node's type is "leq-expr", do:
    cmp := eval-ast(ast-node's left child, env) <= eval-ast(ast-node's right child, env)
    return cmp
// Greater than comparisons
else if ast-node's type is "gt-expr", do:
    cmp := eval-ast(ast-node's left child, env) > eval-ast(ast-node's right child, env)
    return cmp
// Greater than or equal to comparisons
else if ast-node's type is "geq-expr", do:
    cmp := eval-ast(ast-node's left child, env) >= eval-ast(ast-node's right child, env)
    return cmp
// Equal to comparisons
else if ast-node's type is "eq-expr", do:
    cmp := eval-ast(ast-node's left child, env) == eval-ast(ast-node's right child, env)
    return cmp
// Not equal to comparisons
else if ast-node's type is "neq-expr", do:
    cmp := eval-ast(ast-node's left child, env) != eval-ast(ast-node's right child, env)
    return cmp
// And conditions
else if ast-node's type is "and-expr", do:
    cond := eval-ast(ast-node's left child, env) && eval-ast(ast-node's right child, env)
    return cond
// Or conditions
else if ast-node's type is "or-expr", do:
    cond := eval-ast(ast-node's left child, env) || eval-ast(ast-node's right child, env)
    return cond
// Let expressions, e.g. let x = 2 in x + 2
else if ast-node's type is "let", do:
    var-name := get the variable name out of ast-node
    // Should eval to what the variable is assigned to
    e1 := get the left child of ast-node
    // Should be the expr the variable is used in
    e2 := get the right child of ast-node
    val := eval-ast(e1, env)
    append the pair (var-name, val) to env
    return eval-ast(e2, env)
// If statements, e.g. if 3 > 2 then 3 + 3 else 2 + 1 -> 6
else if ast-node's type is "iff", do:
    cond-expr := get left child of ast-node
    then-expr := get middle child of ast-node
    else-expr := get right child of ast-node
    cond-val := eval-ast(cond-expr, env)
    if cond-val, do:
        return eval-ast(then-expr, env)
    else, do:
        return eval-ast(else-expr, env)
```