(import (rnrs) (rnrs mutable-strings))

;; ==================== LEXER ====================

;; Token types
(define (make-token type value)
  (list 'token type value))

(define (token-type tok)
  (cadr tok))

(define (token-value tok)
  (caddr tok))

;; Token constructors
(define (make-num-token value)
  (make-token 'num value))

(define (make-op-token operator)
  (make-token 'op operator))

(define (make-lparen-token)
  (make-token 'lparen #f))

(define (make-rparen-token)
  (make-token 'rparen #f))

(define (make-id-token name)
  (make-token 'id name))

(define (make-let-token)
  (make-token 'let #f))

(define (make-in-token)
  (make-token 'in #f))

(define (make-equals-token)
  (make-token 'equals #f))

(define (make-cmp-token cstr)
  (make-token 'cmp cstr))

(define (make-logical-token lstr)
  (make-token 'logical lstr))

(define (make-bool-token val)
  (make-token 'bool val))

(define (make-if-token)
  (make-token 'if #f))

(define (make-then-token)
  (make-token 'then #f))

(define (make-else-token)
  (make-token 'else #f))


;; Helper function to check if a character is whitespace
(define (whitespace? char)
  (member char '(#\space #\tab #\newline #\return)))

;; Helper function to check if a character is a digit
(define (digit? char)
  (and (char>=? char #\0) (char<=? char #\9)))

;; Helper function to check if a character is a letter
(define (letter? char)
  (or (and (char>=? char #\a) (char<=? char #\z))
      (and (char>=? char #\A) (char<=? char #\Z))))

;; Helper function to check if a character is valid in identifier character
(define (id-char? char)
  (or (letter? char) (digit? char) (char=? char #\_)))

;; Helper function to check if a character is a valid comparator character
(define (cmp-char? char)
  (or (char=? char #\<) (char=? char #\>) (char=? char #\=) (char=? char #\!)))

;; Helper function to check if a character is a valid logical and/or character
(define (logical-char? char)
  (or (char=? char #\|)
  (char=? char #\&)))

;; Helper function to check if a comparator string matches the valid form
(define (cmp? cstr)
  (or (string=? cstr "<")
  (string=? cstr "<=")
  (string=? cstr ">")
  (string=? cstr ">=")
  (string=? cstr "==")
  (string=? cstr "!=")))

;; Helper function to check if a logical and/or string matches the valid form
(define (logical? lstr)
  (or (string=? lstr "||")
  (string=? lstr "&&")))

;; Skip whitespace function
(define (skip-whitespace str pos)
  ;; Skip whitespaces until a non whitespace char is read, return the position
  (let loop ((pos pos))
    (if (and (< pos (string-length str)) 
             (whitespace? (string-ref str pos)))
        (loop (+ pos 1))
        pos)))

;; Parse a number
(define (parse-number str pos)
  ;; Read digits until a NaN is read, return the number and position if there were digits
  ;; else, return false
  (let loop ((pos pos) (digits '()))
    (if (and (< pos (string-length str)) 
             (digit? (string-ref str pos)))
        (loop (+ pos 1) (cons (string-ref str pos) digits))
        (let ((num-str (list->string (reverse digits))))
          (if (string=? num-str "")
              #f
              (list (string->number num-str) pos))))))

;; Parse an identifier
(define (parse-identifier str pos)
  ;; Read id chars until a non id char is read, return the id string and position if
  ;; there were id chars, return false else
  (let loop ((pos pos) (chars '()))
    (if (and (< pos (string-length str)) 
             (id-char? (string-ref str pos)))
        (loop (+ pos 1) (cons (string-ref str pos) chars))
        (let ((id-str (list->string (reverse chars))))
          (if (string=? id-str "")
              #f
              (list id-str pos))))))

;; Read comparator chars until a non comparator char is read, return the comparator string and position if
;; there were comparator chars, return false else
(define (parse-cmp str pos)
  (let ((max-stop (min (+ pos 2) (string-length str))))
    (let loop ((pos pos) (chars '()))
      (if (and (< pos max-stop) 
               (cmp-char? (string-ref str pos)))
          (loop (+ pos 1) (cons (string-ref str pos) chars))
          (let ((cmp-str (list->string (reverse chars))))
            (if (cmp? cmp-str)
                (list cmp-str pos)
                #f))))))
;; Read logical and/or chars until a non logical and/or char is read, return the logical and/or string and position if
;; there were logical and/or chars, return false else
(define (parse-logical str pos)
  (let ((max-stop (min (+ pos 2) (string-length str))))
    (let loop ((pos pos) (chars '()))
      (if (and (< pos max-stop) 
               (logical-char? (string-ref str pos)))
          (loop (+ pos 1) (cons (string-ref str pos) chars))
          (let ((logical-str (list->string (reverse chars))))
            (if (logical? logical-str)
                (list logical-str pos)
                #f))))))

;; Main lexer function
(define (lex input-str)
  (let ((str (string-append input-str " "))); Add space to handle end of string
    ;; Loop until every character has been read, return the reversed list of tokens
    (let loop ((pos 0) (tokens '()))
      (if (>= pos (string-length str))
          (reverse tokens)
          (let ((char (if (< pos (string-length str)) 
                         (string-ref str pos) 
                         #\space)))
            (cond
              ;; Skip whitespace
              ((whitespace? char)
                ;; Recursively call loop with new position
               (loop (skip-whitespace str pos) tokens))
              
              ;; If a digit was read, try to read in a number
              ((digit? char)
              ;; Parse a number
               (let ((result (parse-number str pos)))
                ;; If there was a number, tokenize
                 (if result
                     (let ((num (car result))
                           (new-pos (cadr result)))
                           ;; Recursively call loop with new position
                       (loop new-pos (cons (make-num-token num) tokens)))
                      ;;  If somehow there was a malformed number, throw an error
                     (error "Invalid number at position" pos))))
              
              ;; If a letter was read, try to parse an id
              ((letter? char)
              ;; Parse an id
               (let ((result (parse-identifier str pos)))
              ;;  If there was a result, tokenize
                 (if result
                     (let ((id (car result))
                           (new-pos (cadr result)))
                       (cond
                          ;; Let keyword token
                          ((string=? id "let")
                          ;; Recursively call loop with new position
                            (loop new-pos (cons (make-let-token) tokens)))
                          ;; In keyword token
                          ((string=? id "in")
                          ;; Recursively call loop with new position
                            (loop new-pos (cons (make-in-token) tokens)))
                          ;; True boolean token
                          ((string=? id "true")
                          ;; Recursively call loop with new position
                            (loop new-pos (cons (make-bool-token #t) tokens)))
                          ;; False boolean token
                          ((string=? id "false")
                          ;; Recursively call loop with new position
                            (loop new-pos (cons (make-bool-token #f) tokens)))
                          ;; If keyword token
                          ((string=? id "if")
                          ;; Recursively call loop with new position
                            (loop new-pos (cons (make-if-token) tokens)))
                          ;; Then keyword token
                          ((string=? id "then")
                          ;; Recursively call loop with new position
                            (loop new-pos (cons (make-then-token) tokens)))
                          ;; Else keyword token
                          ((string=? id "else")
                          ;; Recursively call loop with new position
                            (loop new-pos (cons (make-else-token) tokens)))
                          ;; Make an id token if the name is not reserved
                          (else
                          ;; Recursively call loop with new position
                            (loop new-pos (cons (make-id-token id) tokens)))))
                      ;; Error because some malformed id was passed
                     (error "Invalid identifier at position" pos))))

              ;; If a logical character was read, try to read a logical op
              ((logical-char? char)
                ;; Parse the logical op
               (let ((result (parse-logical str pos)))
                ;; If there was a result, make a token
                 (if result
                     (let ((log-str (car result))
                           (new-pos (cadr result)))
                           ;; Recursively call loop with new position
                          (loop new-pos (cons (make-logical-token log-str) tokens)))
                      ;; If there was no result, throw an error
                     (error "Invalid identifier at position" pos)
                     )))

              ;; If a comparator character was read, 
              ((cmp-char? char)
                ;; Parse a comparator
               (let ((result (parse-cmp str pos)))
                ;; If there was a result, make a comparator token
                 (if result
                     (let ((cmp-str (car result))
                           (new-pos (cadr result)))
                           ;; Recursively call loop with new position
                          (loop new-pos (cons (make-cmp-token cmp-str) tokens)))
                      ;; If there was no result, check if it was a single "="
                     (if (not(char=? char #\=)) 
                      ;; If the error wasn't from a single "=", throw error
                      (error "Invalid identifier at position" pos)
                      ;;  If the error was from a single "=", make an equals token
                      ;; and recursively call the loop with new position
                       (loop (+ pos 1) (cons (make-equals-token) tokens)))
                     )))
              
              ;; Operators and punctuation
              ((char=? char #\+)
              ;; Recursively call loop with new position
               (loop (+ pos 1) (cons (make-op-token '+) tokens)))
              
              ((char=? char #\-)
              ;; Recursively call loop with new position
               (loop (+ pos 1) (cons (make-op-token '-) tokens)))
              
              ((char=? char #\*)
              ;; Recursively call loop with new position
               (loop (+ pos 1) (cons (make-op-token '*) tokens)))
              
              ((char=? char #\()
              ;; Recursively call loop with new position
               (loop (+ pos 1) (cons (make-lparen-token) tokens)))
              
              ((char=? char #\))
              ;; Recursively call loop with new position
               (loop (+ pos 1) (cons (make-rparen-token) tokens)))
              
              (else
               (error 'lex (format "Invalid character: ~a at position ~a" char pos)))))))))

;; ==================== PARSER ====================

;; AST Node constructors
(define (num n) (list 'num n))
(define (var x) (list 'var x))
(define (add e1 e2) (list 'add e1 e2))
(define (sub e1 e2) (list 'sub e1 e2))
(define (mul e1 e2) (list 'mul e1 e2))
(define (let-binding x e1 e2) (list 'let x e1 e2))

;; Human written AST Node constructors
(define (or-expr e1 e2) (list 'or-expr e1 e2))
(define (and-expr e1 e2) (list 'and-expr e1 e2))
(define (lt-expr e1 e2) (list 'lt-expr e1 e2))
(define (leq-expr e1 e2) (list 'leq-expr e1 e2))
(define (gt-expr e1 e2) (list 'gt-expr e1 e2))
(define (geq-expr e1 e2) (list 'geq-expr e1 e2))
(define (eq-expr e1 e2) (list 'eq-expr e1 e2))
(define (neq-expr e1 e2) (list 'neq-expr e1 e2))
(define (bool b) (list 'bool b))
(define (iff cond then else) (list 'iff cond then else))

;; "Public" function to start the recursive parser
(define (parse tokens)
  ;; Run the recursion, save the final expression and the remaining tokens
  (let-values (((expr rest-tokens) (parse-expr tokens)))
    ;; Check for if somehow there were remaining tokens
    (if (null? rest-tokens)
        ;; Return the expression if no tokens remain
        expr
        ;; If there were tokens left, throw an error, somethings gone horrible wrong
        (error "Unexpected tokens after expression" rest-tokens))))

;; <expr> ::= "let" <identifier> "=" <expr> "in" <expr>
;;          | "if" <expr> "then" <expr> "else" <expr>
;;          | <or-expr>
(define (parse-expr tokens)

  (cond
    ;; let expression
    ((and (>= (length tokens) 5)
          (eq? (token-type (car tokens)) 'let)
          (eq? (token-type (cadr tokens)) 'id)
          (eq? (token-type (caddr tokens)) 'equals))
    ;; Get the first expression
     (let-values (((e1 tokens-after-e1) (parse-expr (cdddr tokens))))
     
      ;; Check if theres tokens after the first expression and the first token after
      ;; is an "in" keyword
       (if (and (not (null? tokens-after-e1))
                (eq? (token-type (car tokens-after-e1)) 'in))
            ;; If yes, parse the second expression
           (let-values (((e2 tokens-after-e2) (parse-expr (cdr tokens-after-e1))))
             (values (let-binding (token-value (cadr tokens)) e1 e2) tokens-after-e2))
            ;;  If not, throw an error
           (error 'parse-expr "Expected 'in' after let expression"))))

    ;; If there wasn't a let statement, check if theres a conditional
    ;; Check for keyword if
     ((and (>= (length tokens) 5)
          (eq? (token-type (car tokens)) 'if))
      ;; If there was an if, parse the first expression
     (let-values (((e1 tokens-after-e1) (parse-expr (cdr tokens))))
      ;; Check if theres tokens after the first expression, and that the first
      ;; one after is "then"
       (if (and (not (null? tokens-after-e1))
                (eq? (token-type (car tokens-after-e1)) 'then))
          ;; If there was a then, parse the second expression
           (let-values (((e2 tokens-after-e2) (parse-expr (cdr tokens-after-e1))))
            ;; Check if theres tokens after the second expression, and that the first
            ;; one after is "else"
             (if (and (not (null? tokens-after-e2))
                      (eq? (token-type (car tokens-after-e2)) 'else))
                  ;; If there was an else, parse the third expression
                 (let-values (((e3 tokens-after-e3) (parse-expr (cdr tokens-after-e2))))
                   (values (iff e1 e2 e3) tokens-after-e3))
                  ;; If there are no valid tokens after the second expression, throw an error
                 (error 'parse-expr "Expected 'else' after then expression")))
            ;; If there are no valid tokens after the first expression, throw an error
           (error 'parse-expr "Expected 'then' after if expression"))))
    ;; If none of the above passed, parse for or expressions
    (else
     (parse-or-expr tokens))))


;; <or-expr> ::= <and-expr> ("||" <and-expr>)*
;;             | <and-expr>
(define (parse-or-expr tokens)
  ;; Check if tokens were received
  (if (null? tokens)
      ;; If there were no tokens received, throw an error
      (error 'parse-or-expr "Unexpected end of input in OR expression")
      ;; Parse the first expression
      (let-values (((e1 tokens-after-e1) (parse-and-expr tokens)))
        ;; Check if there are tokens after the first and expr and the first one after
        ;; is an or
        (if (and (not (null? tokens-after-e1))
                 (eq? (token-type (car tokens-after-e1)) 'logical)
                 (string=? (token-value (car tokens-after-e1)) "||"))
            ;; If passed, parse the second and expr
            (let-values (((e2 tokens-after-e2) (parse-or-expr (cdr tokens-after-e1))))
              ;; If there was another expression, return the expression, else, error
              (if e2
                  (values (or-expr e1 e2) tokens-after-e2)
                  (error 'parse-or-expr "Expected expression after ||")))
            ;; If there was no or, try to parse an and expression
            (values e1 tokens-after-e1)))))

;; <and-expr> ::= <cmp-expr> ("&&" <cmp-expr>)*
;;              | <cmp-expr>
(define (parse-and-expr tokens)
  ;; Check if tokens were received
  (if (null? tokens)
    ;; If there were no tokens received, throw an error
      (error 'parse-and-expr "Unexpected end of input in AND expression")
      ;; Parse the first expression
      (let-values (((e1 tokens-after-e1) (parse-cmp-expr tokens)))
        ;; Check if there are tokens after the first and expr and the first one after
        ;; is an and
        (if (and (not (null? tokens-after-e1))
                 (eq? (token-type (car tokens-after-e1)) 'logical)
                 (string=? (token-value (car tokens-after-e1)) "&&"))
            ;; If passed, parse the second and expr
            (let-values (((e2 tokens-after-e2) (parse-and-expr (cdr tokens-after-e1))))
              ;; If there was another expression, return the expression, else, error
              (if e2
                  (values (and-expr e1 e2) tokens-after-e2)
                  (error 'parse-and-expr "Expected expression after &&")))
              ;; If there was no and, try to parse a cmp expression
            (values e1 tokens-after-e1)))))
;; <cmp-expr> ::= <aexpr> ( "<" | "<=" | ">" | ">=" | "==" | "!=" ) <aexpr>
;;              | <aexpr>
(define (parse-cmp-expr tokens)
  ;; Check if tokens were received
  (if (null? tokens)
      ;; If there were no tokens received, throw an error
      (error 'parse-cmp-expr "Unexpected end of input in comparison expression")
      ;; Parse the first expression
      (let-values (((e1 tokens-after-e1) (parse-aexpr tokens)))
        ;; Check if there are tokens after, and the first remaining token is a
        ;; comparator
        (if (and (not (null? tokens-after-e1))
                 (eq? (token-type (car tokens-after-e1)) 'cmp))
            ;; Parse the second expression
            (let-values (((e2 tokens-after-e2) (parse-aexpr (cdr tokens-after-e1))))
              ;; Check if there was another expression
              (if e2
                  ;; If there was, get the comparator token
                  (let ((cmp-value (token-value (car tokens-after-e1))))
                    ;; Make the appropriate comparator expr node
                    (cond
                      ((string=? cmp-value "<") (values (lt-expr e1 e2) tokens-after-e2))
                      ((string=? cmp-value "<=") (values (leq-expr e1 e2) tokens-after-e2))
                      ((string=? cmp-value ">") (values (gt-expr e1 e2) tokens-after-e2))
                      ((string=? cmp-value ">=") (values (geq-expr e1 e2) tokens-after-e2))
                      ((string=? cmp-value "==") (values (eq-expr e1 e2) tokens-after-e2))
                      ((string=? cmp-value "!=") (values (neq-expr e1 e2) tokens-after-e2))
                      ;; Throw an error if somehow an invalid comparator token was passed
                      (else (error 'parse-cmp-expr "Invalid comparator"))))
                    ;; Throw an error if there was no expression after the comparator
                  (error 'parse-cmp-expr "Expected expression after comparator")))
            ;; If no cmp, parse an add expr
            (values e1 tokens-after-e1)))))

;; <aexpr> ::= <aexpr> "+" <term>
;;           | <aexpr> "-" <term>
;;           | <term>
(define (parse-aexpr tokens)
  (let-values (((term1 rest-tokens) (parse-term tokens)))
    (parse-aexpr-helper term1 rest-tokens)))

;; Helper aexpr func, does the recursion
(define (parse-aexpr-helper left tokens)
  (cond
  ;; Check if in add/sub
    ((and (not (null? tokens))
          (eq? (token-type (car tokens)) 'op)
          (or (eq? (token-value (car tokens)) '+)
              (eq? (token-value (car tokens)) '-)))
     (let ((op (token-value (car tokens)))
           (rest (cdr tokens)))
       (let-values (((right rest-tokens) (parse-term rest)))
         (let ((new-left (if (eq? op '+)
                           (add left right)
                           (sub left right))))
            
           (parse-aexpr-helper new-left rest-tokens)))))
    (else
     (values left tokens))))

;; <term> ::= <term> "*" <factor>
;;          | <factor>
(define (parse-term tokens)

  (let-values (((factor1 rest-tokens) (parse-factor tokens)))
    (parse-term-rest factor1 rest-tokens)))

(define (parse-term-rest left tokens)
  (cond
    ((and (not (null? tokens))
          (eq? (token-type (car tokens)) 'op)
          (eq? (token-value (car tokens)) '*))
     (let ((rest (cdr tokens)))
       (let-values (((right rest-tokens) (parse-factor rest)))
         (let ((new-left (mul left right)))
           (parse-term-rest new-left rest-tokens)))))
    (else
     (values left tokens))))

;; <factor> ::= <number>
;;            | "true" | "false"
;;            | <identifier>
;;            | "(" <expr> ")"
(define (parse-factor tokens)
  (cond
    ((null? tokens)
     (error 'parse-factor "Unexpected end of input"))
    
    ((eq? (token-type (car tokens)) 'num)
     (values (num (token-value (car tokens))) (cdr tokens)))
    
    ((eq? (token-type (car tokens)) 'id)
     (values (var (token-value (car tokens))) (cdr tokens)))
    ((eq? (token-type (car tokens)) 'bool)
      (values (bool (token-value (car tokens))) (cdr tokens)))

    ((eq? (token-type (car tokens)) 'lparen)
     (let-values (((expr rest-tokens) (parse-expr (cdr tokens))))
       (if (and (not (null? rest-tokens))
                (eq? (token-type (car rest-tokens)) 'rparen))
           (values expr (cdr rest-tokens))
           (error 'parse-factor "Expected closing parenthesis"))))
    
    (else
     (error 'parse-factor (string-append "Unexpected token: " (symbol->string (token-type (car tokens))))))))

;; Convenience function to parse a string directly
(define (parse-string str)
  (parse (lex str)))

;; Test function for parser
(define (test-parser)
  (display "Testing parser...\n")
  
  (let ((test-cases
         '(("2*3+4" (add (mul (num 2) (num 3)) (num 4)))
           ("let x = 5 in x * 2" (let "x" (num 5) (mul (var "x") (num 2))))
           ("(1+2)*(3+4)" (mul (add (num 1) (num 2)) (add (num 3) (num 4))))
           ("42" (num 42))
           ("x" (var "x"))
           ("1 + 2 * 3" (add (num 1) (mul (num 2) (num 3))))
           ("if 2 < 3 then 10 else 20" (iff (lt-expr (num 2) (num 3))(num 10)(num 20)))
           ("true && false" (and-expr (bool #t) (bool #f)))
           ("let a = 1 in let b = 2 in a + b == 3" (let "a" (num 1)(let "b" (num 2)(eq-expr (add (var "a") (var "b")) (num 3)))))
           ("a || b && c || d" (or-expr (var "a") (or-expr (and-expr (var "b") (var "c")) (var "d"))))
           )))
    
    (for-each
     (lambda (test-case)
       (let ((input (car test-case))
             (expected (cadr test-case)))
         (display "Testing: ")
         (display input)
         (display " -> ")
         (let ((result (parse-string input)))
           (display result)
           (if (equal? result expected)
              ;;  (display " ✓\n")
              (begin
                 (display " ✓ (expected: ")
                 (display expected)
                 (display ")\n"))
               (begin
                 (display " ✗ (expected: ")
                 (display expected)
                 (display ")\n"))))))
     test-cases)))

;; Export public functions
;; (define (lexer input) (lex input))
;; (define (parser tokens) (parse tokens))