;;; sm-domain.lsp --- point records and monitoring items. No VLA dependency.
;;; A point is a physical location with one object and one role, and may carry
;;; several projects. One point renders as one block; each project is counted.

;; CSV columns: id, object, role, projects, phase, section, x, y, z, remark
(defun sm:projects-valid-p (ps / ok)
  (setq ok T)
  (foreach p ps (if (not (sm:code-p p *sm:projects*)) (setq ok nil)))
  ok)

(defun sm:row->point (row / id obj role ps)
  (if (< (length row) 7) nil
    (progn
      (setq id (sm:trim (nth 0 row))
            obj (sm:trim (nth 1 row))
            role (sm:trim (nth 2 row))
            ps (sm:split (nth 3 row) *sm:sep*))
      (if (and (sm:code-p obj *sm:objects*)
               (sm:code-p role *sm:roles*)
               (> (length ps) 0)
               (sm:projects-valid-p ps))
        (list "id" id "object" obj "role" role
              "projects" ps
              "phase" (sm:split (nth 4 row) *sm:sep*)
              "section" (sm:split (nth 5 row) *sm:sep*)
              "x" (sm:num (nth 6 row))
              "y" (sm:num (nth 7 row))
              "z" (sm:num (nth 8 row))
              "remark" (if (> (length row) 9) (nth 9 row) ""))
        nil))))

(defun sm:points-read (path / rows out)
  (setq out nil)
  (setq rows (sm:csv-read path))
  (if rows
    (foreach row (cdr rows)
      (if (sm:trim (car row))
        (setq out (cons (sm:row->point row) out)))))
  (reverse (vl-remove nil out)))

(defun sm:point-has-project (rec p)
  (member p (sm:get rec "projects")))

(defun sm:point-items (rec / out)
  (setq out nil)
  (foreach p (sm:get rec "projects")
    (setq out (cons (list (sm:get rec "object") p (sm:get rec "role")) out)))
  (reverse out))

(defun sm:point-blockname (rec)
  (strcat *sm:block-prefix*
          (sm:get rec "object") "-" (sm:get rec "role")))

(defun sm:point-layer (rec / ph sec)
  (setq ph (car (sm:get rec "phase"))
        sec (car (sm:get rec "section")))
  (strcat *sm:layer-prefix*
          (if ph ph "NA") "-" (if sec sec "NA")))

(defun sm:point-position (rec)
  (list (sm:get rec "x") (sm:get rec "y") (sm:get rec "z")))
