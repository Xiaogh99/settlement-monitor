;;; sm_selftest.lsp --- open in VS Code and press F5 (AutoCAD debugger).
;;; Writes the pure-logic results to a temp file so they can be read back.

(defun sm:report (f label expr / r)
  (setq r (vl-catch-all-apply 'eval (list expr)))
  (write-line
    (strcat label "="
      (if (vl-catch-all-error-p r)
        (strcat "ERROR: " (vl-catch-all-error-message r))
        (cond ((numberp r) (itoa r))
              ((null r) "NIL")
              ((= (type r) 'STR) r)
              ((= (type r) 'LIST) (strcat "LIST(" (itoa (length r)) ")"))
              (T "OTHER"))))
    f)
  r)

(defun sm:selftest (/ f pts rules violations pp ppath rpath)
  (setq ppath "C:/Users/xiao/projects/settlement-monitor/samples/points.csv"
        rpath "C:/Users/xiao/projects/settlement-monitor/rules/rules.csv")
  (setq f (open "C:/Users/xiao/AppData/Local/Temp/sm_gui_result.txt" "w"))
  (load "C:/Users/xiao/projects/settlement-monitor/lisp/sm-config.lsp")
  (load "C:/Users/xiao/projects/settlement-monitor/lisp/sm-util.lsp")
  (load "C:/Users/xiao/projects/settlement-monitor/lisp/sm-csv.lsp")
  (load "C:/Users/xiao/projects/settlement-monitor/lisp/sm-domain.lsp")
  (load "C:/Users/xiao/projects/settlement-monitor/lisp/sm-groups.lsp")
  (load "C:/Users/xiao/projects/settlement-monitor/lisp/sm-rules.lsp")
  (sm:report f "SPLIT" '(sm:join (sm:split "HD;VD" ";") "|"))
  (setq pts (sm:report f "PTS" '(sm:points-read ppath)))
  (setq rules (sm:report f "RULES" '(sm:rules-read rpath)))
  (if (= (type rules) 'LIST) (sm:report f "RULE1ID" '(sm:get (car rules) "id")))
  (if (= (type pts) 'LIST) (sm:report f "PT1ID" '(sm:get (car pts) "id")))
  (if (= (type pts) 'LIST) (sm:report f "PT1PRJ" '(sm:join (sm:get (car pts) "projects") "|")))
  (if (and (= (type pts) 'LIST) (= (type rules) 'LIST))
    (progn
      (setq violations (sm:report f "VIOLATIONS" '(sm:validate pts rules)))
      (if (= (type violations) 'LIST)
        (foreach v violations (write-line v f)))))
  (close f)


  (princ "\nSM self-test written to C:/Users/xiao/AppData/Local/Temp/sm_gui_result.txt")
  (princ))

(sm:selftest)

;; Run the CAD integration test through the known-working debug entry point.
(load "C:/Users/xiao/projects/settlement-monitor/lisp/sm_integration_test.lsp")
