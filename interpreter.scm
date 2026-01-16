(import (rnrs))

;; ==================== INTERPRETER ====================

;; Environment representation as association list
(define (empty-env) '())

(define (extend-env var val env)
  (cons (cons var val) env))

(define (lookup-env var env)
  (cond
    ((null? env) (error "Unbound variable:" var))
    ((equal? (caar env) var) (cdar env))
    (else (lookup-env var (cdr env)))))

;; AST evaluator
(define (eval-ast ast env)
  (cond
    ;; Number literal
    ((eq? (car ast) 'num)
     (cadr ast))

    ;; Boolean literal
    ((eq? (car ast) 'bool)
    (cadr ast))
    
    ;; Variable reference
    ((eq? (car ast) 'var)
     (lookup-env (cadr ast) env))
    
    ;; Addition
    ((eq? (car ast) 'add)
     (+ (eval-ast (cadr ast) env)
        (eval-ast (caddr ast) env)))
    
    ;; Subtraction
    ((eq? (car ast) 'sub)
     (- (eval-ast (cadr ast) env)
        (eval-ast (caddr ast) env)))
    
    ;; Multiplication
    ((eq? (car ast) 'mul)
     (* (eval-ast (cadr ast) env)
        (eval-ast (caddr ast) env)))

    ;; Less than
    ((eq? (car ast) 'lt-expr)
     (< (eval-ast (cadr ast) env)
        (eval-ast (caddr ast) env)))
    
    ;; Less than or equal to
    ((eq? (car ast) 'leq-expr)
     (<= (eval-ast (cadr ast) env)
        (eval-ast (caddr ast) env)))
    
    ;; Greater than
    ((eq? (car ast) 'gt-expr)
     (> (eval-ast (cadr ast) env)
        (eval-ast (caddr ast) env)))
    
    ;; Greater than or equal to
    ((eq? (car ast) 'geq-expr)
     (>= (eval-ast (cadr ast) env)
        (eval-ast (caddr ast) env)))
    
    ;; Equal to
    ((eq? (car ast) 'eq-expr)
     (eq? (eval-ast (cadr ast) env)
        (eval-ast (caddr ast) env)))

    ;; Not equal to
    ((eq? (car ast) 'leq-expr)
     (not (eq? (eval-ast (cadr ast) env)
        (eval-ast (caddr ast) env))))
    
    ;; And expression
    ((eq? (car ast) 'and-expr)
     (and (eval-ast (cadr ast) env)
        (eval-ast (caddr ast) env)))
    
    ;; Or expression
    ((eq? (car ast) 'or-expr)
     (or (eval-ast (cadr ast) env)
        (eval-ast (caddr ast) env)))
    
    ;; Let binding
    ((eq? (car ast) 'let)
     (let* ((var-name (cadr ast))
            (expr1 (caddr ast))
            (expr2 (cadddr ast))
            (val1 (eval-ast expr1 env)))
       (eval-ast expr2 (extend-env var-name val1 env))))
    
    ;; If then statement
    ((eq? (car ast) 'iff)
    
      (let* ((cond-expr (cadr ast))
            (then-expr (caddr ast))
            (else-expr (cadddr ast))
            (cond-val (eval-ast cond-expr env)))
       (if cond-val 
        (eval-ast then-expr env) 
        (eval-ast else-expr env))))
      
    
    (else
     (error "Unknown AST node type:" (car ast)))))

;; Convenience function to evaluate a string directly
(define (eval-string str)
  (eval-ast (parse-string str) (empty-env)))

;; Test function for interpreter
(define (test-interpreter)
  (display "Testing interpreter...\n")
  
  (let ((test-cases
         '(("2*3+4" 10)
           ("let x = 5 in x * 2" 10)
           ("(1+2)*(3+4)" 21)
           ("42" 42)
           ("let x = 10 in let y = 5 in x + y" 15)
           ("1 + 2 * 3" 7)
           ("let a = 3 in let b = 4 in a * b + 2" 14)
           ("if let x = 2 in x < 3 then 10 else 20" 10)
           ("if let x = 2 in x > 3 then 10 else 20" 20)
           ("false || true && true" #t)
           ("false || true" #t))))
    
    (for-each
     (lambda (test-case)
       (let ((input (car test-case))
             (expected (cadr test-case)))
         (display "Testing: ")
         (display input)
         (display " -> ")
         (let ((result (eval-string input)))
           (display result)
           (if (eq? result expected)
               (begin
                 (display " ✓ (expected: ")
                 (display expected)
                 (display ")\n"))
               (begin
                 (display " ✗ (expected: ")
                 (display expected)
                 (display ")\n"))))))
     test-cases)))

;; ;; Main function to run tests
;; (define (main)
;;   (display "=== Arithmetic Language Interpreter ===\n")
;;   (test-interpreter)
;;   (display "=== Tests Complete ===\n"))