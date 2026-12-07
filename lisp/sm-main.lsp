;;; sm-main.lsp --- user commands. Point records are kept in memory per session;
;;; the drawing is the persistent store (attributes + layer + insertion point).

(setq *sm:points* nil
      *sm:index* nil)

(defun sm:print-violations (violations)
  (if (= (length violations) 0)
    (princ "\nNo rule violations.")
    (foreach s violations (princ (strcat "\nWARNING: " s))))
  (princ))

(defun sm:replace-point (rec / out e)
  (setq out nil)
  (foreach e *sm:points*
    (setq out (cons (if (= (sm:get e "id") (sm:get rec "id")) rec e) out)))
  (setq *sm:points* (reverse out)
        *sm:index* (sm:build-index *sm:points*))
  T)

;; Rebuild the in-memory list from the drawing first; fall back to the CSV.
(defun sm:load-points (/ doc pts obj rec)
  (if (not *sm:points*)
    (progn
      (setq doc (sm:acad-doc) pts nil)
      (foreach obj (sm:block-references doc)
        (if (setq rec (sm:record-from-block obj))
          (setq pts (cons rec pts))))
      (if (= (length pts) 0)
        (setq pts (sm:points-read *sm:point-csv*)))
      (setq *sm:points* pts
            *sm:index* (sm:build-index pts))))
  *sm:points*)

;; Non-interactive import, also used by scripts and the self-test.
(defun sm:import-from (path / doc pts idx rules violations)
  (setq pts (sm:points-read path))
  (if (= (length pts) 0)
    (princ "\nNo valid point rows found.")
    (progn
      (setq doc (sm:acad-doc)
            idx (sm:build-index pts))
      (princ (strcat "\nRendered " (itoa (sm:render-points doc pts)) " blocks."))
      (setq *sm:points* pts *sm:index* idx)
      (setq rules (sm:rules-read *sm:rule-csv*)
            violations (sm:validate pts rules))
      (sm:print-violations violations))))

;; SMIMPORT --- prompt for a CSV, then import.
(defun c:SMIMPORT (/ path)
  (setq path (getfiled "Select point CSV" *sm:point-csv* "csv" 0))
  (if path (sm:import-from path))
  (princ))

;; SMVALIDATE --- re-run the configured rule table against the in-memory points.
(defun c:SMVALIDATE (/ rules violations)
  (sm:load-points)
  (setq rules (sm:rules-read *sm:rule-csv*))
  (setq violations (sm:validate *sm:points* rules))
  (sm:print-violations violations)
  (princ))

;; SMMOVE --- move the selected point block and update its record.
(defun c:SMMOVE (/ doc obj rec pt)
  (setq doc (sm:acad-doc))
  (if (setq obj (sm:select-block))
    (progn
      (setq rec (sm:record-from-block obj))
      (setq pt (getpoint "\nNew position: "))
      (if (and rec pt)
        (progn
          (sm:block-move obj pt)
          (setq rec (sm:put rec "x" (car pt)
                                "y" (cadr pt)
                                "z" (if (caddr pt) (caddr pt) 0.0)))
          (sm:replace-point rec)))))
  (princ))

;; SMPROJECT --- add or remove a monitoring project on the selected point.
(defun c:SMPROJECT (/ obj rec action code projects)
  (if (setq obj (sm:select-block))
    (progn
      (setq rec (sm:record-from-block obj))
      (setq action (strcase (getstring T "\nAdd or Remove [A/R]: ")))
      (setq code (strcase (getstring T "\nProject code: ")))
      (if (and rec (sm:code-p code *sm:projects*))
        (progn
          (setq projects (sm:get rec "projects"))
          (if (= action "R")
            (setq projects (vl-remove code projects))
            (if (not (member code projects))
              (setq projects (cons code projects))))
          (setq rec (sm:put rec "projects" (reverse projects)))
          (sm:replace-point rec)
          (sm:update-point-attrs obj rec)))))
  (princ))

;; SMCOUNT --- count blocks by monitoring project, reading block attributes.
(defun c:SMCOUNT (/ doc counts)
  (setq doc (sm:acad-doc))
  (setq counts (sm:count-by-project doc))
  (if (= (length counts) 0)
    (princ "\nNo monitoring point blocks found.")
    (foreach e counts
      (princ (strcat "\n" (car e) ": " (itoa (cdr e))))))
  (princ))
