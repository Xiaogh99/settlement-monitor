;;; sm-groups.lsp --- typed tags on points plus a derived reverse index.
;;; The point record is the single source of truth; the index is a cache.

;; First-class dimensions established during the design sessions.
(setq *sm:group-dims* '("phase" "section" "object" "projects"))

(defun sm:point-groups (rec / out obj)
  (setq out nil)
  (foreach g (sm:get rec "phase")
    (setq out (cons (cons "phase" g) out)))
  (foreach g (sm:get rec "section")
    (setq out (cons (cons "section" g) out)))
  (setq obj (sm:get rec "object"))
  (if obj (setq out (cons (cons "object" obj) out)))
  (foreach p (sm:get rec "projects")
    (setq out (cons (cons "projects" p) out)))
  (reverse out))

(defun sm:has-group (rec dim val / found)
  (setq found nil)
  (foreach g (sm:point-groups rec)
    (if (and (= (car g) dim) (= (cdr g) val)) (setq found T)))
  found)

(defun sm:index-add (idx dim val id / out found e)
  (setq out nil found nil)
  (foreach e idx
    (if (and (= (car (car e)) dim) (= (cdr (car e)) val))
      (progn
        (setq out (cons (cons (car e) (cons id (cdr e))) out) found T))
      (setq out (cons e out))))
  (setq out (reverse out))
  (if found out
    (append out (list (cons (cons dim val) (list id))))))

(defun sm:build-index (points / idx)
  (setq idx nil)
  (foreach rec points
    (foreach g (sm:point-groups rec)
      (setq idx (sm:index-add idx (car g) (cdr g) (sm:get rec "id")))))
  idx)

(defun sm:index-get (idx dim val / ids)
  (setq ids nil)
  (foreach e idx
    (if (and (= (car (car e)) dim) (= (cdr (car e)) val))
      (setq ids (cdr e))))
  ids)

(defun sm:points-in-group (points dim val / out)
  (setq out nil)
  (foreach rec points
    (if (sm:has-group rec dim val) (setq out (cons rec out))))
  (reverse out))
