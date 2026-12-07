;;; sm_integration_test.lsp --- F5 in AutoCAD after generating the block library.
;;; Exercises import/render and the same counting path SMCOUNT uses.

(vl-load-com)

(defun sm:it-log (f s)
  (write-line s f))

(defun sm:it-try (f label expr / r)
  (setq r (vl-catch-all-apply 'eval (list expr)))
  (sm:it-log f
    (strcat label "="
      (if (vl-catch-all-error-p r)
        (strcat "ERR: " (vl-catch-all-error-message r))
        (cond ((numberp r) (itoa r))
              ((null r) "NIL")
              ((= (type r) 'STR) r)
              (T "LIST")))))
  r)

(defun sm:integration-test (/ f doc pts n counts obj)
  (setq f (open "C:/Users/xiao/AppData/Local/Temp/sm_integration_result.txt" "w"))
  (load "C:/Users/xiao/projects/settlement-monitor/lisp/sm-load.lsp")
  (setq doc (sm:acad-doc))
  (foreach obj (sm:block-references doc)
    (if (wcmatch (sm:block-name obj) "SM-*")
      (sm:block-delete obj)))
  (setq pts (sm:points-read "C:/Users/xiao/projects/settlement-monitor/samples/points.csv"))
  (sm:it-log f (strcat "PTS=" (itoa (length pts))))
  (setq n (sm:it-try f "INSERTED" '(sm:render-points doc pts)))
  (setq counts (sm:it-try f "COUNTS" '(sm:count-by-project doc)))
  (if (= (type counts) 'LIST)
    (foreach c counts (sm:it-log f (strcat "COUNT-" (car c) "=" (itoa (cdr c))))))
  (close f)
  (princ "\nIntegration result written to C:/Users/xiao/AppData/Local/Temp/sm_integration_result.txt")
  (princ))

(sm:integration-test)
