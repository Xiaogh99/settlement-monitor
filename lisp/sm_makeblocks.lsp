;;; sm_makeblocks.lsp --- generate the DWG block library from AutoCAD (F5).
;;; Each DWG contains one NAMED block definition with ID / PROJECTS attributes.

(vl-load-com)

(setq *sm:blk-f* (open "C:/Users/xiao/AppData/Local/Temp/sm_blocks_result.txt" "w"))
(write-line "START" *sm:blk-f*)

(defun sm:blk-log (s)
  (write-line s *sm:blk-f*))

(defun sm:blk-try (label expr / r)
  (setq r (vl-catch-all-apply 'eval (list expr)))
  (sm:blk-log
    (strcat label "="
      (if (vl-catch-all-error-p r)
        (strcat "ERR: " (vl-catch-all-error-message r))
        "OK")))
  r)

(defun sm:make-block-dwg (code path / app docs doc)
  (sm:blk-log (strcat "--" code "--"))
  (setq app (sm:blk-try "APP" '(vlax-get-acad-object)))
  (setq docs (sm:blk-try "DOCS" '(vla-get-Documents app)))
  (setq doc (sm:blk-try "NEWDOC" '(vla-Add docs)))
  (sm:blk-try "ACTIVATE" '(vla-Activate doc))
  (sm:blk-try "BLOCK" '(entmake (list '(0 . "BLOCK") '(8 . "0") (cons 2 code)
                                    '(70 . 0) '(10 0.0 0.0 0.0)
                                    (cons 3 code) '(1 . ""))))
  (sm:blk-try "CIRCLE" '(entmake (list '(0 . "CIRCLE") '(8 . "0") '(10 0.0 0.0 0.0) '(40 . 2.0))))
  (sm:blk-try "LINE1" '(entmake (list '(0 . "LINE") '(8 . "0") '(10 -2.0 0.0 0.0) '(11 2.0 0.0 0.0))))
  (sm:blk-try "LINE2" '(entmake (list '(0 . "LINE") '(8 . "0") '(10 0.0 -2.0 0.0) '(11 0.0 2.0 0.0))))
  (sm:blk-try "ATT1" '(entmake (list '(0 . "ATTDEF") '(8 . "0")
                                    '(100 . "AcDbEntity") '(100 . "AcDbText")
                                    '(10 3.0 1.0 0.0) '(40 . 1.0) '(1 . "")
                                    '(100 . "AcDbAttributeDefinition")
                                    '(3 . "Point ID") '(2 . "ID") '(70 . 0))))
  (sm:blk-try "ATT2" '(entmake (list '(0 . "ATTDEF") '(8 . "0")
                                    '(100 . "AcDbEntity") '(100 . "AcDbText")
                                    '(10 3.0 -1.0 0.0) '(40 . 1.0) '(1 . "")
                                    '(100 . "AcDbAttributeDefinition")
                                    '(3 . "Projects") '(2 . "PROJECTS") '(70 . 0))))
  (sm:blk-try "ENDBLK" '(entmake (list '(0 . "ENDBLK") '(8 . "0"))))
  (sm:blk-try "SAVE" '(vla-SaveAs doc path))
  T)

(foreach code '("SM-SL-M" "SM-SL-REF" "SM-PV-M" "SM-GW-M")
  (sm:make-block-dwg
    code
    (strcat "C:/Users/xiao/projects/settlement-monitor/blocks/" code ".dwg")))

(close *sm:blk-f*)
(princ "\nsm_makeblocks done")
