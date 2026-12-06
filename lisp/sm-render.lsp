;;; sm-render.lsp --- adapt point records to the generic block interface.
;;; Business meaning stays here; sm-blocks.lsp stays ignorant of it.

(defun sm:render-point (doc rec / attrs)
  (setq attrs
    (list (cons *sm:attr-id* (sm:get rec "id"))
          (cons *sm:attr-projects* (sm:join (sm:get rec "projects") *sm:sep*))))
  (if (sm:block-insert doc
        (sm:point-blockname rec)
        (sm:point-layer rec)
        (sm:point-position rec)
        attrs)
    (sm:get rec "id")
    nil))

(defun sm:render-points (doc points / n)
  (setq n 0)
  (foreach rec points
    (if (sm:render-point doc rec) (setq n (1+ n))))
  n)

(defun sm:parse-blockname (name / parts)
  (setq parts (sm:split name "-"))
  (if (= (length parts) 3)
    (list (cadr parts) (caddr parts))
    nil))

(defun sm:parse-layer (layer / parts)
  (setq parts (sm:split layer "-"))
  (if (= (length parts) 3)
    (list (cadr parts) (caddr parts))
    nil))

(defun sm:record-from-block (obj / atts name pos lr ly rec)
  (setq atts (sm:block-attrs obj)
        name (sm:block-name obj)
        pos (sm:block-position obj)
        lr (sm:parse-blockname name)
        ly (sm:parse-layer (vla-get-Layer obj)))
  (if (and lr ly pos)
    (list "id" (cdr (assoc *sm:attr-id* atts))
          "object" (car lr)
          "role" (cadr lr)
          "projects" (sm:split (or (cdr (assoc *sm:attr-projects* atts)) "") *sm:sep*)
          "phase" (list (car ly))
          "section" (list (cadr ly))
          "x" (car pos) "y" (cadr pos) "z" (caddr pos)
          "remark" "")))

(defun sm:update-point-attrs (obj rec)
  (sm:block-set-attrs obj
    (list (cons *sm:attr-id* (sm:get rec "id"))
          (cons *sm:attr-projects* (sm:join (sm:get rec "projects") *sm:sep*))))
  T)
