;;; sm-rules.lsp --- configurable, group-scoped validation. No VLA dependency.
;;; Rule CSV columns: id, scope, scope_value, project, type, threshold, message
;;; Supported types: MIN-COUNT, MAX-GAP.

(defun sm:rules-read (path / rows out)
  (setq rows (sm:csv-read path) out nil)
  (if rows
    (foreach r (cdr rows)
      (if (>= (length r) 7)
        (setq out
          (cons
            (list "id" (nth 0 r)
                  "scope" (strcase (nth 1 r))
                  "scope_value" (nth 2 r)
                  "project" (nth 3 r)
                  "type" (strcase (nth 4 r))
                  "threshold" (sm:num (nth 5 r))
                  "message" (nth 6 r))
            out)))))
  (reverse out))

(defun sm:rule-points (rule points / scope val proj out anyproj)
  (setq scope (sm:get rule "scope")
        val (sm:get rule "scope_value")
        proj (sm:get rule "project")
        anyproj (= proj "")
        out nil)
  (foreach rec points
    (if (and (or anyproj (sm:point-has-project rec proj))
             (cond ((= scope "ALL") T)
                   ((= scope "SECTION") (sm:has-group rec "section" val))
                   ((= scope "PHASE") (sm:has-group rec "phase" val))
                   ((= scope "OBJECT") (sm:has-group rec "object" val))
                   ((= scope "PROJECT") (sm:has-group rec "projects" val))
                   ((= scope "ROLE") (= (sm:get rec "role") val))
                   (T nil)))
      (setq out (cons rec out))))
  (reverse out))

;; An empty scope_value on a group dimension means "evaluate each group".
(defun sm:group-values (points scope / dim out g)
  (setq dim (cond ((= scope "SECTION") "section")
                  ((= scope "PHASE") "phase")
                  ((= scope "OBJECT") "object")
                  ((= scope "PROJECT") "projects")
                  (T ""))
        out nil)
  (foreach p points
    (foreach g (sm:point-groups p)
      (if (and (= (car g) dim) (not (member (cdr g) out)))
        (setq out (cons (cdr g) out)))))
  (reverse out))

(defun sm:rule-expand (rule points / scope vals out)
  (setq scope (sm:get rule "scope") out nil)
  (if (and (= (sm:get rule "scope-value") "")
           (/= scope "")
           (or (= scope "SECTION") (= scope "PHASE")
               (= scope "OBJECT") (= scope "PROJECT")))
    (progn
      (setq vals (sm:group-values points scope))
      (foreach v vals
        (setq out (cons (sm:put rule "scope-value" v) out)))
      (if (= (length out) 0) (setq out (list rule)))
      (reverse out))
    (list rule)))

(defun sm:validate (points rules / violations rr)
  (setq violations nil)
  (foreach rule rules
    (foreach rr (sm:rule-expand rule points)
      (setq violations
        (append violations
          (sm:validate-one rr (sm:rule-points rr points))))))
  violations)

(defun sm:validate-one (rule pts / typ n thr gap)
  (setq typ (sm:get rule "type")
        n (length pts)
        thr (sm:get rule "threshold"))
  (cond
    ((= typ "MIN-COUNT")
     (if (< n thr)
       (list (strcat (sm:get rule "id") ": " (sm:get rule "message")
                     " (actual " (itoa n) " < " (itoa (fix thr)) ")"))))
    ((= typ "MAX-GAP")
     (progn
       (setq gap (sm:max-gap pts))
       (if (> gap thr)
         (list (strcat (sm:get rule "id") ": " (sm:get rule "message")
                       " (max gap " (rtos gap 2 1) "m)")))))
    (T nil)))

(defun sm:max-gap (pts / sorted prev maxd d)
  (if (< (length pts) 2) 0.0
    (progn
      (setq sorted (sm:sort-points pts)
            prev (car sorted)
            maxd 0.0)
      (foreach rec (cdr sorted)
        (setq d (distance (sm:point-position prev) (sm:point-position rec)))
        (if (> d maxd) (setq maxd d))
        (setq prev rec))
      maxd)))

(defun sm:sort-points (pts / out)
  (setq out nil)
  (foreach rec pts (setq out (sm:insert-point out rec)))
  out)

(defun sm:insert-point (sorted rec)
  (cond ((null sorted) (list rec))
        ((sm:point< rec (car sorted)) (cons rec sorted))
        (T (cons (car sorted) (sm:insert-point (cdr sorted) rec)))))

(defun sm:point< (a b / xa xb ya yb)
  (setq xa (sm:get a "x") xb (sm:get b "x")
        ya (sm:get a "y") yb (sm:get b "y"))
  (or (< xa xb) (and (= xa xb) (< ya yb))))
